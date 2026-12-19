#!/bin/sh
set -eu

for f in \
  files/usr/sbin/ssid-qos.sh \
  files/etc/init.d/ssid-qos \
  files/etc/hotplug.d/net/99-ssid-qos \
  files/root/mr90x-mode.sh \
  files/etc/uci-defaults/95-mr90x-ap-defaults \
  scripts/test.sh; do
  sh -n "$f"
  echo "OK sh -n: $f"
done

bash -n scripts/check-openwrt-release.sh
echo "OK bash -n: scripts/check-openwrt-release.sh"

# Ensure no secrets slipped in
if grep -rnE --exclude="test.sh" "(option key |password=|BEGIN.*PRIVATE KEY|token=|duckdns\.org/update)" files/ config/ scripts/ README.md; then
  echo "ERROR: potential secret pattern detected!" >&2
  exit 1
fi
echo "OK zero-secret scan"
