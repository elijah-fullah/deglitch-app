from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
import pandas as pd

from scoring_reference import ACTIVITIES, TARGET, reference_suitability_score


def generate_synthetic_data(rows: int = 12000, seed: int = 42) -> pd.DataFrame:
    if rows < 100:
        raise ValueError("Generate at least 100 rows for a meaningful smoke test.")
    rng = np.random.default_rng(seed)

    # Broad synthetic ranges are intentionally varied. These distributions are
    # simulator assumptions, not measured DēGlitch network distributions.
    activity = rng.choice(ACTIVITIES, size=rows, p=[.18, .14, .16, .12, .12, .18, .10])
    latency = np.clip(rng.lognormal(mean=4.45, sigma=.78, size=rows), 8, 1200)
    loss = np.clip(rng.beta(1.15, 12.0, size=rows) * 18.0, 0, 18)
    jitter = np.clip(rng.gamma(shape=1.7, scale=11.0, size=rows), .2, 220)
    load = np.clip(rng.beta(2.0, 2.8, size=rows) * 100, 2, 99.5)
    bandwidth = np.clip(rng.lognormal(mean=3.25, sigma=.95, size=rows), .4, 950)

    # Simulated historical quality is loosely correlated with conditions but
    # includes independent variation. It is a past-only feature by definition.
    history_raw = (
        92
        - 0.055 * latency
        - 1.8 * loss
        - 0.13 * jitter
        - 0.22 * load
        + 13 * np.log1p(bandwidth) / np.log(951)
        + rng.normal(0, 12, size=rows)
    )
    history = np.clip(history_raw, 5, 99)

    frame = pd.DataFrame({
        "latency_ms": latency,
        "packet_loss_pct": loss,
        "jitter_ms": jitter,
        "server_load_pct": load,
        "available_bandwidth_mbps": bandwidth,
        "historical_quality_24h": history,
        "activity": activity,
    })
    reference = reference_suitability_score(frame)
    noise = rng.normal(0, 2.0, size=rows)
    frame[TARGET] = np.clip(reference + noise, 0, 100)
    frame.insert(0, "fixture_id", [f"SYN-{i:06d}" for i in range(rows)])
    frame.insert(1, "data_provenance", "synthetic_simulator_not_live_telemetry")
    return frame


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate synthetic DēGlitch lab data.")
    parser.add_argument("--rows", type=int, default=12000)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--output", type=Path, default=Path("data/synthetic_lab/suitability_synthetic.csv"))
    args = parser.parse_args()
    data = generate_synthetic_data(args.rows, args.seed)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    data.to_csv(args.output, index=False)
    print(f"Saved {len(data):,} synthetic rows to {args.output}")
    print("WARNING: synthetic pipeline smoke-test data only; not production evidence.")


if __name__ == "__main__":
    main()
