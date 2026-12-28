from __future__ import annotations

import argparse
import json
from datetime import datetime, timezone
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder

from scoring_reference import CATEGORICAL_FEATURES, MODEL_FEATURES, NUMERIC_FEATURES, TARGET


def validate_training_frame(frame: pd.DataFrame) -> None:
    required = set(MODEL_FEATURES + [TARGET, "data_provenance"])
    missing = sorted(required - set(frame.columns))
    if missing:
        raise ValueError(f"Missing required columns: {missing}")
    if not frame["data_provenance"].astype(str).str.startswith("synthetic_").all():
        raise ValueError(
            "This trainer is intentionally limited to the synthetic prototype target. "
            "Create a separate reviewed trainer before using real outcome labels."
        )
    numeric = NUMERIC_FEATURES + [TARGET]
    if frame[numeric].isna().any().any():
        raise ValueError("Numeric features/target contain nulls; resolve them explicitly first.")
    if not frame["activity"].isin([
        "Gaming", "Video Call", "Streaming", "Studying", "Development", "Browsing", "Travel"
    ]).all():
        raise ValueError("Unknown activity value detected.")
    if not frame[TARGET].between(0, 100).all():
        raise ValueError("Synthetic target must be between 0 and 100.")


def train(input_path: Path, output_dir: Path, seed: int = 42) -> dict:
    frame = pd.read_csv(input_path)
    validate_training_frame(frame)

    X = frame[MODEL_FEATURES]
    y = frame[TARGET]
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.20, random_state=seed
    )

    preprocessing = ColumnTransformer(
        transformers=[
            ("numeric", "passthrough", NUMERIC_FEATURES),
            ("activity", OneHotEncoder(handle_unknown="ignore"), CATEGORICAL_FEATURES),
        ],
        remainder="drop",
    )
    model = RandomForestRegressor(
        n_estimators=120,
        max_depth=12,
        min_samples_leaf=4,
        max_features=0.9,
        n_jobs=-1,
        random_state=seed,
    )
    pipeline = Pipeline([
        ("preprocess", preprocessing),
        ("model", model),
    ])
    pipeline.fit(X_train, y_train)
    predictions = np.clip(pipeline.predict(X_test), 0, 100)

    metrics = {
        "experiment": "activity_aware_suitability_synthetic_smoke_test",
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "rows_total": int(len(frame)),
        "rows_train": int(len(X_train)),
        "rows_test": int(len(X_test)),
        "features": MODEL_FEATURES,
        "target": TARGET,
        "model": "RandomForestRegressor(n_estimators=120,max_depth=12,min_samples_leaf=4)",
        "metrics": {
            "mae_score_points": float(mean_absolute_error(y_test, predictions)),
            "rmse_score_points": float(np.sqrt(mean_squared_error(y_test, predictions))),
            "r2": float(r2_score(y_test, predictions)),
        },
        "provenance": "synthetic simulator output; no live DēGlitch telemetry",
        "interpretation": "Pipeline smoke-test only. Metrics measure approximation of the synthetic reference scoring function, not real connection quality or production recommendation accuracy.",
        "production_approval": False,
    }

    output_dir.mkdir(parents=True, exist_ok=True)
    model_path = output_dir / "suitability_random_forest.joblib"
    metrics_path = output_dir.parent / "reports" / "training_metrics.json"
    metadata_path = output_dir.parent / "reports" / "model_metadata.json"
    metrics_path.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(pipeline, model_path)
    metrics_path.write_text(json.dumps(metrics, indent=2), encoding="utf-8")
    metadata_path.write_text(json.dumps({
        "model_name": "DēGlitch Activity-Aware Suitability Prototype",
        "model_version": "0.1.0-synthetic",
        "artifact": model_path.name,
        "sha256": __import__("hashlib").sha256(model_path.read_bytes()).hexdigest(),
        "features": MODEL_FEATURES,
        "target": TARGET,
        "training_data": input_path.as_posix(),
        "training_data_provenance": "synthetic only",
        "production_approved": False,
        "notes": "Retrain and re-evaluate on consent-approved real endpoint outcome data before any production use."
    }, indent=2), encoding="utf-8")

    # Persist a small held-out example set and predictions for review.
    preview = X_test.head(20).copy()
    preview["reference_synthetic_score"] = y_test.head(20).to_numpy()
    preview["model_predicted_score"] = predictions[:20]
    preview_path = output_dir.parent / "reports" / "heldout_prediction_preview.csv"
    preview.to_csv(preview_path, index=False)

    print(json.dumps(metrics, indent=2))
    print(f"Saved model: {model_path}")
    return metrics


def main() -> None:
    parser = argparse.ArgumentParser(description="Train the DēGlitch synthetic suitability prototype.")
    parser.add_argument("--input", type=Path, default=Path("data/synthetic_lab/suitability_synthetic.csv"))
    parser.add_argument("--output-dir", type=Path, default=Path("models"))
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    train(args.input, args.output_dir, args.seed)


if __name__ == "__main__":
    main()
