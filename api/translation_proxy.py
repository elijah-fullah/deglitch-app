from __future__ import annotations

import json
import os
import threading
import time
import urllib.error
import urllib.request
from collections import deque
from typing import Literal

from fastapi import APIRouter, Header, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field

from api.firebase_auth import require_firebase_user

router = APIRouter(prefix="/v1/translation", tags=["DēGlitch Runtime Translation"])
_RATE_LOCK = threading.Lock()
_RATE_EVENTS: dict[str, deque[tuple[float, int]]] = {}
_RATE_WINDOW_SECONDS = 60
_RATE_MAX_REQUESTS = 24
_RATE_MAX_CHARS = 20000


class TranslationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    texts: list[str] = Field(min_length=1, max_length=40)
    source_language: Literal["en"] = "en"
    target_language: Literal["en", "zh-Hans", "es", "fr", "ru", "kri"]


def _rate_limit(key: str, char_count: int) -> None:
    now = time.monotonic()
    with _RATE_LOCK:
        events = _RATE_EVENTS.setdefault(key, deque())
        while events and now - events[0][0] > _RATE_WINDOW_SECONDS:
            events.popleft()
        if len(events) >= _RATE_MAX_REQUESTS or sum(x[1] for x in events) + char_count > _RATE_MAX_CHARS:
            raise HTTPException(429, "Translation request limit reached. Try again shortly.", headers={"Retry-After": "60"})
        events.append((now, char_count))


@router.get("/health")
def translation_health() -> dict:
    return {"service": "deglitch-translation-proxy", "status": "ready", "private_worker_port": 8767}


@router.post("/translate")
def translate(
    payload: TranslationRequest,
    request: Request,
    authorization: str | None = Header(default=None, alias="Authorization"),
) -> dict:
    texts = [item.strip() for item in payload.texts]
    if any(not item for item in texts):
        raise HTTPException(422, "Translation text cannot be empty.")
    if any(len(item) > 4000 for item in texts):
        raise HTTPException(413, "Each translation item must be 4,000 characters or fewer.")
    total = sum(map(len, texts))
    if total > _RATE_MAX_CHARS:
        raise HTTPException(413, "Translation batch is too large.")

    identity = "anonymous"
    if authorization:
        # Existing Firebase auth helper validates the bearer token.
        identity = str(require_firebase_user(authorization).get("uid") or "authenticated")
    else:
        # Caddy appends the observed client address to X-Forwarded-For.
        forwarded = [part.strip() for part in request.headers.get("x-forwarded-for", "").split(",") if part.strip()]
        client_ip = forwarded[-1] if forwarded else (request.client.host if request.client else "unknown")
        identity = f"ip:{client_ip}"
    _rate_limit(identity, total)

    if payload.target_language == "en":
        return {"source_language": "en", "target_language": "en", "translations": texts, "cached": False}

    service_url = os.getenv("TRANSLATION_SERVICE_URL", "http://translation:8767/translate").strip()
    internal_key = os.getenv("TRANSLATION_INTERNAL_KEY", "").strip()
    if not service_url or not internal_key:
        raise HTTPException(503, "Translation service is not configured.")

    body = json.dumps({"texts": texts, "source_language": "en", "target_language": payload.target_language}).encode("utf-8")
    internal_req = urllib.request.Request(
        service_url,
        data=body,
        headers={"Content-Type": "application/json; charset=utf-8", "Accept": "application/json", "X-Translation-Internal-Key": internal_key},
        method="POST",
    )
    try:
        with urllib.request.urlopen(internal_req, timeout=70) as response:
            result = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        if exc.code == 429:
            raise HTTPException(429, "Translation provider rate limit reached.", headers={"Retry-After": "60"}) from None
        if exc.code in (400, 413, 422):
            raise HTTPException(422, "Translation provider rejected the request.") from None
        raise HTTPException(502, "Translation provider is temporarily unavailable.") from None
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        raise HTTPException(503, "Translation service is temporarily unavailable.") from None

    translated = result.get("translations") if isinstance(result, dict) else None
    if not isinstance(translated, list) or len(translated) != len(texts) or any(not isinstance(x, str) or not x.strip() for x in translated):
        raise HTTPException(502, "Translation service returned an invalid response.")
    return {"source_language": "en", "target_language": payload.target_language, "translations": translated, "cached": bool(result.get("cached", False)), "provider": result.get("provider")}
