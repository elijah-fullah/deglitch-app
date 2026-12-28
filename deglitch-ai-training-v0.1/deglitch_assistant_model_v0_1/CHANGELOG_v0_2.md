# A1 v0.2 candidate corpus update — 2026-11-22

- Added 121 assistant-authored training candidates and 31 separate held-out evaluation candidates.
- Added per-example category, source reference, review status, synthetic-context flag and split metadata.
- Added a human review guide and dataset manifest with SHA-256 hashes.
- Updated validator to check metadata and train/evaluation prompt disjointness.
- Updated trainer/evaluator to use candidate files and enforce human approval before training/evaluation.
- Updated QLoRA starting rank/alpha to 32/32 for domain adaptation per current Gemma 4 QLoRA guidance.
- Confirmed cloud-only, multi-user inference architecture; no on-device or DigitalOcean VPN-droplet LLM inference.
- All candidate examples remain pending review. No model training has been run and production approval remains false.
