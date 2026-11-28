#!/bin/sh
# brainvault-lan-guard: refuse NEW connections to selected Docker-published ports
# when they arrive on the local-network interface. Idempotent.
#   LAN_IF  interface facing the local network (required except for status);
#           read from the file named by BV_LAN_GUARD_CONF (default /etc/default/brainvault-lan-guard) when unset
#   PORTS   space-separated TCP ports (default: "3001 8080")
# Usage: brainvault-lan-guard [apply|remove|status]
set -u
CONF="${BV_LAN_GUARD_CONF:-/etc/default/brainvault-lan-guard}"
if [ -z "${LAN_IF:-}" ] && [ -r "$CONF" ]; then . "$CONF"; fi
LAN_IF="${LAN_IF:-}"
PORTS="${PORTS:-3001 8080}"
ACTION="${1:-apply}"
if [ "$ACTION" != "status" ] && [ -z "$LAN_IF" ]; then echo "LAN_IF not set" >&2; exit 2; fi
iptables -n -L DOCKER-USER >/dev/null 2>&1 || iptables -N DOCKER-USER || exit 1
rule() {
  iptables "$1" DOCKER-USER -i "$LAN_IF" -p tcp -m conntrack --ctstate NEW \
    --ctorigdstport "$2" --ctdir ORIGINAL -m comment --comment bv-lan-guard -j DROP
}
case "$ACTION" in
  apply)  for p in $PORTS; do rule -C "$p" 2>/dev/null || rule -I "$p" || exit 1; done ;;
  remove) for p in $PORTS; do while rule -C "$p" 2>/dev/null; do rule -D "$p" || exit 1; done; done ;;
  status) iptables -S DOCKER-USER | grep bv-lan-guard ;;
  *) echo "usage: $0 [apply|remove|status]" >&2; exit 2 ;;
esac
