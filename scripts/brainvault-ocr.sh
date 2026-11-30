#!/bin/bash
# brainvault-ocr v2 (CR-020)
# Usage: brainvault-ocr.sh FILE.pdf
# stdout : recognized text, pages separated by a blank line.
# stderr : the LAST line is a JSON object with the outcome:
#   {"status":"complete|partial|empty|error","pages_total":N,"pages_attempted":N,
#    "pages_ocr":N,"pages_empty":N,"timeouts":N,"failed":N,
#    "capped":bool,"budget_exhausted":bool,"lang":"...","seconds":N}
# exit   : 0 whenever the script ran to a result (complete, partial or empty);
#          2 only for usage or environment errors. The outcome is reported in
#          the JSON line, not in the exit code, so any caller keeps the text
#          even when the result is partial.
set -u
MAX_PAGES=${BV_OCR_MAX_PAGES:-150}
BUDGET=${BV_OCR_BUDGET_SECONDS:-1500}
DPI=${BV_OCR_DPI:-150}
RASTER_TIMEOUT=${BV_OCR_RASTER_TIMEOUT:-60}
PAGE_TIMEOUT=${BV_OCR_PAGE_TIMEOUT:-60}
MIN_CHARS=${BV_OCR_MIN_CHARS:-5}
PDF=${1:-}

fail(){ printf '{"status":"error","reason":"%s"}\n' "$1" >&2; exit 2; }
for v in MAX_PAGES BUDGET DPI RASTER_TIMEOUT PAGE_TIMEOUT MIN_CHARS; do
  case "${!v}" in ''|*[!0-9]*) fail "bad_setting";; esac
  [ "${!v}" -gt 0 ] || fail "bad_setting"
done
[ -n "$PDF" ] && [ -f "$PDF" ] && [ -r "$PDF" ] || fail "file_not_readable"
case "$PDF" in -*) PDF="./$PDF";; esac
for t in pdfinfo pdftoppm tesseract timeout; do command -v "$t" >/dev/null 2>&1 || fail "missing_tool"; done
TOTAL=$(timeout 30 pdfinfo "$PDF" 2>/dev/null | awk '/^Pages:/{print $2; exit}')
case "$TOTAL" in ''|*[!0-9]*) fail "not_a_readable_pdf";; esac
[ "$TOTAL" -gt 0 ] || fail "not_a_readable_pdf"
LANGLIST=$(tesseract --list-langs 2>/dev/null)
if   printf '%s\n' "$LANGLIST" | grep -qx spa && printf '%s\n' "$LANGLIST" | grep -qx eng; then LANGS="spa+eng"
elif printf '%s\n' "$LANGLIST" | grep -qx eng; then LANGS="eng"
else fail "missing_language"; fi

TMP=$(mktemp -d) || fail "no_tmp"
trap 'rm -rf "$TMP"' EXIT
OCR=0; EMPTY=0; TO=0; FAILED=0; ATT=0; CAPPED=false; BUDGET_HIT=false
SECONDS=0
p=1
while [ "$p" -le "$TOTAL" ]; do
  if [ "$p" -gt "$MAX_PAGES" ]; then CAPPED=true; break; fi
  if [ "$SECONDS" -ge "$BUDGET" ]; then BUDGET_HIT=true; break; fi
  ATT=$((ATT + 1))
  if ! timeout "$RASTER_TIMEOUT" nice -n 10 pdftoppm -f "$p" -l "$p" -r "$DPI" -gray -singlefile "$PDF" "$TMP/pg" >/dev/null 2>&1 || [ ! -s "$TMP/pg.pgm" ]; then
    FAILED=$((FAILED + 1)); rm -f "$TMP/pg.pgm"; p=$((p + 1)); continue
  fi
  TEXT=$(OMP_THREAD_LIMIT=1 timeout "$PAGE_TIMEOUT" nice -n 10 tesseract "$TMP/pg.pgm" stdout -l "$LANGS" 2>/dev/null)
  RC=$?
  rm -f "$TMP/pg.pgm"
  if [ "$RC" = 124 ]; then TO=$((TO + 1)); p=$((p + 1)); continue; fi
  if [ "$RC" != 0 ]; then FAILED=$((FAILED + 1)); p=$((p + 1)); continue; fi
  STRIPPED=$(printf '%s' "$TEXT" | tr -d '[:space:]')
  if [ "${#STRIPPED}" -lt "$MIN_CHARS" ]; then EMPTY=$((EMPTY + 1))
  else OCR=$((OCR + 1)); printf '%s\n\n' "$TEXT"; fi
  p=$((p + 1))
done

if   [ "$OCR" = 0 ]; then STATUS=empty
elif [ "$TO" -gt 0 ] || [ "$FAILED" -gt 0 ] || [ "$CAPPED" = true ] || [ "$BUDGET_HIT" = true ]; then STATUS=partial
else STATUS=complete; fi
printf '{"status":"%s","pages_total":%d,"pages_attempted":%d,"pages_ocr":%d,"pages_empty":%d,"timeouts":%d,"failed":%d,"capped":%s,"budget_exhausted":%s,"lang":"%s","seconds":%d}\n' \
  "$STATUS" "$TOTAL" "$ATT" "$OCR" "$EMPTY" "$TO" "$FAILED" "$CAPPED" "$BUDGET_HIT" "$LANGS" "$SECONDS" >&2
exit 0
