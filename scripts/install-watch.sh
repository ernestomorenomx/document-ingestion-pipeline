#!/bin/bash
# Installs brainvault-watch and its systemd timer (BV-F-029). Run on the server: sudo scripts/install-watch.sh WORKFLOW_ID N8N_DB_PATH
# Creates /etc/brainvault/watch.env (owner-only) with a random notification topic on first run; never overwrites it.
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
[ $# = 2 ] || { echo "usage: sudo $0 WORKFLOW_ID N8N_DB_PATH"; exit 2; }
[ -f "$2" ] || { echo "no such file: $2"; exit 2; }
SRC=$(cd "$(dirname "$0")/.." && pwd)
install -d -m 700 /etc/brainvault /var/lib/brainvault-watch
if [ ! -f /etc/brainvault/watch.env ]; then
  T=bv-$(head -c 48 /dev/urandom | base64 | tr -dc 'a-z0-9' | head -c 24)
  (umask 077; printf 'NTFY_TOPIC=%s\nWF_ID=%s\nN8N_DB=%s\n' "$T" "$1" "$2" > /etc/brainvault/watch.env)
fi
install -m 755 "$SRC/scripts/brainvault-watch.sh" /usr/local/bin/brainvault-watch.sh
install -m 644 "$SRC/deploy/systemd/brainvault-watch.service" "$SRC/deploy/systemd/brainvault-watch.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now brainvault-watch.timer
echo "installed. Subscribe your phone to the topic in /etc/brainvault/watch.env (owner-only), then run: sudo brainvault-watch.sh --test"
