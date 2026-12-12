# CLAUDE.md - document-ingestion-pipeline

## Project Overview

Self-hosted pipeline: PDF/DOCX/EPUB → Markdown with SHA-256 dedup in PostgreSQL 16. n8n 2.27.4 orchestrates a MarkItDown converter and a Tesseract OCR fallback, on a Debian homelab server. The repo is an audit trail: findings (BV-F-NNN), change records (CR-NNN), decisions (ADR-NNN).

## Key Files and Locations

- **Gate code**: `n8n/gate/gate.js` — pure metadata filter, pasted into n8n Code node
- **Gate tests**: `tests/gate/run_gate_tests.js` — Node.js, no dependencies
- **Known defect test**: `tests/gate/known_defect_marker.test.js` — BV-F-003
- **Synthetic fixtures**: `tests/fixtures/synthetic/gate/manifest.json`
- **Schema**: `sql/001_init_schema.sql`, `sql/002_queue_lease_and_classification.sql`
- **Scripts**: `scripts/backup-postgres.sh`, `scripts/backup-vaultwarden.sh`, `scripts/brainvault-ocr.sh`, `scripts/sanitize-n8n-export.py`
- **Findings**: `docs/audit/findings/BV-F-*.md` (statuses per ADR-008)
- **Change records**: `docs/operations/changes/CR-*.md` (append-only via Addendum)
- **ADRs**: `docs/architecture/decisions/ADR-*.md`
- **Design notes**: `docs/architecture/design/DN-*.md`
- **Generated index**: `docs/findings/README.md` (via `scripts/ops/gen_index.py`)

## How to Test

```bash
# Gate tests
node tests/gate/run_gate_tests.js

# Known defect test (BV-F-003)
node tests/gate/known_defect_marker.test.js

# Regenerate findings index
python3 scripts/ops/gen_index.py

# Lint documentation
python3 scripts/ops/lint_docs.py

# PostgreSQL migration test (requires local PG 16)
cd /tmp && initdb -D pg_test -U brainvault --auth=trust -E UTF8 && pg_ctl -D pg_test -o "-k /tmp/pg_test -c listen_addresses=''" start && psql -h /tmp/pg_test -U brainvault -d postgres -f /path/to/sql/001_init_schema.sql && psql -h /tmp/pg_test -U brainvault -d postgres -f /path/to/sql/002_queue_lease_and_classification.sql && pg_ctl -D pg_test stop
```

## Development Rules

1. **No commits/pushes** — deliver to `handoff/`
2. **Sanitize everything** — run public-scan pattern before delivering
3. **Test with real PostgreSQL** — mutation-test your tests
4. **Use `python3 -I`** when reading untrusted files
5. **ASCII only in production scripts** — `set -u`, `die()` with `ABORTA:`
6. **Finding states only**: `OPEN`, `ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING`, `RESOLVED`
7. **CRs are append-only** — corrections go in `## Addendum (YYYY-MM-DD)`

## Agents

- **Builder** (`.claude/agents/builder.md`): Implements changes, writes code, runs tests
- **Verifier** (`.claude/agents/verifier.md`): Fresh context, re-runs tests, tries to break, PASS/FAIL with evidence
- **Scribe** (`.claude/agents/scribe.md`): Writes HANDOFF.md, ADRs, CRs, finding files

## Hooks

- **PreToolUse** (`scripts/ops/hooks/public_scan.sh`): Blocks Write/Edit on `docs/`, `sql/`, `scripts/`, `n8n/`, `tests/` if public-scan pattern matches; blocks `--no-verify` in git commands

## CI

- `docs/ci/ci.yml.pending`: planned workflow (bash -n, shellcheck, gate tests, SQL migrations on PG16 service, public scan, doc lint). Not active: the publishing token lacks the `workflow` scope, so `.github/` does not exist yet

## Library

- `scripts/ops/lib.sh`: `die()`, gates, approval prompt, backup verify, scan, publish helpers
- `scripts/ops/run.sh`: Template for production scripts

## Agent Workflow

See `docs/AGENT_WORKFLOW.md` for the Builder → Verifier → Scribe handoff protocol.