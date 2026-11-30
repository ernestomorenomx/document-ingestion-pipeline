#!/bin/bash
# Tests for scripts/brainvault-ocr.sh (CR-020). Needs: pdftoppm, tesseract, python3 with Pillow.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SCRIPT=${OCR_SCRIPT:-$HERE/../../scripts/brainvault-ocr.sh}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 -c "import PIL" 2>/dev/null || { echo "SKIP: Pillow missing"; exit 0; }
OK=0
ck(){ if [ "$2" = "$3" ]; then OK=$((OK+1)); echo "  ok  $1"; else echo "FAIL $1: expected [$3] got [$2]"; exit 1; fi; }
cat > "$W/mk.py" <<'PYEOF'
import sys
from PIL import Image, ImageDraw, ImageFont
out, spec = sys.argv[1], sys.argv[2].split(",")
font = ImageFont.load_default(size=48)
pages = []
for t in spec:
    im = Image.new("L", (1275, 1650), 255)
    if t != "_":
        ImageDraw.Draw(im).text((120, 200), t, fill=0, font=font)
    pages.append(im)
pages[0].save(out, "PDF", resolution=150.0, save_all=True, append_images=pages[1:])
PYEOF
cat > "$W/js.py" <<'PYEOF'
import json, sys
d = json.loads(open(sys.argv[1]).read().strip().split("\n")[-1])
print(d.get(sys.argv[2]))
PYEOF
run(){ "$SCRIPT" "$@" >"$W/out" 2>"$W/err"; echo $?; }   # prints exit code
f(){ python3 -I "$W/js.py" "$W/err" "$1"; }
mk(){ python3 -I "$W/mk.py" "$@"; }
LAST_IS_JSON(){ tail -1 "$W/err" | python3 -I -c "import json,sys;json.loads(sys.stdin.read())" 2>/dev/null && echo yes || echo no; }

echo "T1 complete scan"
mk "$W/a.pdf" "ALPHA ONE,BRAVO TWO,CHARLIE THREE"
ck "exit 0" "$(run "$W/a.pdf")" 0
ck "status complete" "$(f status)" complete
ck "3 pages read" "$(f pages_ocr)" 3
ck "text of last page present" "$(grep -c CHARLIE "$W/out")" 1
ck "last stderr line is JSON" "$(LAST_IS_JSON)" yes
ck "stdout has no JSON" "$(grep -c '"status"' "$W/out")" 0

echo "T2 page cap is reported, never silent"
mk "$W/b.pdf" "P1 ALPHA,P2 ALPHA,P3 ALPHA,P4 ALPHA,P5 ALPHA,P6 ALPHA"
ck "exit 0" "$(BV_OCR_MAX_PAGES=3 run "$W/b.pdf")" 0
ck "status partial" "$(f status)" partial
ck "capped true" "$(f capped)" True
ck "total 6 attempted 3" "$(f pages_total)/$(f pages_attempted)" 6/3
ck "page 4 text absent" "$(grep -c 'P4' "$W/out")" 0

echo "T3 blank pages"
mk "$W/c.pdf" "_,_"
ck "exit 0" "$(run "$W/c.pdf")" 0
ck "status empty" "$(f status)" empty
ck "2 empty pages" "$(f pages_empty)" 2
ck "stdout empty" "$(wc -c < "$W/out" | tr -d ' ')" 0

echo "T4 one blank page among text pages is complete"
mk "$W/d.pdf" "ALPHA ONE,_,CHARLIE THREE"
ck "status complete" "$(run "$W/d.pdf" >/dev/null; f status)" complete
ck "1 empty 2 read" "$(f pages_empty)/$(f pages_ocr)" 1/2

echo "T5 usage and environment errors exit 2 with a JSON line"
ck "no argument" "$(run)" 2
ck "missing file" "$(run "$W/none.pdf")" 2
printf 'not a pdf' > "$W/x.pdf"
ck "not a pdf" "$(run "$W/x.pdf")" 2
ck "error JSON" "$(LAST_IS_JSON)" yes
ck "bad setting" "$(BV_OCR_MAX_PAGES=abc run "$W/a.pdf")" 2

echo "T6 per-page timeout (slow recognizer mock)"
mkdir "$W/mock"; printf '#!/bin/bash\nif [ "${1:-}" = "--list-langs" ]; then echo eng; echo spa; exit 0; fi\nsleep 5\necho never\n' > "$W/mock/tesseract"; chmod +x "$W/mock/tesseract"
ck "exit 0" "$(PATH=$W/mock:$PATH BV_OCR_PAGE_TIMEOUT=1 run "$W/a.pdf")" 0
ck "3 timeouts" "$(f timeouts)" 3
ck "status empty (nothing read)" "$(f status)" empty

echo "T7 time budget stops the run and reports partial"
printf '#!/bin/bash\nif [ "${1:-}" = "--list-langs" ]; then echo eng; echo spa; exit 0; fi\nsleep 1\necho "TEXT OF PAGE"\n' > "$W/mock/tesseract"
mk "$W/e.pdf" "A1,A2,A3,A4,A5,A6,A7,A8"
ck "exit 0" "$(PATH=$W/mock:$PATH BV_OCR_BUDGET_SECONDS=3 run "$W/e.pdf")" 0
ck "budget flag" "$(f budget_exhausted)" True
ck "status partial" "$(f status)" partial
ck "fewer pages than total" "$([ "$(f pages_attempted)" -lt 8 ] && echo yes || echo no)" yes

echo "T8 backslashes in recognized text are preserved (v1 mangled them with echo -e)"
printf '#!/bin/bash\nif [ "${1:-}" = "--list-langs" ]; then echo eng; echo spa; exit 0; fi\nprintf "%%s\\n" "C:\\\\new\\\\table a\\\\nb"\n' > "$W/mock/tesseract"
run_out=$(PATH=$W/mock:$PATH run "$W/a.pdf")
ck "literal backslash-n kept" "$(grep -c 'C:\\new\\table a\\nb' "$W/out")" 3

echo "T9 file name with spaces, quotes and a leading dash"
mkdir "$W/sp"; cp "$W/a.pdf" "$W/sp/my file 'x'.pdf"; cp "$W/a.pdf" "$W/sp/-dash.pdf"
ck "spaces and quotes" "$(run "$W/sp/my file 'x'.pdf")" 0
ck "read ok" "$(f pages_ocr)" 3
ck "leading dash" "$(cd "$W/sp" && "$SCRIPT" -dash.pdf >"$W/out" 2>"$W/err"; echo $?)" 0
ck "read ok" "$(f pages_ocr)" 3

echo "T10 no temporary files left behind"
BEFORE=$(ls /tmp | wc -l); run "$W/a.pdf" >/dev/null; AFTER=$(ls /tmp | wc -l)
ck "tmp entries unchanged" "$AFTER" "$BEFORE"
echo "TODO OK: $OK verificaciones"
