# BV-F-004: Full-table query loads all extracted text on every run

- Status: RESOLVED
- Priority: P1
- Component: persistence
- Aliases: n8n audit H04
- Evidence (required): the lookup is `SELECT hash_sha256, status, content_md FROM document;` and the match is done in memory, so each run reads the full text of every document. The target form is a lookup by hash for the file at hand.
- Hypothesis (required): cost grows with the corpus and will become the slowest step. Disproved if the lookup time is flat as rows grow.
- Impact: wasted I/O every two minutes, and a hard ceiling on corpus size.
- Decision: none yet beyond "query by hash with an indexed column".
- Change record: CR-019
- Verification (required to close): compare query plan and rows read before and after on a synthetic corpus.

## Addendum (2026-11-29)
CR-019 replaced the full-table read with a statement that only touches the candidate hashes. The query plan and the rows read were not measured before and after, so the finding stays OPEN until that comparison is recorded.

## Addendum (2026-12-12)
Measured on a throwaway PostgreSQL 16 server with synthetic documents of about 10 KB (script: tests/db/bvf004_lookup_bench.sh; numbers in the CR-019 addendum of the same date). The old statement read every document text on every run: 276 MB and 1.4 s at 30000 documents. The statement used since CR-019 reads the text of no document that is not a candidate and ran in 11 ms or less at the same size. The finding is closed on its stated cause. The measurement also showed that the new statement still scans the whole document table because of a type mismatch; that is a separate, smaller defect, recorded as BV-F-028.
