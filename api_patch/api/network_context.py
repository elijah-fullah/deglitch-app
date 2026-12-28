"""Context assembly for DēGlitch AI network-aware assistance."""

from datetime import datetime, timezone
from typing import Any


def _clean(value: Any) -> Any:
    """Convert unavailable or invalid values to None."""
    if value is None:
        return None
    if isinstance(value, float) and (value != value or abs(value) == float("inf")):
        return None
    return value


def build_network_context(
    network: dict | None = None,
    vpn: dict | None = None,
    gateway: dict | None = None,
    activity: dict | None = None,
    telemetry_history: list[dict] | None = None,
) -> dict:
    """Build a structured, evidence-aware snapshot for AI analysis."""

    network = network or {}
    vpn = vpn or {}
    gateway = gateway or {}
    activity = activity or {}
    history = telemetry_history or []

    measurements = {
        "latency_ms": _clean(network.get("latency_ms")),
        "latency_p95_ms": _clean(network.get("latency_p95_ms")),
        "packet_loss_pct": _clean(network.get("packet_loss_pct")),
        "dns_latency_ms": _clean(network.get("dns_latency_ms")),
        "dns_success_rate": _clean(network.get("dns_success_rate")),
        "tcp_connect_success": network.get("tcp_connect_success"),
        "tcp_connect_ms": _clean(network.get("tcp_connect_ms")),
        "https_status_code": _clean(network.get("https_status_code")),
        "https_total_ms": _clean(network.get("https_total_ms")),
        "signal_strength": _clean(network.get("signal_strength")),
        "connection_type": network.get("connection_type"),
    }

    available_measurements = {
        key: value for key, value in measurements.items() if value is not None
    }

    return {
        "context_timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "network": {
            "connection_type": network.get("connection_type"),
            "network_name": network.get("network_name"),
            "measurements": available_measurements,
        },
        "vpn": {
            "connected": vpn.get("connected"),
            "gateway_id": vpn.get("gateway_id"),
            "gateway_location": vpn.get("gateway_location"),
            "protocol": "DēGlitch Secure Tunnel" if vpn.get("protocol") else None,
            "profile_id": vpn.get("profile_id"),
            "connection_duration_seconds": vpn.get("connection_duration_seconds"),
            "received_bytes": _clean(vpn.get("received_bytes")),
            "sent_bytes": _clean(vpn.get("sent_bytes")),
        },
        "gateway": {
            "status": gateway.get("status"),
            "cpu_usage_pct": _clean(gateway.get("cpu_usage_pct")),
            "memory_usage_pct": _clean(gateway.get("memory_usage_pct")),
            "load": _clean(gateway.get("load")),
        },
        "user_activity": {
            "activity_type": activity.get("activity_type"),
            "activity_source": activity.get("activity_source"),
        },
        "history": {
            "sample_count": len(history),
            "available": bool(history),
            "samples": history[-20:],
        },
        "data_quality": {
            "measurement_count": len(available_measurements),
            "has_live_network_data": bool(available_measurements),
            "has_gateway_data": bool(gateway),
            "has_history": bool(history),
        },
    }
