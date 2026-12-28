# A1 cloud inference architecture

## Request flow

1. Flutter collects the user's message and only the permitted context/telemetry needed for that message.
2. Flutter calls the existing public DēGlitch API over HTTPS and supplies its Firebase ID token.
3. DigitalOcean FastAPI validates token signature, issuer, audience, expiry and revocation; checks account state and authorization; applies per-user quotas and request limits.
4. The API constructs a minimized, schema-validated inference payload. It does not forward Firebase tokens, WireGuard secrets, raw tunnel configuration, browsing destinations or packet payloads.
5. The API calls the DēGlitch A1 inference service over HTTPS using a separate server-to-server authentication credential/signature. This secret is never shipped to Flutter.
6. The inference service runs one approved model version, builds the controlled prompt, generates the answer and returns structured text plus model/version metadata.
7. The API validates the inference response, handles timeout/overload safely and returns the assistant answer to Flutter.

## Deployment candidate

Google Cloud Run GPU in `asia-southeast1` (Singapore) is the first candidate for the model-serving container. Official Google Cloud documentation lists L4 GPU support in this region. An L4 has 24 GB VRAM and Cloud Run GPU services require at least 4 CPUs and 16 GiB memory. Cloud Run GPU can scale down to zero, which trades lower idle cost for cold-start latency. Confirm billing, quota, current pricing, minimum-instance behavior and model startup time before deployment.

The existing DigitalOcean VPN/API droplet is not the LLM host. Keep its role limited to the API gateway/control plane and existing VPN services.

## Model server

Prefer a high-throughput inference engine with continuous batching after compatibility has been proven for the exact Gemma 4 E2B checkpoint and merged A1 artifact. vLLM is a candidate because it supports Gemma 4 serving and concurrent/batched requests. The training artifact is initially a PEFT/QLoRA adapter; merge it into a fixed serving artifact if needed, compare outputs for parity, and run the exact artifact through a deployment smoke test. Do not rely on unverified runtime LoRA compatibility.

Do not enable dynamic runtime LoRA loading or expose model-management endpoints to user traffic. Model versions are deployed by the release pipeline only.

## Required controls

- Firebase user authentication and ownership checks at the API gateway.
- Separate gateway-to-model service authentication, HTTPS, key rotation and replay protection.
- Allowlisted request schema, bounded message/context sizes and output token limits.
- Per-user quotas, global concurrency limit, bounded queue, timeout and overload response.
- Autoscaling maximum and budget alerts; decide minimum warm instances only after cost/latency testing.
- Restricted model artifact bucket and immutable versioned releases.
- Redacted operational metrics; no raw prompts or telemetry in general logs.
- Health, readiness, liveness, model-version and GPU-memory monitoring.
- Canary/shadow evaluation, rollback and deterministic fallback behavior.

## Capacity testing

Before general release, record at least: concurrent active requests; requests/minute; prompt and output token distributions; p50/p95/p99 response latency; tokens/second; GPU utilization and VRAM; queue wait; timeout/error/overload rate; cost per 1,000 requests; cold-start time; and quality at realistic concurrency. Select Cloud Run concurrency and max instances from these results, not guesses.
