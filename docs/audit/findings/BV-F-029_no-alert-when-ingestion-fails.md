# BV-F-029: No alert when the ingestion workflow fails repeatedly

- Status: RESOLVED
- Priority: P1
- Component: ops
- Evidence (required): on 2026-12-14 the ingestion workflow failed on 952 consecutive scheduled executions, from 01:08 to 16:59 UTC (about 16 hours), with the same SSH handshake timeout. The owner found out because the server became unreachable, not because anything notified him. The error handler workflow exists in the orchestrator but is inactive (workflow list output of 2026-12-12).
- Hypothesis (required): failures are visible only by opening the orchestrator or the database. Disproved if an alert path exists that was not shown in the workflow list and the owner received a message during the outage.
- Impact: documents stop being processed and nobody knows; the next failure of the same kind would again run for hours or days.
- Decision: a timer on the server checks every 5 minutes the run of the ingestion workflow and the task queue and sends a phone notification on failure, on recovery and as a reminder every 6 hours (CR-031). Still open: an external check of the age of the last successful execution, run from another machine so a stopped server is also caught.
- Change record: CR-031 and CR-033 (on-server watchdog with phone notification, outside ping with email alert; the drill of 2026-12-19 delivered a DOWN and an UP message, see the addendum of CR-033).
- Verification (required to close): induce a failure on a rehearsal copy and show that the owner receives a message within 10 minutes, and a second message when the flow recovers.
- Remaining limits: the time to delivery of the on-server alert was not measured; the outside alert depends on one mailbox.
