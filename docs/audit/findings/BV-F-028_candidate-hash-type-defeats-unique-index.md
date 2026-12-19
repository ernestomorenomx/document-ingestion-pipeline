# BV-F-028: Candidate hash declared as text defeats the unique index lookup

- Status: RESOLVED
- Priority: P2
- Component: persistence
- Evidence (required): in the registration step of the ingestion workflow the candidate list is read with `jsonb_to_recordset` and its hash column is declared `text`, while `document.hash_sha256` is `character(64)`. The comparison casts the table column, so the unique index on the hash cannot be used. On a throwaway server with 300000 synthetic rows the statement scanned the whole table: 8579 and 8630 buffers and 38 and 59 ms for one candidate. Declaring the candidate column `char(64)` used the unique index: 12 and 55 buffers and 0.3 and 0.6 ms for the same two cases, with no sequential scan on the document table. At 1000, 10000 and 30000 documents the current statement took 2 to 11 ms (tests/db/bvf004_lookup_bench.sh). The production table held 25 rows at the time of the measurement.
- Hypothesis (required): the cost per execution grows linearly with the number of rows (about 2 ms per 30000 rows measured, 54 ms at 300000) and the planner does not switch to index lookups on its own. Disproved if the plan of the current statement shows an index scan on the hash at 300000 rows.
- Impact: none at the current size. At hundreds of thousands of documents every execution, one per minute, would spend tens of milliseconds and read the whole table heap.
- Decision: declare the candidate hash as `char(64)` in the record definition of the registration statement. No schema change. Apply it with the next workflow change and make that change its own change record.
- Change record: CR-032 (applied in production on 2026-12-18; the lookup speed was measured only on the throwaway server, production is verified by a load test with no duplicates).
- Verification (required to close): the workflow in production uses the changed statement; the benchmark at 300000 rows shows no sequential scan on the document table; a load test through the real workflow ends with every document registered and no duplicates.
