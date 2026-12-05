#!/bin/sh
# Waits until the tailscale0 interface has an IPv4 address (at most BV_WAIT_MAX seconds, default 90).
# It never fails, so Docker can always start. Used as ExecStartPre of docker.service (see CR-025).
i=0
max=${BV_WAIT_MAX:-90}
while [ "$i" -lt "$max" ]; do
  if ip -4 -o addr show tailscale0 2>/dev/null | grep -q 'inet 100\.'; then
    echo "tailscale0 has an IPv4 address after ${i}s"
    exit 0
  fi
  sleep 1
  i=$((i + 1))
done
echo "tailscale0 has no IPv4 address after ${i}s; continuing anyway"
exit 0
