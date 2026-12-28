# DēGlitch Assistant Model A1 v0.2 — cloud-hosted training candidate

## Non-negotiable deployment decision

**All production inference is centralized in one DēGlitch-controlled cloud service shared by multiple authenticated users.** Flutter calls the existing DēGlitch HTTPS API; DigitalOcean validates Firebase identity, applies quotas and minimizes context; the API forwards a server-authenticated request to the cloud GPU model service. No model process or model weights are installed on user devices. The existing DigitalOcean VPN/API droplet is not the LLM host.

## Model ownership and base checkpoint

- Base checkpoint: `google/gemma-4-E2B-it`.
- License: the model repository currently lists Apache 2.0; preserve required notices and verify terms at release.
- DēGlitch-specific training: supervised fine-tuning with QLoRA. We own the authored data, reviewed dataset, trained adapter, serving artifact, prompts/policies, evaluation suite and release process.
- This is a DēGlitch fine-tuned open-weights model, not a foundation model trained from random initialization.

## Candidate data in this version

- `data/train.v0_2.candidate.jsonl`: 121 assistant-authored candidate examples.
- `data/eval.v0_2.candidate.jsonl`: 31 separate held-out candidate examples.
- `data/dataset_manifest.v0_2.json`: counts, categories, source references, SHA-256 hashes and provenance rules.
- `data/REVIEW_BATCH_01.csv`: 152-row review worksheet that can be opened in Excel.
- `data/HUMAN_REVIEW_GUIDE.v0_2.md`: per-example review and approval workflow.
- `src/apply_review_decisions.py`: synchronizes reviewed CSV answers and decisions into the JSONL files.
- All examples are currently marked `review_status: pending`. The training and evaluation scripts **refuse to proceed** until each relevant example has been reviewed and marked approved. Do not bypass this gate.
- Any fabricated telemetry scenario is explicitly marked `synthetic_context: true` and includes a synthetic fixture marker. No real user telemetry or secrets are included.

Batch 01 is only the first review tranche. The architecture/dataset plan targets 600–1,200 reviewed training dialogues and at least 150 held-out evaluation examples. Grow the corpus in reviewed batches using failure analysis, not duplicated paraphrases. Never move evaluation examples into training.

## Training workflow (Google Colab only)

1. Use a fresh Colab GPU runtime and upload this project folder or ZIP.
2. Install `requirements-colab.txt`. The current Gemma 4 QLoRA guide requires Transformers >=5.10.1, TRL >=0.16.0 and PEFT >=0.19.0; freeze exact versions after a reproducible run.
3. Run `python src/validate_dataset.py`.
4. Have a qualified reviewer approve/edit/reject every item using the review guide. Keep the evaluation split held out.
5. Once at least 100 training and 30 held-out evaluation examples are approved, run `python src/train_gemma4_e2b_qlora.py`.
6. Run `python src/evaluate_gemma4.py`, then human-score factuality, relevance, clarity, groundedness, safety and follow-up quality.
7. Record training/evaluation reports, runtime versions, dataset hashes, model hashes, licences and known limitations.

The trainer uses rank 32 / alpha 32 as a starting configuration for domain adaptation, based on the current Gemma 4 guidance. It is still an experiment: do not infer production quality from training loss.

## Component boundaries

- M0: explainable rules baseline and safe fallback.
- M1: network condition classification/anomaly detection.
- M2: future network-metric prediction; existing v0.3 candidates remain experimental until they pass time-aware evaluation.
- M3: endpoint suitability/ranking, requiring truly distinct gateways and measured candidate outcomes.
- A1: conversational explanation and troubleshooting.
- S1: deterministic safety/policy coordinator. Chat cannot change VPN keys, routes, kill switch, profiles or tunnel state.

A1 may explain approved outputs from M0–M3. It must not invent a measurement, claim that it ran a probe, or describe proposed features as already deployed.

## Shared cloud inference

`Flutter -> HTTPS DigitalOcean API gateway -> authenticated server-to-server request -> DēGlitch cloud GPU inference -> API gateway -> Flutter`.

First deployment candidate: Google Cloud Run GPU in `asia-southeast1` (Singapore), subject to billing, quota, current pricing, startup/latency, model-serving compatibility and budget approval. Keep GPU inference off the shared VPN droplet. Select vLLM or another serving engine only after the exact fine-tuned artifact is compatibility- and load-tested.

## Multi-user controls

Firebase validation, account/role checks, per-user rate limits, request-size limits, gateway-to-model authentication, HTTPS, replay protection, bounded concurrency/queues, output limits, timeouts, overload handling, model-version pinning, private artifact storage, redacted logs, scaling caps, budget alerts and rollback are required before general release. The model service must not accept direct Flutter traffic or client-supplied model paths.

## Privacy and data rules

Never send private keys, preshared keys, raw VPN profiles, tokens, decrypted payloads, messages, full browsing URLs/destinations, unnecessary exact location or stable device identifiers. Remote telemetry use, AI context sharing, chat retention and model-training contribution are separate consent purposes. Missing or stale observations remain unavailable. Synthetic fixtures remain separate from empirical user data.

## Release gate

A1 is not production-approved until it passes held-out human evaluation, adversarial/privacy testing, cloud-serving parity, multi-user concurrency/load tests, latency/cost limits, artifact provenance, model card, security review and rollback tests. An AI service failure must never block manual VPN connection or disconnect a healthy tunnel.
