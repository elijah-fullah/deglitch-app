#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run this installer with sudo: sudo bash install_gateway_agent.sh <gateway-id> <endpoint-id> <wg-ipv4-address>" >&2
  exit 1
fi

GATEWAY_ID="${1:-}"
ENDPOINT_ID="${2:-}"
WG_IPV4_ADDRESS="${3:-}"
WG_INTERFACE="wg0"
if [[ -z "$GATEWAY_ID" || -z "$ENDPOINT_ID" || -z "$WG_IPV4_ADDRESS" ]]; then
  echo "Usage: sudo bash install_gateway_agent.sh <gateway-id> <endpoint-id> <wg-ipv4-address>" >&2
  exit 2
fi

if [[ ! "$GATEWAY_ID" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{2,127}$ || ! "$ENDPOINT_ID" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{2,127}$ ]]; then
  echo "Gateway and endpoint IDs must be 3-128 safe alphanumeric/dot/underscore/hyphen characters." >&2
  exit 2
fi
if [[ ! "$WG_IPV4_ADDRESS" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]]; then
  echo "The WireGuard bind address must be an IPv4 address, e.g. 10.68.0.1." >&2
  exit 2
fi

if ! command -v ip >/dev/null 2>&1; then echo "The iproute2 'ip' command is required." >&2; exit 1; fi
if ! ip -4 -o addr show dev "$WG_INTERFACE" | awk '{print $4}' | cut -d/ -f1 | grep -Fxq "$WG_IPV4_ADDRESS"; then
  echo "Refusing installation: $WG_IPV4_ADDRESS is not assigned to $WG_INTERFACE." >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/deglitch-gateway-monitor"
ENV_DIR="/etc/deglitch"
ENV_FILE="$ENV_DIR/gateway-agent.env"
PROBE_ENV_FILE="$ENV_DIR/private-probe.env"

getent group deglitch-agent >/dev/null || groupadd --system deglitch-agent
id deglitch-agent >/dev/null 2>&1 || useradd --system --gid deglitch-agent --no-create-home --shell /usr/sbin/nologin deglitch-agent
getent group deglitch-probe >/dev/null || groupadd --system deglitch-probe
id deglitch-probe >/dev/null 2>&1 || useradd --system --gid deglitch-probe --no-create-home --shell /usr/sbin/nologin deglitch-probe

install -d -o root -g deglitch-agent -m 0750 "$INSTALL_DIR"
install -d -o root -g root -m 0750 "$ENV_DIR"
install -o root -g deglitch-agent -m 0750 "$SCRIPT_DIR/deglitch_gateway_agent.py" "$INSTALL_DIR/deglitch_gateway_agent.py"
install -o root -g deglitch-probe -m 0750 "$SCRIPT_DIR/deglitch_private_probe.py" "$INSTALL_DIR/deglitch_private_probe.py"
install -m 0644 "$SCRIPT_DIR/deglitch-gateway-agent.service" /etc/systemd/system/deglitch-gateway-agent.service
install -m 0644 "$SCRIPT_DIR/deglitch-private-probe.service" /etc/systemd/system/deglitch-private-probe.service

if [[ ! -f "$ENV_FILE" ]]; then
  umask 027
  cat > "$ENV_FILE" <<EOF
DEGLITCH_GATEWAY_ID=$GATEWAY_ID
DEGLITCH_ENDPOINT_ID=$ENDPOINT_ID
DEGLITCH_WIREGUARD_INTERFACE=$WG_INTERFACE
DEGLITCH_WG_IPV4_ADDRESS=$WG_IPV4_ADDRESS
DEGLITCH_REPORT_INTERVAL_SECONDS=60
# Configure these only after the existing API is reachable over HTTPS.
DEGLITCH_CONTROL_PLANE_URL=
DEGLITCH_GATEWAY_AGENT_SECRET=
EOF
else
  existing_gateway="$(grep -E '^DEGLITCH_GATEWAY_ID=' "$ENV_FILE" | tail -n1 | cut -d= -f2- || true)"
  existing_endpoint="$(grep -E '^DEGLITCH_ENDPOINT_ID=' "$ENV_FILE" | tail -n1 | cut -d= -f2- || true)"
  existing_address="$(grep -E '^DEGLITCH_WG_IPV4_ADDRESS=' "$ENV_FILE" | tail -n1 | cut -d= -f2- || true)"
  if [[ -n "$existing_gateway" && "$existing_gateway" != "$GATEWAY_ID" ]] || [[ -n "$existing_endpoint" && "$existing_endpoint" != "$ENDPOINT_ID" ]] || [[ -n "$existing_address" && "$existing_address" != "$WG_IPV4_ADDRESS" ]]; then
    echo "Existing $ENV_FILE contains a different gateway identity or tunnel address. Refusing to overwrite it." >&2
    exit 1
  fi
  for pair in "DEGLITCH_GATEWAY_ID=$GATEWAY_ID" "DEGLITCH_ENDPOINT_ID=$ENDPOINT_ID" "DEGLITCH_WIREGUARD_INTERFACE=$WG_INTERFACE" "DEGLITCH_WG_IPV4_ADDRESS=$WG_IPV4_ADDRESS" "DEGLITCH_REPORT_INTERVAL_SECONDS=60"; do
    key="${pair%%=*}"
    grep -qE "^${key}=" "$ENV_FILE" || printf '%s\n' "$pair" >> "$ENV_FILE"
  done
  echo "Preserved existing control-plane URL and HMAC secret in $ENV_FILE."
fi
chown root:deglitch-agent "$ENV_FILE"
chmod 0640 "$ENV_FILE"

# Keep the probe daemon's environment separate: it must never receive the HMAC secret.
if [[ ! -f "$PROBE_ENV_FILE" ]]; then
  umask 027
  cat > "$PROBE_ENV_FILE" <<EOF
DEGLITCH_GATEWAY_ID=$GATEWAY_ID
DEGLITCH_WG_IPV4_ADDRESS=$WG_IPV4_ADDRESS
EOF
else
  existing_probe_gateway="$(grep -E '^DEGLITCH_GATEWAY_ID=' "$PROBE_ENV_FILE" | tail -n1 | cut -d= -f2- || true)"
  existing_probe_address="$(grep -E '^DEGLITCH_WG_IPV4_ADDRESS=' "$PROBE_ENV_FILE" | tail -n1 | cut -d= -f2- || true)"
  if [[ -n "$existing_probe_gateway" && "$existing_probe_gateway" != "$GATEWAY_ID" ]] || [[ -n "$existing_probe_address" && "$existing_probe_address" != "$WG_IPV4_ADDRESS" ]]; then
    echo "Existing $PROBE_ENV_FILE contains a different gateway identity or tunnel address. Refusing to overwrite it." >&2
    exit 1
  fi
  grep -q '^DEGLITCH_GATEWAY_ID=' "$PROBE_ENV_FILE" || printf 'DEGLITCH_GATEWAY_ID=%s\n' "$GATEWAY_ID" >> "$PROBE_ENV_FILE"
  grep -q '^DEGLITCH_WG_IPV4_ADDRESS=' "$PROBE_ENV_FILE" || printf 'DEGLITCH_WG_IPV4_ADDRESS=%s\n' "$WG_IPV4_ADDRESS" >> "$PROBE_ENV_FILE"
fi
chown root:deglitch-probe "$PROBE_ENV_FILE"
chmod 0640 "$PROBE_ENV_FILE"

if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q '^Status: active'; then
  ufw allow in on "$WG_INTERFACE" to "$WG_IPV4_ADDRESS" port 51821 proto udp comment 'DēGlitch private UDP performance probe'
  ufw allow in on "$WG_INTERFACE" to "$WG_IPV4_ADDRESS" port 8765 proto tcp comment 'DēGlitch private HTTP performance probe'
else
  echo "UFW is not active; no firewall rules were changed. Configure equivalent wg0-only rules in the active firewall if required."
fi

systemctl daemon-reload
systemctl enable --now deglitch-private-probe.service
systemctl enable --now deglitch-gateway-agent.service

echo
echo "Installed on $GATEWAY_ID ($ENDPOINT_ID), probe bind $WG_IPV4_ADDRESS."
echo "Verify: systemctl status deglitch-private-probe deglitch-gateway-agent --no-pager"
echo "The health agent is in local-only mode until HTTPS URL and HMAC secret are configured in $ENV_FILE."
echo "No WireGuard configuration, keys, peer profiles, routes, or public-interface firewall rules were modified."
