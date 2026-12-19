# document-ingestion-pipeline

Self-hosted pipeline that turns PDF, DOCX and EPUB files into Markdown, with SHA-256 deduplication in PostgreSQL 16. n8n 2.27.4 orchestrates a MarkItDown converter and a Tesseract OCR fallback. It runs on a Debian homelab server.

This repository is also an audit trail: each problem found in production is written down as a finding with its evidence, and each change as a change record with its backup, rollback and verification.

## Current status

| Area | State |
| --- | --- |
| Ingestion gate: rejects lock files, hidden and temporary files, unsafe names; an empty input folder is not an error | Deployed and verified in production (CR-003) |
| Daily PostgreSQL backup with a tested restore and an offsite copy | Verified (CR-013, CR-014); the offsite copy is manual and was repeated in CR-027 |
| Daily backup of the password manager's data | Verified (CR-005) |
| Orchestrator workflows and credentials | Copied off the server by hand with checksums (CR-027); restore of the database and key decryption tested (CR-029, BV-F-017); the copy is manual |
| Processing states, claims and retries | In production since CR-019: queue with lease, classified failures, quarantine. Concurrent executions inside the orchestrator are not tested |
| OCR that never reports partial text as complete | Deployed (CR-020, CR-020b); the partial outcome was verified only on a rehearsal database |
| Throughput | One document per execution, every 60 seconds (CR-023); a lot of 8 synthetic documents took 488 s |
| Clean restart after a server reboot | Verified by four reboot tests with the private network up (CR-015, CR-024, CR-025, CR-026); a boot with it logged out left the orchestrator and the container manager stopped and needed manual repair (CR-030, BV-F-030) |
| Alerts when ingestion fails | Phone notification from a timer on the server, every 5 minutes (CR-031, CR-033, BV-F-029) and a container network check (BV-F-030); an outside ping for a server that is off is installed but its alert is not yet shown to arrive |
| Workflow definition in this repository | Current sanitized export (CR-028); the compose files still describe an older state |
| Logical document identity model | Designed (ADR-002, ADR-006, ADR-011), not implemented |

Known limitations of the deployed flow: the OCR branch starts only when the converter returns fewer than 50 characters, the conversion path without OCR has no page count, a corrupt file that the converter reads as plain text still ends as ready (BV-F-002), the registration statement scans the document table on every execution because of a type mismatch, which is negligible at the current size (BV-F-028), output names come from file names (BV-F-015), and one superuser database role is shared (BV-F-025). Findings BV-F-001 through BV-F-030 are documented in `docs/audit/findings/`; the current status of each is in `docs/findings/README.md`.

## Repository layout

| Path | What it holds |
| --- | --- |
| `n8n/gate/gate.js` | The ingestion gate, pasted into an n8n Code node |
| `n8n/flows/` | Sanitized workflow exports: the original flow, the one with the gate and the current one with the queue and OCR report |
| `deploy/production.compose.yml` | Describes the deployed stack with pinned image versions. The running containers were not created from it |
| `docker-compose.yml` | An early reference stack. It does not match the deployment: different images, a different n8n storage and no file-sync service |
| `sql/` | The schema taken from production, and the archived prototype |
| `scripts/` | Backup scripts, the OCR script, the export sanitizer, load-test and status tools, boot helpers and the network guard |
| `tests/` | Synthetic fixtures with expected results and the gate test runner |
| `docs/` | Design notes, findings, change records, and generated index |

## Try it

The gate tests need Node.js only:

    node tests/gate/run_gate_tests.js

To regenerate the synthetic fixtures (Python 3, standard library only):

    python3 tests/fixtures/synthetic/gate/generate.py

Run the OCR script tests (needs Tesseract and Poppler):

    bash tests/ocr/ocr_v2_test.sh

Measure the registration statement against a throwaway PostgreSQL server, never production (BV-F-004, BV-F-028):

    PGHOST=<scratch socket folder> PGUSER=<superuser> bash tests/db/bvf004_lookup_bench.sh 1000 10000

Run the known-defect test for BV-F-003:

    node tests/gate/known_defect_marker.test.js

Regenerate the findings index:

    python3 scripts/ops/gen_index.py

Lint documentation:

    python3 scripts/ops/lint_docs.py

## Deployment

There is no one-command deployment. Copy `.env.example` to `.env` and fill it in, use `deploy/production.compose.yml` as the description of the stack, import a flow from `n8n/flows/`, replace the `<...>` placeholders with your own paths and link your credentials.

## Safety rules

Real documents, secrets and database dumps never enter Git: `.gitignore` blocks them, the fixtures are generated from scratch, and workflow exports go through `scripts/sanitize-n8n-export.py`, which refuses to write if any real value survives.

## Author

Ernesto Moreno - @ernestomorenomx  
HSE Consultant and Automation Engineer - Culiacan, Sinaloa, MX