#!/bin/sh
# Per-SSID symmetrical speed limiter using tc TBF + IFB
# Egress on AP netdev = AP -> client (DOWNLOAD)
# Ingress redirected to IFB = client -> AP (UPLOAD)
set -u

shape_ssid() {
	local target_ssid="$1"
	local down_rate="$2"
	local up_rate="$3"
	local ifb="$4"

	local dev
	dev="$(iw dev 2>/dev/null | awk -v want="$target_ssid" '
		$1=="Interface" { iface=$2 }
		$1=="ssid" {
			s=$0; sub(/^[[:space:]]*ssid[[:space:]]+/, "", s)
			if (s==want) { print iface; exit }
		}
	')"
	[ -n "$dev" ] || return 0

	modprobe ifb 2>/dev/null || true
	modprobe sch_tbf 2>/dev/null || true
	modprobe sch_ingress 2>/dev/null || true
	modprobe act_mirred 2>/dev/null || true
	modprobe cls_u32 2>/dev/null || true

	ip link show "$ifb" >/dev/null 2>&1 || ip link add "$ifb" type ifb
	ip link set dev "$ifb" up

	# Download (egress from AP netdev to wireless client)
	tc qdisc replace dev "$dev" root tbf rate "$down_rate" burst 64kbit latency 50ms

	# Upload (ingress from wireless client redirected to IFB)
	tc qdisc del dev "$dev" ingress 2>/dev/null || true
	tc qdisc add dev "$dev" handle ffff: ingress
	tc filter add dev "$dev" parent ffff: protocol all u32 match u32 0 0 \
		action mirred egress redirect dev "$ifb"
	tc qdisc replace dev "$ifb" root tbf rate "$up_rate" burst 64kbit latency 50ms

	logger -t ssid-qos "Applied ${target_ssid} (${dev}): down=${down_rate} up=${up_rate} via ${ifb}"
}

shape_ssid "NoNet-2" "32mbit" "32mbit" "ifb-nonet2"
shape_ssid "iotNet"  "32mbit" "32mbit" "ifb-iotnet"
shape_ssid "NoNet-5" "32mbit" "32mbit" "ifb-nonet5"
