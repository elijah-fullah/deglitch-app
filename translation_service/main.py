from __future__ import annotations

import hashlib
import html
import hmac
import json
import os
import re
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import OrderedDict
from typing import Literal

from fastapi import FastAPI, Header, HTTPException
from pydantic import BaseModel, ConfigDict, Field

PORT = int(os.getenv("TRANSLATION_PORT", "8767"))
GOOGLE_KEY = os.getenv("GOOGLE_TRANSLATE_API_KEY", "").strip()
XAI_KEY = os.getenv("XAI_API_KEY", "").strip()
GROK_MODEL = os.getenv("GROK_TRANSLATION_MODEL", "grok-4.7").strip() or "grok-4.7"
INTERNAL_KEY = os.getenv("TRANSLATION_INTERNAL_KEY", "").strip()
CACHE_TTL = 24 * 60 * 60
CACHE_MAX = 4096
_CACHE: OrderedDict[str, tuple[float, str]] = OrderedDict()
_LOCK = threading.Lock()

# Preserve application brands, protocol names, identifiers, addresses, versions and units.
_PROTECTED = re.compile(
    r"https?://[^\s]+"
    r"|[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"
    r"|\b(?:DēGlitch|WireGuard|Firebase|Gemma|IPv4|IPv6|Wi-Fi|VPN|DNS|TCP|UDP|HTTP|HTTPS|RTT|SSH|SSL|TLS|JSON|API|UID|FCM|Google)\b"
    r"|\b(?:Singapore|Japan|United States|United Kingdom)-\d{1,3}\b"
    r"|\b\d{1,3}(?:\.\d{1,3}){3}\b"
    r"|\b\d+(?:\.\d+)?\s?(?:ms|Mbps|Gbps|KB|MB|GB|%)\b"
    r"|\b[A-Fa-f0-9]{16,}\b"
)

class TranslatePayload(BaseModel):
    model_config = ConfigDict(extra="forbid")
    texts: list[str] = Field(min_length=1, max_length=40)
    source_language: Literal["en"] = "en"
    target_language: Literal["zh-Hans", "es", "fr", "ru", "kri"]


def _key(text: str, target: str, provider: str) -> str:
    digest = hashlib.sha256(text.encode("utf-8")).hexdigest()
    return f"{provider}:{target}:{digest}"


def _cache_get(text: str, target: str, provider: str) -> str | None:
    key = _key(text, target, provider)
    with _LOCK:
        item = _CACHE.get(key)
        if not item:
            return None
        created, value = item
        if time.time() - created > CACHE_TTL:
            _CACHE.pop(key, None)
            return None
        _CACHE.move_to_end(key)
        return value


def _cache_set(text: str, target: str, provider: str, value: str) -> None:
    with _LOCK:
        key = _key(text, target, provider)
        _CACHE[key] = (time.time(), value)
        _CACHE.move_to_end(key)
        while len(_CACHE) > CACHE_MAX:
            _CACHE.popitem(last=False)


def _protect(text: str) -> tuple[str, list[str]]:
    saved: list[str] = []
    def replace(match: re.Match[str]) -> str:
        token = f"ZXQDGKEEP{len(saved):04d}QXZ"
        saved.append(match.group(0))
        return token
    return _PROTECTED.sub(replace, text), saved


def _restore(text: str, saved: list[str]) -> str:
    result = text
    for i, value in enumerate(saved):
        token = f"ZXQDGKEEP{i:04d}QXZ"
        if result.count(token) != 1:
            raise HTTPException(502, "Translation provider did not preserve protected technical values.")
        result = result.replace(token, value)
    return result


def _google_translate(texts: list[str], target: str) -> list[str]:
    if not GOOGLE_KEY:
        raise HTTPException(503, "Google Cloud Translation API key is not configured for this language.")
    protected = [_protect(text) for text in texts]
    params = urllib.parse.urlencode({"key": GOOGLE_KEY})
    url = f"https://translation.googleapis.com/language/translate/v2?{params}"
    data = json.dumps({"q": [x[0] for x in protected], "source": "en", "target": ("zh-CN" if target == "zh-Hans" else target), "format": "text"}).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers={"Content-Type": "application/json; charset=utf-8"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=25) as response:
            payload = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        if exc.code == 400: raise HTTPException(422, "Google Translation rejected the target language or text.") from None
        if exc.code == 403: raise HTTPException(503, "Google Cloud Translation is not enabled or the API key is unauthorized.") from None
        if exc.code == 429: raise HTTPException(429, "Google Cloud Translation quota reached.") from None
        raise HTTPException(502, "Google Cloud Translation is temporarily unavailable.") from None
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        raise HTTPException(503, "Could not reach Google Cloud Translation.") from None
    values = payload.get("data", {}).get("translations", [])
    if len(values) != len(texts):
        raise HTTPException(502, "Google Cloud Translation returned an incomplete result.")
    result=[]
    for value, (_, saved) in zip(values, protected):
        result.append(_restore(html.unescape(str(value.get("translatedText", ""))), saved))
    return result


def _extract_grok_output(payload: dict) -> str:
    chunks: list[str] = []
    for item in payload.get("output", []):
        if not isinstance(item, dict) or item.get("type") != "message":
            continue
        for part in item.get("content", []):
            if isinstance(part, dict) and part.get("type") == "output_text":
                value = part.get("text")
                if isinstance(value, str): chunks.append(value)
    return "\n".join(chunks).strip()


def _grok_translate(texts: list[str]) -> list[str]:
    if not XAI_KEY:
        raise HTTPException(503, "xAI API key is not configured for Krio translation.")
    protected = [_protect(text) for text in texts]
    system_prompt = (
        "You are a professional translator specializing in natural Sierra Leone Krio as spoken in Sierra Leone. "
        "Translate concise software interface text from English into clear, natural, respectful Sierra Leone Krio. "
        "Do not use Liberian Kreyol, Nigerian Pidgin, or generic West African Pidgin. Avoid awkward literal translation. "
        "Preserve meaning, tone, placeholders, punctuation, and the order of every item. "
        "Do not translate protected tokens such as ZXQDGKEEP0000QXZ, product names, technical acronyms, URLs, IPs, "
        "email addresses, measurements, IDs, server names or version numbers. "
        "Return only valid JSON with one property named translations containing an array of strings. "
        "Return exactly the same number of translated strings as input. No commentary or markdown fences."
    )
    user_payload = json.dumps({"source_language": "English", "target_language": "Sierra Leone Krio", "texts": [x[0] for x in protected]}, ensure_ascii=False)
    request_body = {
        "model": GROK_MODEL,
        "input": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_payload},
        ],
        "store": False,
    }
    req = urllib.request.Request(
        "https://api.x.ai/v1/responses",
        data=json.dumps(request_body, ensure_ascii=False).encode("utf-8"),
        headers={"Authorization": f"Bearer {XAI_KEY}", "Content-Type": "application/json", "Accept": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as response:
            payload = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        if exc.code == 401: raise HTTPException(503, "xAI rejected the translation service credentials.") from None
        if exc.code == 429: raise HTTPException(429, "xAI translation quota or rate limit reached.") from None
        raise HTTPException(502, "Grok translation is temporarily unavailable.") from None
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        raise HTTPException(503, "Could not reach the Grok translation provider.") from None

    output = _extract_grok_output(payload)
    try:
        parsed = json.loads(output)
    except json.JSONDecodeError:
        # Tolerate only a plain JSON code fence; reject prose or malformed data.
        cleaned = re.sub(r"^```(?:json)?\s*|\s*```$", "", output.strip(), flags=re.I)
        try: parsed = json.loads(cleaned)
        except json.JSONDecodeError: raise HTTPException(502, "Grok returned an invalid translation format.") from None
    values = parsed.get("translations") if isinstance(parsed, dict) else None
    if not isinstance(values, list) or len(values) != len(texts) or any(not isinstance(x, str) or not x.strip() for x in values):
        raise HTTPException(502, "Grok returned an incomplete translation batch.")
    return [_restore(value.strip(), saved) for value, (_, saved) in zip(values, protected)]


app = FastAPI(title="DēGlitch Private Translation Worker", version="1.0.0")

@app.get("/health")
def health() -> dict:
    return {
        "service": "deglitch-translation-worker",
        "status": "ready" if INTERNAL_KEY and XAI_KEY and GOOGLE_KEY else "configuration_required",
        "providers": {"krio": "grok", "zh-Hans": "google", "es": "google", "fr": "google", "ru": "google"},
        "google_key_configured": bool(GOOGLE_KEY),
        "xai_key_configured": bool(XAI_KEY),
        "port": PORT,
    }

@app.post("/translate")
def translate(
    payload: TranslatePayload,
    x_translation_internal_key: str | None = Header(default=None, alias="X-Translation-Internal-Key"),
) -> dict:
    if not INTERNAL_KEY or not x_translation_internal_key or not hmac.compare_digest(INTERNAL_KEY, x_translation_internal_key):
        raise HTTPException(401, "Internal translation authentication failed.")
    texts = [value.strip() for value in payload.texts]
    if any(not value for value in texts) or any(len(value) > 4000 for value in texts) or sum(map(len, texts)) > 20000:
        raise HTTPException(413, "Translation input is empty or exceeds the allowed size.")
    if payload.target_language == "kri":
        provider = "grok"
    else:
        provider = "google"
    results: list[str | None] = [None] * len(texts)
    misses: list[str] = []
    indices: list[int] = []
    hits = 0
    for i, original in enumerate(texts):
        cached = _cache_get(original, payload.target_language, provider)
        if cached is None:
            misses.append(original); indices.append(i)
        else:
            results[i] = cached; hits += 1
    if misses:
        fresh = _grok_translate(misses) if provider == "grok" else _google_translate(misses, payload.target_language)
        for i, original, translated in zip(indices, misses, fresh):
            results[i] = translated
            _cache_set(original, payload.target_language, provider, translated)
    return {
        "translations": [value if value is not None else texts[i] for i, value in enumerate(results)],
        "provider": provider,
        "cached": hits == len(texts),
        "cache_hits": hits,
        "translated_count": len(misses),
    }
