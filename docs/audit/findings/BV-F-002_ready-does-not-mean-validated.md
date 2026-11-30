# BV-F-002: READY does not mean validated; no explicit failed or quarantined state

- Status: ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING
- Priority: P1
- Component: state
- Aliases: n8n audit H02 and H07, architecture audit H8
- Evidence (required): an image row was found with status `ready` and zero bytes of OCR content. The document table has a free-text status; at audit time all 23 rows were `ready`, with none `processing`, `pending` or `failed`.
- Hypothesis (required): `ready` is written when the workflow finishes, not when the output passes a quality check. Disproved if a failed extraction ever lands in a state other than `ready`.
- Impact: partial or empty content is served as if it were complete.
- Decision: ADR-008 and the state machine (`docs/architecture/STATE_MACHINE.md`): PARTIAL, LOW_CONFIDENCE, QUARANTINE.
- Change record: none yet.
- Verification (required to close): a synthetic empty-extraction fixture ends in a non-ready state; link the run output.

## Addendum (2026-11-08)
CR-018 deployed the classification function and a review view in the database. One row that was marked ready with empty content was reclassified to low_confidence. The workflow does not use classification yet, so the status stays ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING.

## Addendum (2026-11-29)
CR-019 makes the final insert of the ingestion workflow compute the status with classify_extraction. a blank PDF ended as low_confidence with empty content and its task done instead of ready. Not covered: partial extraction, which needs page counts from the OCR script (BV-F-005), and a corrupt file that the converter reads as plain text. A local check of the converter library showed that text with a pdf extension converts as plain text; it was not re-checked against the production service. The status is unchanged.

## Addendum (2026-11-29)
CR-020b makes the status of an OCR result depend on pages read versus pages in the document, so a partial OCR result is no longer stored as ready. Not covered: a file that the converter reads as plain text, and the conversion path without OCR. The status is unchanged.
