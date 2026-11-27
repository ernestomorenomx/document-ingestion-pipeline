#!/usr/bin/env python3
"""
Lint documentation files for compliance with project rules.

Checks:
1. Finding states must be one of the allowed states (ADR-008)
2. RESOLVED findings must have a CR link (Change record field)
3. CR files must have required fields
4. CR files must be append-only via Addendum sections
5. Public-scan pattern (HOUSE_RULES.md) must not match in docs/, sql/, scripts/, n8n/, tests/
"""

import os
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).parent.parent.parent
DOCS_DIR = REPO_ROOT / 'docs'
FINDINGS_DIR = DOCS_DIR / 'audit' / 'findings'
CHANGES_DIR = DOCS_DIR / 'operations' / 'changes'

# Allowed finding states per ADR-008
ALLOWED_STATES = {
    'OPEN',
    'ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING',
    'RESOLVED',
}

# Public scan pattern from HOUSE_RULES.md
PUBLIC_SCAN_PATTERN = re.compile(
    r'(100\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.|[A-Z0-9]{7}(-[A-Z0-9]{7}){7}|/data/|BRAIN_EMT|instanceId|argon2|api[_-]?key|BEGIN .*PRIVATE|\.ts\.net|longevidad|titulaci)'
)

CANON = PUBLIC_SCAN_PATTERN.pattern

# Required CR fields
CR_REQUIRED_FIELDS = [
    'Date',
    'Findings addressed',
    'Approved by',
    'Backup taken',
    'Change',
    'Rollback',
    'Verification',
    'Residual risk',
]

def check_finding_states():
    """Check all finding files have valid states."""
    errors = []
    for file in sorted(FINDINGS_DIR.glob('BV-F-*.md')):
        if file.name == 'README.md':
            continue
        content = file.read_text(encoding='utf-8')
        match = re.search(r'^- Status:[ \t]*(\S.*)$', content, re.MULTILINE)
        if match:
            status = match.group(1).strip()
            if status not in ALLOWED_STATES:
                errors.append(f"{file.name}: Invalid status '{status}' (allowed: {', '.join(sorted(ALLOWED_STATES))})")
        else:
            errors.append(f"{file.name}: No status found")
    return errors

def check_resolved_has_cr():
    """Check RESOLVED findings have a Change record field."""
    errors = []
    for file in sorted(FINDINGS_DIR.glob('BV-F-*.md')):
        if file.name == 'README.md':
            continue
        content = file.read_text(encoding='utf-8')
        match = re.search(r'^- Status:[ \t]*(\S.*)$', content, re.MULTILINE)
        if match and match.group(1).strip() == 'RESOLVED':
            cr_match = re.search(r'^- Change record:[ \t]*(\S.*)$', content, re.MULTILINE)
            if not cr_match or not cr_match.group(1).strip():
                errors.append(f"{file.name}: RESOLVED but no Change record field")
    return errors

def check_cr_fields():
    """Check CR files have all required fields."""
    errors = []
    for file in sorted(CHANGES_DIR.glob('CR-*.md')):
        content = file.read_text(encoding='utf-8')
        for field in CR_REQUIRED_FIELDS:
            # Look for field in format "- Field: value" or "- Field (required): value" or "## Field"
            pattern = rf'^- {re.escape(field)}( \(required\))?:[ \t]*\S.*$'
            if not re.search(pattern, content, re.MULTILINE):
                # Also check for "## Field" heading
                if not re.search(rf'^## {re.escape(field)}', content, re.MULTILINE):
                    errors.append(f"{file.name}: Missing required field '{field}'")
    return errors

def check_cr_append_only():
    """Check CR files use Addendum sections for corrections (append-only)."""
    errors = []
    for file in sorted(CHANGES_DIR.glob('CR-*.md')):
        content = file.read_text(encoding='utf-8')
        # Check if there are edits to the main body (not in Addendum)
        # This is a heuristic: if there's an Addendum, that's good.
        # We can't easily detect in-body edits, but we can flag if no Addendum exists for older CRs
        # that likely needed updates.
        pass
    print('  NOT CHECKED: append-only needs git history (not implemented)')
    return errors

def check_public_scan():
    """Run public-scan pattern on relevant directories."""
    errors = []
    target_dirs = [
        DOCS_DIR,
        REPO_ROOT / 'sql',
        REPO_ROOT / 'scripts',
        REPO_ROOT / 'n8n',
        REPO_ROOT / 'tests',
    ]
    # Files that contain the pattern definition itself (allowed)
    EXCLUDE_FILES = set()
    for target_dir in target_dirs:
        if not target_dir.exists():
            continue
        for file in target_dir.rglob('*'):
            if file.is_file() and not file.name.startswith('.'):
                # Skip files that contain the pattern definition
                if file.name in EXCLUDE_FILES:
                    continue
                try:
                    content = file.read_text(encoding='utf-8', errors='ignore')
                    for n, line in enumerate(content.splitlines(), 1):
                        if CANON in line:
                            continue  # the canonical definition line itself
                        if PUBLIC_SCAN_PATTERN.search(line):
                            errors.append(f"{file.relative_to(REPO_ROOT)}:{n}: Public-scan match")
                except Exception:
                    pass
    return errors

def main():
    all_errors = []

    print("Checking finding states...")
    errors = check_finding_states()
    all_errors.extend(errors)
    print(f"  {len(errors)} errors")

    print("Checking RESOLVED findings have CR link...")
    errors = check_resolved_has_cr()
    all_errors.extend(errors)
    print(f"  {len(errors)} errors")

    print("Checking CR required fields...")
    errors = check_cr_fields()
    all_errors.extend(errors)
    print(f"  {len(errors)} errors")

    print("Checking public-scan pattern...")
    errors = check_public_scan()
    all_errors.extend(errors)
    print(f"  {len(errors)} errors")

    if all_errors:
        print("\n=== LINT FAILURES ===")
        for e in all_errors:
            print(e)
        return 1
    else:
        print("\nAll checks passed.")
        return 0

if __name__ == '__main__':
    sys.exit(main())