---
name: agentic-qa-gates
description: Use when validating requirements, designs, test plans, implementation results, and release readiness in an agentic workflow. Defines Q1-Q4 gates, coverage matrices, regression manifests, and feedback loops independent of any tool.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agentic-workflow, qa, gates, regression, acceptance-criteria]
    related_skills: [agentic-task-contract, agentic-bug-workflow, agentic-design-protocol]
---

# Agentic QA Gates

## Overview

QA is not a final cleanup step. In an agentic delivery workflow, QA runs in parallel with PM planning and Worker execution. Each stage has a gate. When a gate fails, the workflow returns to the upstream stage that owns the defect.

The generic QA flow is:

```text
Q1 Requirements QA  -> validates requirements and AC
Q2 Design QA        -> validates design coverage and edge cases
Q3 Test Plan QA     -> validates TEST/IMPL/BUG coverage and regression manifest
Q4 Execution QA     -> validates implemented behavior and release readiness
```

## When to Use

Use this skill when:

- Requirements or acceptance criteria are being finalized.
- A design is ready for review.
- A task plan is ready to dispatch.
- A batch of Worker tasks completed and needs validation.
- A project is approaching merge, release, archive, or closeout.

Do not use this skill for:

- Writing tool-specific test commands without understanding gates.
- Replacing independent Reviewer checks on individual tasks.
- Rubber-stamping Worker or Reviewer self-reports.

## Q1: Requirements QA

Validate the requirements document, user goal, and acceptance criteria.

Checklist:

```text
[ ] Goal is explicit.
[ ] In-scope and out-of-scope are clear.
[ ] Each acceptance criterion is observable and testable.
[ ] Non-functional constraints are captured: security, reliability, performance, compatibility, cost.
[ ] Edge cases and illegal states are named or deferred intentionally.
[ ] Dependencies and external assumptions are listed.
[ ] Success and failure are measurable.
```

Fail conditions:

- Ambiguous behavior.
- Acceptance criteria that cannot be tested.
- Hidden stakeholder decision.
- Missing constraints that affect architecture.

Feedback loop: return to requirements before design or task dispatch.

## Q2: Design QA

Validate that design covers the requirements and makes illegal states hard or explicit.

Checklist:

```text
[ ] Every acceptance criterion maps to design elements.
[ ] Data model and field relationships are defined.
[ ] State machine is defined where states exist.
[ ] Illegal states and transition errors are handled.
[ ] API or interface contracts are explicit where relevant.
[ ] UI/interaction flows are prototyped when user-facing behavior changes.
[ ] Operational and migration risks are named.
[ ] Comparable systems or prior art were checked when useful.
```

Fail conditions:

- Design omits an AC.
- State transition is underspecified.
- Error behavior is unspecified.
- UI behavior is described only verbally when interaction risk is high.

Feedback loop: return to design; if the design exposes a requirement gap, return to requirements.

## Q3: Test Plan QA

Validate that the task plan and test strategy can catch failures before implementation is accepted.

Create a coverage matrix:

```text
AC / Risk          Test task/check          Type          Required gate
AC-1               TEST-...                 unit/e2e      before IMPL-...
AC-2               TEST-...                 integration   Q4 regression
Illegal state X    TEST-...                 unit          before release
Migration risk Y   CHECK-...                smoke         closeout
```

Checklist:

```text
[ ] Each AC has at least one test or explicit waiver.
[ ] Boundary conditions are covered.
[ ] Illegal inputs/states are covered.
[ ] Important concurrency, persistence, auth, or permission cases are covered.
[ ] TEST tasks precede IMPL tasks for unimplemented behavior.
[ ] TEST-SUPPLEMENT tasks precede BUG fixes for escaped bugs.
[ ] Regression manifest exists and names active commands/checks.
[ ] Dispatch waves respect dependencies and review gates.
```

Fail conditions:

- Implementation tasks exist without test strategy.
- Tests are only happy-path.
- Regression manifest is missing or stale.
- Downstream tasks can start before upstream review-approved completion.

Feedback loop: return to task planning or design.

## Q4: Execution QA

Validate completed work against tests, artifacts, and release gates.

Checklist:

```text
[ ] All relevant tasks reached Review/Done through the expected gate.
[ ] Reviewer failures were resolved with description-first rework.
[ ] Focused tests for changed behavior pass.
[ ] Regression manifest commands/checks pass.
[ ] Generated artifacts, docs, and migrations are present.
[ ] No unauthorized scope creep or weakened tests.
[ ] Known failures are classified: real bug, stale test, environment issue, or accepted waiver.
[ ] Full regression gate passes before closeout.
```

Fail conditions:

- Any required regression exits non-zero.
- Reviewer approval includes partial or skipped evidence that contradicts the closeout gate.
- Tests were deleted, weakened, or skipped without a documented rationale.
- Artifacts are missing even if status says done.

Feedback loop:

- Existing valid test catches issue -> create caught BUG and fix.
- Missing test allowed issue -> create TEST-SUPPLEMENT first, then BUG.
- Design/requirement gap -> return to Q1/Q2 owner stage.

## Regression Manifest

Maintain a project-level regression manifest. It may be a markdown file, CI config, release checklist, or equivalent durable record.

Template:

```text
# Regression Manifest

## Active gates
- Gate name:
  - Purpose:
  - Command/check:
  - Expected result:
  - Scope:

## Focused tests added this cycle
- Test:
  - Covers:
  - Added by:
  - Required for closeout: yes/no

## Retired or skipped tests
- Test:
  - Reason:
  - Replacement:
  - Approved by:
```

Hard rule:

> If the official regression manifest says a command/check is active, closeout requires it to pass or be explicitly updated with a justified waiver.

## QA Report Template

```text
# QA Report

## Scope
What was validated.

## Gate Results
Q1: PASS/FAIL + notes
Q2: PASS/FAIL + notes
Q3: PASS/FAIL + notes
Q4: PASS/FAIL + evidence

## Coverage Matrix Summary
AC -> test/check -> result.

## Failures
Failure, classification, owner stage, next action.

## Release Decision
PASS / BLOCKED / NEEDS USER DECISION.
```

## Common Pitfalls

1. **QA only after implementation.** Late QA creates expensive rework and hidden scope gaps.
2. **Counting task status as evidence.** Done status must be backed by artifacts and passing checks.
3. **No coverage matrix.** You cannot tell which AC is untested.
4. **Skipping full regression after focused GREEN.** Focused tests prove only the local fix.
5. **Waivers without rationale.** Retiring or skipping tests without documented replacement creates future escapes.
6. **Ignoring partial Reviewer evidence.** A Reviewer PASS with partial tests is not a closeout PASS.

## Verification Checklist

- [ ] Q1-Q4 gates are represented in the project artifacts.
- [ ] AC coverage matrix exists or equivalent mapping is present.
- [ ] Regression manifest is current.
- [ ] Gate failures route back to the owning upstream stage.
- [ ] Closeout requires actual regression success, not status claims.
