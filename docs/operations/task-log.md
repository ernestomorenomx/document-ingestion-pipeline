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
| CR-015 | 2026-11-03 | Docker starts after the private-network daemon | BV-F-016 (supporting) | Verified (reboot tests 2026-12-04 and 2026-12-05) |
| CR-016 | 2026-11-08 | n8n published only on the private-network address | BV-F-022 | Verified |
| CR-017 | 2026-11-08 | Stopped rollback containers removed | BV-F-025 (credentials), hygiene | Verified |
| CR-018 | 2026-11-08 | Queue claim with lease and extraction classification primitives | BV-F-003, BV-F-013, BV-F-002 (DB side) | Verified (database; workflow migrated in CR-019) |
| CR-019 | 2026-11-29 | Ingestion workflow claims work through the queue and writes classified results | BV-F-003, BV-F-002, BV-F-004, BV-F-007, BV-F-013 | Verified (concurrent executions inside the orchestrator not tested) |
| CR-020 | 2026-11-29 | OCR script v2 with per-page limits and an outcome report | BV-F-005 (partially) | Verified (workflow ignored the report until CR-020b) |
| CR-020b | 2026-11-29 | Ingestion workflow reads the OCR report and classifies by page count | BV-F-005, BV-F-002 | Verified (partial outcome only on a rehearsal database) |
| CR-021 | 2026-11-27 | Local-network access to two published container ports refused; unused web server stopped | BV-F-016, BV-F-024 | Verified (external test recorded; not re-tested from the local network after the reboot) |
| CR-022 | 2026-11-29 | Workflow engine database compacted to release free pages | BV-F-009 | Verified (original file removed 2026-11-30) |
| CR-023 | 2026-12-01 | Ingestion workflow interval set to 60 seconds, plus load-test and status tooling | none (capacity change) | Verified |
| CR-024 | 2026-12-04 | n8n fixed address moved outside the dynamic range of the internal network | none (found by a reboot test) | Verified (reboot test 2026-12-05) |
| CR-025 | 2026-12-04 | Docker waits for the Tailscale address before starting containers | none (found by a reboot test) | Verified (reboot test 2026-12-05) |
| CR-026 | 2026-12-05 | Portainer recreated after it lost its network | none (found by reboot tests) | Verified (login reported by the owner) |
| CR-027 | 2026-12-11 | Verified off-server copy of the orchestrator database and cleanup of old artifacts | BV-F-017 (partially), hygiene | Verified (restore not tested) |
| CR-028 | 2026-12-11 | Sanitized export of the active ingestion workflow published | BV-F-008 (partially) | Verified (import into a clean instance not tested) |
| CR-029 | 2026-12-12 | Restore test of the orchestrator database copy and removal of a stale rehearsal copy | BV-F-017, hygiene | Verified (no workflow run in the restored instance) |
| CR-030 | 2026-12-14 | Recovery after the private network login expired | BV-F-029, BV-F-030 (both open) | Verified (container manager still without a network) |
| CR-031 | 2026-12-16 | Ingestion watchdog installed and container manager recreated | BV-F-029 (architecture resolved), BV-F-030 (still open) | Verified (watchdog ran 2 days; outside check pending) |
| CR-032 | 2026-12-18 | Registration statement declares the candidate hash as char(64) | BV-F-028 | Verified (load test with 3 text documents, no duplicates; speed measured only on a throwaway server) |
| CR-033 | 2026-12-18 | Outside ping and container network check added to the watchdog | BV-F-029 (resolved), BV-F-030 (still open) | Verified (outside DOWN and UP emails received in a drill on 2026-12-19; network check tested on a simulated docker only) |
| CR-034 | 2026-12-19 | Live check that the gate skips Office lock files | BV-F-001 | Verified (rejection reason not observed live; offline tests cover it) |
| CR-035 | 2026-12-19 | Container log rotation rule and measurement of the orchestrator database | BV-F-031 (new, implementation pending), BV-F-009 (resolved) | Verified (daily timer run not yet observed) |

*Table generated from change record files in `docs/operations/changes/`.*