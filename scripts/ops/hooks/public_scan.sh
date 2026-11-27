#!/usr/bin/env bash
# PreToolUse hook. Blocks Write/Edit/MultiEdit content that matches the public-scan
# pattern inside protected folders (any absolute or relative path), and blocks
# "git commit --no-verify". Exit 2 = blocked.
set -euo pipefail
input=$(cat)
tool=$(printf '%s' "$input" | jq -r '.tool_name // empty')
file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
# Everything the tool is about to write: Write.content, Edit.new_string, MultiEdit.edits[].new_string
content=$(printf '%s' "$input" | jq -r '[.tool_input.content, .tool_input.new_string, (.tool_input.edits[]?.new_string)] | map(select(. != null)) | join("\n")')
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')

PATTERN='(100\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.|[A-Z0-9]{7}(-[A-Z0-9]{7}){7}|/data/|BRAIN_EMT|instanceId|argon2|api[_-]?key|BEGIN .*PRIVATE|\.ts\.net|longevidad|titulaci)'
# The only allowed occurrence of the pattern is its own canonical definition line.
CANON="$PATTERN"

is_protected() { [[ "$1" =~ (^|/)(docs|sql|scripts|n8n|tests)/ ]]; }

hits() {  # prints offending lines; ignores lines that contain the canonical pattern literally
  printf '%s\n' "$1" | grep -vF -- "$CANON" | grep -E -- "$PATTERN" || true
}

case "$tool" in
  Write|Edit|MultiEdit)
    if is_protected "$file_path"; then
      bad=$(hits "$content")
      if [ -n "$bad" ]; then
        echo "BLOCKED: public-scan pattern matched in $file_path" >&2
        printf '%s\n' "$bad" | head -5 >&2
        exit 2
      fi
    fi ;;
  Bash)
    if [[ "$command" == *"git commit"* && "$command" == *"--no-verify"* ]]; then
      echo "BLOCKED: git commit --no-verify is not allowed" >&2; exit 2
    fi ;;
esac
exit 0
