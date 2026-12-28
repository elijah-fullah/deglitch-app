from __future__ import annotations

import argparse
from pathlib import Path

import joblib
import pandas as pd

from scoring_reference import MODEL_FEATURES


def rank_candidates(model_path: Path, candidates_path: Path) -> pd.DataFrame:
    candidates = pd.read_csv(candidates_path)
    required = set(MODEL_FEATURES + ["endpoint_id", "endpoint_available"])
    missing = sorted(required - set(candidates.columns))
    if missing:
        raise ValueError(f"Missing candidate fields: {missing}")

    # Availability is an eligibility gate, never something the model can override.
    availability = candidates["endpoint_available"].map(_parse_bool)
    eligible = candidates.loc[availability].copy()
    unavailable = candidates.loc[~availability].copy()

    result = candidates.copy()
    result["predicted_suitability_score"] = float("nan")
    result["rank"] = pd.Series([pd.NA] * len(result), dtype="Int64")
    result["status"] = "excluded_endpoint_unavailable"

    if not eligible.empty:
        model = joblib.load(model_path)
        eligible_scores = model.predict(eligible[MODEL_FEATURES]).clip(0, 100)
        eligible["predicted_suitability_score"] = eligible_scores
        eligible = eligible.sort_values("predicted_suitability_score", ascending=False)
        eligible["rank"] = range(1, len(eligible) + 1)
        for _, row in eligible.iterrows():
            mask = result["endpoint_id"] == row["endpoint_id"]
            result.loc[mask, "predicted_suitability_score"] = float(row["predicted_suitability_score"])
            result.loc[mask, "rank"] = int(row["rank"])
            result.loc[mask, "status"] = "ranked_prototype_only"

    # Put eligible ranked candidates first; keep excluded endpoints visible but last.
    # Sorting status alphabetically previously displayed unavailable candidates first,
    # which was confusing even though they correctly had no score and no rank.
    result["_status_order"] = result["status"].map({
        "ranked_prototype_only": 0,
        "excluded_endpoint_unavailable": 1,
    }).fillna(2)
    result = result.sort_values(["_status_order", "rank"], ascending=[True, True], na_position="last")
    return result.drop(columns=["_status_order"])


def _parse_bool(value: object) -> bool:
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)) and value in (0, 1):
        return bool(value)
    if isinstance(value, str):
        normalized = value.strip().lower()
        if normalized in {"true", "1", "yes", "available"}:
            return True
        if normalized in {"false", "0", "no", "unavailable"}:
            return False
    raise ValueError(f"Invalid endpoint_available value: {value!r}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", type=Path, default=Path("models/suitability_random_forest.joblib"))
    parser.add_argument("--input", type=Path, default=Path("data/synthetic_lab/candidate_servers_example.csv"))
    parser.add_argument("--output", type=Path, default=Path("reports/ranked_candidates_example.csv"))
    args = parser.parse_args()
    ranked = rank_candidates(args.model, args.input)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    ranked.to_csv(args.output, index=False)
    print(ranked[["endpoint_id", "predicted_suitability_score", "rank", "status"]].to_string(index=False))
    print("Reminder: demo candidates/scores are synthetic, not live DēGlitch endpoint status.")


if __name__ == "__main__":
    main()
