# BV-F-009: Orchestrator SQLite database is oversized with no retention policy

- Status: RESOLVED
- Priority: P1
- Component: ops
- Aliases: n8n audit H09
- Evidence (required): the orchestrator's SQLite file is about 15 GB with roughly 10,000 stored executions, while the document corpus is a few tens of megabytes.
- Hypothesis (required): execution data, including binaries, accumulates without pruning. Disproved if a retention setting is already enforced.
- Impact: slow backups, risk of disk pressure, and a large blast radius for any corruption.
- Decision: none yet; retention window (for example 14 days) to be set after a verified backup.
- Change record: CR-022 (compaction) and CR-035 (measurement on 2026-12-19: 188 MB, 10107 executions, oldest from 2026-12-13, no copy of the old file left on disk).
- Verification (required to close): size and execution count after pruning, plus a successful scheduled run afterwards.

## Addendum (2026-11-29)
CR-022 compacted the workflow engine database from 14.36 GB to 134.6 MB; the space was free pages, not live data, and live executions were about ten thousand successful ones. The status is unchanged until the file is observed over time and the original file is removed.

## Addendum (2026-12-11)
The workflow engine database file measured 134.6 MB after CR-022 and 183.4 MB on 2026-12-11, about 45 MB of growth in twelve days at one ingestion execution per minute. No retention setting was changed. The status is unchanged until the growth is observed over a longer period.

## Addendum (2026-12-19)
The database file measured 188 MB, with no free reclaimable space and 10107 stored executions, the oldest from 2026-12-13. Growth since 2026-12-11 was about 5 MB in eight days. No retention variable is set; the count agrees with the default cap of the product, which is inferred. A search of the whole root filesystem found no copy of the former 14 GB file. Closed on that measurement (CR-035). Retention rests on a product default, not on a setting we own; see the residual risk of CR-035.
