#!/bin/bash
# brainvault-status (CR-023): read-only snapshot of the ingestion pipeline.
# Usage: brainvault-status.sh [MINUTES]   (window for the throughput figures, default 60)
# Settings come from ${BV_ENV:-$HOME/.brainvault.env}: INGEST (input base folder), PG (database container),
# N8N (container name, default n8n). The workflow engine section needs sudo and is skipped without it.
set -u
MIN=${1:-60}
case "$MIN" in ''|*[!0-9]*) echo "usage: $0 [MINUTES]"; exit 2;; esac
ENVF=${BV_ENV:-$HOME/.brainvault.env}
[ -f "$ENVF" ] && . "$ENVF"
INGEST=${INGEST:-}; PG=${PG:-postgres-brainvault}; N8N=${N8N:-n8n}
q(){ docker exec "$PG" psql -U brainvault -X -q -At -v ON_ERROR_STOP=1 -d brainvault "$@" </dev/null; }
docker ps -q -f "name=^$PG$" | grep -q . || { echo "ABORT: database container is not running"; exit 1; }
echo "== queue (by type and status)"
q -F ' | ' -c "select task_type, status, count(*) from processing_queue group by 1,2 order by 1,2"
echo "oldest queued task (minutes): $(q -c "select coalesce(round(extract(epoch from now() - min(created_at))/60),0) from processing_queue where status='queued'")"
echo "== documents by status"
q -F ' | ' -c "select status, count(*) from document group by 1 order by 2 desc"
echo "== throughput, last $MIN min"
q -F ' | ' -c "select 'documents registered', count(*)::text from document where created_at > now() - interval '$MIN minutes' union all select 'tasks finished', count(*)::text from processing_queue where status='done' and finished_at > now() - interval '$MIN minutes' union all select 'task seconds avg / max', coalesce(round(avg(extract(epoch from finished_at - started_at))::numeric,1)::text,'-') || ' / ' || coalesce(round(max(extract(epoch from finished_at - started_at))::numeric,1)::text,'-') from processing_queue where status='done' and finished_at > now() - interval '$MIN minutes'"
echo "== needs review / quarantine (up to 10)"
q -F ' | ' -c "select status, left(original_name, 60), created_at::timestamp(0) from document where status in ('partial','low_confidence','quarantine') order by created_at desc limit 10"
if [ -n "$INGEST" ] && [ -d "$INGEST/_entrada" ]; then
  echo "== input folder"
  N_IN=$(find "$INGEST/_entrada" -maxdepth 1 -type f ! -name '*.procesando' | wc -l)
  MB=$(find "$INGEST/_entrada" -maxdepth 1 -type f ! -name '*.procesando' -printf '%s\n' | awk '{s+=$1} END {printf "%.1f", s/1048576}')
  OLD=$(find "$INGEST/_entrada" -maxdepth 1 -type f ! -name '*.procesando' -printf '%T@\n' | sort -n | head -1)
  echo "files waiting: $N_IN ($MB MB); oldest waiting (minutes): $( [ -n "$OLD" ] && awk -v o="$OLD" -v n="$(date +%s)" 'BEGIN {printf "%d", (n-o)/60}' || echo 0)"
  echo "processing markers: $(find "$INGEST/_entrada" -maxdepth 1 -name '*.procesando' | wc -l)"
fi
echo "== disk"
df -h / | tail -1
if sudo -n true 2>/dev/null; then
  SRC=$(docker inspect "$N8N" --format '{{range .Mounts}}{{if eq .Destination "/home/node/.n8n"}}{{.Source}}{{end}}{{end}}' 2>/dev/null)
  if [ -n "$SRC" ] && sudo test -f "$SRC/database.sqlite"; then
    echo "== workflow engine, last $MIN min"
    sudo python3 -I - "$SRC/database.sqlite" "$MIN" <<'PYEOF'
import sqlite3, sys
con = sqlite3.connect("file:" + sys.argv[1] + "?mode=ro", uri=True, timeout=30)
m = "-%d minutes" % int(sys.argv[2])
rows = con.execute("select w.name, e.status, count(*), round(avg((julianday(e.stoppedAt)-julianday(e.startedAt))*86400.0),1), round(max((julianday(e.stoppedAt)-julianday(e.startedAt))*86400.0),1) from execution_entity e join workflow_entity w on w.id=e.workflowId where e.startedAt > datetime('now', ?) and e.stoppedAt is not null group by 1,2 order by 1,2", (m,)).fetchall()
for r in rows: print("  %s | %s | n=%s | avg %ss | max %ss" % r)
print("  database file: %.1f MB" % (__import__("os").path.getsize(sys.argv[1]) / 1048576.0))
PYEOF
  fi
else
  echo "(workflow engine section skipped: no passwordless sudo; run 'sudo -v' first to include it)"
fi
