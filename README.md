# DēGlitch Cloud AI Assistant Integration Patch

This patch connects the existing Flutter AI Assistance screen to the already deployed
DēGlitch cloud API. It also protects the assistant endpoint with Firebase ID-token
verification and preserves the working Caddy/OpenVPN port arrangement.

## What this changes

### Flutter
- Adds `lib/services/ai_assistant_service.dart`.
- Reads the API base URL dynamically from the existing Firestore document
  `app_config/service_endpoints`, field `forecast_api_base_url`.
- Sends each chat request to `POST /v1/ai/assistant` with the currently signed-in
  Firebase user's Bearer ID token.
- Collects a short, foreground Android measurement window for DNS, TCP and HTTPS.
- Includes the current WireGuard tunnel state, active profile/gateway, available
  traffic counters, and the user's saved connectivity activity preference.
- Changes the chat send order so ordinary chat and connectivity questions go to the
  cloud callback instead of being answered first by a local rule/prototype.
- Removes the static prototype reply fallback. A missing cloud callback now shows
  an explicit configuration error rather than pretending a local response came
  from the cloud assistant.

### API
- Requires a valid Firebase ID token for `/v1/ai/assistant`.
- Adds the Android DNS success rate, TCP success, and HTTPS status observations to
  the structured network context.
- Includes WireGuard received/sent byte counters when available.
- Gives bounded next-step advice from actual probe outcomes.

### Deployment
- Keeps Caddy listening on container port 443 and publishes host port 8443 to it.
- Keeps host TCP 443 available for the existing OpenVPN service.
- Copies the current Firebase authentication module into the API container.

## Apply to the Windows Flutter/API project

Extract this ZIP into the DēGlitch project root and allow it to merge/replace the
included `lib`, `api`, and `deglitch_cloud_deployment_fixed` files. Do not replace
or delete `.env`, `secrets`, Firebase service-account files, model artifacts,
training reports, or the existing `deployment_bundle`.

The Firestore endpoint configuration should remain:

`app_config/service_endpoints.forecast_api_base_url`
`https://deglitch-api.duckdns.org:8443`

The existing `enabled` field must remain `true`.

## Apply to the existing server staging directory

The server staging directory is `/opt/deglitch-ai/staging`. Extract/overwrite the
`api/` and `deglitch_cloud_deployment_fixed/` folders there, but preserve:
- `deglitch_cloud_deployment_fixed/.env`
- `deglitch_cloud_deployment_fixed/secrets/`
- `deployment_bundle/models/`
- `deployment_bundle/reports/`
- `deployment_bundle/requirements_api.txt`

Then rebuild only the API service from the existing Compose directory. Caddy and
Redis do not need to be rebuilt for the assistant code change. Do not change the
VPN ports or OpenVPN/WireGuard services.

## Actual telemetry limits

The Android app currently measures DNS response time/success, TCP connection
success/time, and HTTPS response status/time. It can also read the native
WireGuard state/profile and cumulative byte counters. It does **not** currently
measure gateway RTT, packet loss, jitter, signal strength, throughput, or a
historical telemetry series. Those fields are omitted rather than fabricated.
`telemetry_history` is currently empty.

## Important AI capability distinction

The deployed assistant endpoint is currently a domain-limited, rule-based
network-context analyzer. Its own response advertises
`language_model_reasoning: false` and `live_internet_retrieval: false`. This patch
makes the real authenticated cloud request dynamic and evidence-aware; it does
not silently claim that a generative language model or live web retrieval has
been integrated. The forecast models also remain experimental and are not
approved for automatic VPN switching.

## OpenAPI inspection note

The slash-containing OpenAPI path key should be read through PowerShell's
`PSObject.Properties` collection (or parse the document as a hashtable). Accessing
`$openApi.paths['/v1/ai/assistant']` on the normal `Invoke-RestMethod` object can
return null even when the path exists. The cloud entrypoint already mounts the
assistant router with `app.include_router(ai_router)`.
