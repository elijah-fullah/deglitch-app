# Supplied Flutter source mapping for DēGlitch AI

Reviewed source archive: `lib(1).zip`.

## Product intent found in the supplied weekly progress report

The custom model is intended for server-performance prediction and recommendation. The report names these inputs: latency, packet loss, jitter, server load, bandwidth, availability, historical performance and user activity. It describes outputs as a server score and performance prediction, followed by a ranking algorithm that returns a recommended server. It also describes a feedback loop: metrics continue to feed monitoring after the recommendation and connection.

## What the current Dart source actually exposes

### `../lib/screens/mobile/super_mobile/super_mobile_home/super_mobile_home.dart`

- Reads native tunnel `rx`, `tx` and `handshake` values.
- Reads tunnel up/down state from `flutter_wireguard`.
- Calls `https://www.gstatic.com/generate_204` conditionally to check reachability.
- The reachability probe returns a boolean; elapsed request time is not stored as latency.
- RX/TX are cumulative counters; throughput requires timestamped deltas over a defined window.
- It does not calculate packet loss or jitter.

### `../lib/screens/mobile/super_mobile/super_mobile_diagnostics/super_mobile_diagnostics.dart`

- Defines diagnostic categories for internet, DNS, packet loss, latency, jitter, server load and VPN endpoint.
- Real diagnostics require an injected `onRunCheck` callback.
- The built-in fallback is clearly labelled preview/sample; server load and VPN endpoint are unavailable in that fallback.

### `../lib/model/de_glitch_server.dart`

- The six catalogue entries share one gateway endpoint and server public key.
- The source comment explicitly says they are six client profiles on the same Singapore gateway, not six independent geographic servers.
- Do not treat those six profile records as six independent endpoint training examples.

### `../lib/screens/mobile/super_mobile/super_mobile_profile/super_mobile_activity_preferences.dart`

- The UI supports Gaming, Video Call, Streaming, Studying, Development, Browsing and Travel.
- It captures low-latency, stability, background-check and adaptive-recommendation choices.
- Persistence is optional through `onSave`; the supplied screen itself does not prove persistence.

### `../lib/model/user_model.dart`

- Includes `liteMode`, `aiRecommendations` and `aiMonitoring` preferences.
- Does not include a durable activity-profile object, measurement consent record or inferred preference history.
- AI feature toggles are not equivalent to telemetry/remote-processing consent.

## Consequence for training

The desired production model requires richer endpoint/network observations than the current Flutter source emits. The first experiment in this package therefore uses a synthetic simulator solely to prove the training, model-artifact and ranking code paths. Real training begins only after actual measurements and outcome labels are collected with documented methods and user-appropriate consent.
