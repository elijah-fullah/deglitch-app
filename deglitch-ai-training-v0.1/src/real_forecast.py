#!/usr/bin/env python3
"""Time-ordered supervised dataset preparation for real DēGlitch telemetry.

This module creates one-step-ahead targets from consecutive real observation
windows. It never uses synthetic suitability scores and never fills missing
measurements with fabricated values.
"""
from __future__ import annotations

import csv
import datetime as dt
import json
import math
from collections import Counter
from pathlib import Path
from typing import Any

FEATURE_COLUMNS = [
    "gateway_rtt_mean_ms",
    "gateway_rtt_p95_ms",
    "gateway_packet_loss_pct",
    "gateway_mean_abs_successive_rtt_delta_ms",
    "dns_rtt_mean_ms",
    "dns_success_rate",
    "tcp_connect_success_numeric",
    "tcp_connect_ms",
    "https_status_code_numeric",
    "https_total_ms",
    "interface_rx_bytes_delta",
    "interface_tx_bytes_delta",
    "interface_rx_packets_delta",
    "interface_tx_packets_delta",
]

TARGET_COLUMNS = {
    "next_gateway_rtt_mean_ms": "gateway_rtt_mean_ms",
    "next_gateway_packet_loss_pct": "gateway_packet_loss_pct",
}

PAIR_FIELDS = [
    "source_observation_id",
    "target_observation_id",
    "source_window_end_utc",
    "target_window_end_utc",
    "forecast_horizon_seconds",
    "profile_id",
    "endpoint_id",
    "source_session_id",
    "target_session_id",
    "source_capture_id",
    "target_capture_id",
    "interface_alias",
    "gateway_probe_target",
    "activity",
    *[f"feature_{name}" for name in FEATURE_COLUMNS],
    *TARGET_COLUMNS.keys(),
]


def parse_timestamp(value: str | None) -> dt.datetime | None:
    if not value:
        return None
    raw = value.strip()
    if not raw:
        return None
    try:
        parsed = dt.datetime.fromisoformat(raw.replace("Z", "+00:00"))
    except ValueError:
        return None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=dt.timezone.utc)
    return parsed.astimezone(dt.timezone.utc)


def parse_number(value: Any) -> float | None:
    if value is None or str(value).strip() == "":
        return None
    try:
        result = float(value)
    except (TypeError, ValueError):
        return None
    if not math.isfinite(result):
        return None
    return result


def _bool_number(value: Any) -> float | None:
    if value is None or str(value).strip() == "":
        return None
    normalized = str(value).strip().lower()
    if normalized in {"true", "1", "yes"}:
        return 1.0
    if normalized in {"false", "0", "no"}:
        return 0.0
    return None


def read_observations(path: Path) -> list[dict[str, str]]:
    if not path.exists():
        raise FileNotFoundError(f"Telemetry file not found: {path}")
    with path.open("r", newline="", encoding="utf-8-sig") as handle:
        reader = csv.DictReader(handle)
        if not reader.fieldnames:
            raise ValueError("Observation CSV is empty or has no header")
        required = {"observation_id", "window_end_utc", "data_class", "profile_id", "interface_alias", "gateway_probe_target"}
        missing = sorted(required.difference(reader.fieldnames))
        if missing:
            raise ValueError(f"Observation CSV is missing required columns: {', '.join(missing)}")
        return [dict(row) for row in reader]


def _stream_key(row: dict[str, str]) -> tuple[str, ...]:
    # endpoint_id is intentionally not replaced by profile_id: the latter is
    # a client-profile label, not proof of an independent server endpoint.
    # Include the probed tunnel gateway so different tunnel paths are not mixed.
    session_id = (row.get("session_id") or "").strip()
    # If no real session ID was emitted by the app/collector, do not bridge
    # separate capture runs: capture_id is the safest available boundary.
    session_boundary = (
        f"session:{session_id}" if session_id
        else f"capture:{(row.get('capture_id') or '').strip()}"
    )
    return (
        (row.get("endpoint_id") or "").strip(),
        (row.get("profile_id") or "").strip(),
        (row.get("interface_alias") or "").strip(),
        (row.get("gateway_probe_target") or "").strip(),
        session_boundary,
    )


def _feature_values(row: dict[str, str]) -> dict[str, float | None]:
    dns_sent = parse_number(row.get("dns_queries_sent"))
    dns_ok = parse_number(row.get("dns_queries_succeeded"))
    dns_success_rate = (dns_ok / dns_sent) if dns_sent and dns_sent > 0 and dns_ok is not None else None
    return {
        "gateway_rtt_mean_ms": parse_number(row.get("gateway_rtt_mean_ms")),
        "gateway_rtt_p95_ms": parse_number(row.get("gateway_rtt_p95_ms")),
        "gateway_packet_loss_pct": parse_number(row.get("gateway_packet_loss_pct")),
        "gateway_mean_abs_successive_rtt_delta_ms": parse_number(row.get("gateway_mean_abs_successive_rtt_delta_ms")),
        "dns_rtt_mean_ms": parse_number(row.get("dns_rtt_mean_ms")),
        "dns_success_rate": dns_success_rate,
        "tcp_connect_success_numeric": _bool_number(row.get("tcp_connect_success")),
        "tcp_connect_ms": parse_number(row.get("tcp_connect_ms")),
        "https_status_code_numeric": parse_number(row.get("https_status_code")),
        "https_total_ms": parse_number(row.get("https_total_ms")),
        "interface_rx_bytes_delta": parse_number(row.get("interface_rx_bytes_delta")),
        "interface_tx_bytes_delta": parse_number(row.get("interface_tx_bytes_delta")),
        "interface_rx_packets_delta": parse_number(row.get("interface_rx_packets_delta")),
        "interface_tx_packets_delta": parse_number(row.get("interface_tx_packets_delta")),
    }


def build_pairs(
    observations: list[dict[str, str]],
    max_gap_seconds: float = 300.0,
) -> tuple[list[dict[str, Any]], dict[str, Any]]:
    """Create pairs where features at t predict measured targets at t+1."""
    accepted: list[tuple[dt.datetime, dict[str, str]]] = []
    excluded = Counter()
    activity_counts = Counter()
    profiles = set()
    endpoint_ids = set()
    gateways = set()
    methods = set()
    missing_session_id = 0

    for row in observations:
        if (row.get("data_class") or "").strip() != "real_observation":
            excluded["not_real_observation"] += 1
            continue
        timestamp = parse_timestamp(row.get("window_end_utc"))
        if timestamp is None:
            excluded["invalid_timestamp"] += 1
            continue
        if not (row.get("profile_id") or "").strip() or not (row.get("gateway_probe_target") or "").strip():
            excluded["missing_profile_or_gateway_probe_target"] += 1
            continue
        accepted.append((timestamp, row))
        activity_counts[(row.get("activity") or "unknown").strip().lower()] += 1
        profiles.add((row.get("profile_id") or "").strip())
        if (row.get("endpoint_id") or "").strip():
            endpoint_ids.add((row.get("endpoint_id") or "").strip())
        gateways.add((row.get("gateway_ipv4") or row.get("gateway_probe_target") or "").strip())
        if (row.get("measurement_method_version") or "").strip():
            methods.add((row.get("measurement_method_version") or "").strip())
        if not (row.get("session_id") or "").strip():
            missing_session_id += 1

    accepted.sort(key=lambda item: item[0])
    streams: dict[tuple[str, ...], list[tuple[dt.datetime, dict[str, str]]]] = {}
    for item in accepted:
        streams.setdefault(_stream_key(item[1]), []).append(item)

    pairs: list[dict[str, Any]] = []
    gap_exclusions = 0
    for stream_items in streams.values():
        stream_items.sort(key=lambda item: item[0])
        for (source_time, source), (target_time, target) in zip(stream_items, stream_items[1:]):
            gap = (target_time - source_time).total_seconds()
            if gap <= 0:
                excluded["non_increasing_timestamps"] += 1
                continue
            if gap > max_gap_seconds:
                gap_exclusions += 1
                continue
            features = _feature_values(source)
            # At least one non-missing input is needed for a meaningful row.
            if not any(value is not None for value in features.values()):
                excluded["source_has_no_features"] += 1
                continue
            target_rtt = parse_number(target.get("gateway_rtt_mean_ms"))
            target_loss = parse_number(target.get("gateway_packet_loss_pct"))
            if target_rtt is None and target_loss is None:
                excluded["next_window_has_no_targets"] += 1
                continue
            pair: dict[str, Any] = {
                "source_observation_id": source.get("observation_id", ""),
                "target_observation_id": target.get("observation_id", ""),
                "source_window_end_utc": source_time.isoformat().replace("+00:00", "Z"),
                "target_window_end_utc": target_time.isoformat().replace("+00:00", "Z"),
                "forecast_horizon_seconds": round(gap, 3),
                "profile_id": source.get("profile_id", ""),
                "endpoint_id": source.get("endpoint_id", ""),
                "source_session_id": source.get("session_id", ""),
                "target_session_id": target.get("session_id", ""),

                "source_capture_id": source.get("capture_id", ""),
                "target_capture_id": target.get("capture_id", ""),
                "interface_alias": source.get("interface_alias", ""),
                "gateway_probe_target": source.get("gateway_probe_target", ""),
                "activity": source.get("activity", "unknown") or "unknown",
                "next_gateway_rtt_mean_ms": target_rtt,
                "next_gateway_packet_loss_pct": target_loss,
            }
            for name, value in features.items():
                pair[f"feature_{name}"] = value
            pairs.append(pair)

    pairs.sort(key=lambda row: row["target_window_end_utc"])
    report = {
        "dataset_kind": "real_time_ordered_next_window_forecast",
        "observations_total": len(observations),
        "real_observations_accepted": len(accepted),
        "paired_rows": len(pairs),
        "max_gap_seconds": max_gap_seconds,
        "excluded_counts": dict(excluded),
        "pairs_excluded_for_gap": gap_exclusions,
        "feature_columns": [f"feature_{name}" for name in FEATURE_COLUMNS],
        "target_columns": list(TARGET_COLUMNS.keys()),
        "activity_values": dict(activity_counts),
        "profile_ids": sorted(profiles),
        "endpoint_ids": sorted(endpoint_ids),
        "gateway_probe_targets": sorted({(r.get("gateway_probe_target") or "").strip() for _, r in accepted}),
        "gateway_addresses_observed": sorted(gateways),
        "measurement_method_versions": sorted(methods),
        "rows_missing_session_id": missing_session_id,
        "endpoint_diversity_warning": (
            "No endpoint_id values were supplied. profile_id is a client profile label and is not proof of endpoint diversity."
            if not endpoint_ids else
            "Endpoint count is based only on explicit endpoint_id values; verify that these are independent gateways."
        ),
        "activity_warning": (
            "Activity is unknown or mixed. Activity-specific model features are intentionally excluded until declared labels are collected."
            if set(activity_counts).issubset({"unknown", ""}) else
            "Activity is recorded as a declared value but is not yet a model feature in this first forecast version."
        ),
        "session_warning": (
            "session_id is missing in some or all observations; in those cases pairs are limited to the same capture_id and max_gap_seconds. A persistent session ID from the app is preferable."
            if missing_session_id else "All accepted observations have a session_id."
        ),
        "training_ready_min_pairs": 100,
        "training_ready": len(pairs) >= 100,
        "training_readiness_note": (
            "Enough rows for a first time-ordered experiment; endpoint and session diversity still need review."
            if len(pairs) >= 100 else
            f"Insufficient data for training: {len(pairs)} pairs available; at least 100 are required for a preliminary experiment."
        ),
    }
    return pairs, report


def write_pairs(path: Path, pairs: list[dict[str, Any]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=PAIR_FIELDS)
        writer.writeheader()
        for pair in pairs:
            writer.writerow({key: "" if pair.get(key) is None else pair.get(key, "") for key in PAIR_FIELDS})


def write_json(path: Path, value: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False), encoding="utf-8")
