#!/usr/bin/env python3
"""
Generate docs/findings/README.md from finding files.
Deterministic: reads finding files, extracts status, sorts by ID.
"""

import os
import re
from pathlib import Path

FINDINGS_DIR = Path(__file__).parent.parent.parent / 'docs' / 'audit' / 'findings'
OUTPUT_FILE = Path(__file__).parent.parent.parent / 'docs' / 'findings' / 'README.md'

STATUS_ORDER = {
    'OPEN': 0,
    'ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING': 1,
    'RESOLVED': 2,
}

def extract_status(content):
    """Extract status from finding file content."""
    # Look for status line: "- Status: ..."
    match = re.search(r'^- Status:\s*(.+)$', content, re.MULTILINE)
    if match:
        return match.group(1).strip()
    return 'UNKNOWN'

def extract_priority(content):
    """Extract priority from finding file content."""
    match = re.search(r'^- Priority:\s*(.+)$', content, re.MULTILINE)
    if match:
        return match.group(1).strip()
    return ''

def extract_component(content):
    """Extract component from finding file content."""
    match = re.search(r'^- Component:\s*(.+)$', content, re.MULTILINE)
    if match:
        return match.group(1).strip()
    return ''

def extract_finding_id(filename):
    """Extract finding ID from filename."""
    match = re.match(r'BV-F-(\d+)', filename)
    if match:
        return int(match.group(1))
    return 999999

def main():
    findings = []

    for file in sorted(FINDINGS_DIR.glob('BV-F-*.md')):
        if file.name == 'README.md':
            continue

        content = file.read_text(encoding='utf-8')
        finding_id = extract_finding_id(file.name)
        status = extract_status(content)
        priority = extract_priority(content)
        component = extract_component(content)

        # Extract finding title from first heading
        title_match = re.search(r'^# BV-F-\d+: (.+)$', content, re.MULTILINE)
        title = title_match.group(1) if title_match else ''

        findings.append({
            'id': finding_id,
            'filename': file.name,
            'title': title,
            'status': status,
            'priority': priority,
            'component': component,
        })

    # Sort by finding ID
    findings.sort(key=lambda f: f['id'])

    # Generate markdown
    lines = [
        '# Audit findings BV-F-001 to BV-F-027',
        '',
        'One finding per file. Statuses follow ADR-008. Later findings (BV-F-028 onward) are separate files in this folder.',
        '',
        '| ID | Finding | Status | Priority | Component |',
        '|---|---|---|---|---|',
    ]

    for f in findings:
        status_display = f['status']
        if status_display == 'Architecture resolved / implementation pending':
            status_display = 'Architecture resolved / implementation pending'
        lines.append(f"| BV-F-{f['id']:03d} | {f['title']} | {status_display} | {f['priority']} | {f['component']} |")

    lines.append('')
    lines.append('Earlier audit IDs are kept as aliases in each file.')
    lines.append('')

    OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_FILE.write_text('\n'.join(lines), encoding='utf-8')
    print(f'Generated {OUTPUT_FILE} with {len(findings)} findings')

if __name__ == '__main__':
    main()