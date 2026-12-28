#!/usr/bin/env python3
"""Root-owned, allow-listed Linux underlay UDP probe helper.

The Flutter process can only request a bounded UDP echo probe to the three
published DēGlitch gateway IPs on port 51821. All sockets are bound to the
physical default-route interface with SO_BINDTODEVICE. No arbitrary command,
host, port, config, or tunnel operation is exposed over the Unix socket.
"""
import json
import os
import re
import socket
import subprocess
import time
from pathlib import Path

SOCKET_PATH = "/run/deglitch-underlay-probe.sock"
ALLOWED_HOSTS = {
    "143.198.198.246",
    "144.126.237.195",
    "167.71.92.239",
}
ALLOWED_PORT = 51821
MAX_SAMPLES = 20
MIN_SAMPLES = 3
MAX_TIMEOUT_MS = 3000
MIN_TIMEOUT_MS = 100


def physical_default_interface() -> str:
    result = subprocess.run(
        ["/usr/sbin/ip", "-4", "route", "show", "default"],
        check=True, capture_output=True, text=True, timeout=2,
    )
    candidates = []
    for line in result.stdout.splitlines():
        match = re.search(r"\bdev\s+([A-Za-z0-9_.:-]+)", line)
        if not match:
            continue
        name = match.group(1)
        if name == "lo" or name.startswith(("wg", "tun", "tap", "utun", "br-", "docker", "veth", "virbr")):
            continue
        metric = re.search(r"\bmetric\s+(\d+)", line)
        candidates.append((int(metric.group(1)) if metric else 0, name))
    if not candidates:
        raise RuntimeError("No physical IPv4 default-route interface is available.")
    candidates.sort(key=lambda item: item[0])
    return candidates[0][1]


def run_probe(request: dict) -> dict:
    host = request.get("host")
    port = request.get("port", ALLOWED_PORT)
    samples = request.get("samples", 10)
    timeout_ms = request.get("timeoutMs", 900)
    if host not in ALLOWED_HOSTS:
        raise ValueError("Probe target is not in the DēGlitch gateway allow-list.")
    if port != ALLOWED_PORT:
        raise ValueError("Only the DēGlitch quality probe port is permitted.")
    if not isinstance(samples, int) or not MIN_SAMPLES <= samples <= MAX_SAMPLES:
        raise ValueError("Sample count is outside the permitted range.")
    if not isinstance(timeout_ms, int) or not MIN_TIMEOUT_MS <= timeout_ms <= MAX_TIMEOUT_MS:
        raise ValueError("Timeout is outside the permitted range.")

    interface = physical_default_interface()
    rtts = []
    last_error = None
    for index in range(samples):
        payload = b"DGP1" + os.urandom(16)
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
                probe.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, interface.encode() + b"\0")
                probe.settimeout(timeout_ms / 1000.0)
                started = time.perf_counter_ns()
                probe.sendto(payload, (host, port))
                response, source = probe.recvfrom(64)
                elapsed = (time.perf_counter_ns() - started) / 1_000_000.0
                if response == payload and source == (host, port):
                    rtts.append(round(elapsed, 3))
                else:
                    last_error = "Echo response did not match its nonce or endpoint."
        except OSError as exc:
            last_error = str(exc)
        if index + 1 < samples:
            time.sleep(0.12)

    return {
        "host": host,
        "port": port,
        "attempts": samples,
        "responses": len(rtts),
        "rttSamplesMs": rtts,
        "routeKind": "underlay",
        "platform": "linux",
        "interfaceName": interface,
        "error": None if rtts else (last_error or "No valid echo responses received."),
    }


def serve() -> None:
    try:
        os.unlink(SOCKET_PATH)
    except FileNotFoundError:
        pass
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    server.bind(SOCKET_PATH)
    os.chown(SOCKET_PATH, 0, GROUP_GID)
    os.chmod(SOCKET_PATH, 0o660)
    server.listen(8)
    while True:
        conn, _ = server.accept()
        with conn:
            conn.settimeout(5)
            try:
                data = bytearray()
                while len(data) < 4096:
                    chunk = conn.recv(1024)
                    if not chunk:
                        break
                    data.extend(chunk)
                    if b"\n" in data:
                        break
                request = json.loads(bytes(data).split(b"\n", 1)[0].decode("utf-8"))
                response = run_probe(request)
            except Exception as exc:  # Return bounded diagnostics; never crash daemon.
                response = {
                    "host": "", "port": ALLOWED_PORT,
                    "attempts": 0, "responses": 0, "rttSamplesMs": [],
                    "routeKind": "unknown", "platform": "linux",
                    "error": str(exc)[:500],
                }
            encoded = (json.dumps(response, separators=(",", ":")) + "\n").encode("utf-8")
            conn.sendall(encoded)


if __name__ == "__main__":
    import grp
    try:
        GROUP_GID = grp.getgrnam("deglitch").gr_gid
    except KeyError as exc:
        raise SystemExit("The deglitch system group is missing; run install_underlay_probe_helper.sh.") from exc
    serve()
