# DēGlitch AI v0.3 — Real connectivity forecasting

This patch adds a cautious, time-ordered forecasting workflow to the existing
`deglitch-ai-training-v0.1` project. It does **not** reuse the synthetic
suitability target or the v0.1/v0.2 suitability models.

## What this version does

1. Reads only rows marked `data_class=real_observation` from the live telemetry
   observations file.
2. Groups rows by endpoint/profile/interface/gateway and a session boundary.
   When `session_id` is absent, it uses `capture_id` so separate capture runs
   cannot accidentally be paired across unknown connection lifecycles.
3. Uses measurements from observation window `t` as input features.
4. Uses measurements from the immediately following observation window `t+1`
   as targets:
   - `next_gateway_rtt_mean_ms`
   - `next_gateway_packet_loss_pct`
5. Does not pair windows separated by more than five minutes by default.
6. Produces a readiness report and refuses to train with fewer than 100 pairs
   per target by default.
7. Evaluates models with chronological holdout and `TimeSeriesSplit`, and
   compares them with a persistence baseline (predict next window equals the
   current window).

## Install

Extract the ZIP into the existing `deglitch-ai-training-v0.1` directory. It will
create a nested folder named `deglitch-ai-v0.3-real-forecasting`. Copy the patch
files into the existing project using the PowerShell block below. Do not
overwrite `.venv` or remove previous model artifacts.

```powershell
$patch = Join-Path $PWD "deglitch-ai-v0.3-real-forecasting"
if (-not (Test-Path $patch)) { throw "v0.3 patch folder not found: $patch" }
Copy-Item (Join-Path $patch "src\*") -Destination .\src\ -Recurse -Force
Copy-Item (Join-Path $patch "tests\*") -Destination .\tests\ -Recurse -Force
Copy-Item (Join-Path $patch "README_v0.3_real_forecasting.md") -Destination .\ -Force
Copy-Item (Join-Path $patch "requirements_v0.3.txt") -Destination .\ -Force
```

## Run tests

```powershell
.\.venv\Scripts\python.exe -m pytest -q tests\test_real_forecast.py
```

Expected: 7 passed.

## Prepare the time-ordered dataset

From the AI project root:

```powershell
.\.venv\Scripts\python.exe src\prepare_real_forecast_dataset.py
```

Outputs:

- `data/real_telemetry/real_forecast_training.csv`
- `reports/real_forecast_readiness.json`

The ten-window experiment discussed so far should create at most nine
next-window pairs (assuming timestamps are ordered and windows are within the
configured gap and same capture/session). That is deliberately insufficient
for model training.


## Session continuity for future captures

The live collector supports `--session-id`. For repeated capture commands while
the same VPN tunnel remains continuously connected, supply the same laboratory
session label to each command. Example:

```powershell
.\.venv\Scripts\python.exe src\collect_live_telemetry.py --interface "Singapore-01" --source-ip "10.66.0.6" --gateway "10.66.0.1" --profile-id "Singapore-01" --session-id "lab-sg01-20261117-a" --activity unknown --windows 10 --interval-seconds 60 --ping-count 20 --dns-count 5
```

Use a new session label after the tunnel disconnects, reconnects, or changes to
a different profile/path. This manual label is only an experiment grouping ID;
it is not a WireGuard key, peer identifier or proof of server identity. The
first ten-window capture from the earlier run has no `session_id`, so it remains
segmented by its `capture_id` and will not be silently joined to later captures.

## Train only after enough observations have been collected

```powershell
.\.venv\Scripts\python.exe src\train_real_forecast.py --min-pairs 100 --folds 5
```

The script refuses to train when fewer than 100 paired rows are present for a
target. This threshold is only a preliminary experimental minimum, not a claim
of sufficient production data. More time periods, network conditions and
independent VPN gateways are needed to assess generalisation.

Outputs when training is permitted:

- `models/real_next_window_next_gateway_rtt_mean_ms.joblib`
- `models/real_next_window_next_gateway_packet_loss_pct.joblib`
- `reports/real_forecast_model_comparison.csv`
- `reports/real_forecast_training_v0_3.json`
- `reports/real_holdout_predictions_*.csv`

The pipeline compares HistGradientBoosting and Random Forest using chronological
cross-validation, evaluates the final 20% as a time-ordered holdout, and compares
against a persistence baseline. A trained candidate that fails to beat the
baseline remains an experimental candidate and is not production-approved.

## Data limitations to keep in mind

- `profile_id` identifies the client profile. It is not an independent VPN
  endpoint identifier.
- The observations captured so far use one Singapore-01 client profile and
  one gateway probe address (`10.66.0.1`). They do not establish performance
  generalisation to other gateways.
- `session_id` and `endpoint_id` were blank in the initial client capture. The
  data preparation report calls this out. Without a session ID, rows are paired
  only within the same capture ID, profile, interface and gateway target.
- The collector's `gateway_mean_abs_successive_rtt_delta_ms` is an RTT variation
  proxy, not an RFC 3550 jitter measurement.
- ICMP probe loss is not the same as application packet loss.
- The collector does not measure server CPU, server memory or available
  bandwidth. Those remain unavailable until real server-side instrumentation
  is connected.
- Activity is left out of model features until a declared activity label is
  reliably captured. Do not infer activity from payloads or browsing history.
- The model predicts the next observed measurement window, not arbitrary
  long-range future performance.
- No model from this patch is approved for production or automatic VPN control.

## Tests

```powershell
.\.venv\Scripts\python.exe -m pytest -q tests\test_real_forecast.py
```
