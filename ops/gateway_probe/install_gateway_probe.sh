#!/usr/bin/env bash
set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
  echo "Run with sudo: sudo bash install_gateway_probe.sh <WG_GATEWAY_IPV4>"
  exit 1
fi

WG_GATEWAY_IPV4="${1:-}"
WG_INTERFACE="${2:-wg0}"
PORT=39876
if [[ -z "${WG_GATEWAY_IPV4}" ]]; then
  echo "Usage: sudo bash install_gateway_probe.sh <WG_GATEWAY_IPV4> [WG_INTERFACE]"
  exit 1
fi

if ! ip -4 -o addr show dev "${WG_INTERFACE}" | grep -Fq " ${WG_GATEWAY_IPV4}/"; then
  echo "${WG_GATEWAY_IPV4} is not currently assigned to ${WG_INTERFACE}. No changes made."
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
install -d -o root -g root -m 0755 /opt/deglitch-gateway-probe
install -o root -g root -m 0644 "${SCRIPT_DIR}/gateway_probe_echo.py" /opt/deglitch-gateway-probe/gateway_probe_echo.py

if ! id deglitch-probe >/dev/null 2>&1; then
  useradd --system --no-create-home --shell /usr/sbin/nologin deglitch-probe
fi

sed "s/__WG_GATEWAY_IPV4__/${WG_GATEWAY_IPV4}/g" \
  "${SCRIPT_DIR}/deglitch-gateway-probe.service.template" \
  > /etc/systemd/system/deglitch-gateway-probe.service
chmod 0644 /etc/systemd/system/deglitch-gateway-probe.service

# The rule is limited to wg0 and the private tunnel address. It does not open
# this UDP port on eth0 or the public Internet interface.
if command -v ufw >/dev/null 2>&1 && ufw status | grep -qi '^Status: active'; then
  ufw allow in on "${WG_INTERFACE}" to "${WG_GATEWAY_IPV4}" port "${PORT}" proto udp
fi

systemctl daemon-reload
systemctl enable --now deglitch-gateway-probe.service

systemctl --no-pager --full status deglitch-gateway-probe.service
ss -ulpn | grep -F ":${PORT}" || true
