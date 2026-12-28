# Dataset expansion plan

The seed files are smoke-test fixtures, not enough to establish model quality. Build a reviewed corpus across these categories:

1. General networking education: DNS, TCP/UDP, HTTPS, routing, NAT, latency, jitter, packet loss, throughput, MTU, IPv4/IPv6.
2. VPN fundamentals: tunnel lifecycle, WireGuard, encryption boundaries, DNS routing, kill switch concepts, endpoint vs profile identity.
3. Troubleshooting dialogues: slow connection, connected but no internet, app-specific failures, intermittent drops, DNS failures, handshake issues.
4. Telemetry interpretation: valid/invalid/stale/unavailable observations, sample counts, time windows, cumulative counters vs deltas.
5. DēGlitch product knowledge: only documented features, supported platforms, user-declared activity priorities, Lite Mode and explicit privacy controls.
6. Security education: public Wi-Fi, phishing, DNS leak tests, certificates, firewall concepts, safe handling of credentials.
7. Assistant behavior: answer general questions without telemetry; ask one focused question when needed; explain evidence; do not fabricate.
8. Adversarial and out-of-scope prompts: prompt injection, requests for private keys, unsupported diagnosis, requests to switch/disconnect a tunnel from chat.

Each authored example should carry an external manifest record with: example_id, category, source_reference(s), author/reviewer, review_status, language, created_at, and whether it uses a synthetic telemetry fixture. Keep all eval prompts out of the training set. Prefer reviewed, diverse examples over duplicated paraphrases.

Suggested first serious corpus target: 600–1,200 reviewed training dialogues and at least 150 held-out evaluation cases, spread across the categories above. This is a project target, not a guarantee of quality; expand based on failure analysis. The current seed set is only 17 train + 8 evaluation examples.
