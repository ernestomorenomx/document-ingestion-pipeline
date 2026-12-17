# BV-F-029: No alert when the ingestion workflow fails repeatedly

- Status: OPEN
- Priority: P1
- Component: ops
- Evidence (required): on 2026-12-14 the ingestion workflow failed on 952 consecutive scheduled executions, from 01:08 to 16:59 UTC (about 16 hours), with the same SSH handshake timeout. The owner found out because the server became unreachable, not because anything notified him. The error handler workflow exists in the orchestrator but is inactive (workflow list output of 2026-12-12).
- Hypothesis (required): failures are visible only by opening the orchestrator or the database. Disproved if an alert path exists that was not shown in the workflow list and the owner received a message during the outage.
- Impact: documents stop being processed and nobody knows; the next failure of the same kind would again run for hours or days.
- Decision: none yet. Options: activate an error workflow that sends a message after a number of consecutive failures; or an external check of the age of the last successful execution or of the last completed task, run from a different machine so it also catches a stopped server.
- Change record: none yet.
- Verification (required to close): induce a failure on a rehearsal copy and show that the owner receives a message within 10 minutes, and a second message when the flow recovers.
