# DēGlitch AI Training — v0.2 evaluation upgrade

This is an incremental improvement to the v0.1 synthetic suitability experiment.
It does not replace the need for real DēGlitch observations and outcome labels.

## What v0.2 adds

- 5-fold cross-validation on the training partition.
- Comparison of a mean baseline, Random Forest, Extra Trees and HistGradientBoosting.
- One held-out test evaluation after model selection by cross-validation MAE.
- Raw-column permutation importance on held-out rows (more interpretable than one-hot tree impurity importance).
- Training/inference timing and SHA-256 model fingerprint.
- A report ordering fix: eligible ranked endpoints appear first; unavailable endpoints remain visible at the end with no score and no rank.
- A regression test that verifies unavailable endpoints cannot be scored or ranked.

## Run from this directory (Windows PowerShell)

```powershell
.\.venv\Scripts\python.exe -m pytest -q
.\.venv\Scripts\python.exe src/evaluate_models.py --input data/synthetic_lab/suitability_synthetic.csv --output-dir . --folds 5 --permutation-repeats 10
.\.venv\Scripts\python.exe src/rank_candidates.py --model models/suitability_random_forest.joblib --input data/synthetic_lab/candidate_servers_example.csv --output reports/ranked_candidates_example.csv
```

The evaluation script writes:

- `reports/model_comparison_cv.csv`
- `reports/permutation_importance_holdout.csv`
- `reports/heldout_predictions_v0_2.csv`
- `reports/model_comparison_v0_2.json`
- `models/suitability_<selected-model>_v0_2_synthetic.joblib`

For a quicker test before the full run, use `--max-rows 1500 --permutation-repeats 3`.

## Interpretation limits

All v0.1 sample training rows and the reference suitability target are synthetic. Cross-validation does not make synthetic data representative of real VPN conditions. The model is learning a simulator-defined score, not actual connection outcomes. The new selected model is retained as a separate candidate; v0.1's Random Forest is not overwritten. No candidate is approved for production.

The reported impurity feature importance from v0.1 is affected by the synthetic scoring formula and by correlation between `historical_quality_24h` and the current network variables used to construct it. v0.2 permutation importance shuffles each original input column on held-out records, but it is still an explanatory diagnostic on synthetic data, not causal evidence.
