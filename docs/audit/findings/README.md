# Audit findings BV-F-001 to BV-F-017

One finding per file. Statuses follow ADR-008. Later findings (BV-F-018 onward) are separate files in this folder.

| ID | Finding | Status |
|---|---|---|
| BV-F-001 | Office temporary files reach the processor | Architecture resolved / implementation pending |
| BV-F-002 | READY does not mean validated | Architecture resolved / implementation pending |
| BV-F-003 | No transactional claim; orphan markers | Architecture resolved / implementation pending |
| BV-F-004 | Full-table query on every run | Open |
| BV-F-005 | OCR page cap and weak trigger | Open |
| BV-F-006 | `raw_path` does not match file location | Architecture resolved / implementation pending |
| BV-F-007 | Errors not classified | Architecture resolved / implementation pending |
| BV-F-008 | Repository does not match production | Architecture resolved / implementation pending |
| BV-F-009 | Orchestrator database oversized | Open |
| BV-F-010 | Heavy documents inside the synced tree | Open |
| BV-F-011 | Path-based identity | Architecture resolved / implementation pending |
| BV-F-012 | Duplicate content across locations | Architecture resolved / implementation pending |
| BV-F-013 | Processing queue unused | Open |
| BV-F-014 | No verified backup with a secondary copy | Resolved |
| BV-F-015 | Output name collisions | Open |
| BV-F-016 | Services published on all interfaces | Open (4 ports closed) |
| BV-F-017 | Orchestrator state outside the database backup | Open |

Earlier audit IDs are kept as aliases in each file.

This table is the snapshot from 2026-11-08. The current status of every finding is in `docs/findings/README.md`, which is generated from the finding files.
