"""Transparent reference score used only to generate synthetic lab labels.

This is NOT the final DēGlitch recommendation policy and is NOT based on real
DēGlitch telemetry. It exists to create a reproducible smoke-test target.
"""
from __future__ import annotations

import numpy as np
import pandas as pd

ACTIVITY_WEIGHTS = {
    # latency, packet loss, jitter, bandwidth, server load, historical quality
    "Gaming":      (0.30, 0.15, 0.25, 0.05, 0.10, 0.15),
    "Video Call":  (0.15, 0.23, 0.20, 0.10, 0.10, 0.22),
    "Streaming":   (0.05, 0.10, 0.05, 0.35, 0.15, 0.30),
    "Studying":    (0.15, 0.15, 0.10, 0.15, 0.10, 0.35),
    "Development": (0.10, 0.15, 0.10, 0.15, 0.10, 0.40),
    "Browsing":    (0.10, 0.10, 0.05, 0.15, 0.10, 0.50),
    "Travel":      (0.10, 0.15, 0.15, 0.10, 0.10, 0.40),
}

ACTIVITY_SCALES = {
    "Gaming":      (90.0, 1.5, 18.0, 25.0),
    "Video Call":  (130.0, 1.2, 24.0, 12.0),
    "Streaming":   (240.0, 2.2, 45.0, 35.0),
    "Studying":    (160.0, 1.8, 30.0, 10.0),
    "Development": (180.0, 1.5, 28.0, 15.0),
    "Browsing":    (220.0, 2.5, 45.0, 8.0),
    "Travel":      (220.0, 1.6, 32.0, 12.0),
}

ACTIVITIES = tuple(ACTIVITY_WEIGHTS.keys())
MODEL_FEATURES = [
    "latency_ms",
    "packet_loss_pct",
    "jitter_ms",
    "server_load_pct",
    "available_bandwidth_mbps",
    "historical_quality_24h",
    "activity",
]
NUMERIC_FEATURES = MODEL_FEATURES[:-1]
CATEGORICAL_FEATURES = ["activity"]
TARGET = "simulated_reference_suitability_score"


def _quality_components(frame: pd.DataFrame) -> dict[str, np.ndarray]:
    activity = frame["activity"].astype(str).to_numpy()
    latency_scale = np.array([ACTIVITY_SCALES[a][0] for a in activity])
    loss_scale = np.array([ACTIVITY_SCALES[a][1] for a in activity])
    jitter_scale = np.array([ACTIVITY_SCALES[a][2] for a in activity])
    bandwidth_scale = np.array([ACTIVITY_SCALES[a][3] for a in activity])

    latency_score = 100.0 * np.exp(-frame["latency_ms"].to_numpy() / latency_scale)
    loss_score = 100.0 * np.exp(-frame["packet_loss_pct"].to_numpy() / loss_scale)
    jitter_score = 100.0 * np.exp(-frame["jitter_ms"].to_numpy() / jitter_scale)
    bandwidth_score = 100.0 * (1.0 - np.exp(-frame["available_bandwidth_mbps"].to_numpy() / bandwidth_scale))
    load_score = 100.0 - frame["server_load_pct"].to_numpy()
    history_score = frame["historical_quality_24h"].to_numpy()
    return {
        "latency": np.clip(latency_score, 0, 100),
        "loss": np.clip(loss_score, 0, 100),
        "jitter": np.clip(jitter_score, 0, 100),
        "bandwidth": np.clip(bandwidth_score, 0, 100),
        "load": np.clip(load_score, 0, 100),
        "history": np.clip(history_score, 0, 100),
    }


def reference_suitability_score(frame: pd.DataFrame) -> np.ndarray:
    """Generate non-production synthetic labels using activity-specific weights."""
    components = _quality_components(frame)
    activities = frame["activity"].astype(str).to_numpy()
    weights = np.array([ACTIVITY_WEIGHTS[a] for a in activities])
    component_matrix = np.column_stack([
        components["latency"],
        components["loss"],
        components["jitter"],
        components["bandwidth"],
        components["load"],
        components["history"],
    ])
    scores = np.sum(component_matrix * weights, axis=1)
    # Smooth interactions make the simulator slightly nonlinear and avoid a
    # trivial linear-only target. Availability is handled separately as a gate.
    congestion_penalty = np.maximum(0, frame["server_load_pct"].to_numpy() - 85) * 0.12
    loss_jitter_penalty = np.minimum(
        12.0,
        frame["packet_loss_pct"].to_numpy() * frame["jitter_ms"].to_numpy() / 18.0,
    )
    scores = scores - congestion_penalty - loss_jitter_penalty
    return np.clip(scores, 0, 100)
