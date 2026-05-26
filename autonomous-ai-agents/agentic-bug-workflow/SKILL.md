---
name: agentic-bug-workflow
description: Use when triaging, reproducing, fixing, and closing bugs in an agentic delivery workflow. Defines escaped/caught classification, test-first repair, regression, and recap gates independent of any task backend.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agentic-workflow, bug, triage, tdd, regression, qa]
    related_skills: [agentic-task-contract, agentic-qa-gates, agentic-delivery-workflow]
---

# Agentic Bug Workflow

## Overview

This skill defines a tool-neutral bug lifecycle for multi-agent engineering work. It separates code repair from process repair: an escaped bug is not just a defect in implementation, but evidence that requirements, design, test planning, or regression gates failed to catch something.

The workflow is:

```text
Bug discovered
  -> Triage
  -> classify severity and caught/escaped status
  -> decide test-first path
  -> reproduce / add missing tests
  -> fix
  -> verify focused tests
  -> run relevant and full regression gates
  -> recap if escaped
  -> close
```

## When to Use

Use this skill when:

- A user reports a bug.
- QA or regression finds a failure.
- Reviewer rejects a task due to incorrect behavior.
- Production monitoring or smoke tests catch a defect.
- A previously fixed bug reappears.

Do not use this skill for:

- New feature implementation with no defect report.
- Tool-specific commands for creating or moving tasks.
- Environment outages that are not product defects, unless they expose a missing operational test.

## Bug Intake Template

Record the initial report in a durable task, issue, or bug document:

```text
# Bug Summary
One sentence.

# Observed Behavior
What happened.

# Expected Behavior
What should happen.

# Reproduction
Steps, command, input, URL, fixture, or scenario.

# Evidence
Logs, screenshots, failing test, trace, user quote, monitoring alert.

# Impact
Who/what is affected.

# Initial Severity
P0/P1/P2/P3 with rationale.
```

## Severity

| Severity | Meaning | Default action |
|----------|---------|----------------|
| P0 | Data loss, security issue, service down, irreversible damage. | Interrupt current work; immediate containment. |
| P1 | Core workflow broken or release blocked. | Fix in current cycle. |
| P2 | Important but workaround exists. | Schedule after current blockers. |
| P3 | Minor polish, edge annoyance, low impact. | Backlog or won't-fix decision. |

Severity can change after reproduction or root cause analysis.

## Caught vs Escaped

Classify every bug:

| Class | Meaning | Test-first requirement |
|-------|---------|------------------------|
| Caught | Existing valid tests, review, or regression already caught it before release/close. | Fix may proceed, but keep failing evidence. |
| Escaped | Existing gates did not catch it; user/production/later QA found it. | Add TEST-SUPPLEMENT first and prove RED. |

Escaped bugs require process repair. Ask:

```text
- Which requirement/design/test gate should have caught this?
- Was the behavior specified?
- Was there a test plan gap?
- Did the implementation violate an existing spec?
- Did the review gate fail to verify available evidence?
- Did the regression manifest omit a necessary test?
```

## Root Cause Categories

| Category | Meaning | Feedback loop |
|----------|---------|---------------|
| Requirement gap | Desired behavior was never specified. | Return to requirements. |
| Design gap | State model, API, data model, or boundary condition missed it. | Return to design. |
| Test plan gap | Behavior was specified but no test covered it. | Add/repair QA test plan. |
| Implementation defect | Spec and tests existed, code failed. | Fix implementation; strengthen review if needed. |
| Environment/config gap | Behavior depends on runtime, permission, data, or deployment difference. | Add operational checks or environment fixtures. |
| Review gap | Evidence existed but reviewer/PM gate accepted incomplete work. | Tighten reviewer contract and closeout gate. |

## Test-First Rules

For escaped bugs:

1. Create or update TEST-SUPPLEMENT before fixing product code.
2. Run the new test against current behavior.
3. Confirm a valid RED: ordinary assertion failure or expected behavior mismatch.
4. Reject invalid REDs such as test collection errors, runner mismatch, bad fixtures, or tests that only fail because of broken test code.
5. Add the test to the regression manifest once it is valid.
6. Only then dispatch the BUG fix.

For caught bugs:

1. Preserve the failing command/log.
2. Dispatch the BUG fix.
3. Verify the original failure is GREEN.
4. Run relevant regression.

## BUG Task Contract

A BUG task should be concrete and diagnostic, not a vague feature request:

```text
# Bug
Short summary.

# Reproduction
Exact steps or command.

# Expected
Expected outcome.

# Actual
Observed outcome and evidence.

# Classification
Severity: P0/P1/P2/P3
Caught/Escaped:
Root cause hypothesis:

# Required Fix
Behavior that must change.

# Constraints
What must not be broken or removed.

# Verification
Focused test command/check.
Relevant regression command/check.
Full regression gate before close.
```

## Verification and Closeout

A bug is not closed until all required gates pass:

```text
[ ] Reproduction understood.
[ ] Caught/escaped classification recorded.
[ ] Escaped bugs have TEST-SUPPLEMENT RED evidence.
[ ] Fix implemented.
[ ] Focused test GREEN.
[ ] Regression manifest updated if needed.
[ ] Relevant regression GREEN.
[ ] Full regression gate completed before release/close.
[ ] Escape recap completed for escaped bugs.
```

Focused GREEN or Reviewer PASS is not sufficient to close when broader regression fails.

## Escape Recap Template

For escaped bugs, write a short recap:

```text
# Escape Recap: <bug title>

## Summary
What escaped and impact.

## Timeline
Discovery -> triage -> test supplement -> fix -> verification.

## 5 Whys
1. Why did the bug happen?
2. Why was that possible?
3. Why did design/test/review not catch it?
4. Why did regression not catch it?
5. What workflow change prevents recurrence?

## Permanent Improvements
- Requirement/design update:
- Test/regression update:
- Review gate update:
- Operational monitoring update:
```

## Common Pitfalls

1. **Fixing escaped bugs before writing tests.** You lose proof that the new test catches the real failure.
2. **Accepting invalid RED.** Collection errors, broken fixtures, or runner mismatch do not prove the product bug.
3. **Skipping caught/escaped classification.** Without classification, process failures repeat.
4. **Focused test only.** A bug fix can pass its focused test while breaking adjacent behavior.
5. **Closing because Reviewer passed.** Reviewer output is evidence, not the PM closeout gate.
6. **Not updating the regression manifest.** The same escaped bug can recur silently.
7. **Treating severity as static.** Severity must be revisited after reproduction and impact analysis.

## Verification Checklist

- [ ] Severity assigned with rationale.
- [ ] Caught/escaped classification assigned.
- [ ] Root cause category recorded.
- [ ] Escaped bug has valid RED before fix.
- [ ] Fix verification includes focused and regression evidence.
- [ ] Escape recap exists when required.
