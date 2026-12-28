# DēGlitch Cloud API Deployment Overlay

This is a deployment overlay. Build context is the DēGlitch AI training project root and must include `deployment_bundle/` and the existing root `api/` files. It deliberately maps Caddy HTTPS to host port **8443** (not 443) to avoid the existing OpenVPN listener. HTTP port 80 is published for ACME HTTP validation.


## Required files in project root
- `deployment_bundle/requirements_api.txt`
- `deployment_bundle/api/` (existing API modules)
- `deployment_bundle/models/` (two forecast model artifacts)
- `deployment_bundle/reports/real_forecast_training_v0_3.json`
- `api/ai_assistant.py`, `api/ai_scope.py`, `api/network_context.py`
- this folder, named `deglitch_cloud_deployment_fixed/`

## Before starting
Do not use the VPN gateway server's existing port 443. This overlay exposes Caddy on 80 and 8443. TLS certificate automation requires a public DNS name pointing to the server; using a bare IP is not guaranteed to obtain a publicly trusted certificate. For production, set DOMAIN to a DNS hostname that resolves to the Droplet. API listens privately inside Docker.

Create `.env`, `secrets/firebase-service-account.json`, and `secrets/gateway-agent-secrets.json` locally on the server. Never commit or publish secret files. Gateway secret JSON must match the format expected by `api/gateway_health.py`.

This overlay does **not** yet make gateway nonce replay state Redis-backed; avoid multiple API replicas/workers. Forecast models are experimental. AI assistant is currently rule-based/context-aware, not an LLM and has no live web retrieval.
