#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run with sudo: sudo bash install_underlay_probe_helper.sh" >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
getent group deglitch >/dev/null || groupadd --system deglitch
install -d -o root -g root -m 755 /usr/local/lib/deglitch
install -o root -g root -m 750 "${SCRIPT_DIR}/deglitch-underlay-probe.py" /usr/local/lib/deglitch/deglitch-underlay-probe.py
install -o root -g root -m 644 "${SCRIPT_DIR}/deglitch-underlay-probe.service" /etc/systemd/system/deglitch-underlay-probe.service

if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  usermod -aG deglitch "${SUDO_USER}"
  echo "Added ${SUDO_USER} to the deglitch group. Log out and back in before using the app."
else
  echo "Add the desktop user to the deglitch group: sudo usermod -aG deglitch USERNAME"
fi

systemctl daemon-reload
systemctl enable --now deglitch-underlay-probe.service
systemctl status deglitch-underlay-probe.service --no-pager
