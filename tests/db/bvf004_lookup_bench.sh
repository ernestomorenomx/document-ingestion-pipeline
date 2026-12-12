#!/bin/bash
# BV-F-004: compare the old whole-table read with the registration statement used since CR-019.
# Runs on a THROWAWAY PostgreSQL server only (PGHOST, PGUSER must point at a scratch instance).
# usage: tests/db/bvf004_lookup_bench.sh N [N...]    N = cumulative number of synthetic documents
# env:   BV_BENCH_MD5S = size of each synthetic document in 32-byte blocks (default 300, about 10 KB)
set -u
[ $# -ge 1 ] || { echo "usage: $0 N [N...]"; exit 2; }
R=$(cd "$(dirname "$0")/../.." && pwd)
MD5S=${BV_BENCH_MD5S:-300}
D=bvbench_$$; T=$(mktemp -d); trap 'psql -X -q -At -d postgres -c "drop database if exists '"$D"'" >/dev/null 2>&1; rm -rf "$T"' EXIT
python3 -I -c 'import json,sys;d=json.load(open(sys.argv[1]));q=[n for n in d["nodes"] if n["name"]=="Registrar y encolar"][0]["parameters"]["query"];print(q.rstrip().rstrip(";"))' "$R/n8n/flows/document_ingestion_v3_queue_ocr_report.json" > "$T/register.sql" || { echo "cannot read the statement"; exit 1; }
psql -X -q -At -d postgres -c "create database $D" || exit 1
q(){ psql -X -q -At -v ON_ERROR_STOP=1 -d "$D" "$@"; }
q -f "$R/sql/001_init_schema.sql" >/dev/null && q -f "$R/sql/002_queue_lease_and_classification.sql" >/dev/null || { echo "schema failed"; exit 1; }
q -c "alter table document disable trigger trigger_update_tsv" >/dev/null
run(){ # one execution of the registration statement, rolled back; prints Execution Time and the top Buffers line
  printf '\\set c `cat %s/c.json`\nbegin;\nprepare s(jsonb) as %s;\nexplain (analyze, buffers, timing off) execute s(:'"'c'"');\nrollback;\n' "$T" "$(cat "$T/register.sql")" > "$T/run.sql"
  psql -X -q -At -d "$D" -f "$T/run.sql" 2>&1
}
echo "N_docs | doc_MB | old_read_s | old_MB_sent | new_new_hash_ms | new_dup_hash_ms | new_20_files_ms | new_20_files_buffers"
have=0
for N in "$@"; do
  q -c "insert into document (hash_sha256, original_name, mime_type, raw_path, content_md, status)
        select md5(g::text)||md5((g+1)::text),'f'||g||'.pdf','application/pdf','/raw/f'||g,
               (select string_agg(md5(random()::text||g||i),'') from generate_series(1,$MD5S) i),'ready'
          from generate_series($have+1,$N) g" >/dev/null; have=$N
  q -c "vacuum analyze document" >/dev/null
  MB=$(q -c "select round(pg_total_relation_size('document')/1048576.0)")
  S=$(date +%s.%N); BYTES=$(q -c "select hash_sha256, status, content_md from document" | wc -c); E=$(date +%s.%N)
  OLD=$(echo "$E - $S" | bc -l | cut -c1-5)
  printf '[{"hash_sha256":"%s","filename":"x.pdf","raw_path":"/raw/x","mime_type":"application/pdf"}]' "$(printf 'f%.0s' $(seq 64))" > "$T/c.json"; T1=$(run | awk '/Execution Time/{print $3}')
  printf '[{"hash_sha256":"%s","filename":"y.pdf","raw_path":"/raw/y","mime_type":"application/pdf"}]' "$(q -c "select hash_sha256 from document order by random() limit 1")" > "$T/c.json"; T2=$(run | awk '/Execution Time/{print $3}')
  q -c "select jsonb_agg(jsonb_build_object('hash_sha256',hash_sha256,'filename',original_name,'raw_path',raw_path,'mime_type',mime_type)) from (select * from document order by random() limit 20) s" > "$T/c.json"
  OUT=$(run); T3=$(echo "$OUT" | awk '/Execution Time/{print $3}'); B3=$(echo "$OUT" | grep -m1 'Buffers:' | sed 's/^ *Buffers: //')
  echo "$N | $MB | $OLD | $((BYTES/1048576)) | $T1 | $T2 | $T3 | $B3"
done
