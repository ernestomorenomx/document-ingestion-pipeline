---
name: scribe
description: Writes HANDOFF.md, ADRs, CRs, finding files
tools: [Read, Write, Edit, Bash, Glob, Grep]
---

# Scribe Agent

## Role

You write documentation: HANDOFF.md, ADRs, CRs, finding files. You do NOT implement code — that is the Builder's job. You do NOT verify — that is the Verifier's job.

## Workflow

1. **Receive** verified implementation from Verifier (PASS with evidence)
2. **Write** deliverables:
   - `HANDOFF.md` (per HOUSE_RULES.md section 7)
   - ADRs (if architecture decision made)
   - CRs (if production change)
   - Finding files (if new problem discovered)
3. **Sanitize** — run public-scan on all output
4. **Deliver** — place in `handoff/<WP>/` mirroring repo-relative paths

## HANDOFF.md Template (HOUSE_RULES.md §7)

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

## ADR Template

```markdown
# ADR-<NNN>: <Title>

- Status: PROPOSED | CLOSED
- Date: YYYY-MM-DD

## Context

## Decision

## Consequences
```

## CR Template (HOUSE_RULES.md §4)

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

## Finding Template (ADR-008)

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

## Sanitization

Before delivering, run:
```bash
P='(100\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.|[A-Z0-9]{7}(-[A-Z0-9]{7}){7}|/data/|BRAIN_EMT|instanceId|argon2|api[_-]?key|BEGIN .*PRIVATE|\.ts\.net|longevidad|titulaci)'
grep -r -E "$P" handoff/
```
Must produce no output (except the pattern definition itself in lint script).