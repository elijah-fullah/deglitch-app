#!/usr/bin/env python3
"""Minimal UDP echo endpoint bound only to a DēGlitch WireGuard address."""

import argparse
import logging
import signal
import socket
import sys


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bind", required=True, help="Gateway wg0 IPv4 address")
    parser.add_argument("--port", type=int, default=39876)
    args = parser.parse_args()

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
        stream=sys.stdout,
    )
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind((args.bind, args.port))
    sock.settimeout(1.0)
    stopping = False

    def stop(_signum, _frame):
        nonlocal stopping
        stopping = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    logging.info("DēGlitch private UDP echo listening on %s:%d", args.bind, args.port)

    try:
        while not stopping:
            try:
                payload, peer = sock.recvfrom(256)
            except socket.timeout:
                continue
            except OSError:
                if stopping:
                    break
                raise
            if not payload or len(payload) > 128:
                continue
            try:
                sock.sendto(payload, peer)
            except OSError as error:
                logging.warning("Could not echo datagram to %s: %s", peer, error)
    finally:
        sock.close()
        logging.info("DēGlitch private UDP echo stopped")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
