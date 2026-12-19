# Mercusys MR90X v1 (UBI) — Dumb AP + Optional Router OpenWrt Build

Automated **zero-secret** OpenWrt ImageBuilder firmware for the **Mercusys MR90X v1 (`mediatek/filogic`, `mercusys_mr90x-v1-ubi`)** running as a **Dumb AP / Gigabit switch** with an optional **Router Mode** switcher and **per-SSID symmetrical 32 Mbit/s TBF+IFB QoS**.

GitHub Actions checks [`downloads.openwrt.org/releases/`](https://downloads.openwrt.org/releases/) daily at **05:00 UTC** and automatically compiles, verifies (`SHA256SUMS`), and publishes a new GitHub Release whenever a new stable OpenWrt version is released.

> Note: This repo is intentionally **zero-secret** (no Wi-Fi passphrases, SSH keys, or root passwords baked into the image). For the older MR90X router/WireGuard/Mosquitto build, see `Mr-T-443/mr90x-openwrt`.

## What's Included

- **Mode Switcher (`/root/mr90x-mode.sh` + LuCI Custom Commands):**
  - `dumb` *(default)*: Bridges `lan0 lan1 lan2 eth1` + Wi-Fi behind the upstream router (`dhcp` IPv4 + `dhcpv6` client on `@lan`, `dnsmasq`/`odhcpd`/`firewall` disabled).
  - `router`: `eth1` WAN (`dhcp` + `dhcpv6`), `lan0 lan1 lan2` + Wi-Fi on `192.168.10.1/24` with IPv6 RA/DHCPv6/NDP relay.
- **Per-SSID Speed Limiter (`/usr/sbin/ssid-qos.sh`, `init.d/ssid-qos`, `hotplug.d/net/99-ssid-qos`):**
  - Symmetrical **32 Mbit/s down / 32 Mbit/s up** `tc` TBF + IFB shaping for `NoNet-2`, `iotNet`, and `NoNet-5` (edit rates directly in `/usr/sbin/ssid-qos.sh`).
- **Baked Packages (`config/packages.txt`):**
  - LuCI (`luci`, `luci-app-attendedsysupgrade`, `luci-app-commands`, `luci-app-ttyd`, `luci-app-sqm`, `luci-proto-ipv6`)
  - mDNS (`avahi-dbus-daemon`, `avahi-utils`)
  - QoS / Shaping (`tc-full`, `kmod-sched-core`, `kmod-sched-cake`, `kmod-ifb`)
  - Utilities (`bash`, `curl`, `openssh-sftp-server`)
- **Radio & System Defaults (`95-mr90x-ap-defaults`):**
  - Hostname `ap-mr90x`, timezone `IST-5:30` (`Asia/Kolkata`), NTP `192.168.1.1` / `time.cloudflare.com` / `time.nplindia.in`
  - Country `IN`, `radio0` (2.4 GHz `HT20` ch `1`, `27 dBm`, `legacy_rates=1`), `radio1` (5 GHz `VHT40` ch `149`, `28 dBm`) — configure SSIDs/keys locally after flashing.

## Quick Upgrade

1. Download `*-squashfs-sysupgrade.itb` and `SHA256SUMS` from the latest Release.
2. Verify checksum (`sha256sum -c SHA256SUMS`).
3. Flash via LuCI **System → Backup / Flash Firmware** or `sysupgrade`.

## Local Validation

```sh
sh scripts/test.sh
```
