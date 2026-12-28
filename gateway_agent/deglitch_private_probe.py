#!/usr/bin/env python3
"""Private-only DēGlitch probe endpoints bound to a WireGuard tunnel address."""
from __future__ import annotations

import json
import os
import socketserver
import threading
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

MAX_TRANSFER_BYTES = 8 * 1024 * 1024
MAX_UDP_BYTES = 512


class EchoUDPServer(socketserver.ThreadingMixIn, socketserver.UDPServer):
    allow_reuse_address = True
    daemon_threads = True


class EchoHandler(socketserver.BaseRequestHandler):
    def handle(self) -> None:
        payload, sock = self.request
        if not payload or len(payload) > MAX_UDP_BYTES:
            return
        # Exact-length echo prevents response amplification.
        sock.sendto(payload, self.client_address)


class ProbeHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "DGlitchPrivateProbe/1.0"

    def setup(self) -> None:
        super().setup()
        self.connection.settimeout(15)

    def log_message(self, fmt: str, *args: object) -> None:
        # Avoid logging client addresses or request payloads.
        return

    def _json(self, status: int, payload: dict) -> None:
        body = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        if parsed.path == "/health":
            self._json(200, {
                "status": "ok",
                "service": "deglitch-private-probe",
                "gateway_id": os.getenv("DEGLITCH_GATEWAY_ID", "unknown"),
                "observed_at": datetime.now(timezone.utc).isoformat(),
            })
            return
        if parsed.path != "/download":
            self._json(404, {"error": "not_found"})
            return
        try:
            requested = int(parse_qs(parsed.query).get("bytes", ["1048576"])[0])
        except (TypeError, ValueError):
            self._json(400, {"error": "invalid_bytes"})
            return
        if requested < 1 or requested > MAX_TRANSFER_BYTES:
            self._json(413, {"error": "transfer_size_out_of_range", "max_bytes": MAX_TRANSFER_BYTES})
            return
        # Deterministic non-compressible payload; no filesystem writes.
        block = bytes(range(256)) * 4096  # 1 MiB
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(requested))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Encoding", "identity")
        self.end_headers()
        remaining = requested
        while remaining:
            chunk = block[:min(len(block), remaining)]
            self.wfile.write(chunk)
            remaining -= len(chunk)

    def do_POST(self) -> None:  # noqa: N802
        if urlparse(self.path).path != "/upload":
            self._json(404, {"error": "not_found"})
            return
        raw_length = self.headers.get("Content-Length", "")
        try:
            length = int(raw_length)
        except ValueError:
            self._json(411, {"error": "content_length_required"})
            return
        if length < 1 or length > MAX_TRANSFER_BYTES:
            self.close_connection = True
            self._json(413, {"error": "transfer_size_out_of_range", "max_bytes": MAX_TRANSFER_BYTES})
            return
        started = time.perf_counter()
        remaining = length
        while remaining:
            chunk = self.rfile.read(min(65536, remaining))
            if not chunk:
                self._json(400, {"error": "incomplete_body"})
                return
            remaining -= len(chunk)
        elapsed_ms = round((time.perf_counter() - started) * 1000, 2)
        self._json(200, {"received_bytes": length, "server_receive_elapsed_ms": elapsed_ms})


def main() -> int:
    import argparse
    parser = argparse.ArgumentParser(description="Private DēGlitch tunnel probe service")
    parser.add_argument("--bind-address", default=os.getenv("DEGLITCH_WG_IPV4_ADDRESS", ""))
    parser.add_argument("--http-port", type=int, default=8765)
    parser.add_argument("--udp-port", type=int, default=51821)
    args = parser.parse_args()
    if not args.bind_address:
        parser.error("--bind-address or DEGLITCH_WG_IPV4_ADDRESS is required")

    http_server = ThreadingHTTPServer((args.bind_address, args.http_port), ProbeHandler)
    udp_server = EchoUDPServer((args.bind_address, args.udp_port), EchoHandler)
    http_server.daemon_threads = True
    udp_thread = threading.Thread(target=udp_server.serve_forever, name="udp-echo", daemon=True)
    udp_thread.start()
    print(f"DēGlitch private probes bound to {args.bind_address} TCP/{args.http_port} UDP/{args.udp_port}", flush=True)
    try:
        http_server.serve_forever(poll_interval=0.5)
    except KeyboardInterrupt:
        pass
    finally:
        http_server.shutdown()
        udp_server.shutdown()
        http_server.server_close()
        udp_server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
