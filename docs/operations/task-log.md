# Task log: Change records

| CR | Date | Title | Findings addressed | Status |
|----|------|-------|-------------------|--------|
| CR-002 | 2026-10-29 | Office lock file removed from the input folder | BV-F-001 | Verified |
| CR-003 | 2026-10-30 | Ingestion Gate v1 deployed in the ingest workflow | BV-F-001, BV-F-018, BV-F-019 | Verified |
| CR-004 | 2026-10-31 | Published flow export replaced by sanitized exports | BV-F-021 | Verified |
| CR-005 | 2026-10-31 | Daily backup of the password manager data | BV-F-020 | Verified |
| CR-006 | 2026-10-31 | Password manager updated from 1.36.0 to 1.37.3 | (none registered) | Verified |
| CR-007 | 2026-11-01 | Reset of the workflow engine owner account, evaluated and not executed | (related to BV-F-017, BV-F-022) | Evaluated only |
| CR-008 | 2026-11-01 | Administrator API key replaced by a least-privilege key | (none registered) | Verified |
| CR-009 | 2026-11-01 | Conversion service no longer published on the host | BV-F-016 (conversion service part) | Verified |
| CR-010 | 2026-11-01 | Container manager reachable only over the private network | BV-F-016 (container manager part) | Verified |
| CR-011 | 2026-11-01 | Container manager administrator password reset | (none registered) | Verified |
| CR-012 | 2026-11-03 | Dedicated database role for the messaging gateway | BV-F-025 (partially), BV-F-027 (discovered) | Verified |
| CR-013 | 2026-11-03 | Scheduled database backup also covers the messaging gateway database | BV-F-027 (partially) | Verified |
| CR-014 | 2026-11-03 | Database port restricted to the local host | BV-F-016 (database port) | Verified |
| CR-015 | 2026-11-03 | Docker starts after the private-network daemon | BV-F-016 (supporting) | Partially verified (no reboot test) |
| CR-016 | 2026-11-08 | n8n published only on the private-network address | BV-F-022 | Verified |
| CR-017 | 2026-11-08 | Stopped rollback containers removed | BV-F-025 (credentials), hygiene | Verified |
| CR-018 | 2026-11-08 | Queue claim with lease and extraction classification primitives | BV-F-003, BV-F-013, BV-F-002 (DB side) | Verified (DB only; workflow not migrated) |
| CR-021 | 2026-11-27 | Local-network access to two published container ports refused; unused web server stopped | BV-F-016, BV-F-024 | Applied; external test pending |
| CR-027 | 2026-12-11 | Verified off-server copy of the orchestrator database and cleanup of old artifacts | BV-F-017 (partially), hygiene | Verified (restore not tested) |
| CR-028 | 2026-12-11 | Sanitized export of the active ingestion workflow published | BV-F-008 (partially) | Verified (import into a clean instance not tested) |

*Table generated from change record files in `docs/operations/changes/`.*