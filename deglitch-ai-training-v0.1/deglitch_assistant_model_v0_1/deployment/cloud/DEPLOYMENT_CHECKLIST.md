# A1 cloud deployment checklist

## Before creating billable GPU resources
- [ ] Confirm Google Cloud billing is enabled for the intended DēGlitch project.
- [ ] Confirm Cloud Run GPU quota and `asia-southeast1` availability for the project.
- [ ] Review current L4 GPU, CPU, memory, storage, network-egress and minimum-instance costs.
- [ ] Configure budget alerts and a maximum instance cap.
- [ ] Approve the model version and private artifact storage location.

## Build and validate
- [ ] Train A1 in Colab; never on a developer workstation as a production service.
- [ ] Keep train/evaluation datasets separate and retain provenance.
- [ ] Merge or package the adapter for the chosen serving engine.
- [ ] Verify output parity between training checkpoint and serving artifact.
- [ ] Run held-out answer-quality, safety and grounding tests.
- [ ] Build a pinned container image and vulnerability-scan it.

## Connect services
- [ ] Keep the existing DigitalOcean API gateway as the only client-facing assistant endpoint.
- [ ] Add gateway-to-model HTTPS authentication and credential rotation.
- [ ] Validate Firebase tokens at the gateway, never at the model worker as a substitute for gateway checks.
- [ ] Add per-user quotas, request IDs, bounded concurrency, bounded queue and timeouts.
- [ ] Store model artifact privately; disable arbitrary runtime model/adapter loading.

## Release
- [ ] Deploy a non-production Cloud Run GPU service in Singapore.
- [ ] Test health/readiness, authenticated request, invalid auth, timeout and overload responses.
- [ ] Load-test multiple simultaneous users and record capacity/cost/latency metrics.
- [ ] Test model rollback and API fallback behavior.
- [ ] Only then publish the internal model-service URL/credential to the DigitalOcean gateway.
- [ ] Do not deploy on-device model weights or runtimes.
