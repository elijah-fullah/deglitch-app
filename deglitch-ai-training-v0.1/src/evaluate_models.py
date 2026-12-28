"""Compare DēGlitch suitability regressors on the synthetic lab fixture.

This experiment is strictly a synthetic-pipeline evaluation. It does not
measure real VPN performance and cannot approve a model for production.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import time
from datetime import datetime, timezone
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import sklearn
from sklearn.compose import ColumnTransformer
from sklearn.dummy import DummyRegressor
from sklearn.ensemble import ExtraTreesRegressor, HistGradientBoostingRegressor, RandomForestRegressor
from sklearn.inspection import permutation_importance
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import KFold, cross_validate, train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder

from scoring_reference import CATEGORICAL_FEATURES, MODEL_FEATURES, NUMERIC_FEATURES, TARGET
from train_suitability import validate_training_frame


def make_preprocessor() -> ColumnTransformer:
    return ColumnTransformer(
        transformers=[
            ("numeric", "passthrough", NUMERIC_FEATURES),
            ("activity", OneHotEncoder(handle_unknown="ignore"), CATEGORICAL_FEATURES),
        ],
        remainder="drop",
    )


def build_candidates(seed: int) -> dict[str, object]:
    """Return small, CPU-friendly tree models plus a naive reference."""
    return {
        "dummy_mean": DummyRegressor(strategy="mean"),
        "random_forest": RandomForestRegressor(
            n_estimators=120,
            max_depth=12,
            min_samples_leaf=4,
            max_features=0.9,
            n_jobs=-1,
            random_state=seed,
        ),
        "extra_trees": ExtraTreesRegressor(
            n_estimators=160,
            max_depth=12,
            min_samples_leaf=4,
            max_features=0.9,
            n_jobs=-1,
            random_state=seed,
        ),
        "hist_gradient_boosting": HistGradientBoostingRegressor(
            max_iter=160,
            learning_rate=0.08,
            max_leaf_nodes=31,
            l2_regularization=1.0,
            early_stopping=True,
            random_state=seed,
        ),
    }


def regression_metrics(actual: pd.Series | np.ndarray, predicted: np.ndarray) -> dict[str, float]:
    return {
        "mae_score_points": float(mean_absolute_error(actual, predicted)),
        "rmse_score_points": float(np.sqrt(mean_squared_error(actual, predicted))),
        "r2": float(r2_score(actual, predicted)),
    }


def evaluate(
    input_path: Path,
    output_dir: Path,
    seed: int = 42,
    folds: int = 5,
    permutation_repeats: int = 10,
    max_rows: int | None = None,
) -> dict:
    frame = pd.read_csv(input_path)
    if max_rows is not None:
        if max_rows < 300:
            raise ValueError("--max-rows must be at least 300 for this comparison.")
        frame = frame.sample(n=min(max_rows, len(frame)), random_state=seed).reset_index(drop=True)

    validate_training_frame(frame)
    X = frame[MODEL_FEATURES].copy()
    y = frame[TARGET].copy()

    if folds < 3:
        raise ValueError("Use at least 3 cross-validation folds.")

    # Hold out a test partition before model selection. CV operates only on the
    # training partition; the holdout is used once for final comparisons.
    X_train, X_test, y_train, y_test = train_test_split(
        X,
        y,
        test_size=0.20,
        random_state=seed,
        stratify=frame["activity"],
    )

    cv = KFold(n_splits=folds, shuffle=True, random_state=seed)
    scoring = {
        "mae": "neg_mean_absolute_error",
        "rmse": "neg_root_mean_squared_error",
        "r2": "r2",
    }
    candidate_models = build_candidates(seed)
    cv_results: dict[str, dict] = {}
    fitted_training_pipelines: dict[str, Pipeline] = {}

    started = time.perf_counter()
    for name, estimator in candidate_models.items():
        pipeline = Pipeline([
            ("preprocess", make_preprocessor()),
            ("model", estimator),
        ])
        result = cross_validate(
            pipeline,
            X_train,
            y_train,
            cv=cv,
            scoring=scoring,
            return_train_score=False,
            n_jobs=1,
            error_score="raise",
        )
        cv_results[name] = {
            "mae_mean": float(-result["test_mae"].mean()),
            "mae_std": float(result["test_mae"].std(ddof=1)),
            "rmse_mean": float(-result["test_rmse"].mean()),
            "rmse_std": float(result["test_rmse"].std(ddof=1)),
            "r2_mean": float(result["test_r2"].mean()),
            "r2_std": float(result["test_r2"].std(ddof=1)),
            "fit_time_mean_seconds": float(result["fit_time"].mean()),
        }
        fitted_training_pipelines[name] = pipeline

    # The naive mean predictor is a comparator, not a production candidate.
    selectable = {k: v for k, v in cv_results.items() if k != "dummy_mean"}
    selected_name = min(selectable, key=lambda name: selectable[name]["mae_mean"])

    selected_pipeline = fitted_training_pipelines[selected_name]
    fit_started = time.perf_counter()
    selected_pipeline.fit(X_train, y_train)
    final_fit_seconds = time.perf_counter() - fit_started

    predict_started = time.perf_counter()
    test_predictions = np.clip(selected_pipeline.predict(X_test), 0, 100)
    prediction_seconds = time.perf_counter() - predict_started
    holdout_metrics = regression_metrics(y_test, test_predictions)

    # Permute raw columns before preprocessing so the importance is reported
    # at the interpretable source-feature level (e.g. one 'activity' value).
    permutation = permutation_importance(
        selected_pipeline,
        X_test,
        y_test,
        scoring="neg_mean_absolute_error",
        n_repeats=permutation_repeats,
        random_state=seed,
        n_jobs=1,
    )
    permutation_frame = pd.DataFrame({
        "feature": MODEL_FEATURES,
        "mae_increase_mean": permutation.importances_mean,
        "mae_increase_std": permutation.importances_std,
    }).sort_values("mae_increase_mean", ascending=False)

    output_dir.mkdir(parents=True, exist_ok=True)
    reports_dir = output_dir / "reports"
    models_dir = output_dir / "models"
    reports_dir.mkdir(parents=True, exist_ok=True)
    models_dir.mkdir(parents=True, exist_ok=True)

    model_path = models_dir / f"suitability_{selected_name}_v0_2_synthetic.joblib"
    joblib.dump(selected_pipeline, model_path)
    model_sha256 = hashlib.sha256(model_path.read_bytes()).hexdigest()

    cv_table = pd.DataFrame([
        {"model": model_name, **metrics}
        for model_name, metrics in cv_results.items()
    ]).sort_values("mae_mean")
    cv_table.to_csv(reports_dir / "model_comparison_cv.csv", index=False)
    permutation_frame.to_csv(reports_dir / "permutation_importance_holdout.csv", index=False)

    holdout_preview = X_test.head(50).copy()
    holdout_preview["reference_synthetic_score"] = y_test.head(50).to_numpy()
    holdout_preview["model_predicted_score"] = test_predictions[:50]
    holdout_preview.to_csv(reports_dir / "heldout_predictions_v0_2.csv", index=False)

    report = {
        "experiment": "activity_aware_suitability_model_comparison_synthetic_v0_2",
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "provenance": "synthetic simulator only; no live DēGlitch telemetry",
        "production_approved": False,
        "python_sklearn_version": sklearn.__version__,
        "rows_total": int(len(frame)),
        "rows_train": int(len(X_train)),
        "rows_holdout": int(len(X_test)),
        "cross_validation_folds": folds,
        "features": MODEL_FEATURES,
        "target": TARGET,
        "cross_validation": cv_results,
        "selected_model_by_cv_mae": selected_name,
        "holdout_metrics": holdout_metrics,
        "final_fit_seconds": float(final_fit_seconds),
        "holdout_prediction_seconds_total": float(prediction_seconds),
        "holdout_prediction_ms_per_row": float(prediction_seconds / max(1, len(X_test)) * 1000),
        "permutation_importance": permutation_frame.to_dict(orient="records"),
        "model_artifact": model_path.name,
        "model_sha256": model_sha256,
        "elapsed_seconds": float(time.perf_counter() - started),
        "interpretation": (
            "Synthetic engineering comparison only. Cross-validation and holdout metrics measure "
            "approximation of the synthetic reference scoring function. They are not real VPN "
            "quality prediction metrics and do not establish production suitability."
        ),
    }
    (reports_dir / "model_comparison_v0_2.json").write_text(
        json.dumps(report, indent=2), encoding="utf-8"
    )

    print("\nCROSS-VALIDATION COMPARISON (lower MAE/RMSE is better)")
    print(cv_table.to_string(index=False, float_format=lambda value: f"{value:.4f}"))
    print(f"\nSelected by CV MAE: {selected_name}")
    print("Held-out metrics:", json.dumps(holdout_metrics, indent=2))
    print("\nPERMUTATION IMPORTANCE (held-out; increase in MAE when shuffled)")
    print(permutation_frame.to_string(index=False, float_format=lambda value: f"{value:.5f}"))
    print(f"\nSaved candidate model: {model_path}")
    print("WARNING: synthetic experiment only; production approval remains false.")
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description="Compare DēGlitch suitability models on synthetic lab data.")
    parser.add_argument("--input", type=Path, default=Path("data/synthetic_lab/suitability_synthetic.csv"))
    parser.add_argument("--output-dir", type=Path, default=Path("."))
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--folds", type=int, default=5)
    parser.add_argument("--permutation-repeats", type=int, default=10)
    parser.add_argument("--max-rows", type=int, default=None, help="Optional smaller sample for a quick smoke test.")
    args = parser.parse_args()
    evaluate(args.input, args.output_dir, args.seed, args.folds, args.permutation_repeats, args.max_rows)


if __name__ == "__main__":
    main()
