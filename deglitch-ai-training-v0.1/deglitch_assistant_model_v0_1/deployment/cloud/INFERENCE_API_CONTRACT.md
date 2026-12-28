# A1 gateway-to-model request contract (draft v1)

This is an internal server-to-server contract. Flutter clients must not call this model endpoint directly.

## Request

```json
{
  "schema_version": "1.0",
  "request_id": "uuid",
  "model_version": "a1-0.1-candidate",
  "locale": "en",
  "message": "Why is my VPN connection slow?",
  "conversation": [
    {"role": "user", "content": "..."},
    {"role": "assistant", "content": "..."}
  ],
  "context": {
    "network": {},
    "vpn": {},
    "gateway": {},
    "activity": {},
    "diagnostics": {},
    "forecast": {}
  },
  "context_status": {
    "network": "available",
    "vpn": "available",
    "gateway": "unknown",
    "diagnostics": "not_requested",
    "forecast": "unavailable"
  },
  "limits": {
    "max_output_tokens": 512
  }
}
```

The gateway generates `request_id`, decides which context fields are safe and authorized to include, and enforces limits. `model_version` is selected by server configuration, not accepted as an arbitrary user-selected path or checkpoint.

## Response

```json
{
  "schema_version": "1.0",
  "request_id": "uuid",
  "model_id": "deglitch-a1",
  "model_version": "a1-0.1-candidate",
  "status": "ok",
  "answer": "...",
  "evidence_used": ["network.dns_rtt_ms", "vpn.connected"],
  "limitations": ["No packet-loss or jitter measurement was supplied."],
  "requires_follow_up": false
}
```

The response must not present evidence fields that were not in the request. The gateway should reject malformed or over-size responses and must not expose stack traces, internal model paths or service credentials to clients.

## Authentication

Use HTTPS plus a server-only gateway credential/signature with timestamp and unique request ID; verify signature and replay window at the inference service. Store credentials in Secret Manager/environment secret injection, rotate them and never include them in the app. If Cloud Run IAM service-to-service authentication is adopted, validate the gateway's supported identity-token flow before removing the application-level signature.
