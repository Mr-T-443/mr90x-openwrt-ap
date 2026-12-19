#!/bin/sh
# Mercusys MR90X v1 Mode Switcher: dumb (AP/Switch) | router (192.168.10.1/24 + IPv6 relay)
set -eu

find_br() {
	for s in $(uci show network | sed -n 's/^network\.\([^.]*\)=device$/\1/p'); do
		[ "$(uci -q get "network.${s}.name")" = "br-lan" ] && { echo "$s"; return 0; }
	done
	return 1
}

case "${1:-status}" in
	dumb)
		BR="$(find_br)"
		uci -q delete "network.${BR}.ports" || true
		for p in lan0 lan1 lan2 eth1; do
			uci add_list "network.${BR}.ports=${p}"
		done
		uci -q delete network.wan || true
		uci -q delete network.wan6 || true
		uci set network.lan.proto='dhcp'
		uci set network.lan.hostname='mr90x'
		uci -q delete network.lan.ipaddr || true
		uci -q delete network.lan.ip6assign || true
		uci set network.lan6='interface'
		uci set network.lan6.proto='dhcpv6'
		uci set network.lan6.device='@lan'
		uci set network.lan6.reqaddress='try'
		uci set network.lan6.reqprefix='no'
		uci commit network
		uci set dhcp.lan.ignore='1'
		uci set dhcp.lan.dhcpv4='disabled'
		uci set dhcp.lan.dhcpv6='disabled'
		uci set dhcp.lan.ra='disabled'
		uci set dhcp.lan.ndp='disabled'
		uci -q delete dhcp.wan6 || true
		uci commit dhcp
		for svc in dnsmasq odhcpd firewall; do
			/etc/init.d/"$svc" stop >/dev/null 2>&1 || true
			/etc/init.d/"$svc" disable >/dev/null 2>&1 || true
		done
		(sleep 1; /etc/init.d/network reload) >/dev/null 2>&1 &
		echo "Switched to DUMB AP mode (DHCP client mr90x.lan / mr90x.local)"
		;;
	router)
		BR="$(find_br)"
		uci -q delete "network.${BR}.ports" || true
		for p in lan0 lan1 lan2; do
			uci add_list "network.${BR}.ports=${p}"
		done
		uci -q delete network.lan6 || true
		uci set network.lan.proto='static'
		uci set network.lan.ipaddr='192.168.10.1/24'
		uci set network.lan.ip6assign='64'
		uci set network.wan='interface'
		uci set network.wan.device='eth1'
		uci set network.wan.proto='dhcp'
		uci set network.wan.ipv6='auto'
		uci set network.wan6='interface'
		uci set network.wan6.device='eth1'
		uci set network.wan6.proto='dhcpv6'
		uci set network.wan6.reqaddress='try'
		uci set network.wan6.reqprefix='auto'
		uci commit network
		uci set dhcp.lan.ignore='0'
		uci set dhcp.lan.dhcpv4='server'
		uci set dhcp.lan.ra='relay'
		uci set dhcp.lan.dhcpv6='relay'
		uci set dhcp.lan.ndp='relay'
		uci set dhcp.wan6='dhcp'
		uci set dhcp.wan6.interface='wan6'
		uci set dhcp.wan6.ignore='0'
		uci set dhcp.wan6.master='1'
		uci set dhcp.wan6.ra='relay'
		uci set dhcp.wan6.dhcpv6='relay'
		uci set dhcp.wan6.ndp='relay'
		uci commit dhcp
		for svc in firewall dnsmasq odhcpd; do
			/etc/init.d/"$svc" enable >/dev/null 2>&1 || true
		done
		(sleep 1; /etc/init.d/network reload; sleep 2; /etc/init.d/firewall restart; /etc/init.d/dnsmasq restart; /etc/init.d/odhcpd restart) >/dev/null 2>&1 &
		echo "Switched to ROUTER mode (192.168.10.1/24 + WAN eth1 + IPv6 relay)"
		;;
	status)
		echo "lan.proto=$(uci -q get network.lan.proto || echo unset)"
		echo "lan.ipaddr=$(uci -q get network.lan.ipaddr || echo dhcp)"
		echo "wan.proto=$(uci -q get network.wan.proto || echo none)"
		;;
	*)
		echo "Usage: $0 {dumb|router|status}" >&2
		exit 1
		;;
esac
