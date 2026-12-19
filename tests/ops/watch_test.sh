#!/bin/bash
# Test of scripts/brainvault-watch.sh with a throwaway SQLite file and a fake docker. Needs python3.
set -u
cd "$(dirname "$0")/../.." || exit 1
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir "$W/bin"; export BV_WATCH_DRY=1 BV_WATCH_ENV="$W/env" STATE_DIR="$W/state" PATH="$W/bin:$PATH"
printf 'NTFY_TOPIC=t\nWF_ID=wf1\nN8N_DB=%s/n8n.sqlite\n' "$W" > "$W/env"
printf '#!/bin/sh\nif [ "$1" = inspect ]; then cat "%s/insp" 2>/dev/null; else cat "%s/stuck" 2>/dev/null || echo 0; fi\n' "$W" "$W" > "$W/bin/docker"; chmod +x "$W/bin/docker"
printf '#!/bin/sh\nexit 0\n' > "$W/bin/logger"; chmod +x "$W/bin/logger"
mk(){ python3 -I - "$W/n8n.sqlite" "$@" <<'PY'
import sqlite3, sys
from datetime import datetime, timedelta, timezone
c = sqlite3.connect(sys.argv[1]); c.execute("drop table if exists execution_entity")
c.execute("create table execution_entity(id integer primary key, workflowId, startedAt, status)")
age = int(sys.argv[2]); t = datetime.now(timezone.utc) - timedelta(seconds=age)
for i, s in enumerate(sys.argv[3:], 1):
    c.execute("insert into execution_entity values(?,?,?,?)", (i, "wf1", (t - timedelta(minutes=len(sys.argv[3:]) - i)).strftime("%Y-%m-%d %H:%M:%S.000"), s))
c.commit()
PY
}
fail=0; ck(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected $3, got $2)"; fail=1; fi; }
run(){ bash scripts/brainvault-watch.sh; }
rm -rf "$W/state"; mk 30 success success success
ck "healthy is silent" "$(run)" ""
mk 30 error error error error error error
ck "6 errors alert once" "$(run | grep -c 'ALERT')" 1
ck "same trouble stays silent" "$(run)" ""
mk 30 success error success
ck "recovery message" "$(run | grep -c 'recovered')" 1
mk 900 success success
ck "stale execution alerts" "$(run | grep -c 'no ingestion execution for')" 1
mk 30 success; run >/dev/null
echo 2 > "$W/stuck"
ck "stuck tasks alert" "$(run | grep -c 'queue task')" 1
mk 30 success; echo 0 > "$W/stuck"
ck "no outside ping without HC_URL" "$(run | grep -c PING)" 0
echo "HC_URL=https://example.invalid/x" >> "$W/env"
ck "outside ping on a healthy run" "$(run | grep -c PING)" 1
mk 30 error error error error error error
ck "outside ping also when failing" "$(run | grep -c PING)" 1
rm -f "$W/stuck"; mk 30 success; echo "EXPECT=\"n8n:brainvault-net\"" >> "$W/env"
echo "up bridge brainvault-net" > "$W/insp"; rm -rf "$W/state"
ck "container on its network is silent" "$(run | grep -c 'ALERT')" 0
echo "up bridge" > "$W/insp"
ck "container off its network alerts" "$(run | grep -c 'not on network brainvault-net')" 1
: > "$W/insp"; rm -rf "$W/state"
ck "stopped container alerts" "$(run | grep -c 'n8n is not running')" 1
rm -f "$W/insp"; rm -f "$W/n8n.sqlite"; rm -rf "$W/state"
ck "unreadable history alerts" "$(run | grep -c 'cannot read the orchestrator history')" 1
exit $fail
