# Audit findings BV-F-001 to BV-F-030

One finding per file. Statuses follow ADR-008.

| ID | Finding | Status | Priority | Component |
|---|---|---|---|---|
| BV-F-001 | Office temporary files reach the document processor | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P0 | gate |
| BV-F-002 | READY does not mean validated; no explicit failed or quarantined state | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | state |
| BV-F-003 | No transactional claim; orphan processing markers | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | state |
| BV-F-004 | Full-table query loads all extracted text on every run | RESOLVED | P1 | persistence |
| BV-F-005 | OCR capped at 20 pages and triggered only below 50 characters | RESOLVED | P1 | ocr |
| BV-F-006 | `raw_path` does not match the physical file location | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | persistence |
| BV-F-007 | Errors not classified; no retry or per-attempt trace | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | state |
| BV-F-008 | Repository does not match production; unpinned images | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | ops |
| BV-F-009 | Orchestrator SQLite database is oversized with no retention policy | OPEN | P1 | ops |
| BV-F-010 | Heavy documents inside the synced vault tree | OPEN | P2 | sync |
| BV-F-011 | Path-based identity; SHA-256 is not sufficient as logical identity | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P2 | persistence |
| BV-F-012 | Duplicate content across locations and generations | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P2 | persistence |
| BV-F-013 | `processing_queue` exists but is unused | RESOLVED | P2 | state |
| BV-F-014 | No automated, verified, secondary-copy database backup | RESOLVED | P1 | ops |
| BV-F-015 | Output name collisions on `<filename>.md` | OPEN | P2 | persistence |
| BV-F-016 | Services published on every network interface | OPEN | P1 | ops |
| BV-F-017 | Orchestrator workflows and credentials live outside the database backup | RESOLVED | P1 | ops |
| BV-F-018 | An empty input folder makes the file-read node fail | RESOLVED | P1 | gate |
| BV-F-019 | File names are interpolated inside single quotes in shell commands | RESOLVED | P1 | gate |
| BV-F-020 | The password manager's data folder was not covered by any backup | RESOLVED | P1 | ops |
| BV-F-021 | The first flow export in the public repository carries instance and credential identifiers | RESOLVED | P2 | ops |
| BV-F-022 | The workflow engine is published on all network interfaces | RESOLVED | P1 | ops |
| BV-F-023 | Several services run on floating image tags | OPEN | P2 | ops |
| BV-F-024 | Listening services on the server are not in the inventory | OPEN | P2 | ops |
| BV-F-025 | One superuser database role serves several services | OPEN | P1 | persistence |
| BV-F-026 | The conversion service has no media codec installed | OPEN | P2 | ocr |
| BV-F-027 | The messaging gateway database is not covered by any backup | RESOLVED | P1 | ops |
| BV-F-028 | Candidate hash declared as text defeats the unique index lookup | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P2 | persistence |
| BV-F-029 | No alert when the ingestion workflow fails repeatedly | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | P1 | ops |
| BV-F-030 | Containers published on the private address fail at boot and lose their network attachments | OPEN | P2 | ops |

Earlier audit IDs are kept as aliases in each file.
