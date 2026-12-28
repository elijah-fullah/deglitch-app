from __future__ import annotations

import logging
from datetime import datetime, timezone
from typing import Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from api.firebase_auth import require_firebase_user


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/v1/client-telemetry",
    tags=["Client Telemetry"],
)

ACTIVITIES = {
    "gaming",
    "video_call",
    "streaming",
    "studying",
    "development",
    "browsing",
    "travel",
    "unknown",
}


class ClientObservation(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    schema_version: str = Field(min_length=1, max_length=20)
    measurement_method_version: str = Field(min_length=1, max_length=100)

    capture_id: UUID
    observation_id: UUID

    observed_at_utc: datetime
    window_start_utc: datetime
    window_end_utc: datetime

    data_class: Literal["real_observation"]
    source: Literal["windows_client_probe"]

    profile_id: str = Field(min_length=1, max_length=100)
    activity: str = Field(min_length=1, max_length=30)

    interface_status: Literal["Up", "Down", "Unknown"]
    connection_state: str = Field(min_length=1, max_length=100)
    gateway_reachable: bool

    gateway_probes_sent: int = Field(ge=0, le=1000)
    gateway_probes_received: int = Field(ge=0, le=1000)
    gateway_packet_loss_pct: float = Field(ge=0, le=100)

    gateway_rtt_min_ms: float | None = Field(default=None, ge=0, le=3000)
    gateway_rtt_mean_ms: float | None = Field(default=None, ge=0, le=3000)
    gateway_rtt_median_ms: float | None = Field(default=None, ge=0, le=3000)
    gateway_rtt_p95_ms: float | None = Field(default=None, ge=0, le=3000)
    gateway_rtt_max_ms: float | None = Field(default=None, ge=0, le=3000)
    gateway_mean_abs_successive_rtt_delta_ms: float | None = Field(
        default=None, ge=0, le=3000
    )

    dns_queries_sent: int = Field(ge=0, le=1000)
    dns_queries_succeeded: int = Field(ge=0, le=1000)
    dns_rtt_mean_ms: float | None = Field(default=None, ge=0, le=3000)
    dns_rtt_median_ms: float | None = Field(default=None, ge=0, le=3000)
    dns_rtt_p95_ms: float | None = Field(default=None, ge=0, le=3000)

    tcp_connect_success: bool
    tcp_connect_ms: float | None = Field(default=None, ge=0, le=30000)

    https_status_code: int | None = Field(default=None, ge=100, le=599)
    https_total_ms: float | None = Field(default=None, ge=0, le=60000)

    interface_rx_bytes_delta: int = Field(ge=0)
    interface_tx_bytes_delta: int = Field(ge=0)
    interface_rx_packets_delta: int = Field(ge=0)
    interface_tx_packets_delta: int = Field(ge=0)

    @field_validator("activity")
    @classmethod
    def validate_activity(cls, value: str) -> str:
        if value not in ACTIVITIES:
            raise ValueError("Unsupported activity.")
        return value

    @field_validator(
        "observed_at_utc",
        "window_start_utc",
        "window_end_utc",
    )
    @classmethod
    def require_timezone(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("Timestamp must include timezone information.")
        return value.astimezone(timezone.utc)

    @model_validator(mode="after")
    def validate_observation_consistency(self):
        if self.window_end_utc < self.window_start_utc:
            raise ValueError("Window end cannot precede window start.")

        duration = (self.window_end_utc - self.window_start_utc).total_seconds()
        if duration > 600:
            raise ValueError("Observation window cannot exceed 10 minutes.")

        if not (
            self.window_start_utc
            <= self.observed_at_utc
            <= self.window_end_utc
        ):
            raise ValueError("Observation timestamp must be inside its window.")

        if self.gateway_probes_received > self.gateway_probes_sent:
            raise ValueError("Received gateway probes cannot exceed probes sent.")

        if self.dns_queries_succeeded > self.dns_queries_sent:
            raise ValueError("Successful DNS queries cannot exceed queries sent.")

        if self.dns_queries_succeeded == 0 and any(
            value is not None
            for value in (
                self.dns_rtt_mean_ms,
                self.dns_rtt_median_ms,
                self.dns_rtt_p95_ms,
            )
        ):
            raise ValueError("DNS timing statistics require successful DNS queries.")

        if self.dns_queries_succeeded > 0 and any(
            value is None
            for value in (
                self.dns_rtt_mean_ms,
                self.dns_rtt_median_ms,
                self.dns_rtt_p95_ms,
            )
        ):
            raise ValueError("Successful DNS queries require complete timing statistics.")

        if self.gateway_probes_sent > 0:
            expected_loss = (
                (self.gateway_probes_sent - self.gateway_probes_received)
                / self.gateway_probes_sent
            ) * 100

            if abs(self.gateway_packet_loss_pct - expected_loss) > 0.01:
                raise ValueError("Packet loss does not match gateway probe counts.")
        elif self.gateway_packet_loss_pct != 0:
            raise ValueError("Packet loss must be zero when no probes were sent.")

        expected_reachable = self.gateway_probes_received > 0
        if self.gateway_reachable != expected_reachable:
            raise ValueError("Gateway reachability conflicts with probe results.")

        rtt_values = [
            self.gateway_rtt_min_ms,
            self.gateway_rtt_mean_ms,
            self.gateway_rtt_median_ms,
            self.gateway_rtt_p95_ms,
            self.gateway_rtt_max_ms,
        ]

        present_rtt = [value for value in rtt_values if value is not None]

        if self.gateway_probes_received == 0 and present_rtt:
            raise ValueError("RTT values cannot exist without successful probes.")

        if self.gateway_rtt_min_ms is not None and self.gateway_rtt_max_ms is not None:
            if self.gateway_rtt_min_ms > self.gateway_rtt_max_ms:
                raise ValueError("Minimum RTT cannot exceed maximum RTT.")

        if self.gateway_rtt_median_ms is not None:
            if self.gateway_rtt_min_ms is not None and (
                self.gateway_rtt_median_ms < self.gateway_rtt_min_ms
            ):
                raise ValueError("Median RTT cannot be below minimum RTT.")

            if self.gateway_rtt_p95_ms is not None and (
                self.gateway_rtt_median_ms > self.gateway_rtt_p95_ms
            ):
                raise ValueError("Median RTT cannot exceed p95 RTT.")

        if self.gateway_rtt_p95_ms is not None:
            if self.gateway_rtt_max_ms is not None and (
                self.gateway_rtt_p95_ms > self.gateway_rtt_max_ms
            ):
                raise ValueError("p95 RTT cannot exceed maximum RTT.")

        if self.dns_rtt_median_ms is not None:
            if (
                self.dns_rtt_p95_ms is not None
                and self.dns_rtt_median_ms > self.dns_rtt_p95_ms
            ):
                raise ValueError("DNS median RTT cannot exceed DNS p95 RTT.")

        if self.gateway_rtt_mean_ms is not None:
            if self.gateway_rtt_min_ms is not None and (
                self.gateway_rtt_mean_ms < self.gateway_rtt_min_ms
            ):
                raise ValueError("Mean RTT cannot be below minimum RTT.")

            if self.gateway_rtt_max_ms is not None and (
                self.gateway_rtt_mean_ms > self.gateway_rtt_max_ms
            ):
                raise ValueError("Mean RTT cannot exceed maximum RTT.")

        if self.tcp_connect_success and self.tcp_connect_ms is None:
            raise ValueError("Successful TCP connection requires a duration.")

        if not self.tcp_connect_success and self.tcp_connect_ms is not None:
            raise ValueError("Failed TCP connection cannot have a duration.")

        return self


def _get_firestore():
    from firebase_admin import firestore as firebase_firestore
    from api.firebase_auth import _get_firebase_app

    app = _get_firebase_app()
    return firebase_firestore.client(app=app)


def _create_observation_transaction(db, observation_ref, record):
    from firebase_admin import firestore as firebase_firestore

    transaction = db.transaction()

    @firebase_firestore.transactional
    def create_if_absent(transaction):
        snapshot = observation_ref.get(transaction=transaction)

        if snapshot.exists:
            return False

        transaction.create(observation_ref, record)
        return True

    return create_if_absent(transaction)


@router.post("/observations", status_code=202)
def submit_client_observation(
    observation: ClientObservation,
    user: dict[str, Any] = Depends(require_firebase_user),
):
    uid = user["uid"]

    try:
        db = _get_firestore()

        observation_ref = (
            db.collection("users")
            .document(uid)
            .collection("client_network_observations")
            .document(str(observation.observation_id))
        )

        record = observation.model_dump(mode="json")
        record["owner_uid"] = uid
        record["received_at_utc"] = datetime.now(timezone.utc).isoformat()

        created = _create_observation_transaction(
            db,
            observation_ref,
            record,
        )

    except HTTPException:
        raise
    except Exception as exc:
        logger.error(
            "Client telemetry storage failed: %s",
            type(exc).__name__,
        )
        raise HTTPException(
            status_code=503,
            detail="Client telemetry storage is temporarily unavailable.",
        ) from None

    if not created:
        return {
            "status": "duplicate",
            "observation_id": str(observation.observation_id),
        }

    logger.info(
        "Client telemetry accepted: observation_id=%s activity=%s",
        observation.observation_id,
        observation.activity,
    )

    return {
        "status": "accepted",
        "observation_id": str(observation.observation_id),
    }

# ---------------------------------------------------------------------------
# Flutter native gateway-quality observations (schema 1.0)
# These remain user-scoped. They are never copied into gateway_catalogue.
# ---------------------------------------------------------------------------

CLIENT_GATEWAY_IDENTITIES = {
    "sg-do-01": "deglitch-sg-gateway-01",
    "uk-lon-01": "deglitch-uk-europe-gateway-01",
    "us-nyc-01": "deglitch-us-east-gateway-01",
}


class GatewayQualityClientMeasurement(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    observation_id: UUID
    endpoint_id: str = Field(min_length=1, max_length=40)
    gateway_id: str = Field(min_length=1, max_length=100)
    measurement_method_version: Literal["gateway-udp-echo-v1.2"]

    observed_at_utc: datetime
    window_start_utc: datetime
    window_end_utc: datetime

    probes_sent: int = Field(ge=1, le=30)
    probes_received: int = Field(ge=0, le=30)
    probe_loss_pct: float | None = Field(default=None, ge=0, le=100)

    rtt_min_ms: float | None = Field(default=None, ge=0, le=3000)
    rtt_mean_ms: float | None = Field(default=None, ge=0, le=3000)
    rtt_median_ms: float | None = Field(default=None, ge=0, le=3000)
    rtt_p95_ms: float | None = Field(default=None, ge=0, le=3000)
    rtt_max_ms: float | None = Field(default=None, ge=0, le=3000)
    rtt_variation_ms: float | None = Field(default=None, ge=0, le=3000)

    tunnel_active: bool
    active_endpoint_id: str | None = Field(default=None, max_length=40)

    @field_validator("observed_at_utc", "window_start_utc", "window_end_utc")
    @classmethod
    def require_aware_timestamp(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("Timestamp must include timezone information.")
        return value.astimezone(timezone.utc)

    @model_validator(mode="after")
    def validate_measurement(self):
        expected_gateway = CLIENT_GATEWAY_IDENTITIES.get(self.endpoint_id)
        if expected_gateway != self.gateway_id:
            raise ValueError("Endpoint and gateway identity do not match the registered fleet.")

        if self.active_endpoint_id is not None and self.active_endpoint_id not in CLIENT_GATEWAY_IDENTITIES:
            raise ValueError("Active endpoint is not part of the registered fleet.")

        if self.window_end_utc < self.window_start_utc:
            raise ValueError("Measurement window end cannot precede its start.")
        duration = (self.window_end_utc - self.window_start_utc).total_seconds()
        if duration > 120:
            raise ValueError("Gateway probe window cannot exceed two minutes.")
        if not (self.window_start_utc <= self.observed_at_utc <= self.window_end_utc):
            raise ValueError("Observation timestamp must fall inside its measurement window.")

        now = datetime.now(timezone.utc)
        age_seconds = (now - self.observed_at_utc).total_seconds()
        if age_seconds > 900 or age_seconds < -120:
            raise ValueError("Measurement timestamp is stale or too far in the future.")

        if self.probes_received > self.probes_sent:
            raise ValueError("Received probes cannot exceed probes sent.")

        rtt_fields = (
            self.rtt_min_ms,
            self.rtt_mean_ms,
            self.rtt_median_ms,
            self.rtt_p95_ms,
            self.rtt_max_ms,
        )
        if self.probes_received == 0:
            if self.probe_loss_pct is not None or any(v is not None for v in rtt_fields) or self.rtt_variation_ms is not None:
                raise ValueError("A zero-reply window must report quality values as unavailable.")
        else:
            expected_loss = ((self.probes_sent - self.probes_received) / self.probes_sent) * 100
            if self.probe_loss_pct is None or abs(self.probe_loss_pct - expected_loss) > 0.01:
                raise ValueError("Probe non-response percentage does not match probe counts.")
            if any(v is None for v in rtt_fields):
                raise ValueError("Successful probes require complete RTT summary statistics.")
            if self.probes_received >= 2 and self.rtt_variation_ms is None:
                raise ValueError("Two or more replies require RTT variation.")
            if self.probes_received < 2 and self.rtt_variation_ms is not None:
                raise ValueError("RTT variation requires at least two replies.")

            assert self.rtt_min_ms is not None
            assert self.rtt_mean_ms is not None
            assert self.rtt_median_ms is not None
            assert self.rtt_p95_ms is not None
            assert self.rtt_max_ms is not None
            if not (self.rtt_min_ms <= self.rtt_mean_ms <= self.rtt_max_ms):
                raise ValueError("Mean RTT must fall between minimum and maximum RTT.")
            if not (self.rtt_min_ms <= self.rtt_median_ms <= self.rtt_p95_ms <= self.rtt_max_ms):
                raise ValueError("RTT percentile values are inconsistent.")

        return self


class GatewayQualityClientBatch(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    schema_version: Literal["1.0"]
    source: Literal["flutter_gateway_quality_probe"]
    data_class: Literal["real_observation"]
    consent_version: Literal["client-quality-sharing-v1"]
    capture_id: UUID
    captured_at_utc: datetime
    client_platform: Literal["android", "ios", "windows", "macos", "linux"]
    measurements: list[GatewayQualityClientMeasurement] = Field(min_length=1, max_length=3)

    @field_validator("captured_at_utc")
    @classmethod
    def require_aware_capture_timestamp(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("Capture timestamp must include timezone information.")
        return value.astimezone(timezone.utc)

    @model_validator(mode="after")
    def validate_batch(self):
        endpoint_ids = [item.endpoint_id for item in self.measurements]
        if len(endpoint_ids) != len(set(endpoint_ids)):
            raise ValueError("A batch cannot contain duplicate gateway endpoints.")
        now = datetime.now(timezone.utc)
        age = (now - self.captured_at_utc).total_seconds()
        if age > 900 or age < -120:
            raise ValueError("Capture timestamp is stale or too far in the future.")
        if any(item.observed_at_utc > self.captured_at_utc for item in self.measurements):
            raise ValueError("Capture time cannot precede a measurement.")
        return self


@router.post("/gateway-quality", status_code=202)
def submit_flutter_gateway_quality_batch(
    batch: GatewayQualityClientBatch,
    user: dict[str, Any] = Depends(require_firebase_user),
):
    """Store opted-in Flutter probe summaries beneath the authenticated user."""
    uid = user["uid"]
    accepted_count = 0
    duplicate_count = 0

    try:
        db = _get_firestore()
        # The API independently verifies the account-scoped opt-in that the app
        # saves at users/{profileDocId}/preferences/security_privacy.
        profiles = list(
            db.collection("users").where("id", "==", uid).limit(2).stream()
        )
        if len(profiles) != 1:
            raise HTTPException(
                status_code=403,
                detail="Client quality sharing consent is not configured for this account.",
            )
        consent_snapshot = (
            profiles[0].reference.collection("preferences")
            .document("security_privacy")
            .get()
        )
        consent_data = consent_snapshot.to_dict() if consent_snapshot.exists else {}
        if (consent_data or {}).get("shareClientQualityTelemetry") is not True:
            raise HTTPException(
                status_code=403,
                detail="Client quality sharing is not enabled in Security & Privacy.",
            )

        for measurement in batch.measurements:
            observation_ref = (
                db.collection("users")
                .document(uid)
                .collection("client_network_observations")
                .document(str(measurement.observation_id))
            )
            record = measurement.model_dump(mode="json")
            record.update({
                "owner_uid": uid,
                "received_at_utc": datetime.now(timezone.utc).isoformat(),
                "measurement_scope": "client_to_gateway",
                "source": batch.source,
                "data_class": batch.data_class,
                "schema_version": batch.schema_version,
                "consent_version": batch.consent_version,
                "capture_id": str(batch.capture_id),
                "client_platform": batch.client_platform,
            })
            created = _create_observation_transaction(db, observation_ref, record)
            if created:
                accepted_count += 1
            else:
                duplicate_count += 1
    except HTTPException:
        raise
    except Exception as exc:
        logger.error("Flutter gateway-quality storage failed: %s", type(exc).__name__)
        raise HTTPException(
            status_code=503,
            detail="Client gateway-quality storage is temporarily unavailable.",
        ) from None

    logger.info(
        "Flutter gateway-quality batch processed: accepted=%d duplicate=%d platform=%s",
        accepted_count,
        duplicate_count,
        batch.client_platform,
    )
    return {
        "status": "accepted",
        "capture_id": str(batch.capture_id),
        "accepted_count": accepted_count,
        "duplicate_count": duplicate_count,
    }

