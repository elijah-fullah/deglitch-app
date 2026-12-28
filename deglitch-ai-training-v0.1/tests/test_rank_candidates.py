from pathlib import Path
import sys

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

import rank_candidates as rank_module


class FixedPredictionModel:
    def predict(self, frame):
        # The supplied rows are eligible A and B. B should rank above A.
        return np.array([72.0, 84.0])[: len(frame)]


def test_unavailable_endpoint_is_never_scored_or_ranked_and_appears_last(tmp_path, monkeypatch):
    candidates = pd.DataFrame([
        {
            "endpoint_id": "SIM-D", "endpoint_available": False,
            "latency_ms": 10, "packet_loss_pct": 0.0, "jitter_ms": 1,
            "server_load_pct": 10, "available_bandwidth_mbps": 500,
            "historical_quality_24h": 99, "activity": "Gaming",
        },
        {
            "endpoint_id": "SIM-A", "endpoint_available": True,
            "latency_ms": 50, "packet_loss_pct": 0.2, "jitter_ms": 5,
            "server_load_pct": 30, "available_bandwidth_mbps": 100,
            "historical_quality_24h": 80, "activity": "Gaming",
        },
        {
            "endpoint_id": "SIM-B", "endpoint_available": True,
            "latency_ms": 70, "packet_loss_pct": 0.1, "jitter_ms": 8,
            "server_load_pct": 20, "available_bandwidth_mbps": 180,
            "historical_quality_24h": 90, "activity": "Gaming",
        },
    ])
    candidates_path = tmp_path / "candidates.csv"
    candidates.to_csv(candidates_path, index=False)
    monkeypatch.setattr(rank_module.joblib, "load", lambda _: FixedPredictionModel())

    result = rank_module.rank_candidates(tmp_path / "unused.joblib", candidates_path)

    assert result["endpoint_id"].tolist() == ["SIM-B", "SIM-A", "SIM-D"]
    unavailable = result.loc[result["endpoint_id"] == "SIM-D"].iloc[0]
    assert unavailable["status"] == "excluded_endpoint_unavailable"
    assert pd.isna(unavailable["predicted_suitability_score"])
    assert pd.isna(unavailable["rank"])
    assert result.loc[result["endpoint_id"] == "SIM-B", "rank"].iloc[0] == 1
    assert result.loc[result["endpoint_id"] == "SIM-A", "rank"].iloc[0] == 2
