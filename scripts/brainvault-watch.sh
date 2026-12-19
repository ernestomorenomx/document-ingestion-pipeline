#!/bin/bash
# brainvault-watch (BV-F-029): notify when the ingestion workflow keeps failing, stops running,
# or a queue task is stuck. A systemd timer runs it every 5 minutes as root.
# Settings come from ${BV_WATCH_ENV:-/etc/brainvault/watch.env}:
#   NTFY_TOPIC, WF_ID (ingestion workflow id), N8N_DB (path of the orchestrator SQLite file): required
#   HC_URL (optional): outside dead-man's-switch address, pinged on every run; the outside service alerts when pings stop
#   EXPECT (optional): space-separated container:network pairs, e.g. "n8n:brainvault-net"; alerts when a container is not running or not on that network (BV-F-030)
#   NTFY_SERVER (default https://ntfy.sh), PG (default postgres-brainvault), STATE_DIR (default /var/lib/brainvault-watch)
# Usage: brainvault-watch.sh [--test]   --test sends one test message.
# Testing: BV_WATCH_DRY=1 prints the message instead of sending it.
# shortcut: only alerts, does not restart anything; a stopped server is seen only through the HC_URL ping stopping.
set -u
ENVF=${BV_WATCH_ENV:-/etc/brainvault/watch.env}
[ -f "$ENVF" ] && . "$ENVF"
: "${NTFY_TOPIC:?missing NTFY_TOPIC}" "${WF_ID:?missing WF_ID}" "${N8N_DB:?missing N8N_DB}"
SERVER=${NTFY_SERVER:-https://ntfy.sh}; PG=${PG:-postgres-brainvault}; STATE=${STATE_DIR:-/var/lib/brainvault-watch}
FAILS=${BV_WATCH_FAILS:-5}; STALE=${BV_WATCH_STALE:-300}; STUCK_MIN=${BV_WATCH_STUCK_MIN:-180}; REMIND=${BV_WATCH_REMIND:-21600}
mkdir -p "$STATE"

send(){ # title, message, priority
  if [ -n "${BV_WATCH_DRY:-}" ]; then echo "NOTIFY [$3] $1: $2"; return 0; fi
  curl -fsS -m 15 -H "Title: $1" -H "Priority: $3" -d "$2" "$SERVER/$NTFY_TOPIC" >/dev/null \
    || { logger -t brainvault-watch "notification failed"; return 1; }
}
[ "${1:-}" = "--test" ] && { send "BrainVault watch" "test message" default; exit $?; }

OUT=$(python3 -I - "$N8N_DB" "$WF_ID" <<'PY' 2>/dev/null
import sqlite3, sys
from datetime import datetime, timezone
db, wf = sys.argv[1:3]
c = sqlite3.connect("file:%s?mode=ro" % db, uri=True, timeout=10)
rows = c.execute("select status, startedAt from execution_entity where workflowId=? order by id desc limit 20", (wf,)).fetchall()
n = 0
for s, _ in rows:
    if s != "error": break
    n += 1
age = -1
if rows:
    t = datetime.fromisoformat(str(rows[0][1]).replace("T", " ").replace("Z", "")).replace(tzinfo=timezone.utc)
    age = int((datetime.now(timezone.utc) - t).total_seconds())
print(n, age)
PY
)
REASONS=""
if [ -z "$OUT" ]; then REASONS="cannot read the orchestrator history;"
else
  set -- $OUT; CONSEC=$1; AGE=$2
  [ "$CONSEC" -ge "$FAILS" ] && REASONS="$REASONS ingestion failed $CONSEC times in a row;"
  if [ "$AGE" -lt 0 ]; then REASONS="$REASONS no ingestion execution found;"
  elif [ "$AGE" -gt "$STALE" ]; then REASONS="$REASONS no ingestion execution for ${AGE}s;"; fi
fi
STUCK=$(docker exec "$PG" psql -U brainvault -X -q -At -d brainvault -c "select count(*) from processing_queue where (status='processing' and lease_expires_at < now()) or (status='queued' and created_at < now() - interval '$STUCK_MIN minutes')" </dev/null 2>/dev/null)
case "$STUCK" in
  ''|*[!0-9]*) REASONS="$REASONS cannot read the queue;";;
  0) ;;
  *) REASONS="$REASONS $STUCK queue task(s) stuck;";;
esac

for pair in ${EXPECT:-}; do
  c=${pair%%:*}; nt=${pair#*:}
  NETS=$(docker inspect -f '{{if .State.Running}}up{{range $k,$v := .NetworkSettings.Networks}} {{$k}}{{end}}{{end}}' "$c" 2>/dev/null </dev/null)
  if [ -z "$NETS" ]; then REASONS="$REASONS $c is not running;"
  else case " $NETS " in *" $nt "*) ;; *) REASONS="$REASONS $c is not on network $nt;";; esac; fi
done

NEW=OK; [ -n "$REASONS" ] && NEW=BAD
OLD=OK; LAST=0; [ -f "$STATE/state" ] && read -r OLD LAST < "$STATE/state"
NOW=$(date +%s)
if [ "$NEW" = BAD ]; then
  if [ "$OLD" != BAD ] || [ $((NOW - LAST)) -ge "$REMIND" ]; then
    logger -t brainvault-watch "BAD:$REASONS"
    send "BrainVault ALERT" "$REASONS" urgent && echo "BAD $NOW" > "$STATE/state"
  fi
elif [ "$OLD" = BAD ]; then
  logger -t brainvault-watch "recovered"
  send "BrainVault recovered" "ingestion and queue look healthy again" default && echo "OK $NOW" > "$STATE/state"
else
  echo "OK $NOW" > "$STATE/state"
fi

# Outside check: ping every run, whatever the state; silence tells the outside service the server or its network is down.
if [ -n "${HC_URL:-}" ]; then
  if [ -n "${BV_WATCH_DRY:-}" ]; then echo "PING"
  else curl -fsS -m 10 --retry 2 -o /dev/null "$HC_URL" || logger -t brainvault-watch "outside ping failed"; fi
fi
