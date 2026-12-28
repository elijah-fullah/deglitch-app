from __future__ import annotations

import hmac
import json
import os
import math
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Annotated
from api.gateway_health import router as gateway_health_router
from api.ai_assistant import router as ai_assistant_router
from api.notifications import router as notifications_router
from api.client_telemetry import router as client_telemetry_router

import joblib
import pandas as pd
import sklearn
from fastapi import FastAPI, Header, HTTPException, Depends
from api.firebase_auth import require_firebase_user
from pydantic import BaseModel, ConfigDict, Field

APP_ROOT = Path(__file__).resolve().parents[1]
MODEL_DIR = APP_ROOT / "models"
REPORT_PATH = APP_ROOT / "reports" / "real_forecast_training_v0_3.json"

FEATURE_COLUMNS = [
    "feature_gateway_rtt_mean_ms",
    "feature_gateway_rtt_p95_ms",
    "feature_gateway_packet_loss_pct",
    "feature_gateway_mean_abs_successive_rtt_delta_ms",
    "feature_dns_rtt_mean_ms",
    "feature_dns_success_rate",
    "feature_tcp_connect_success_numeric",
    "feature_tcp_connect_ms",
    "feature_https_status_code_numeric",
    "feature_https_total_ms",
    "feature_interface_rx_bytes_delta",
    "feature_interface_tx_bytes_delta",
    "feature_interface_rx_packets_delta",
    "feature_interface_tx_packets_delta",
]

TARGETS = {
    "next_gateway_rtt_mean_ms": "real_next_window_next_gateway_rtt_mean_ms.joblib",
    "next_gateway_packet_loss_pct": "real_next_window_next_gateway_packet_loss_pct.joblib",
}


class ForecastFeatures(BaseModel):
    """The exact 14 input columns used by the v0.3 training pipeline."""

    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    feature_gateway_rtt_mean_ms: float | None = Field(default=None, ge=0)
    feature_gateway_rtt_p95_ms: float | None = Field(default=None, ge=0)
    feature_gateway_packet_loss_pct: float | None = Field(default=None, ge=0, le=100)
    feature_gateway_mean_abs_successive_rtt_delta_ms: float | None = Field(default=None, ge=0)
    feature_dns_rtt_mean_ms: float | None = Field(default=None, ge=0)
    feature_dns_success_rate: float | None = Field(default=None, ge=0, le=1)
    feature_tcp_connect_success_numeric: float | None = Field(default=None, ge=0, le=1)
    feature_tcp_connect_ms: float | None = Field(default=None, ge=0)
    feature_https_status_code_numeric: float | None = Field(default=None, ge=0)
    feature_https_total_ms: float | None = Field(default=None, ge=0)
    feature_interface_rx_bytes_delta: float | None = Field(default=None, ge=0)
    feature_interface_tx_bytes_delta: float | None = Field(default=None, ge=0)
    feature_interface_rx_packets_delta: float | None = Field(default=None, ge=0)
    feature_interface_tx_packets_delta: float | None = Field(default=None, ge=0)


class ForecastRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    features: ForecastFeatures
    profile_id: str | None = Field(default=None, max_length=100)
    observed_window_end_utc: datetime | None = None


def _load_artifacts() -> tuple[dict[str, object], dict]:
    if not REPORT_PATH.is_file():
        raise RuntimeError(f"Training report not found: {REPORT_PATH}")

    report = json.loads(REPORT_PATH.read_text(encoding="utf-8"))
    trained_with = report.get("created_with_scikit_learn")
    runtime_version = sklearn.__version__
    if trained_with != runtime_version:
        raise RuntimeError(
            "scikit-learn version mismatch: models were trained with "
            f"{trained_with!r}, but this API is running {runtime_version!r}. "
            "Install the version pinned in requirements_api.txt before loading "
            "the model artifacts."
        )

    loaded: dict[str, object] = {}
    for target, filename in TARGETS.items():
        artifact = MODEL_DIR / filename
        target_report = report.get("targets", {}).get(target, {})
        if not artifact.is_file():
            raise RuntimeError(f"Required model artifact not found: {artifact}")
        if not str(target_report.get("status", "")).startswith("trained_candidate"):
            raise RuntimeError(f"Training report does not mark {target} as trained.")
        model = joblib.load(artifact)

        # The training script fitted each pipeline with a pandas DataFrame.
        # Check its stored feature names so a changed schema cannot silently
        # feed the wrong values into the model.
        fitted_names = getattr(model, "feature_names_in_", None)
        if fitted_names is not None and list(fitted_names) != FEATURE_COLUMNS:
            raise RuntimeError(
                f"Feature schema mismatch for {target}: "
                f"{list(fitted_names)!r}"
            )
        loaded[target] = model

    return loaded, report


@asynccontextmanager
async def lifespan(app: FastAPI):
    models, report = _load_artifacts()
    app.state.models = models
    app.state.training_report = report
    yield


app = FastAPI(
    title="DÄ“Glitch AI Forecast API",
    version="0.3.0",
    description=(
        "Experimental next-observation-window RTT and ICMP probe-loss "
        "forecasting. These models are not production-approved."
    ),
    lifespan=lifespan,
)

app.include_router(gateway_health_router)
app.include_router(ai_assistant_router)
app.include_router(notifications_router)
CLIENT_TELEMETRY_ENABLED = os.getenv("DEGLITCH_CLIENT_TELEMETRY_ENABLED", "false").strip().lower() == "true"
if CLIENT_TELEMETRY_ENABLED:
    app.include_router(client_telemetry_router)

API_KEY = os.getenv("DEGLITCH_API_KEY", "").strip()


def _require_api_key(
    x_api_key: Annotated[str | None, Header()] = None,
) -> None:
    configured_key = os.getenv("DEGLITCH_API_KEY", "").strip()
    if not configured_key:
        raise HTTPException(
            status_code=503,
            detail="The API operator has not configured DEGLITCH_API_KEY.",
        )
    if not x_api_key or not hmac.compare_digest(x_api_key, configured_key):
        raise HTTPException(status_code=401, detail="Invalid or missing API key.")


@app.get("/health")
def health() -> dict:
    models_loaded = bool(getattr(app.state, "models", {}))
    return {
        "service": "deglitch-ai-forecast",
        "version": "0.3.0",
        "status": "ready" if models_loaded else "starting",
        "models_loaded": models_loaded,
        "production_approved": False,
        "scikit_learn_runtime": sklearn.__version__,
    }

@app.get("/v1/auth/me")
def auth_me(
    current_user: dict = Depends(require_firebase_user),
) -> dict:
    """Return the identity of the authenticated Firebase user."""

    return {
        "authenticated": True,
        "uid": current_user["uid"],
        "email": current_user["email"],
        "email_verified": current_user["email_verified"],
        "sign_in_provider": current_user["sign_in_provider"],
    }


@app.post("/v1/forecast/next-window")
def forecast_next_window(
    payload: ForecastRequest,
    current_user: dict = Depends(require_firebase_user),
) -> dict:

    models = getattr(app.state, "models", None)
    report = getattr(app.state, "training_report", None)
    if not models or not report:
        raise HTTPException(status_code=503, detail="Forecast models are not loaded.")

    feature_map = payload.features.model_dump()
    provided = [name for name in FEATURE_COLUMNS if feature_map[name] is not None]
    missing = [name for name in FEATURE_COLUMNS if feature_map[name] is None]
    if not provided:
        raise HTTPException(
            status_code=422,
            detail="At least one measured feature must be supplied.",
        )

    frame = pd.DataFrame(
        [[feature_map[name] for name in FEATURE_COLUMNS]],
        columns=FEATURE_COLUMNS,
    )


    predictions: dict[str, float] = {}
    prediction_adjustments: dict[str, dict[str, float]] = {}

    for target in TARGETS:
        raw_value = float(models[target].predict(frame)[0])

        # Reject invalid model outputs.
        if not math.isfinite(raw_value):
            raise HTTPException(
                status_code=500,
                detail=f"Model returned a non-finite prediction for {target}.",
            )

        bounded_value = raw_value

        # Gateway RTT cannot be negative.
        if target == "next_gateway_rtt_mean_ms":
            bounded_value = max(0.0, raw_value)

        # Packet loss must remain between 0% and 100%.
        elif target == "next_gateway_packet_loss_pct":
            bounded_value = min(100.0, max(0.0, raw_value))

        rounded_raw = round(raw_value, 3)
        rounded_bounded = round(bounded_value, 3)

        predictions[target] = rounded_bounded

        # Record every prediction that required correction.
        if bounded_value != raw_value:
            prediction_adjustments[target] = {
                "raw_model_output": rounded_raw,
                "returned_output": rounded_bounded,
            }


    target_details = report.get("targets", {})
    model_details = {
        target: {
            "selected_model": target_details.get(target, {}).get(
                "selected_model_by_chronological_cv_mae"
            ),
            "holdout_mae": target_details.get(target, {})
                .get("holdout_model_metrics", {}).get("mae"),
            "persistence_baseline_mae": target_details.get(target, {})
                .get("holdout_persistence_baseline_metrics", {}).get("mae"),
            "beats_persistence_on_mae": target_details.get(target, {})
                .get("model_beats_persistence_on_mae"),
        }
        for target in TARGETS
    }

    warnings = [
        "Experimental model output only; do not use for automatic VPN switching.",
        "Forecast target is the next observed measurement window, not long-range performance.",
    ]
    if prediction_adjustments:
        warnings.append(
            "One or more raw model outputs were outside valid physical "
            "bounds and were constrained. See prediction_adjustments."
        )
    if missing:
        warnings.append(
            f"{len(missing)} of 14 model inputs were missing and handled by "
            "the training pipeline's imputer. Review input coverage before "
            "interpreting the prediction."
        )
    if not report.get("production_approved", False):
        warnings.append("The training report does not approve these models for production.")

    return {
        "status": "experimental",
        "production_approved": False,
        "prediction_scope": "next_observation_window_only",
        "profile_id": payload.profile_id,
        "observed_window_end_utc": (
            payload.observed_window_end_utc.astimezone(timezone.utc).isoformat()
            if payload.observed_window_end_utc else None
        ),
        "server_time_utc": datetime.now(timezone.utc).isoformat(),
        "input_coverage": {
            "provided_feature_count": len(provided),
            "required_feature_count": len(FEATURE_COLUMNS),
            "missing_features": missing,
        },
                "predictions": predictions,
        "prediction_adjustments": prediction_adjustments,
        "models": model_details,
        "warnings": warnings,
    }

