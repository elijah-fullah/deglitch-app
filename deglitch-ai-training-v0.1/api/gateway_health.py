from __future__ import annotations

import hashlib
import hmac
import json
import logging
import os
import re
import threading
import time
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Literal

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field, ValidationError


logger = logging.getLogger(__name__)
router = APIRouter(tags=["gateway-health"])

MAX_BODY_BYTES = 32 * 1024
MAX_CLOCK_SKEW_SECONDS = 90
NONCE_RETENTION_SECONDS = 180
_NONCE_LOCK = threading.Lock()
_SEEN_NONCES: dict[str, float] = {}
_GATEWAY_ID_RE = re.compile(r"^[a-zA-Z0-9][a-zA-Z0-9._-]{2,127}$")
_NONCE_RE = re.compile(r"^[A-Za-z0-9_-]{16,128}$")
_SIGNATURE_RE = re.compile(r"^[a-fA-F0-9]{64}$")


class GatewayHealthObservation(BaseModel):
    """Aggregate endpoint-only health. No per-user or tunnel payload data."""

    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    schema_version: Literal[1]
    endpoint_id: str = Field(min_length=3, max_length=128)
    gateway_id: str = Field(min_length=3, max_length=128)
    observed_at: datetime
    source: Literal["endpoint_agent"]
    agent_version: str = Field(min_length=1, max_length=40)
    measurement_method_version: str = Field(min_length=1, max_length=80)
    endpoint_state: Literal["available", "unavailable", "unknown"]

    cpu_percent: float | None = Field(default=None, ge=0, le=100)
    memory_percent: float | None = Field(default=None, ge=0, le=100)
    inbound_mbps: float | None = Field(default=None, ge=0)
    outbound_mbps: float | None = Field(default=None, ge=0)
    active_tunnel_count: int | None = Field(default=None, ge=0)
    capacity_state: Literal["normal", "warning", "critical", "unknown"] | None = None
    field_status: dict[str, Literal["available", "unavailable", "unknown", "invalid"]]
    field_provenance: dict[str, dict[str, object]]


def _read_gateway_secrets() -> dict[str, str]:
    """Read per-gateway HMAC secrets from a server-only JSON file."""
    raw_path = os.getenv("DEGLITCH_GATEWAY_AGENT_SECRETS_FILE", "").strip()
    if not raw_path:
        raise HTTPException(
            status_code=503,
            detail="Gateway health ingestion is not configured.",
        )

    path = Path(raw_path).expanduser()
    try:
        data = json.loads(path.read_text(encoding="utf-8-sig"))
    except FileNotFoundError:
        logger.error("Gateway agent secret file is missing.")
        raise HTTPException(status_code=503, detail="Gateway health ingestion is not configured.") from None
    except (OSError, json.JSONDecodeError):
        logger.error("Gateway agent secret file cannot be read or parsed.")
        raise HTTPException(status_code=503, detail="Gateway health ingestion is not configured.") from None

    if not isinstance(data, dict):
        raise HTTPException(status_code=503, detail="Gateway health ingestion is not configured.")

    secrets_by_gateway: dict[str, str] = {}
    for gateway_id, entry in data.items():
        secret = entry.get("secret") if isinstance(entry, dict) else entry
        if isinstance(gateway_id, str) and isinstance(secret, str) and len(secret) >= 64:
            secrets_by_gateway[gateway_id] = secret
    return secrets_by_gateway


def _canonical_message(timestamp: str, nonce: str, gateway_id: str, body: bytes) -> bytes:
    return (
        timestamp.encode("ascii")
        + b"\n"
        + nonce.encode("ascii")
        + b"\n"
        + gateway_id.encode("ascii")
        + b"\n"
        + body
    )


def _verify_signature(
    *, gateway_id: str, timestamp: str, nonce: str, signature: str, body: bytes,
    secret: str, now_epoch: float | None = None,
) -> None:
    if not _GATEWAY_ID_RE.fullmatch(gateway_id):
        raise HTTPException(status_code=401, detail="Invalid gateway authentication.")
    if not timestamp.isdigit() or not _NONCE_RE.fullmatch(nonce) or not _SIGNATURE_RE.fullmatch(signature):
        raise HTTPException(status_code=401, detail="Invalid gateway authentication.")

    timestamp_epoch = int(timestamp)
    current_epoch = time.time() if now_epoch is None else now_epoch
    if abs(current_epoch - timestamp_epoch) > MAX_CLOCK_SKEW_SECONDS:
        raise HTTPException(status_code=401, detail="Gateway report timestamp is outside the allowed window.")

    expected = hmac.new(
        secret.encode("utf-8"),
        _canonical_message(timestamp, nonce, gateway_id, body),
        hashlib.sha256,
    ).hexdigest()
    if not hmac.compare_digest(expected, signature.lower()):
        raise HTTPException(status_code=401, detail="Invalid gateway authentication.")

    # Single-process replay protection for the current development deployment.
    # Use a shared nonce store (e.g. Redis) before running multiple API workers/replicas.
    replay_key = f"{gateway_id}:{nonce}"
    with _NONCE_LOCK:
        expired = [key for key, expiry in _SEEN_NONCES.items() if expiry <= current_epoch]
        for key in expired:
            _SEEN_NONCES.pop(key, None)
        if replay_key in _SEEN_NONCES:
            raise HTTPException(status_code=401, detail="Duplicate gateway health report.")
        _SEEN_NONCES[replay_key] = current_epoch + NONCE_RETENTION_SECONDS


def _valid_quality_measurement(value: object, *, maximum: float | None = None) -> bool:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return False
    numeric = float(value)
    return numeric >= 0 and (maximum is None or numeric <= maximum)


def _recommendation_quality_is_fresh(catalogue_data: dict, now: datetime) -> bool:
    """Keep operator approval separate from endpoint-agent health heartbeats."""
    if catalogue_data.get("recommendationEligible") is not True:
        return False

    latency = catalogue_data.get("latencyMs")
    loss = catalogue_data.get("packetLossPercent")
    jitter = catalogue_data.get("jitterMs")
    observed = catalogue_data.get("healthObservedAt")

    if not (
        _valid_quality_measurement(latency)
        and _valid_quality_measurement(loss, maximum=100)
        and _valid_quality_measurement(jitter)
    ):
        return False

    if hasattr(observed, "to_datetime"):
        observed = observed.to_datetime()
    if not isinstance(observed, datetime) or observed.tzinfo is None:
        return False

    age = now - observed.astimezone(timezone.utc)
    return 0 <= age.total_seconds() <= 300


@router.post("/v1/gateway-health/observations")
async def ingest_gateway_health_observation(request: Request) -> dict:
    """Accept a signed endpoint-agent report and update its catalogue record."""
    body = await request.body()
    if not body or len(body) > MAX_BODY_BYTES:
        raise HTTPException(status_code=413, detail="Gateway health report is empty or too large.")

    gateway_id = request.headers.get("X-Gateway-Id", "")
    timestamp = request.headers.get("X-Gateway-Timestamp", "")
    nonce = request.headers.get("X-Gateway-Nonce", "")
    signature = request.headers.get("X-Gateway-Signature", "")

    secret = _read_gateway_secrets().get(gateway_id)
    if secret is None:
        raise HTTPException(status_code=401, detail="Invalid gateway authentication.")

    _verify_signature(
        gateway_id=gateway_id,
        timestamp=timestamp,
        nonce=nonce,
        signature=signature,
        body=body,
        secret=secret,
    )

    try:
        observation = GatewayHealthObservation.model_validate_json(body)
    except ValidationError as exc:
        raise HTTPException(status_code=422, detail="Gateway health report failed validation.") from exc

    if observation.gateway_id != gateway_id:
        raise HTTPException(status_code=401, detail="Gateway identity mismatch.")
    if observation.observed_at.tzinfo is None:
        raise HTTPException(status_code=422, detail="Observation timestamp must include a timezone.")

    now = datetime.now(timezone.utc)
    observed_at = observation.observed_at.astimezone(timezone.utc)
    if abs((now - observed_at).total_seconds()) > 300:
        raise HTTPException(status_code=422, detail="Observation timestamp is stale or outside the allowed window.")

    try:
        # Import at request time so signature/schema helpers remain unit-testable
        # without loading Firebase Admin in unrelated tools.
        from firebase_admin import firestore as firebase_firestore
        from api.firebase_auth import _get_firebase_app

        app = _get_firebase_app()
        db = firebase_firestore.client(app=app)
        catalogue_ref = db.collection("gateway_catalogue").document(observation.endpoint_id)
        catalogue_snapshot = catalogue_ref.get()
    except HTTPException:
        raise
    except Exception as exc:
        logger.error("Firestore unavailable while processing gateway health: %s", type(exc).__name__)
        raise HTTPException(status_code=503, detail="Gateway health storage is temporarily unavailable.") from None

    if not catalogue_snapshot.exists:
        raise HTTPException(status_code=404, detail="Gateway endpoint is not registered.")

    catalogue_data = catalogue_snapshot.to_dict() or {}
    if (
        catalogue_data.get("endpointId") != observation.endpoint_id
        or catalogue_data.get("gatewayId") != observation.gateway_id
        or catalogue_data.get("enabled") is not True
        or catalogue_data.get("publicationStatus") != "published"
    ):
        raise HTTPException(status_code=409, detail="Gateway identity or publication state does not match the catalogue.")

    previous_state = str(catalogue_data.get("operationalStatus", "unknown"))
    new_state = {
        "available": "online",
        "unavailable": "offline",
        "unknown": "unknown",
    }[observation.endpoint_state]

    update = {
        "operationalStatus": new_state,
        "agentObservedAt": observed_at,
        "agentReceivedAt": now,
        "agentSource": observation.source,
        "agentVersion": observation.agent_version,
        "agentSchemaVersion": observation.schema_version,
        "healthMeasurementMethodVersion": observation.measurement_method_version,
        "endpointState": observation.endpoint_state,
        "cpuPercent": observation.cpu_percent,
        "memoryPercent": observation.memory_percent,
        "inboundMbps": observation.inbound_mbps,
        "outboundMbps": observation.outbound_mbps,
        "activeTunnelCount": observation.active_tunnel_count,
        "capacityState": observation.capacity_state,
        "healthFieldStatus": observation.field_status,
        "healthFieldProvenance": observation.field_provenance,
    }

    # A gateway agent cannot grant recommendation eligibility. If the endpoint
    # is unavailable, disable eligibility immediately; if it is available,
    # preserve the operator's decision only when separate client-quality data
    # (latency/loss/jitter) are valid and fresh.
    quality_fresh = _recommendation_quality_is_fresh(catalogue_data, now)
    if new_state != "online" or not quality_fresh:
        update["recommendationEligible"] = False

    try:
        catalogue_ref.update(update)
        if previous_state != new_state:
            event_id = f"{int(now.timestamp() * 1_000_000)}-{uuid.uuid4().hex[:8]}"
            db.collection("gateway_health_events").document(event_id).set({
                "endpointId": observation.endpoint_id,
                "gatewayId": observation.gateway_id,
                "previousState": previous_state,
                "newState": new_state,
                "observedAt": observed_at,
                "receivedAt": now,
                "source": observation.source,
                "agentVersion": observation.agent_version,
            })
    except Exception as exc:
        logger.error("Firestore write failed for gateway %s: %s", gateway_id, type(exc).__name__)
        raise HTTPException(status_code=503, detail="Gateway health update could not be saved.") from None

    logger.info(
        "Gateway health accepted: gateway_id=%s endpoint_id=%s state=%s",
        observation.gateway_id,
        observation.endpoint_id,
        new_state,
    )

    return {
        "accepted": True,
        "endpoint_id": observation.endpoint_id,
        "endpoint_state": observation.endpoint_state,
        "received_at": now.isoformat(),
        "recommendation_eligible": bool(update.get("recommendationEligible", catalogue_data.get("recommendationEligible", False))),
    }
