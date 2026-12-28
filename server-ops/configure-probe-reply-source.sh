#!/usr/bin/env bash
set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
  echo "Run with sudo: sudo bash configure-probe-reply-source.sh" >&2
  exit 1
fi

host="$(hostname -s)"
case "$host" in
  deglitch-sg-gateway-01)
    ipv4="143.198.198.246"
    ipv6="2400:6180:0:d2:0:3:5062:c001"
    ;;
  deglitch-uk-europe-gateway-01)
    ipv4="144.126.237.195"
    ipv6="2a03:b0c0:1:e0:0:2:1fe8:8001"
    ;;
  deglitch-us-east-gateway-01)
    ipv4="167.71.92.239"
    ipv6="2604:a880:800:14:0:4:794:d000"
    ;;
  *)
    echo "Unknown DēGlitch gateway hostname: $host. No changes made." >&2
    exit 2
    ;;
esac

if ! ip -4 -o addr show dev eth0 | grep -Fq "inet ${ipv4}/"; then
  echo "Expected public IPv4 ${ipv4} is not assigned to eth0. No changes made." >&2
  exit 3
fi

unit="/etc/systemd/system/deglitch-gateway-probe.service.d"
install -d -o root -g root -m 755 "$unit"
cat > "$unit/bind-address.conf" <<DROPIN
[Service]
Environment=DEGLITCH_PROBE_BIND_IPV4=${ipv4}
Environment=DEGLITCH_PROBE_BIND_IPV6=${ipv6}
DROPIN
chmod 644 "$unit/bind-address.conf"
systemctl daemon-reload
systemctl restart deglitch-gateway-probe.service
sleep 2
systemctl is-active --quiet deglitch-gateway-probe.service
ss -lunp | grep -E "${ipv4}:51821|${ipv6//:/\\:}:51821" || ss -lunp | grep 51821

echo "Probe responder now binds to ${ipv4} and ${ipv6} on UDP 51821."
echo "WireGuard, VPN keys, peer identities and routes were not modified."
