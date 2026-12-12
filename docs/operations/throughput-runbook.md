# Throughput runbook for the ingestion pipeline

How to read the capacity of the pipeline, how to change it, and what to check before feeding a large lot. Written in CR-023; update it with an addendum when a limit below changes.

## Current configuration

- The ingestion workflow runs on a fixed interval (60 seconds after CR-023). Each execution lists the input folder, hashes every file in it, registers new documents, claims **one** task from the queue and processes it.
- A claimed task holds a 30-minute lease. After three failed attempts a task goes to quarantine.
- The OCR script stops at 150 pages or 1500 seconds per document and reports what it read in a JSON line.
- The workflow engine keeps at most 10 000 executions by default, so the history window is `10000 * interval / 86400` days.
- Settings used by the helper scripts live in `~/.brainvault.env` on the server (input folder, database container). The file is not part of the repository.

## Capacity model

- Documents per hour is about `3600 / interval` while one document takes less than one interval.
- Measured on production hardware: a synthetic 30-page scan took about 15 seconds of workflow time (one data point). Text PDFs have not been measured under load.
- The server had four idle cores in the week before CR-023 (load close to zero), so the interval, not the CPU, was the limit.

| Interval | Documents per hour | History window |
|---|---|---|
| 60 s | about 60 | about 7 days |
| 30 s | about 120 | about 3.5 days |
| 15 s | about 240 | about 1.7 days |
| 10 s (floor) | about 360 | about 1.2 days |

Do not go below 10 seconds.

## Known limits

1. Every execution hashes every file waiting in the input folder. The cost grows with the number of waiting files, their size and the executions per hour. If an execution takes longer than the interval, executions overlap.
2. One task per execution: parallelism only comes from overlapping executions.
3. A short interval shortens the history window of the workflow engine.
4. Overlapping claims were tested on a throwaway database (six simultaneous workers) and, in CR-023, with four documents through the real workflow. Dozens of documents have not been tested.
5. Quarantined originals stay in the input folder and are hashed again on every execution.

## Before a large lot

1. Run `scripts/brainvault-status.sh`. The queue must be idle, the input folder empty and the free disk several times the size of the lot.
2. Split the lot so that it finishes in a time you accept: lot size is about `documents per hour * hours`.
3. Pick the interval from the table above. Change it with the interval installer, which makes a new change record each time (`TARGET_SECONDS` and `CR_ID` are its settings).
4. Run `scripts/brainvault-loadtest.sh 8` at the new interval and compare the elapsed time with `8 * interval`.
5. Drop the lot in the input folder. Run the status script every ten minutes.
6. After the lot, read the needs-review list, return the interval to its normal value with a new change record, and check the size of the workflow engine database (the compaction method of CR-022 applies if free pages grow).

## Rollback of an interval change

The installer keeps the previous workflow inactive. Deactivate the new workflow and activate the previous one.

## Planned work

- Cache file hashes by name, size and modification time so waiting files are not hashed again.
- Move quarantined originals out of the input folder.
- Claim several tasks per execution with lease renewal, only if the interval floor is not enough.
- Store OCR page counts with the document.

## Addendum (2026-12-11)
Measured at the 60 second interval: 8 synthetic documents (6 text, 2 three-page scans) finished in 488 seconds, about 59 documents per hour, one document per interval, with 0 duplicates (CR-023 addendum). One execution takes about 1 second of work, so the interval is the limit for small lots. Larger lots and real documents are still unmeasured.
