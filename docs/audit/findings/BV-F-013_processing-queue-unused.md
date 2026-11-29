# BV-F-013: `processing_queue` exists but is unused

- Status: RESOLVED
- Priority: P2
- Component: state
- Aliases: n8n audit H08
- Evidence (required): the schema has a `processing_queue` table with task type, priority, attempts and status; it held zero rows at audit time and the workflow does not write to it.
- Hypothesis (required): the table was designed for claim and retry but never wired in. Disproved if any workflow node writes to it.
- Impact: lost opportunity; the claim mechanism (BV-F-003) can build on it instead of inventing a queue.
- Decision: none yet; evolve the existing table.
- Change record: CR-018, CR-019
- Verification (required to close): rows are created and consumed during a synthetic run.

## Addendum (2026-11-08)
CR-018 gave the processing queue lease, retry and error columns and the functions that use them. It still has no producer in the workflow, so the finding stays OPEN.

## Addendum (2026-11-29)
CR-019 gave the queue a producer and a consumer in the ingestion workflow and verified that rows are created and consumed in a synthetic end-to-end run.
