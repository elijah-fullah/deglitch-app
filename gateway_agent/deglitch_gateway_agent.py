#!/usr/bin/env python3
"""DēGlitch read-only Linux gateway monitor.

Collects host, WireGuard-interface and uplink counters plus outbound DNS/HTTPS
reachability. It never reads WireGuard configuration or transmits peer IDs.
"""
from __future__ import annotations

import hashlib
import hmac
import http.client
import json
import os
import secrets
import shutil
import socket
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

AGENT_VERSION = "0.2.0"
SCHEMA_VERSION = 2
REPORT_PATH = "/v1/gateway-health/observations"
UPSTREAM_TARGETS = (
    ("cloudflare", "www.cloudflare.com", "/cdn-cgi/trace", 200),
    ("google", "www.google.com", "/generate_204", 204),
)


def _read_cpu_counters() -> tuple[int, int] | None:
    try:
        fields = Path("/proc/stat").read_text(encoding="ascii").splitlines()[0].split()[1:]
        values = [int(value) for value in fields]
        if len(values) < 4:
            return None
        idle = values[3] + (values[4] if len(values) > 4 else 0)
        return sum(values[:8]), idle
    except (OSError, ValueError, IndexError):
        return None


def _memory_percent() -> float | None:
    try:
        values: dict[str, int] = {}
        for line in Path("/proc/meminfo").read_text(encoding="ascii").splitlines():
            key, raw = line.split(":", 1)
            if key in {"MemTotal", "MemAvailable"}:
                values[key] = int(raw.strip().split()[0])
        total, available = values.get("MemTotal"), values.get("MemAvailable")
        if not total or available is None:
            return None
        return round(max(0.0, min(100.0, 100.0 * (total - available) / total)), 2)
    except (OSError, ValueError, IndexError):
        return None


def _disk_percent(path: str = "/") -> float | None:
    try:
        usage = shutil.disk_usage(path)
        return round(100.0 * usage.used / usage.total, 2) if usage.total else None
    except OSError:
        return None


def _load_averages() -> tuple[float, float, float] | None:
    try:
        values = os.getloadavg()
        return tuple(round(float(v), 3) for v in values)
    except (AttributeError, OSError):
        return None


def _uptime_seconds() -> float | None:
    try:
        return round(float(Path("/proc/uptime").read_text(encoding="ascii").split()[0]), 1)
    except (OSError, ValueError, IndexError):
        return None


def _default_interface() -> str | None:
    """Return IPv4 default-route interface without invoking shell commands."""
    try:
        for line in Path("/proc/net/route").read_text(encoding="ascii").splitlines()[1:]:
            parts = line.split()
            if len(parts) > 3 and parts[1] == "00000000" and int(parts[3], 16) & 1:
                return parts[0]
    except (OSError, ValueError):
        return None
    return None


_COUNTER_NAMES = (
    "rx_bytes", "tx_bytes", "rx_packets", "tx_packets",
    "rx_errors", "tx_errors", "rx_dropped", "tx_dropped",
)


def _interface_counters(interface: str) -> dict[str, int] | None:
    base = Path("/sys/class/net") / interface / "statistics"
    values: dict[str, int] = {}
    try:
        for name in _COUNTER_NAMES:
            values[name] = int((base / name).read_text(encoding="ascii").strip())
        return values
    except (OSError, ValueError):
        return None


def _delta(before: dict[str, int] | None, after: dict[str, int] | None, sample_seconds: float) -> dict[str, Any]:
    if before is None or after is None or sample_seconds <= 0:
        return {"rx_mbps": None, "tx_mbps": None, "rx_bytes_delta": None, "tx_bytes_delta": None}
    rx = max(0, after["rx_bytes"] - before["rx_bytes"])
    tx = max(0, after["tx_bytes"] - before["tx_bytes"])
    return {
        "rx_mbps": round(rx * 8 / sample_seconds / 1_000_000, 4),
        "tx_mbps": round(tx * 8 / sample_seconds / 1_000_000, 4),
        "rx_bytes_delta": rx,
        "tx_bytes_delta": tx,
    }


def _wireguard_state(interface: str, recent_seconds: int = 180) -> tuple[str, int | None]:
    wg = shutil.which("wg")
    if not wg:
        return "unknown", None
    try:
        result = subprocess.run(
            [wg, "show", interface, "latest-handshakes"],
            check=False, capture_output=True, text=True, timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired):
        return "unknown", None
    if result.returncode != 0:
        return "unavailable", None
    now = int(time.time())
    recent = 0
    for line in result.stdout.splitlines():
        parts = line.split()
        if len(parts) != 2:
            continue
        try:
            epoch = int(parts[1])
        except ValueError:
            continue
        if epoch > 0 and 0 <= now - epoch <= recent_seconds:
            recent += 1
    return "available", recent


def _dns_probe(host: str, timeout: float = 3.0) -> tuple[bool, float | None]:
    started = time.perf_counter()
    try:
        socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)
        return True, round((time.perf_counter() - started) * 1000, 2)
    except OSError:
        return False, None


def _https_probe(host: str, path: str, expected_status: int, timeout: float = 4.0) -> tuple[bool, float | None, int | None]:
    started = time.perf_counter()
    connection: http.client.HTTPSConnection | None = None
    try:
        connection = http.client.HTTPSConnection(host, 443, timeout=timeout, context=ssl.create_default_context())
        connection.request("GET", path, headers={"User-Agent": "DēGlitch-Gateway-Monitor/0.2", "Connection": "close"})
        response = connection.getresponse()
        # Drain a small bounded amount so the TLS connection closes cleanly.
        response.read(4096)
        elapsed = round((time.perf_counter() - started) * 1000, 2)
        return response.status == expected_status, elapsed, response.status
    except (OSError, ssl.SSLError, http.client.HTTPException):
        return False, None, None
    finally:
        if connection is not None:
            connection.close()


def _upstream_checks() -> dict[str, Any]:
    results: dict[str, dict[str, Any]] = {}
    dns_times: list[float] = []
    https_times: list[float] = []
    https_ok = 0
    dns_ok = 0
    for label, host, path, expected in UPSTREAM_TARGETS:
        dns_success, dns_ms = _dns_probe(host)
        if dns_success:
            dns_ok += 1
            if dns_ms is not None:
                dns_times.append(dns_ms)
        https_success, https_ms, status = _https_probe(host, path, expected) if dns_success else (False, None, None)
        if https_success:
            https_ok += 1
            if https_ms is not None:
                https_times.append(https_ms)
        results[label] = {
            "host": host,
            "dns_ok": dns_success,
            "dns_ms": dns_ms,
            "https_ok": https_success,
            "https_ms": https_ms,
            "http_status": status,
        }
    if dns_ok == len(UPSTREAM_TARGETS):
        dns_state = "healthy"
    elif dns_ok > 0:
        dns_state = "degraded"
    else:
        dns_state = "unavailable"
    if https_ok == len(UPSTREAM_TARGETS):
        https_state = "healthy"
    elif https_ok > 0:
        https_state = "degraded"
    else:
        https_state = "unavailable"
    if dns_state == "healthy" and https_state == "healthy":
        upstream_state = "healthy"
    elif dns_state == "unavailable" and https_state == "unavailable":
        upstream_state = "unavailable"
    elif dns_ok or https_ok:
        upstream_state = "degraded"
    else:
        upstream_state = "unknown"
    return {
        "upstream_state": upstream_state,
        "upstream_dns_state": dns_state,
        "upstream_dns_latency_ms": round(sum(dns_times) / len(dns_times), 2) if dns_times else None,
        "upstream_https_state": https_state,
        "upstream_https_success_count": https_ok,
        "upstream_https_target_count": len(UPSTREAM_TARGETS),
        "upstream_https_latency_ms": round(sum(https_times) / len(https_times), 2) if https_times else None,
        "upstream_checks": results,
    }


def _capacity_state(cpu: float | None, memory: float | None, disk: float | None, load1: float | None) -> str:
    """Rule-based server pressure state; never presented as a client quality score."""
    available = [value for value in (cpu, memory, disk, load1) if value is not None]
    if not available:
        return "unknown"
    cores = max(1, os.cpu_count() or 1)
    critical = (cpu is not None and cpu >= 95) or (memory is not None and memory >= 95) or (disk is not None and disk >= 95) or (load1 is not None and load1 >= 2 * cores)
    warning = (cpu is not None and cpu >= 80) or (memory is not None and memory >= 85) or (disk is not None and disk >= 85) or (load1 is not None and load1 >= cores)
    return "critical" if critical else "warning" if warning else "normal"


def collect_observation(sample_seconds: float = 1.0) -> dict[str, Any]:
    gateway_id = os.getenv("DEGLITCH_GATEWAY_ID", "").strip()
    endpoint_id = os.getenv("DEGLITCH_ENDPOINT_ID", "").strip()
    wg_interface = os.getenv("DEGLITCH_WIREGUARD_INTERFACE", "wg0").strip() or "wg0"
    if not gateway_id or not endpoint_id:
        raise RuntimeError("DEGLITCH_GATEWAY_ID and DEGLITCH_ENDPOINT_ID must be configured.")

    cpu_before = _read_cpu_counters()
    wg_before = _interface_counters(wg_interface)
    uplink_interface = _default_interface()
    uplink_before = _interface_counters(uplink_interface) if uplink_interface else None
    time.sleep(sample_seconds)
    cpu_after = _read_cpu_counters()
    wg_after = _interface_counters(wg_interface)
    uplink_after = _interface_counters(uplink_interface) if uplink_interface else None

    cpu = None
    if cpu_before and cpu_after:
        total_delta = cpu_after[0] - cpu_before[0]
        idle_delta = cpu_after[1] - cpu_before[1]
        if total_delta > 0:
            cpu = round(max(0.0, min(100.0, 100.0 * (1 - idle_delta / total_delta))), 2)
    memory = _memory_percent()
    disk = _disk_percent()
    loads = _load_averages()
    load1, load5, load15 = loads if loads else (None, None, None)
    uptime = _uptime_seconds()
    wg_delta = _delta(wg_before, wg_after, sample_seconds)
    uplink_delta = _delta(uplink_before, uplink_after, sample_seconds)
    endpoint_state, active_tunnels = _wireguard_state(wg_interface)
    upstream = _upstream_checks()

    field_values = {
        "cpu_percent": cpu,
        "memory_percent": memory,
        "disk_percent": disk,
        "load_1m": load1,
        "load_5m": load5,
        "load_15m": load15,
        "uptime_seconds": uptime,
        "wg_rx_mbps": wg_delta["rx_mbps"],
        "wg_tx_mbps": wg_delta["tx_mbps"],
        "uplink_rx_mbps": uplink_delta["rx_mbps"],
        "uplink_tx_mbps": uplink_delta["tx_mbps"],
        "active_tunnel_count": active_tunnels,
        "upstream_dns_latency_ms": upstream["upstream_dns_latency_ms"],
        "upstream_https_latency_ms": upstream["upstream_https_latency_ms"],
    }
    field_status = {name: "available" if value is not None else "unavailable" for name, value in field_values.items()}
    field_status["wireguard_interface"] = "available" if endpoint_state == "available" else "unavailable" if endpoint_state == "unavailable" else "unknown"
    field_status["upstream_dns"] = upstream["upstream_dns_state"]
    field_status["upstream_https"] = upstream["upstream_https_state"]

    def stats(prefix: str, data: dict[str, int] | None) -> dict[str, int | None]:
        return {f"{prefix}_{key}": data.get(key) if data else None for key in _COUNTER_NAMES}

    observed = datetime.now(timezone.utc).isoformat()
    report = {
        "schema_version": SCHEMA_VERSION,
        "endpoint_id": endpoint_id,
        "gateway_id": gateway_id,
        "observed_at": observed,
        "source": "endpoint_agent",
        "agent_version": AGENT_VERSION,
        "measurement_method_version": "linux-proc-sysfs-wg-upstream-v2",
        "endpoint_state": endpoint_state,
        "capacity_state": _capacity_state(cpu, memory, disk, load1),
        "cpu_percent": cpu,
        "memory_percent": memory,
        "disk_percent": disk,
        "load_1m": load1,
        "load_5m": load5,
        "load_15m": load15,
        "uptime_seconds": uptime,
        "active_tunnel_count": active_tunnels,
        "wg_interface": wg_interface,
        "uplink_interface": uplink_interface,
        "wg_rx_mbps": wg_delta["rx_mbps"],
        "wg_tx_mbps": wg_delta["tx_mbps"],
        "wg_rx_bytes_delta": wg_delta["rx_bytes_delta"],
        "wg_tx_bytes_delta": wg_delta["tx_bytes_delta"],
        "uplink_rx_mbps": uplink_delta["rx_mbps"],
        "uplink_tx_mbps": uplink_delta["tx_mbps"],
        "uplink_rx_bytes_delta": uplink_delta["rx_bytes_delta"],
        "uplink_tx_bytes_delta": uplink_delta["tx_bytes_delta"],
        **stats("wg", wg_after),
        **stats("uplink", uplink_after),
        **upstream,
        "field_status": field_status,
        "field_provenance": {
            "cpu_percent": {"method": "proc_stat_delta", "sample_seconds": sample_seconds},
            "memory_percent": {"method": "proc_meminfo_memavailable"},
            "disk_percent": {"method": "statvfs_root_filesystem"},
            "load_average": {"method": "os_getloadavg", "windows": False},
            "uptime_seconds": {"method": "proc_uptime"},
            "wg_counters": {"method": "sysfs_netdev_statistics", "interface": wg_interface, "sample_seconds": sample_seconds},
            "uplink_counters": {"method": "sysfs_netdev_statistics", "interface": uplink_interface, "sample_seconds": sample_seconds},
            "active_tunnel_count": {"method": "wg_latest_handshakes_aggregate", "lookback_seconds": 180, "note": "Approximate peers with a recent handshake; not a precise concurrent user count."},
            "upstream_checks": {"method": "dns_getaddrinfo_and_tls_verified_https", "targets": [host for _, host, _, _ in UPSTREAM_TARGETS]},
        },
    }
    return report


def _signature(secret: str, timestamp: str, nonce: str, gateway_id: str, body: bytes) -> str:
    canonical = timestamp.encode("ascii") + b"\n" + nonce.encode("ascii") + b"\n" + gateway_id.encode("ascii") + b"\n" + body
    return hmac.new(secret.encode("utf-8"), canonical, hashlib.sha256).hexdigest()


def submit_observation(observation: dict[str, Any]) -> dict[str, Any]:
    base_url = os.getenv("DEGLITCH_CONTROL_PLANE_URL", "").strip().rstrip("/")
    secret = os.getenv("DEGLITCH_GATEWAY_AGENT_SECRET", "").strip()
    if not base_url:
        raise RuntimeError("DEGLITCH_CONTROL_PLANE_URL is not configured; use --dry-run for local checks.")
    if not base_url.startswith("https://"):
        raise RuntimeError("DEGLITCH_CONTROL_PLANE_URL must use HTTPS.")
    if len(secret) < 64:
        raise RuntimeError("DEGLITCH_GATEWAY_AGENT_SECRET must contain at least 64 characters.")

    gateway_id = observation["gateway_id"]
    timestamp = str(int(time.time()))
    nonce = secrets.token_urlsafe(24)
    body = json.dumps(observation, separators=(",", ":"), sort_keys=True).encode("utf-8")
    signature = _signature(secret, timestamp, nonce, gateway_id, body)
    request = urllib.request.Request(
        base_url + REPORT_PATH, data=body, method="POST",
        headers={"Content-Type": "application/json", "Accept": "application/json", "X-Gateway-Id": gateway_id, "X-Gateway-Timestamp": timestamp, "X-Gateway-Nonce": nonce, "X-Gateway-Signature": signature},
    )
    try:
        with urllib.request.urlopen(request, timeout=12, context=ssl.create_default_context()) as response:
            payload = response.read(16 * 1024)
            if response.status < 200 or response.status >= 300:
                raise RuntimeError(f"Control plane rejected report (HTTP {response.status}).")
            return json.loads(payload.decode("utf-8"))
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f"Control plane rejected report (HTTP {exc.code}).") from None
    except urllib.error.URLError:
        raise RuntimeError("Could not reach the HTTPS control plane.") from None


def run_once(dry_run: bool = False) -> None:
    observation = collect_observation()
    if dry_run:
        print(json.dumps(observation, indent=2, sort_keys=True), flush=True)
        return
    if os.getenv("DEGLITCH_CONTROL_PLANE_URL", "").strip():
        result = submit_observation(observation)
        print(f"Gateway report accepted: {result.get('endpoint_id')} state={result.get('endpoint_state')}", flush=True)
    else:
        summary = {k: observation.get(k) for k in ("gateway_id", "endpoint_id", "endpoint_state", "capacity_state", "upstream_state", "cpu_percent", "memory_percent", "disk_percent", "wg_rx_mbps", "wg_tx_mbps")}
        print("Local gateway observation (not uploaded): " + json.dumps(summary, sort_keys=True), flush=True)


def main() -> int:
    import argparse
    parser = argparse.ArgumentParser(description="DēGlitch read-only Linux gateway monitor")
    parser.add_argument("--once", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    try:
        if args.once or args.dry_run:
            run_once(dry_run=args.dry_run)
            return 0
        interval = int(os.getenv("DEGLITCH_REPORT_INTERVAL_SECONDS", "60"))
        if interval < 60 or interval > 3600:
            raise RuntimeError("DEGLITCH_REPORT_INTERVAL_SECONDS must be between 60 and 3600.")
        while True:
            try:
                run_once()
            except Exception as exc:
                print(f"Gateway monitor cycle failed: {type(exc).__name__}: {exc}", file=sys.stderr, flush=True)
            time.sleep(interval)
    except Exception as exc:
        print(f"Gateway monitor could not start: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
