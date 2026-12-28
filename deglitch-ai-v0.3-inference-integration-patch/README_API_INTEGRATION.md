# DēGlitch AI v0.3 — inference API + Flutter transport patch

This patch adds a **development inference API** for the two real next-window
forecast models and a small Dart HTTP client.

It does not add mobile telemetry collection, automatic VPN switching, or a
conversational LLM. It deliberately keeps the existing model status
`production_approved: false`.

## 1. Files included

- `api/main.py` — FastAPI inference service.
- `requirements_api.txt` — runtime dependencies, including the exact
  scikit-learn version recorded by the training report.
- `flutter/lib/services/ai_forecast_service.dart` — Flutter HTTP client using
  `dart:io`; no new pubspec dependency is required.
- `tests/test_api_contract.py` — request-schema contract checks.

## 2. Install the API files

Extract the patch into the existing `deglitch-ai-training-v0.1` project root,
so that `api/`, `tests/`, `models/`, and `reports/` are sibling directories.

The two required model files must exist:

- `models/real_next_window_next_gateway_rtt_mean_ms.joblib`
- `models/real_next_window_next_gateway_packet_loss_pct.joblib`

The matching training report must exist at:

- `reports/real_forecast_training_v0_3.json`

## 3. Install backend dependencies (Windows PowerShell)

Run from the AI project root:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements_api.txt
```

The API checks that the runtime scikit-learn version matches the version in
`real_forecast_training_v0_3.json` before loading the artifacts. The report
provided with this project says `1.9.1`.

## 4. Start the API

In the same PowerShell window:

```powershell
$env:DEGLITCH_API_KEY = "replace-with-a-long-random-development-key"
.\.venv\Scripts\python.exe -m uvicorn api.main:app --host 0.0.0.0 --port 8765
```

Keep this process running.

Check health from a second PowerShell window:

```powershell
Invoke-RestMethod -Uri "http://127.0.0.1:8765/health"
```

Expected values include `status = ready`, `models_loaded = True`, and
`production_approved = False`.

## 5. Replay one genuine training row as an API smoke test

This checks model loading, the feature schema, API authentication and inference.
It is a **historical telemetry replay**, not a live phone measurement.

Run from the AI project root in a second PowerShell window. Set the same
development key in that window:

```powershell
$env:DEGLITCH_API_KEY = "replace-with-a-long-random-development-key"
$row = Import-Csv .\data\real_telemetry\real_forecast_training.csv |
    Select-Object -First 1

$featureNames = @(
    "feature_gateway_rtt_mean_ms",
    "feature_gateway_rtt_p95_ms",
    "feature_gateway_packet_loss_pct",
    "feature_gateway_mean_abs_successive_rtt_delta_ms",
    "feature_dns_rtt_mean_ms",
    "feature_dns_success_rate",
    "feature_tcp_connect_success_numeric",
    "feature_tcp_connect_ms",
    "feature_https_status_code_numeric",
    "feature_https_total_ms",
    "feature_interface_rx_bytes_delta",
    "feature_interface_tx_bytes_delta",
    "feature_interface_rx_packets_delta",
    "feature_interface_tx_packets_delta"
)

$features = @{}
foreach ($name in $featureNames) {
    $raw = $row.$name
    $features[$name] = if ([string]::IsNullOrWhiteSpace($raw)) {
        $null
    } else {
        [double]$raw
    }
}

$body = @{
    profile_id = $row.profile_id
    observed_window_end_utc = $row.source_window_end_utc
    features = $features
} | ConvertTo-Json -Depth 5

Invoke-RestMethod `
    -Uri "http://127.0.0.1:8765/v1/forecast/next-window" `
    -Method Post `
    -Headers @{ "X-API-Key" = $env:DEGLITCH_API_KEY } `
    -ContentType "application/json" `
    -Body $body | ConvertTo-Json -Depth 8
```

The response should contain two numeric values under `predictions`:
`next_gateway_rtt_mean_ms` and `next_gateway_packet_loss_pct`.

## 6. Add the Dart service to Flutter

Copy:

`flutter/lib/services/ai_forecast_service.dart`

to:

`de_glitch/lib/services/ai_forecast_service.dart`

No new `pubspec.yaml` dependency is required because this service uses
`dart:io` and `dart:convert`.

Create the service with the API address reachable from the device:

```dart
final forecastService = AiForecastService(
  baseUri: Uri.parse('http://YOUR_DEVELOPMENT_PC_LAN_IP:8765'),
  apiKey: 'YOUR_DEVELOPMENT_API_KEY',
);
```

Use `http://127.0.0.1:8765` only when the Flutter app and API run on the same
host process environment. For an Android emulator, the host machine is usually
reached through `10.0.2.2`; for a physical Android device, use the development
PC's LAN IPv4 address and ensure both devices are on the same trusted network.

Android may block cleartext HTTP in a normal app configuration. For a
development-only LAN test, configure cleartext traffic only in the debug
manifest/network-security configuration. Do not enable cleartext traffic for
production. Prefer HTTPS for a deployed API.

## 7. Important telemetry compatibility rules

The model expects the 14 fields listed in `api/main.py`. The trained pipeline
can impute missing fields, and the API reports exactly how many of the 14 were
provided.

Do not:
- substitute HTTPS duration for gateway RTT;
- treat ICMP probe loss as application packet loss;
- invent packet counters from byte counters;
- send synthetic suitability scores as real telemetry;
- interpret the next-window forecast as a long-range prediction.

The supplied Android Home implementation currently exposes WireGuard byte
counters and a fallback HTTPS reachability check. That is not yet the complete
14-feature collector used for training. A live phone prediction should wait
until the app collects compatible measurements or the model is retrained for
a mobile-specific measurement schema.

The API is for a controlled development test only. The API key is a lab
credential, not a production authorization design. Do not ship a permanent
shared API key inside a public APK/IPA.
