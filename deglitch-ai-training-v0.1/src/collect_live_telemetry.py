#!/usr/bin/env python3
"""Collect real Windows client-side DēGlitch connectivity observations.

This collector deliberately records measurements, not AI labels or suitability
scores. It is Windows-specific because it reads WireGuard tunnel adapter
statistics through the Windows NetAdapter PowerShell module.

No VPN profile, private key, browsing history, packet payload, account ID, or
exact physical location is collected.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import http.client
import json
import math
import platform
import re
import secrets
import socket
import statistics
import struct
import subprocess
import sys
import time
import uuid
from pathlib import Path
from typing import Any, Iterable
import ssl

METHOD_VERSION = "windows-client-probes-0.1.0"
SCHEMA_VERSION = "0.1.0"

WINDOW_FIELDS = [
    "schema_version", "measurement_method_version", "capture_id", "observation_id",
    "observed_at_utc", "window_start_utc", "window_end_utc", "data_class", "source",
    "endpoint_id", "profile_id", "session_id", "interface_alias", "interface_status",
    "interface_index", "tunnel_source_ipv4", "gateway_ipv4", "gateway_reachable",
    "connection_state", "activity", "gateway_probe_target", "gateway_probes_sent",
    "gateway_probes_received", "gateway_packet_loss_pct", "gateway_rtt_min_ms",
    "gateway_rtt_mean_ms", "gateway_rtt_median_ms", "gateway_rtt_p95_ms",
    "gateway_rtt_max_ms", "gateway_mean_abs_successive_rtt_delta_ms", "dns_server_ipv4",
    "dns_query_name", "dns_queries_sent", "dns_queries_succeeded", "dns_rtt_mean_ms",
    "dns_rtt_median_ms", "dns_rtt_p95_ms", "tcp_target", "tcp_connect_success",
    "tcp_connect_ms", "https_target", "https_status_code", "https_total_ms",
    "interface_rx_bytes_before", "interface_rx_bytes_after", "interface_rx_bytes_delta",
    "interface_tx_bytes_before", "interface_tx_bytes_after", "interface_tx_bytes_delta",
    "interface_rx_packets_delta", "interface_tx_packets_delta", "notes"
]

PROBE_FIELDS = [
    "schema_version", "capture_id", "observation_id", "sample_index", "observed_at_utc",
    "probe_type", "target", "success", "duration_ms", "result_code", "measurement_method_version"
]


def utc_now() -> str:
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def percentile(values: Iterable[float], q: float) -> float | None:
    data = sorted(float(v) for v in values)
    if not data:
        return None
    if not 0 <= q <= 1:
        raise ValueError("q must be between 0 and 1")
    # Nearest-rank percentile; suitable and explicit for small probe windows.
    index = max(0, math.ceil(q * len(data)) - 1)
    return data[index]


def mean_abs_successive_delta(values: list[float]) -> float | None:
    """Mean absolute difference between consecutive successful RTT samples.

    This is a documented RTT-variation proxy, not an RFC 3550 jitter estimate.
    Failed probes are omitted; gaps therefore do not create artificial deltas.
    """
    if len(values) < 2:
        return None
    return statistics.mean(abs(b - a) for a, b in zip(values, values[1:]))


def parse_ping_output(output: str) -> tuple[list[float], list[tuple[bool, float | None, str]]]:
    """Parse common English Windows ping reply/timeout lines.

    Handles `time=12ms` and `time<1ms`. Unknown lines are ignored; the caller
    records any unparsed probes explicitly rather than treating them as losses.
    """
    rtts: list[float] = []
    samples: list[tuple[bool, float | None, str]] = []
    for line in output.splitlines():
        match = re.search(r"time\s*([=<])\s*(\d+)\s*ms", line, re.IGNORECASE)
        if match:
            value = float(match.group(2))
            if match.group(1) == "<":
                value = max(value / 2.0, 0.5)
            rtts.append(value)
            samples.append((True, value, "reply"))
        elif re.search(r"request timed out|destination host unreachable|general failure", line, re.IGNORECASE):
            samples.append((False, None, "timeout_or_unreachable"))
    return rtts, samples


def encode_dns_query(name: str, transaction_id: int | None = None) -> tuple[int, bytes]:
    labels = name.rstrip(".").split(".")
    if not labels or any(not label or len(label.encode("idna")) > 63 for label in labels):
        raise ValueError("Invalid DNS query name")
    qname = b"".join(bytes([len(label.encode("idna"))]) + label.encode("idna") for label in labels) + b"\x00"
    txid = secrets.randbits(16) if transaction_id is None else transaction_id
    header = struct.pack("!HHHHHH", txid, 0x0100, 1, 0, 0, 0)
    question = qname + struct.pack("!HH", 1, 1)  # QTYPE=A, QCLASS=IN
    return txid, header + question


def _source_bind(source_ipv4: str | None) -> tuple[str, int] | None:
    return (source_ipv4, 0) if source_ipv4 else None


def probe_dns(server: str, query_name: str, source_ipv4: str | None, timeout: float) -> tuple[bool, float | None, str]:
    txid, payload = encode_dns_query(query_name)
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.settimeout(timeout)
    try:
        if source_ipv4:
            sock.bind((source_ipv4, 0))
        started = time.perf_counter()
        sock.sendto(payload, (server, 53))
        response, _ = sock.recvfrom(4096)
        elapsed = (time.perf_counter() - started) * 1000.0
        if len(response) < 12:
            return False, elapsed, "short_response"
        response_id, flags = struct.unpack("!HH", response[:4])
        if response_id != txid or not (flags & 0x8000):
            return False, elapsed, "invalid_response"
        rcode = flags & 0x000F
        return rcode == 0, elapsed, f"dns_rcode_{rcode}"
    except socket.timeout:
        return False, None, "timeout"
    except OSError as exc:
        return False, None, f"socket_error_{getattr(exc, 'winerror', None) or exc.__class__.__name__}"
    finally:
        sock.close()


def probe_tcp(host: str, port: int, source_ipv4: str | None, timeout: float) -> tuple[bool, float | None, str]:
    started = time.perf_counter()
    try:
        with socket.create_connection((host, port), timeout=timeout, source_address=_source_bind(source_ipv4)):
            elapsed = (time.perf_counter() - started) * 1000.0
        return True, elapsed, "connected"
    except OSError as exc:
        return False, None, f"tcp_error_{getattr(exc, 'winerror', None) or exc.__class__.__name__}"


def probe_https_204(host: str, path: str, source_ipv4: str | None, timeout: float) -> tuple[int | None, float | None, str]:
    """Measure DNS+TCP+TLS+HTTP round trip to a fixed 204 endpoint."""
    conn = http.client.HTTPSConnection(
        host, 443, timeout=timeout, context=ssl.create_default_context(),
        source_address=_source_bind(source_ipv4)
    )
    started = time.perf_counter()
    try:
        conn.request("GET", path, headers={"User-Agent": "DGlitch-Live-Telemetry/0.1"})
        response = conn.getresponse()
        status = int(response.status)
        response.read(0)
        elapsed = (time.perf_counter() - started) * 1000.0
        return status, elapsed, f"http_{status}"
    except (OSError, http.client.HTTPException, ssl.SSLError) as exc:
        return None, None, f"https_error_{getattr(exc, 'winerror', None) or exc.__class__.__name__}"
    finally:
        conn.close()


def powershell_interface_snapshot(interface_alias: str) -> dict[str, Any]:
    """Read adapter state/counters. Missing NetAdapter data remains unavailable."""
    if platform.system().lower() != "windows":
        return {"available": False, "error": "windows_only"}
    safe_name = interface_alias.replace("'", "''")
    command = (
        "$ErrorActionPreference='Stop'; "
        f"$a=Get-NetAdapter -Name '{safe_name}' -ErrorAction Stop | Select-Object -First 1 Name,Status,ifIndex; "
        f"$s=Get-NetAdapterStatistics -Name '{safe_name}' -ErrorAction Stop | Select-Object -First 1 ReceivedBytes,SentBytes,ReceivedUnicastPackets,SentUnicastPackets; "
        "[pscustomobject]@{Name=$a.Name;Status=$a.Status;IfIndex=$a.ifIndex;"
        "ReceivedBytes=$s.ReceivedBytes;SentBytes=$s.SentBytes;"
        "ReceivedUnicastPackets=$s.ReceivedUnicastPackets;SentUnicastPackets=$s.SentUnicastPackets} | ConvertTo-Json -Compress"
    )
    try:
        proc = subprocess.run(
            ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", command],
            capture_output=True, text=True, timeout=12, check=False
        )
        if proc.returncode != 0 or not proc.stdout.strip():
            return {"available": False, "error": (proc.stderr or proc.stdout or "powershell_failed").strip()[:240]}
        data = json.loads(proc.stdout.strip())
        data["available"] = True
        return data
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError) as exc:
        return {"available": False, "error": exc.__class__.__name__}


def run_gateway_ping(gateway: str, source_ipv4: str | None, count: int, timeout_ms: int) -> tuple[list[float], list[tuple[bool, float | None, str]], str]:
    args = ["ping.exe", "-n", str(count), "-w", str(timeout_ms)]
    if source_ipv4:
        args += ["-S", source_ipv4]
    args.append(gateway)
    try:
        proc = subprocess.run(args, capture_output=True, text=True, timeout=(count * timeout_ms / 1000) + 8, check=False)
        output = (proc.stdout or "") + "\n" + (proc.stderr or "")
        rtts, samples = parse_ping_output(output)
        return rtts, samples, f"ping_exit_{proc.returncode}"
    except (OSError, subprocess.SubprocessError) as exc:
        return [], [], f"ping_error_{exc.__class__.__name__}"


def append_csv(path: Path, fields: list[str], rows: list[dict[str, Any]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    exists = path.exists() and path.stat().st_size > 0
    with path.open("a", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        if not exists:
            writer.writeheader()
        for row in rows:
            writer.writerow({key: _csv_value(row.get(key)) for key in fields})


def _csv_value(value: Any) -> Any:
    if value is None:
        return ""
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, float):
        return round(value, 3)
    return value


def collect_window(args: argparse.Namespace, capture_id: str, window_index: int) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    observation_id = str(uuid.uuid4())
    window_start = utc_now()
    probe_rows: list[dict[str, Any]] = []
    sample_index = 0

    before = powershell_interface_snapshot(args.interface)
    rtts, ping_samples, ping_code = run_gateway_ping(
        args.gateway, args.source_ip, args.ping_count, args.ping_timeout_ms
    )
    for ok, duration, code in ping_samples:
        sample_index += 1
        probe_rows.append({
            "schema_version": SCHEMA_VERSION, "capture_id": capture_id,
            "observation_id": observation_id, "sample_index": sample_index,
            "observed_at_utc": utc_now(), "probe_type": "gateway_icmp",
            "target": args.gateway, "success": ok, "duration_ms": duration,
            "result_code": code, "measurement_method_version": METHOD_VERSION
        })
    # If output could not be parsed, do not fabricate successful/lost samples.
    parsed_ping_count = len(ping_samples)

    dns_durations: list[float] = []
    dns_successes = 0
    for i in range(args.dns_count):
        ok, duration, code = probe_dns(args.dns_server, args.dns_name, args.source_ip, args.probe_timeout)
        sample_index += 1
        if ok and duration is not None:
            dns_successes += 1
            dns_durations.append(duration)
        probe_rows.append({
            "schema_version": SCHEMA_VERSION, "capture_id": capture_id,
            "observation_id": observation_id, "sample_index": sample_index,
            "observed_at_utc": utc_now(), "probe_type": "dns_udp",
            "target": f"{args.dns_name}@{args.dns_server}:53", "success": ok,
            "duration_ms": duration, "result_code": code,
            "measurement_method_version": METHOD_VERSION
        })

    tcp_ok, tcp_ms, tcp_code = probe_tcp(args.tcp_host, args.tcp_port, args.source_ip, args.probe_timeout)
    sample_index += 1
    probe_rows.append({
        "schema_version": SCHEMA_VERSION, "capture_id": capture_id,
        "observation_id": observation_id, "sample_index": sample_index,
        "observed_at_utc": utc_now(), "probe_type": "tcp_connect",
        "target": f"{args.tcp_host}:{args.tcp_port}", "success": tcp_ok,
        "duration_ms": tcp_ms, "result_code": tcp_code,
        "measurement_method_version": METHOD_VERSION
    })

    https_status, https_ms, https_code = probe_https_204(
        args.https_host, args.https_path, args.source_ip, args.probe_timeout
    )
    sample_index += 1
    probe_rows.append({
        "schema_version": SCHEMA_VERSION, "capture_id": capture_id,
        "observation_id": observation_id, "sample_index": sample_index,
        "observed_at_utc": utc_now(), "probe_type": "https_204",
        "target": f"https://{args.https_host}{args.https_path}",
        "success": https_status == 204, "duration_ms": https_ms,
        "result_code": https_code, "measurement_method_version": METHOD_VERSION
    })

    after = powershell_interface_snapshot(args.interface)
    window_end = utc_now()
    received = len(rtts)
    packet_loss = ((args.ping_count - received) / args.ping_count * 100.0) if args.ping_count else None

    def delta(after_key: str, before_key: str) -> int | None:
        a, b = after.get(after_key), before.get(before_key)
        if isinstance(a, (int, float)) and isinstance(b, (int, float)) and a >= b:
            return int(a - b)
        return None

    interface_up = str(after.get("Status", "")).lower() == "up"
    gateway_reachable = received > 0
    if interface_up and gateway_reachable:
        connection_state = "interface_up_gateway_reachable"
    elif interface_up:
        connection_state = "interface_up_gateway_unreachable"
    elif after.get("available"):
        connection_state = "interface_not_up"
    else:
        connection_state = "unknown"

    notes = []
    if parsed_ping_count < args.ping_count:
        notes.append(f"ping_parse_partial:{parsed_ping_count}/{args.ping_count}")
    if not before.get("available") or not after.get("available"):
        notes.append("interface_counters_unavailable")
    if https_status != 204:
        notes.append("https_204_not_confirmed")
    if not tcp_ok:
        notes.append("tcp_probe_failed")

    window = {
        "schema_version": SCHEMA_VERSION,
        "measurement_method_version": METHOD_VERSION,
        "capture_id": capture_id,
        "observation_id": observation_id,
        "observed_at_utc": window_end,
        "window_start_utc": window_start,
        "window_end_utc": window_end,
        "data_class": "real_observation",
        "source": "windows_client_probe",
        "endpoint_id": args.endpoint_id or None,
        "profile_id": args.profile_id,
        "session_id": args.session_id or None,
        "interface_alias": args.interface,
        "interface_status": after.get("Status") if after.get("available") else None,
        "interface_index": after.get("IfIndex") if after.get("available") else None,
        "tunnel_source_ipv4": args.source_ip,
        "gateway_ipv4": args.gateway,
        "gateway_reachable": gateway_reachable,
        "connection_state": connection_state,
        "activity": args.activity,
        "gateway_probe_target": args.gateway,
        "gateway_probes_sent": args.ping_count,
        "gateway_probes_received": received,
        "gateway_packet_loss_pct": packet_loss,
        "gateway_rtt_min_ms": min(rtts) if rtts else None,
        "gateway_rtt_mean_ms": statistics.mean(rtts) if rtts else None,
        "gateway_rtt_median_ms": statistics.median(rtts) if rtts else None,
        "gateway_rtt_p95_ms": percentile(rtts, 0.95),
        "gateway_rtt_max_ms": max(rtts) if rtts else None,
        "gateway_mean_abs_successive_rtt_delta_ms": mean_abs_successive_delta(rtts),
        "dns_server_ipv4": args.dns_server,
        "dns_query_name": args.dns_name,
        "dns_queries_sent": args.dns_count,
        "dns_queries_succeeded": dns_successes,
        "dns_rtt_mean_ms": statistics.mean(dns_durations) if dns_durations else None,
        "dns_rtt_median_ms": statistics.median(dns_durations) if dns_durations else None,
        "dns_rtt_p95_ms": percentile(dns_durations, 0.95),
        "tcp_target": f"{args.tcp_host}:{args.tcp_port}",
        "tcp_connect_success": tcp_ok,
        "tcp_connect_ms": tcp_ms,
        "https_target": f"https://{args.https_host}{args.https_path}",
        "https_status_code": https_status,
        "https_total_ms": https_ms,
        "interface_rx_bytes_before": before.get("ReceivedBytes") if before.get("available") else None,
        "interface_rx_bytes_after": after.get("ReceivedBytes") if after.get("available") else None,
        "interface_rx_bytes_delta": delta("ReceivedBytes", "ReceivedBytes"),
        "interface_tx_bytes_before": before.get("SentBytes") if before.get("available") else None,
        "interface_tx_bytes_after": after.get("SentBytes") if after.get("available") else None,
        "interface_tx_bytes_delta": delta("SentBytes", "SentBytes"),
        "interface_rx_packets_delta": delta("ReceivedUnicastPackets", "ReceivedUnicastPackets"),
        "interface_tx_packets_delta": delta("SentUnicastPackets", "SentUnicastPackets"),
        "notes": ";".join(notes) if notes else ""
    }
    return window, probe_rows


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Capture real Windows DēGlitch tunnel connectivity telemetry.")
    parser.add_argument("--interface", default="Singapore-01", help="Windows WireGuard adapter alias")
    parser.add_argument("--source-ip", default="10.66.0.6", help="Tunnel IPv4 used to bind probes")
    parser.add_argument("--gateway", default="10.66.0.1", help="Tunnel gateway IPv4 used for ICMP probes")
    parser.add_argument("--profile-id", default="Singapore-01", help="Local client profile label (not gateway identity)")
    parser.add_argument("--endpoint-id", default="", help="Canonical gateway ID, leave blank until mapped")
    parser.add_argument("--session-id", default="", help="Optional app session ID; never a WireGuard key/config")
    parser.add_argument("--activity", default="unknown", choices=["gaming", "video_call", "streaming", "studying", "development", "browsing", "travel", "unknown"], help="Explicitly selected activity; no automatic inference")
    parser.add_argument("--windows", type=int, default=1, help="Number of observation windows")
    parser.add_argument("--interval-seconds", type=float, default=60.0, help="Delay between window starts")
    parser.add_argument("--ping-count", type=int, default=10, help="ICMP probes per window")
    parser.add_argument("--ping-timeout-ms", type=int, default=2000)
    parser.add_argument("--dns-count", type=int, default=5)
    parser.add_argument("--dns-server", default="1.1.1.1")
    parser.add_argument("--dns-name", default="example.com")
    parser.add_argument("--tcp-host", default="1.1.1.1")
    parser.add_argument("--tcp-port", type=int, default=443)
    parser.add_argument("--https-host", default="www.gstatic.com")
    parser.add_argument("--https-path", default="/generate_204")
    parser.add_argument("--probe-timeout", type=float, default=5.0)
    parser.add_argument("--output-dir", type=Path, default=Path("data/real_telemetry"))
    return parser


def validate_args(args: argparse.Namespace, parser: argparse.ArgumentParser) -> None:
    if args.windows < 1 or args.windows > 10000:
        parser.error("--windows must be between 1 and 10000")
    if args.ping_count < 1 or args.ping_count > 100:
        parser.error("--ping-count must be between 1 and 100")
    if args.dns_count < 0 or args.dns_count > 50:
        parser.error("--dns-count must be between 0 and 50")
    if args.interval_seconds < 0 or args.probe_timeout <= 0:
        parser.error("interval must be non-negative and probe timeout must be positive")


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    validate_args(args, parser)
    if platform.system().lower() != "windows":
        print("ERROR: This collector currently requires Windows PowerShell and ping.exe.", file=sys.stderr)
        return 2

    args.output_dir.mkdir(parents=True, exist_ok=True)
    window_path = args.output_dir / "real_connectivity_observations.csv"
    probe_path = args.output_dir / "real_probe_samples.csv"
    capture_id = str(uuid.uuid4())
    print(f"DēGlitch live telemetry capture: {capture_id}")
    print(f"Interface={args.interface}; source={args.source_ip}; gateway={args.gateway}")
    print("Profile ID is a client profile label. Endpoint ID remains blank unless explicitly supplied.")
    print("No model training will run; these are raw observations without suitability labels.")

    for index in range(args.windows):
        window, probes = collect_window(args, capture_id, index)
        append_csv(window_path, WINDOW_FIELDS, [window])
        append_csv(probe_path, PROBE_FIELDS, probes)
        print(
            f"Window {index + 1}/{args.windows}: state={window['connection_state']}; "
            f"gateway={window['gateway_probes_received']}/{window['gateway_probes_sent']} replies; "
            f"loss={window['gateway_packet_loss_pct']}; "
            f"mean_rtt_ms={window['gateway_rtt_mean_ms']}; "
            f"dns={window['dns_queries_succeeded']}/{window['dns_queries_sent']}; "
            f"tcp={window['tcp_connect_success']}; https={window['https_status_code']}"
        )
        if index + 1 < args.windows and args.interval_seconds > 0:
            time.sleep(args.interval_seconds)

    print(f"Saved observation windows: {window_path}")
    print(f"Saved individual probes:   {probe_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
