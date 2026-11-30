# BV-F-005: OCR capped at 20 pages and triggered only below 50 characters

- Status: RESOLVED
- Priority: P1
- Component: ocr
- Aliases: n8n audit H05
- Evidence (required): the OCR script rasterizes at 150 DPI, processes at most 20 pages, uses a 60 s rasterization timeout and a 30 s per-page timeout, and does not check the rasterizer exit status. The fallback runs only when the converter returns fewer than 50 characters.
- Hypothesis (required): a long scanned document yields partial text that is still marked complete, and a short garbage extraction above 50 characters never reaches OCR. Disproved by a synthetic 30-page scan that ends flagged as partial.
- Impact: silent truncation of long documents.
- Decision: none yet; quality criteria to be defined (MIME, page count, text quality, extractor errors).
- Change record: CR-020, CR-020b
- Verification (required to close): synthetic 30-page scan ends PARTIAL or fully processed, never silently ready.

## Addendum (2026-11-29)
CR-020 replaced the OCR script with a per-page version that reports pages total, read and empty, timeouts, and whether a cap or time budget stopped it, and verified the workflow OCR branch end to end with a synthetic scan (document ready|tesseract|true, task done/1, original archived: yes). The workflow does not use the report yet, so a partial result is still stored as ready: the status stays OPEN, architecture resolved, implementation pending until the follow-up change wires the page counts into the classifier and a synthetic 30-page scan ends partial or fully processed.

## Addendum (2026-11-29)
CR-020b wired the OCR report into the ingestion workflow. Verified: rehearsal on a throwaway database (a 30-page document with 12 pages read ends partial) and end to end in production (document ready|tesseract|false|3, task done/1, original archived: yes; the 30-page synthetic scan ended as: document ready|tesseract|true|30, task done/1, seconds waited 120). Not verified in production: the partial outcome itself. Still open by design: the OCR branch starts only below 50 characters of converter output.
