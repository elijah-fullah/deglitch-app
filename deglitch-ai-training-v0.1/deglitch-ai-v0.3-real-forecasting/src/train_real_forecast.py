#!/usr/bin/env python3
"""Train/evaluate next-window regressors using chronological validation.

The script deliberately refuses small datasets. It uses only the real,
time-ordered paired dataset produced by prepare_real_forecast_dataset.py.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
from pathlib import Path
from typing import Any

import joblib
import numpy as np
import pandas as pd
import sklearn
from sklearn.ensemble import HistGradientBoostingRegressor, RandomForestRegressor
from sklearn.impute import SimpleImputer
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import TimeSeriesSplit, cross_val_score
from sklearn.pipeline import Pipeline

from real_forecast import FEATURE_COLUMNS, TARGET_COLUMNS


def build_candidates(seed: int) -> dict[str, Pipeline]:
    return {
        "hist_gradient_boosting": Pipeline([
            ("imputer", SimpleImputer(strategy="median", add_indicator=True)),
            ("model", HistGradientBoostingRegressor(
                max_iter=160, learning_rate=0.05, max_leaf_nodes=15,
                l2_regularization=1.0, random_state=seed
            )),
        ]),
        "random_forest": Pipeline([
            ("imputer", SimpleImputer(strategy="median", add_indicator=True)),
            ("model", RandomForestRegressor(
                n_estimators=250, min_samples_leaf=3, max_features=0.8,
                random_state=seed, n_jobs=-1
            )),
        ]),
    }


def safe_metrics(y_true: np.ndarray, y_pred: np.ndarray) -> dict[str, float | None]:
    mae = float(mean_absolute_error(y_true, y_pred))
    rmse = float(math.sqrt(mean_squared_error(y_true, y_pred)))
    r2 = None if len(y_true) < 2 or np.allclose(y_true, y_true[0]) else float(r2_score(y_true, y_pred))
    return {"mae": mae, "rmse": rmse, "r2": r2}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=Path("data/real_telemetry/real_forecast_training.csv"))
    parser.add_argument("--output-dir", type=Path, default=Path("."))
    parser.add_argument("--min-pairs", type=int, default=100)
    parser.add_argument("--folds", type=int, default=5)
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()

    if not args.input.exists():
        raise SystemExit(f"Forecast dataset not found: {args.input}. Run prepare_real_forecast_dataset.py first.")

    frame = pd.read_csv(args.input)
    if frame.empty:
        raise SystemExit("No next-window pairs are available. Collect more real observation windows.")

    feature_names = [f"feature_{name}" for name in FEATURE_COLUMNS]
    missing = sorted(set(feature_names + list(TARGET_COLUMNS)) - set(frame.columns))
    if missing:
        raise SystemExit(f"Forecast dataset is missing columns: {', '.join(missing)}")

    available_pairs = len(frame)
    if available_pairs < args.min_pairs:
        raise SystemExit(
            f"Insufficient real data: {available_pairs} pairs available; {args.min_pairs} required. "
            "The pipeline will not train a model on a tiny time series. Continue collecting observations."
        )

    args.output_dir.mkdir(parents=True, exist_ok=True)
    (args.output_dir / "models").mkdir(parents=True, exist_ok=True)
    (args.output_dir / "reports").mkdir(parents=True, exist_ok=True)

    cv_rows: list[dict[str, Any]] = []
    summaries: dict[str, Any] = {
        "experiment": "deglitch_real_next_window_forecast_v0_3",
        "data_provenance": "real_observation rows only; no synthetic suitability labels",
        "created_with_scikit_learn": sklearn.__version__,
        "rows_available": available_pairs,
        "minimum_pairs_required": args.min_pairs,
        "validation": "chronological last-20-percent holdout; TimeSeriesSplit on earlier rows",
        "forecast_definition": "current observation window features predict the next observation window targets",
        "targets": {},
        "production_approved": False,
    }

    for target in TARGET_COLUMNS:
        subset = frame.copy()
        subset[target] = pd.to_numeric(subset[target], errors="coerce")
        subset = subset.dropna(subset=[target]).sort_values("target_window_end_utc").reset_index(drop=True)
        if len(subset) < args.min_pairs:
            summaries["targets"][target] = {
                "status": "insufficient_target_rows",
                "available_rows": len(subset),
                "required_rows": args.min_pairs,
            }
            continue

        X = subset[feature_names].apply(pd.to_numeric, errors="coerce")
        y = subset[target].astype(float).to_numpy()
        split_at = int(len(subset) * 0.8)
        if split_at < 40 or (len(subset) - split_at) < 20:
            summaries["targets"][target] = {"status": "insufficient_chronological_split", "available_rows": len(subset)}
            continue

        X_train, X_test = X.iloc[:split_at], X.iloc[split_at:]
        y_train, y_test = y[:split_at], y[split_at:]
        n_splits = min(args.folds, max(2, len(X_train) // 20))
        splitter = TimeSeriesSplit(n_splits=n_splits)
        candidates = build_candidates(args.seed)
        candidate_cv: list[tuple[float, str, Pipeline]] = []

        for name, estimator in candidates.items():
            scores = cross_val_score(
                estimator, X_train, y_train, cv=splitter,
                scoring="neg_mean_absolute_error", n_jobs=1
            )
            cv_mae = (-scores).astype(float)
            candidate_cv.append((float(cv_mae.mean()), name, estimator))
            cv_rows.append({
                "target": target,
                "model": name,
                "cv_folds": n_splits,
                "cv_mae_mean": float(cv_mae.mean()),
                "cv_mae_std": float(cv_mae.std()),
                "training_rows": len(X_train),
            })

        candidate_cv.sort(key=lambda item: item[0])
        best_cv_mae, best_name, best_model = candidate_cv[0]
        best_model.fit(X_train, y_train)
        predictions = best_model.predict(X_test)
        model_metrics = safe_metrics(y_test, predictions)

        # Persistence baseline: next window is predicted to equal the current
        # window's corresponding metric. This is a meaningful forecasting
        # baseline and must be beaten before claiming predictive value.
        baseline_feature = "feature_gateway_rtt_mean_ms" if target == "next_gateway_rtt_mean_ms" else "feature_gateway_packet_loss_pct"
        baseline_predictions = pd.to_numeric(X_test[baseline_feature], errors="coerce").to_numpy()
        valid_baseline = np.isfinite(baseline_predictions)
        baseline_metrics = safe_metrics(y_test[valid_baseline], baseline_predictions[valid_baseline]) if valid_baseline.any() else None

        artifact_name = f"real_next_window_{target}.joblib"
        artifact_path = args.output_dir / "models" / artifact_name
        joblib.dump(best_model, artifact_path)

        prediction_path = args.output_dir / "reports" / f"real_holdout_predictions_{target}.csv"
        pred_frame = subset.iloc[split_at:][[
            "source_observation_id", "target_observation_id",
            "source_window_end_utc", "target_window_end_utc",
            "profile_id", "endpoint_id", "gateway_probe_target", target
        ]].copy()
        pred_frame["model_prediction"] = predictions
        pred_frame["model_residual"] = y_test - predictions
        if baseline_predictions.size == len(y_test):
            pred_frame["persistence_prediction"] = baseline_predictions
        pred_frame.to_csv(prediction_path, index=False)

        summaries["targets"][target] = {
            "status": "trained_candidate_not_production_approved",
            "rows_for_target": len(subset),
            "training_rows": len(X_train),
            "holdout_rows": len(X_test),
            "selected_model_by_chronological_cv_mae": best_name,
            "cv_mae": best_cv_mae,
            "holdout_model_metrics": model_metrics,
            "holdout_persistence_baseline_metrics": baseline_metrics,
            "model_beats_persistence_on_mae": (
                baseline_metrics is not None and model_metrics["mae"] < baseline_metrics["mae"]
            ),
            "model_artifact": str(artifact_path),
            "holdout_predictions": str(prediction_path),
        }

    pd.DataFrame(cv_rows).to_csv(args.output_dir / "reports" / "real_forecast_model_comparison.csv", index=False)
    report_path = args.output_dir / "reports" / "real_forecast_training_v0_3.json"
    report_path.write_text(json.dumps(summaries, indent=2), encoding="utf-8")
    print(json.dumps(summaries, indent=2))
    print(f"Saved report: {report_path}")
    print("Important: candidate artifacts are experimental; production_approved remains false.")

    if not any(item.get("status", "").startswith("trained_candidate") for item in summaries["targets"].values()):
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
