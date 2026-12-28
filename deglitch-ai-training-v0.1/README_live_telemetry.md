# DēGlitch Live Telemetry Collector v0.1

Windows client-side collector for the active DēGlitch WireGuard tunnel. It writes **observations only**; it does not calculate a suitability label, train a model, change routes, or control the VPN.

## Confirmed setup used for the first run

- Windows adapter: `Singapore-01`
- Tunnel client address: `10.66.0.6`
- Tunnel gateway probe target: `10.66.0.1`
- DNS test resolver: `1.1.1.1`
- TCP connectivity test: `1.1.1.1:443`
- HTTPS reachability probe: `https://www.gstatic.com/generate_204`

The `profile_id` is a local client profile label. `endpoint_id` is left blank by default because the canonical gateway identity has not yet been mapped in the current source. Six client profiles on one gateway must not be counted as six independent servers.

## Install

Copy `src/collect_live_telemetry.py` into the existing AI project's `src` folder. Copy `tests/test_live_telemetry.py` into its `tests` folder. No new Python dependency is required; the collector uses the standard library and Windows PowerShell NetAdapter cmdlets.

## One observation window

From the AI project root:

```powershell
.\.venv\Scripts\python.exe src\collect_live_telemetry.py --interface "Singapore-01" --source-ip "10.66.0.6" --gateway "10.66.0.1" --profile-id "Singapore-01" --activity unknown --windows 1 --ping-count 10 --dns-count 5
```

Use an activity only when it is the user's explicitly selected profile, for example `--activity gaming`.

## Longer capture

After the one-window test is inspected, a modest sample can be collected with:

```powershell
.\.venv\Scripts\python.exe src\collect_live_telemetry.py --interface "Singapore-01" --source-ip "10.66.0.6" --gateway "10.66.0.1" --profile-id "Singapore-01" --activity unknown --windows 20 --interval-seconds 60 --ping-count 10 --dns-count 5
```

This performs 20 windows with a 60-second delay between window starts. It uses low-volume probes and does not run a bandwidth speed test.

## Outputs

- `data/real_telemetry/real_connectivity_observations.csv`: one aggregated observation row per window.
- `data/real_telemetry/real_probe_samples.csv`: individual ping, DNS, TCP and HTTPS probe records.

Values that cannot be measured are blank. Do not replace blanks with zero. The CSV is labelled `real_observation`, but it is not yet a training dataset with a target label.

## Measurement definitions and cautions

- `gateway_rtt_*` and `gateway_packet_loss_pct` refer only to ICMP probes to the tunnel gateway (`10.66.0.1`). This is not general internet packet loss.
- `gateway_mean_abs_successive_rtt_delta_ms` is the mean absolute difference between consecutive successful gateway RTT samples. It is an RTT-variation proxy, **not** an RFC 3550 jitter estimate.
- `dns_rtt_*` measures the UDP DNS request/response elapsed time to the specified resolver, with the socket bound to the tunnel source address. It is not browser DNS timing.
- `tcp_connect_ms` is TCP connection establishment time to `1.1.1.1:443`.
- `https_total_ms` includes name resolution, TCP, TLS and the HTTP request to the fixed Google 204 endpoint; it is not pure network RTT.
- Interface byte/packet deltas are Windows adapter counters over the observation window. They are not application throughput and may include background tunnel traffic.
- This client collector cannot measure VPS CPU, memory, server-side bandwidth utilisation or active peer count. Those require a separate authorised server-side collector.
- The collector does not read WireGuard private keys, raw profiles, browsing destinations or packet contents. It does not infer activity. `endpoint_id` is blank until the gateway mapping is confirmed.
- A source-address bind failure or unavailable adapter counters is recorded as unavailable/error; the collector does not silently substitute another interface.

## Tests

```powershell
.\.venv\Scripts\python.exe -m pytest -q tests\test_live_telemetry.py
```
