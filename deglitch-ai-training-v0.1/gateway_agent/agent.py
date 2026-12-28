#!/usr/bin/env python3
"""DēGlitch Linux VPN gateway health agent (stdlib only).

Reports aggregate host/WireGuard health. It never reads or transmits WireGuard
configuration, private keys, peer public keys, browsing history, or packet data.
"""
from __future__ import annotations

import argparse
import hashlib
import hmac
import json
import os
import secrets
import shutil
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

AGENT_VERSION = "0.1.0"
SCHEMA_VERSION = 1
REPORT_PATH = "/v1/gateway-health/observations"


def _read_cpu_counters() -> tuple[int, int] | None:
    try:
        first = Path("/proc/stat").read_text(encoding="ascii").splitlines()[0].split()
        values = [int(value) for value in first[1:]]
        idle = values[3] + (values[4] if len(values) > 4 else 0)
        total = sum(values)
        # guest/guest_nice are already included in user/nice on Linux.
        # Sum only the first eight counters to avoid double counting.
        total = sum(values[:8])
        return total, idle
    except (OSError, ValueError, IndexError):
        return None


def _cpu_percent(sample_seconds: float = 0.25) -> float | None:
    before = _read_cpu_counters()
    if before is None:
        return None
    time.sleep(sample_seconds)
    after = _read_cpu_counters()
    if after is None:
        return None
    total_delta = after[0] - before[0]
    idle_delta = after[1] - before[1]
    if total_delta <= 0:
        return None
    return round(max(0.0, min(100.0, 100.0 * (1.0 - idle_delta / total_delta))), 2)


def _memory_percent() -> float | None:
    try:
        values: dict[str, int] = {}
        for line in Path("/proc/meminfo").read_text(encoding="ascii").splitlines():
            key, raw = line.split(":", 1)
            if key in {"MemTotal", "MemAvailable"}:
                values[key] = int(raw.strip().split()[0])
        total = values.get("MemTotal")
        available = values.get("MemAvailable")
        if not total or available is None:
            return None
        return round(max(0.0, min(100.0, 100.0 * (total - available) / total)), 2)
    except (OSError, ValueError, IndexError):
        return None


def _default_interface() -> str | None:
    try:
        for line in Path("/proc/net/route").read_text(encoding="ascii").splitlines()[1:]:
            parts = line.split()
            if len(parts) > 3 and parts[1] == "00000000" and int(parts[3], 16) & 1:
                return parts[0]
    except (OSError, ValueError):
        return None
    return None


def _interface_bytes(interface: str) -> tuple[int, int] | None:
    try:
        for line in Path("/proc/net/dev").read_text(encoding="ascii").splitlines()[2:]:
            name, counters = line.split(":", 1)
            if name.strip() == interface:
                fields = [int(part) for part in counters.split()]
                return fields[0], fields[8]
    except (OSError, ValueError, IndexError):
        return None
    return None


def _throughput_mbps(sample_seconds: float = 1.0) -> tuple[float | None, float | None]:
    interface = _default_interface()
    if not interface:
        return None, None
    before = _interface_bytes(interface)
    if before is None:
        return None, None
    time.sleep(sample_seconds)
    after = _interface_bytes(interface)
    if after is None:
        return None, None
    rx_delta = max(0, after[0] - before[0])
    tx_delta = max(0, after[1] - before[1])
    inbound = round((rx_delta * 8) / sample_seconds / 1_000_000, 3)
    outbound = round((tx_delta * 8) / sample_seconds / 1_000_000, 3)
    return inbound, outbound


def _wireguard_state(interface: str, recent_seconds: int = 180) -> tuple[str, int | None]:
    wg = shutil.which("wg")
    if not wg:
        return "unknown", None
    try:
        result = subprocess.run(
            [wg, "show", interface, "latest-handshakes"],
            check=False,
            capture_output=True,
            text=True,
            timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired):
        return "unknown", None

    if result.returncode != 0:
        return "unavailable", None

    now = int(time.time())
    recent_peers = 0
    for line in result.stdout.splitlines():
        parts = line.split()
        if len(parts) != 2:
            continue
        try:
            handshake_epoch = int(parts[1])
        except ValueError:
            continue
        if handshake_epoch > 0 and 0 <= now - handshake_epoch <= recent_seconds:
            recent_peers += 1

    # Peer identifiers are deliberately discarded; only an aggregate count remains.
    return "available", recent_peers


def collect_observation() -> dict[str, Any]:
    gateway_id = os.getenv("DEGLITCH_GATEWAY_ID", "").strip()
    endpoint_id = os.getenv("DEGLITCH_ENDPOINT_ID", "").strip()
    interface = os.getenv("DEGLITCH_WIREGUARD_INTERFACE", "wg0").strip() or "wg0"
    if not gateway_id or not endpoint_id:
        raise RuntimeError("DEGLITCH_GATEWAY_ID and DEGLITCH_ENDPOINT_ID must be configured.")

    cpu = _cpu_percent()
    memory = _memory_percent()
    inbound, outbound = _throughput_mbps()
    endpoint_state, active_tunnels = _wireguard_state(interface)

    field_status = {
        "cpu_percent": "available" if cpu is not None else "unavailable",
        "memory_percent": "available" if memory is not None else "unavailable",
        "inbound_mbps": "available" if inbound is not None else "unavailable",
        "outbound_mbps": "available" if outbound is not None else "unavailable",
        "active_tunnel_count": "available" if active_tunnels is not None else "unavailable",
        "wireguard_interface": (
            "available" if endpoint_state == "available"
            else "unavailable" if endpoint_state == "unavailable"
            else "unknown"
        ),
    }

    return {
        "schema_version": SCHEMA_VERSION,
        "endpoint_id": endpoint_id,
        "gateway_id": gateway_id,
        "observed_at": datetime.now(timezone.utc).isoformat(),
        "source": "endpoint_agent",
        "agent_version": AGENT_VERSION,
        "measurement_method_version": "linux-proc-wg-readonly-v1",
        "endpoint_state": endpoint_state,
        "cpu_percent": cpu,
        "memory_percent": memory,
        "inbound_mbps": inbound,
        "outbound_mbps": outbound,
        "active_tunnel_count": active_tunnels,
        "capacity_state": None,
        "field_status": field_status,
        "field_provenance": {
            "cpu_percent": {"method": "proc_stat_delta", "sample_seconds": 0.25},
            "memory_percent": {"method": "proc_meminfo_memavailable"},
            "inbound_mbps": {
                "method": "proc_net_dev_default_route_interface",
                "sample_seconds": 1.0,
                "unit": "megabits_per_second",
            },
            "outbound_mbps": {
                "method": "proc_net_dev_default_route_interface",
                "sample_seconds": 1.0,
                "unit": "megabits_per_second",
            },
            "active_tunnel_count": {
                "method": "wg_latest_handshakes_aggregate",
                "lookback_seconds": 180,
                "note": "Peer identities are discarded; this is an approximate recent-handshake count.",
            },
            "wireguard_interface": {
                "method": "wg_show_latest_handshakes",
                "interface": interface,
            },
        },
    }


def _signature(secret: str, timestamp: str, nonce: str, gateway_id: str, body: bytes) -> str:
    canonical = (
        timestamp.encode("ascii") + b"\n"
        + nonce.encode("ascii") + b"\n"
        + gateway_id.encode("ascii") + b"\n"
        + body
    )
    return hmac.new(secret.encode("utf-8"), canonical, hashlib.sha256).hexdigest()


def submit_observation(observation: dict[str, Any]) -> dict[str, Any]:
    base_url = os.getenv("DEGLITCH_CONTROL_PLANE_URL", "").strip().rstrip("/")
    secret = os.getenv("DEGLITCH_GATEWAY_AGENT_SECRET", "").strip()
    if not base_url.startswith("https://"):
        raise RuntimeError("DEGLITCH_CONTROL_PLANE_URL must be a public HTTPS URL.")
    if len(secret) < 64:
        raise RuntimeError("DEGLITCH_GATEWAY_AGENT_SECRET must contain at least 64 characters.")

    gateway_id = observation["gateway_id"]
    timestamp = str(int(time.time()))
    nonce = secrets.token_urlsafe(24)
    body = json.dumps(observation, separators=(",", ":"), sort_keys=True).encode("utf-8")
    signature = _signature(secret, timestamp, nonce, gateway_id, body)

    request = urllib.request.Request(
        base_url + REPORT_PATH,
        data=body,
        method="POST",
        headers={
            "Content-Type": "application/json",
            "Accept": "application/json",
            "X-Gateway-Id": gateway_id,
            "X-Gateway-Timestamp": timestamp,
            "X-Gateway-Nonce": nonce,
            "X-Gateway-Signature": signature,
        },
    )

    context = ssl.create_default_context()
    try:
        with urllib.request.urlopen(request, timeout=10, context=context) as response:
            raw = response.read(16 * 1024)
            if response.status < 200 or response.status >= 300:
                raise RuntimeError(f"Control plane rejected report (HTTP {response.status}).")
            return json.loads(raw.decode("utf-8"))
    except urllib.error.HTTPError as exc:
        # Do not print response bodies: keep logs minimal and avoid leaking internals.
        raise RuntimeError(f"Control plane rejected report (HTTP {exc.code}).") from None
    except urllib.error.URLError:
        raise RuntimeError("Could not reach the HTTPS control plane.") from None


def run_once(*, dry_run: bool = False) -> None:
    observation = collect_observation()
    if dry_run:
        print(json.dumps(observation, indent=2, sort_keys=True))
        return
    result = submit_observation(observation)
    print(
        "Gateway health report accepted: "
        f"endpoint={result.get('endpoint_id')} state={result.get('endpoint_state')}"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="DēGlitch VPN gateway health agent")
    parser.add_argument("--once", action="store_true", help="Collect and submit one report, then exit")
    parser.add_argument("--dry-run", action="store_true", help="Print one report locally without sending it")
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
                print(f"Gateway health report failed: {exc}", file=sys.stderr, flush=True)
            time.sleep(interval)
    except Exception as exc:
        print(f"Gateway health agent could not start: {exc}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
