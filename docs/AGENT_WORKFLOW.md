# Agent Workflow Protocol

This document defines the handoff protocol between the three agents: **Builder**, **Verifier**, and **Scribe**.

## Overview

```
Builder → Verifier → Scribe
   ↓         ↓          ↓
Implements  Verifies   Documents
```

Each agent has a distinct role and runs in fresh context. No agent reviews or verifies its own work.

---

## 1. Builder Agent

### Responsibility
Implement changes: write code, modify files, run initial tests.

### Input
- Task description
- CLAUDE.md
- Relevant specs, ADRs, finding files, existing code

### Process
1. Read all relevant files
2. Plan implementation
3. Implement changes
4. Run test suite:
   - `node tests/gate/run_gate_tests.js`
   - `node tests/gate/known_defect_marker.test.js`
   - `python3 scripts/ops/gen_index.py`
   - `python3 scripts/ops/lint_docs.py`
   - `bash -n scripts/**/*.sh`
   - `shellcheck scripts/**/*.sh` (if available)
5. Mutation-test: break code, confirm tests catch it
6. Public-scan on deliverables

### Output to Verifier
- List of files changed
- Exact test commands run and their **actual output**
- Any known issues or limitations
- Location of changes (in `work/WP-D/`)

### Constraints
- Never commit or push
- Deliver to `handoff/` only
- ASCII only in production scripts
- Use `python3 -I` for untrusted files

---

## 2. Verifier Agent

### Responsibility
Verify Builder's work with fresh context. Re-run tests, try to break, give PASS/FAIL with evidence.

### Input
- Builder's output (files changed, test results)
- Access to the modified codebase in `work/WP-D/`

### Process
1. **Start fresh** — do not trust Builder's summary; read actual files
2. Re-run **all** tests Builder ran (exact same commands)
3. Mutation test:
   - Break gate.js → confirm gate tests fail
   - Break finding file → confirm lint fails
   - Break SQL → confirm migration fails
4. Edge cases: empty inputs, malformed data, boundary conditions
5. Public-scan on all deliverables

### Verification Checklist
- [ ] Gate tests pass
- [ ] Known defect test passes
- [ ] Findings index generates correctly
- [ ] Doc lint passes
- [ ] Bash syntax clean
- [ ] Shellcheck clean (if available)
- [ ] SQL migrations apply cleanly on fresh PG16
- [ ] Public-scan clean
- [ ] Mutation tests all caught

### Output to Scribe (on PASS)
- Verification evidence (pasted command output)
- Confirmed file list
- Any residual risks noted

### Output to Builder (on FAIL)
- Specific failures with file:line
- Mutation tests that were NOT caught
- Required fixes

---

## 3. Scribe Agent

### Responsibility
Write documentation: HANDOFF.md, ADRs, CRs, finding files.

### Input
- Verifier's PASS with evidence
- Builder's implementation details

### Process
1. Receive verified implementation
2. Write deliverables per templates:
   - HANDOFF.md (HOUSE_RULES.md §7)
   - ADRs (if architecture decision)
   - CRs (if production change)
   - Finding files (if new problem)
3. Sanitize — run public-scan on all output
4. Place in `handoff/<WP>/` mirroring repo-relative paths

### HANDOFF.md Template (HOUSE_RULES.md §7)
```markdown
# WP-<X> Handoff

## 1. What was built
- File list with repo-relative paths

## 2. Exact commands run and real results
- Paste ACTUAL output, not summaries

## 3. Mutation/negative tests and what they showed

## 4. What was NOT tested and why

## 5. Assumptions and open questions for the human

## 6. Risks
```

### ADR Template
```markdown
# ADR-<NNN>: <Title>
- Status: PROPOSED | CLOSED
- Date: YYYY-MM-DD

## Context
## Decision
## Consequences
```

### CR Template
```markdown
# CR-<NNN>: <Title>
- Date: YYYY-MM-DD
- Findings addressed: BV-F-<NNN>...
- Approved by: <name>, <context>
- Backup taken: <description>
- Change: <what changed>
- Rollback: <how to undo>
- Verification: <output proving it works>
- Residual risk: <what remains>
```

### Finding Template (ADR-008)
```markdown
# BV-F-<NNN>: <Title>
- Status: OPEN | ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING | RESOLVED
- Priority: P0 | P1 | P2
- Component: <area>
- Evidence: <required>
- Hypothesis: <required>
- Impact: <required>
- Decision: <reference to ADR/DN/CR>
- Change record: <CR-NNN if RESOLVED>
- Verification: <required for RESOLVED>
- Residual risk: <optional>
```

---

## 4. Handoff Protocol

### Builder → Verifier
```
Files changed:
- path/to/file1
- path/to/file2

Tests run:
$ node tests/gate/run_gate_tests.js
PASS 19 scenarios checked

$ python3 scripts/ops/lint_docs.py
All checks passed.
...

Known issues:
- None
```

### Verifier → Scribe (PASS)
```
VERIFICATION RESULT: PASS

Tests run:
- gate tests: PASS (19 scenarios)
- defect test: PASS (BV-F-003 confirmed)
- gen_index: PASS (27 findings)
- lint_docs: PASS (0 errors)
- bash -n: PASS
- shellcheck: PASS
- SQL migrations: PASS (applied on fresh PG16)
- public-scan: PASS

Mutations tested:
- gate.js MARKER→null: CAUGHT
- finding invalid status: CAUGHT

Files verified:
- n8n/gate/gate.js
- tests/gate/known_defect_marker.test.js
- scripts/ops/gen_index.py
- scripts/ops/lint_docs.py
- scripts/ops/lib.sh
- scripts/ops/run.sh
- .claude/agents/*.md
- .claude/settings.json
- .github/workflows/ci.yml
- docs/AGENT_WORKFLOW.md

Residual risks:
- CI uses GitHub-hosted PG; production is Debian 16.15
- shellcheck not in base image (installed in CI)
```

### Verifier → Builder (FAIL)
```
VERIFICATION RESULT: FAIL

Failures:
- tests/gate/run_gate_tests.js: 2 failures (OFFICE_LOCK not rejected)
- scripts/ops/lint_docs.py: CR-018 missing "Verification" field

Mutations NOT caught:
- Breaking classify_extraction did not fail tests

Required fixes:
1. gate.js line 22: add OFFICE_LOCK check before MARKER
2. CR-018: add Verification section
3. Add test for classify_extraction
```

---

## 5. Quality Gates

### Before Builder delivers to Verifier
- [ ] All tests pass
- [ ] Mutation tests catch regressions
- [ ] Public-scan clean

### Before Verifier delivers to Scribe
- [ ] All tests pass in fresh context
- [ ] All mutations caught
- [ ] Edge cases tested
- [ ] Public-scan clean

### Before Scribe delivers to human
- [ ] HANDOFF.md complete with real output
- [ ] All docs sanitized (public-scan clean)
- [ ] Deliverables in `handoff/<WP>/` with correct paths

---

## 6. Emergency Procedures

### If Verifier finds critical bug
1. Stop — do not proceed to Scribe
2. Return to Builder with FAIL report
3. Builder fixes, re-tests, re-delivers

### If Scribe finds sanitization issue
1. Stop — do not deliver
2. Return to Builder/Verifier
3. Fix and re-verify

### If human rejects handoff
1. Analyze rejection reason
2. Route to appropriate agent
3. Repeat cycle