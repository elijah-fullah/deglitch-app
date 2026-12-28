#!/usr/bin/env python3
"""Prepare time-ordered next-window targets from real DēGlitch telemetry."""
from __future__ import annotations

import argparse
from pathlib import Path

from real_forecast import build_pairs, read_observations, write_json, write_pairs


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=Path("data/real_telemetry/real_connectivity_observations.csv"))
    parser.add_argument("--output", type=Path, default=Path("data/real_telemetry/real_forecast_training.csv"))
    parser.add_argument("--report", type=Path, default=Path("reports/real_forecast_readiness.json"))
    parser.add_argument("--max-gap-seconds", type=float, default=300.0,
                        help="Do not pair consecutive windows separated by more than this gap")
    args = parser.parse_args()

    observations = read_observations(args.input)
    pairs, report = build_pairs(observations, max_gap_seconds=args.max_gap_seconds)
    write_pairs(args.output, pairs)
    write_json(args.report, report)

    print("DēGlitch real forecast dataset preparation")
    print(f"Real observations accepted: {report['real_observations_accepted']}")
    print(f"Next-window pairs created: {report['paired_rows']}")
    print(f"Training readiness: {'PRELIMINARY READY' if report['training_ready'] else 'INSUFFICIENT DATA'}")
    print(report["training_readiness_note"])
    print(f"Saved forecast dataset: {args.output}")
    print(f"Saved readiness report: {args.report}")
    print("Targets: next-window gateway mean RTT and next-window gateway packet loss.")
    print("No synthetic suitability labels were created.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
