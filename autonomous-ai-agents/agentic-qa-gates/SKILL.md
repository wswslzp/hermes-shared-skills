---
name: agentic-qa-gates
description: Use when validating requirements, designs, test plans, implementation results, and release readiness in an agentic workflow. Defines Q1-Q4 gates, coverage matrices, regression manifests, and feedback loops independent of any tool.
version: 1.4.0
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
Q2 Design/Test Plan QA -> validates design coverage and `test-plan.md` from requirements.md + design.md
Q3 Task Plan QA        -> validates task graph and regression manifest derived from test-plan.md
Q4 Execution QA     -> validates implemented behavior and release readiness
```

## When to Use

Use this skill when:

- Requirements or acceptance criteria are being finalized.
- A design and its test plan are ready for review.
- A task plan derived from the approved test plan is ready to dispatch.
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

## Q2: Design and Test Plan QA

Validate that design covers the requirements, makes illegal states hard or explicit, and has a complete `test-plan.md` written in the same S3 phase.

Checklist:

```text
[ ] Every acceptance criterion maps to design elements.
[ ] test-plan.md exists and cites requirements.md + design.md.
[ ] Every in-scope feature has standalone test coverage.
[ ] Feature coverage target is explicitly 100% for all in-scope acceptance criteria, features, design risks, illegal states, important feature combinations, and key E2E journeys.
[ ] Code coverage tooling/scope is explicit, with a high-coverage target and a late-stage residual-hole review after feature coverage reaches 100%; residual holes are classified P0/P1/P2 before closeout.
[ ] Important feature combinations/interactions are covered; use pairwise/combinatorial selection when exhaustive coverage is too large.
[ ] Key end-to-end user journeys cover realistic multi-feature behavior.
[ ] Data model and field relationships are defined and mapped to tests.
[ ] State machine is defined where states exist and transitions/illegal states are mapped to tests.
[ ] API or interface contracts are explicit and mapped to success/error/permission tests.
[ ] UI/interaction flows are prototyped when user-facing behavior changes and mapped to E2E/acceptance tests.
[ ] Operational, migration, security, performance, and observability risks are named and tested or waived.
[ ] Comparable systems or prior art were checked when useful.
```

Fail conditions:

- Design omits an AC.
- test-plan.md is missing or not derived from both requirements and design.
- Test plan does not require 100% feature coverage or lacks a code coverage strategy with late-stage P0/P1/P2 residual-hole review for the in-scope project-owned source.
- Test plan covers individual features but misses important feature combinations or E2E journeys.
- State transition is underspecified.
- Error behavior is unspecified.
- UI behavior is described only verbally when interaction risk is high.

Feedback loop: return to design/test-plan authoring; if the design exposes a requirement gap, return to requirements.

## Test Plan Methodology

Use these principles when writing `test-plan.md` in S3/Q2:

```text
1. Traceability: every AC and design risk maps to test/check rows; in-scope feature coverage must total 100% before closeout.
2. Test pyramid: prefer fast unit tests for local logic, integration tests for boundaries, and a smaller set of high-value E2E tests for critical journeys.
3. TDD seeds: define TEST tasks before IMPL tasks; each new behavior should have a RED target.
4. Risk-based testing: prioritize high-impact/high-likelihood failures, security, data loss, migrations, concurrency, permissions, and irreversible actions.
5. Combinatorial coverage: test standalone features plus important combinations; use pairwise/combinatorial selection for large discrete option spaces.
6. Negative and boundary testing: include invalid input, empty/large values, permission failures, network/storage failures, retries, and race conditions.
7. Code coverage planning: select language-appropriate coverage tooling, define project-owned source scope, drive coverage as high as practical, and require a late-stage review of remaining holes after 100% feature coverage is reached. Classify residual holes as P0/P1/P2; P0 must be covered, P1 should be covered or risk-accepted, and P2 may be waived only with documented rationale.
8. Deployment/E2E planning: for systems with a real target runtime, external SDK, gateway, plugin, MCP server, service, or infrastructure dependency, define an explicit deployment-environment smoke/E2E gate in addition to local tests.
9. Regression planning: mark which checks become closeout/regression gates.
```

Reference patterns:

- ECC TDD workflow: user journeys -> test cases -> RED gate -> implementation -> GREEN -> refactor -> coverage.
- ISTQB Agile Tester outcomes: support planning test-related activities, assess quality risk, define understandable/testable scenarios and ACs.
- Atlassian testing taxonomy: unit, integration, functional, E2E, acceptance, performance, smoke, exploratory; E2E is valuable but expensive, so keep it focused on key journeys.
- Microsoft pairwise/combinatorial testing: reduce large discrete input/feature combinations to a smaller set that covers pair interactions; supplement, do not replace, boundary and expected-result tests.
- Recovery pattern: if a design artifact only contains a short "Test Strategy" section, that is not a substitute for a standalone `test-plan.md`; create or backfill the standalone plan before S4 task planning. See `references/s3-test-plan-recovery-pattern.md`.

## Q3: Task Plan QA

Q3 validates that the S3/Q2-approved test plan has been translated into executable work before implementation is released.

### Re-validate Against the Current QA Skill Before S4

If the QA skill or workflow standard was updated after an earlier design/test-plan pass, do not treat the old PASS as sufficient. Before S4 task planning, reload the current QA/design/task skills and re-run the Q2/Q3 check against the existing artifacts. If the current standard adds requirements such as 100% feature coverage, code coverage residual-hole review, regression-manifest fields, deployment E2E gates, or new coverage matrices, patch `test-plan.md` and the QA checkpoint first, then create Board/issue tasks. User approval of the previous plan means “proceed under the current workflow,” not “skip newly required gates.”

Before writing or dispatching the task plan, reload the current QA/design workflow skills and re-check the already-written `test-plan.md` against the latest gate requirements. If the skill library changed after the test plan was authored, patch the test plan first; do not let an older test plan silently proceed to S4 with missing gates such as explicit 100% feature coverage policy, code coverage residual-hole review, or deployment-environment E2E verification.

Inputs:

```text
requirements.md

design.md

test-plan.md
- feature inventory
- coverage matrix
- feature combination matrix
- E2E journeys
- TDD task seeds
- coverage tooling, source scope, high-coverage target, and late-stage P0/P1/P2 residual-hole review plan
- deployment-environment E2E gates when the system depends on real runtime/config/infrastructure
- regression candidates
```

Required outputs:

```text
Task plan / issue set / board tasks
- TEST tasks derived from test-plan.md
- TEST-SUPPLEMENT tasks for escaped bug coverage
- IMPL tasks gated behind relevant TEST tasks
- DOC/SPIKE tasks as needed

regression-tests.md
- active closeout/regression gates extracted from test-plan.md
- focused tests added this cycle
- code coverage command(s), source scope, report artifact paths, and residual-hole review/waiver policy
- deployment-environment E2E or smoke gates where applicable
- retired/skipped tests with rationale

.checkpoints/Q3-task-plan.md
- QA decision record: PASS/FAIL, gaps, required task additions
```

Validate that the task strategy can catch failures before implementation is accepted.

Create a coverage matrix:

```text
AC / Risk          Test task/check          Type          Required gate
AC-1               TEST-...                 unit/e2e      before IMPL-...
AC-2               TEST-...                 integration   Q4 regression
Illegal state X    TEST-...                 unit          before release
Migration risk Y   CHECK-...                smoke         closeout
Code paths         coverage tool command    coverage      Q4 residual-hole review
```

Checklist:

```text
[ ] Every non-waived test-plan row maps to a TEST/check task or regression gate.
[ ] Each AC has at least one test/check or explicit waiver.
[ ] Per-feature, feature-combination, and E2E rows are represented in task/regression planning.
[ ] Feature coverage accounting reaches 100% for the in-scope feature inventory; any out-of-scope item is removed from the denominator only by an approved scope decision, not by a missing-test waiver.
[ ] Code coverage tooling is selected and pinned/configured where practical, and the task graph includes a late-stage COV-REVIEW/TEST-SUPPLEMENT path after feature coverage reaches 100%.
[ ] Boundary conditions are covered.
[ ] Illegal inputs/states are covered.
[ ] Important concurrency, persistence, auth, or permission cases are covered.
[ ] TEST tasks precede IMPL tasks for unimplemented behavior.
[ ] TEST-SUPPLEMENT tasks precede BUG fixes for escaped bugs.
[ ] Deployment-environment E2E/smoke gates exist for real runtime/config/infrastructure behavior that local tests cannot fully represent.
[ ] Regression manifest exists and names active commands/checks.
[ ] Dispatch waves respect dependencies and review gates.
```

Fail conditions:

- Approved test-plan rows are not translated into tasks/checks.
- Feature coverage, code coverage review, or deployment-environment gates are missing, unenforced, or inconsistent with the in-scope work.
- Feature-combination or E2E coverage is lost during task planning.
- Implementation tasks exist without prerequisite TEST tasks.
- Tests are only happy-path.
- Regression manifest is missing or stale.
- Downstream tasks can start before upstream review-approved completion.

Feedback loop: return to task planning if translation is incomplete; return to S3/Q2 if the test plan itself is incomplete.

## Test Plan Template

```text
# Test Plan

## Inputs
- requirements.md version/path:
- design.md version/path:
- assumptions / waivers:

## Scope
What this test plan covers and excludes.

## Strategy
Unit / integration / e2e / smoke / manual / migration / observability checks and why.

## Coverage Policy
- Feature coverage target: 100% of in-scope features / ACs / design risks / illegal states / important combinations / key E2E journeys.
- Code coverage target: drive as high as practical for in-scope project-owned source, then review residual holes after feature coverage reaches 100%.
- Residual code hole policy: classify P0/P1/P2; P0 must be covered, P1 covered or risk-accepted, P2 waived only with documented rationale.
- Coverage scope: include project-owned source; exclude generated, vendored, fixture-only, or external code only when documented here before implementation.
- Required coverage tools and report artifacts:
- Threshold dimensions: line / branch / function / statement or language-equivalent metrics.

## Deployment / Runtime E2E Policy
- Real target environment:
- Reload/restart/apply-config step:
- Minimum live business checks:
- Safe write/roundtrip checks, if applicable:
- Rollback or cleanup notes:

## Feature Inventory
Feature | ACs | Design Sections | Primary Risks

## Coverage Matrix
AC / Feature / Design Risk / Illegal State | Test or Check | Type | Level | Required Before | Owner/Task | Status

## Code Coverage Matrix
Source area | Coverage tool/command | Required threshold | Exclusions | Report artifact | Owner/Task | Status

## Feature Combination Matrix
Feature A | Feature B | Interaction / Shared State | Risk | Test Approach | Priority

## End-to-End Journeys
Journey | Actors | Preconditions | Steps | Expected Outcome | Covered Features | Test Type

## Test Cases to Create
- [TEST] ...
  - Covers:
  - Preconditions:
  - Expected RED/GREEN behavior:
  - Verification command/check:

## Regression Manifest Updates
- Active closeout gates to add/update:
- Code coverage review gates to add/update:
- Deployment-environment E2E gates to add/update:
- Focused tests required for closeout:
- Retired/skipped tests and rationale:

## Risks and Gaps
- Untested risk:
- Coverage gap:
- Scope exclusion rationale:
- Required follow-up:
```

Feedback loop: return to task planning or design.

## Q4: Execution QA

Validate completed work against tests, artifacts, and release gates.

Checklist:

```text
[ ] All relevant tasks reached Review/Done through the expected gate.
[ ] Reviewer failures were resolved with description-first rework.
[ ] Focused tests for changed behavior pass.
[ ] Regression manifest commands/checks pass.
[ ] Feature coverage report shows 100% of in-scope features / ACs / design risks / illegal states / important combinations / key E2E journeys covered by passing tests/checks.
[ ] Code coverage report has been reviewed after feature coverage reached 100%; P0 holes are covered, P1 holes are covered or risk-accepted, and P2 waivers are documented with rationale.
[ ] Deployment-environment E2E/smoke gates pass in the real target environment when applicable.
[ ] Generated artifacts, docs, and migrations are present.
[ ] No unauthorized scope creep or weakened tests.
[ ] Known failures are classified: real bug, stale test, environment issue, or accepted waiver.
[ ] Full regression gate passes before closeout.
```

Fail conditions:

- Any required regression exits non-zero.
- Feature coverage is below 100% for the in-scope feature inventory.
- Code coverage report is missing, P0 holes remain uncovered, P1 holes lack coverage/risk acceptance, or P2 waivers lack rationale.
- A required deployment-environment E2E/smoke gate fails or was not run in the real target environment.
- Reviewer approval includes partial or skipped evidence that contradicts the closeout gate.
- Tests were deleted, weakened, or skipped without a documented rationale.
- Artifacts are missing even if status says done.

Coverage review routing:

- After feature coverage reaches 100% and tests are passing, inspect residual uncovered lines/branches instead of blindly chasing raw 100%.
- Classify each residual hole:
  - P0: product-risk or public-contract path; must be covered before closeout.
  - P1: useful coverage but non-trivial cost/risk; cover if practical or risk-accept explicitly.
  - P2: low-risk/high-cost infrastructure or defensive path; eligible for documented waiver.
- If code coverage is **below 90%** for in-scope project-owned source, treat it as a **test-plan coverage escape**, not a localized implementation/closeout rework. The planned tests did not cover enough feature, edge, error, or interaction surface.
- For coverage below 90%, stop cycling the failed IMPL/CHECK task, return it to a non-executable planning/blocked state, and create TEST-SUPPLEMENT coverage work first.
- If code coverage is **90% or higher**, use the P0/P1/P2 review to decide whether additional TEST-SUPPLEMENT work or waiver documentation is appropriate.
- Do not lower thresholds, add omit/exclude rules, delete/weaken/skip tests, or count live/environment skips as product PASS to resolve coverage failures.
- If investigation proves true dead/unreachable project-owned code, create a separate PM-approved refactor/BUG task; do not edit production code inside a tests-only supplement.

Feedback loop:

- Existing valid test catches issue -> create caught BUG and fix.
- Missing test allowed issue -> create TEST-SUPPLEMENT first, then BUG.
- Code coverage review exposes P0/P1/P2 holes -> create TEST-SUPPLEMENT for P0/P1 as needed or write waiver document for P2.
- Coverage below 90% -> return to S3/Q2 test-plan completeness and S4 TEST-SUPPLEMENT planning before resuming implementation/closeout.
- Design/requirement gap -> return to Q1/Q2 owner stage.

## Regression Manifest

Maintain a project-level regression manifest derived from `test-plan.md`. It may be a markdown file, CI config, release checklist, or equivalent durable record.

Template:

```text
# Regression Manifest

## Active gates
- Gate name:
  - Purpose:
  - Command/check:
  - Expected result:
  - Scope:

## Coverage gates
- Feature coverage:
  - Inventory/check:
  - Required result: 100% of in-scope rows covered and passing.
- Code coverage:
  - Tool/command:
  - Goal: high coverage for in-scope project-owned source, followed by residual-hole review.
  - Report artifact:
  - P0/P1/P2 review artifact:
  - Waiver document, if any:
  - Exclusions:

## Deployment / runtime E2E gates
- Gate name:
  - Target environment:
  - Apply/reload/restart step:
  - Business checks:
  - Expected result:
  - Cleanup/rollback:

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

> If the official regression manifest says a command/check is active, closeout requires it to pass or be explicitly updated with a justified waiver. Feature coverage is a mandatory 100% closeout gate. Code coverage requires a current report, P0/P1/P2 residual-hole review, and documented waiver/risk acceptance for any residual holes. Deployment-environment E2E gates are mandatory when real runtime/config/infrastructure behavior cannot be fully represented by local tests.

## Coverage Gap Diagnosis After Residual Holes Remain

When a closeout or TEST-SUPPLEMENT run has **0 failing tests but residual uncovered code**, do not keep cycling vague “increase coverage” work. First convert the coverage result into an exact coverage-gap diagnosis:

```text
[ ] Use the latest official gate log, not only Reviewer summary.
[ ] Parse the matching coverage XML for uncovered lines and partial branches.
[ ] Sort by weighted gap size and read source around top gaps.
[ ] Classify gaps by behavior class: fallback, invalid input, unsupported scope, adapter missing, exception mapping, global wrapper, async timeout/polling, dispatch helper branch, normalization variant.
[ ] Write the exact file/line/branch diagnosis into the task description/comment before rework.
[ ] Preserve 0 failed tests and no production-source-changes constraints.
[ ] If a gap is truly dead/unreachable, stop and document exact lines for PM decision; do not game coverage.
```

See `references/coverage-gap-diagnosis-pattern.md` for a compact XML parser sketch and report pattern.

## Coverage Tooling Guidance

Coverage tooling is selected per stack, but the workflow requirement is tool-neutral: the project must produce durable coverage evidence, drive coverage high for in-scope project-owned source, and classify any residual holes after feature coverage reaches 100%.

Common options:

```text
Python / pytest       pytest-cov or coverage.py: pytest --cov=<pkg> --cov-report=term-missing --cov-report=xml, then classify residual holes
TypeScript / Vitest   @vitest/coverage-v8 or @vitest/coverage-istanbul: vitest run --coverage with project thresholds plus residual-hole review
JavaScript / Jest     jest --coverage with project thresholds plus residual-hole review
Node generic          c8 or nyc with lines/branches/functions/statements reports
Go                    go test -coverprofile=coverage.out ./... plus coverage review
Rust                  cargo llvm-cov or cargo tarpaulin plus coverage review
Java/Kotlin           JaCoCo line/branch reports plus coverage review
.NET                  coverlet / dotnet test coverage plus coverage review
```

Rules:

- Prefer stack-native coverage tooling already used by the repository.
- Pin/add coverage tools during S3/S4 planning when they are missing.
- Generated, vendored, fixture-only, migration snapshot, or external code may be excluded only through a documented coverage scope rule; exclusion changes the scope, not the target.
- Do not lower thresholds, skip tests, weaken assertions, or use assertion-free tests to satisfy coverage.
- Waiver is a late-stage review artifact after feature coverage reaches 100% and residual holes are inspected; do not pre-plan waivers as an early shortcut.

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
AC / feature / risk / illegal state / combination / E2E journey -> test/check -> result -> feature coverage status.

## Code Coverage Summary
Tool command, included source scope, exclusions, report artifact, line/branch/function/statement results, P0/P1/P2 residual-hole classification, covered supplements, risk acceptances, and waiver document links.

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
5. **Treating code coverage as feature coverage.** High line coverage can still miss an AC, illegal state, or feature interaction; 100% feature coverage plus code coverage review are both required.
6. **Gaming coverage.** Excluding project-owned files, adding assertion-free tests, or skipping branches is a QA failure unless the scope exclusion or P2 waiver is explicitly justified.
7. **Waivers without rationale or too early.** Waiver is a late-stage residual-hole review artifact after feature coverage is complete, not an early planning shortcut.
8. **Ignoring deployment reality.** Local tests and tool discovery do not prove real runtime/config/infrastructure readiness; require target-environment E2E where applicable.
9. **Ignoring partial Reviewer evidence.** A Reviewer PASS with partial tests is not a closeout PASS.

## Verification Checklist

- [ ] Q1-Q4 gates are represented in the project artifacts.
- [ ] test-plan.md exists in S3/Q2 and cites requirements.md + design.md as inputs.
- [ ] AC/design-risk coverage matrix exists.
- [ ] Feature inventory, feature-combination matrix, and E2E journey coverage exist or have explicit waivers.
- [ ] Feature coverage reaches 100% for all declared in-scope rows.
- [ ] Code coverage tooling is configured, reports are produced, and residual holes are classified P0/P1/P2 after feature coverage reaches 100%.
- [ ] Any P2 waivers have exact file/line rationale and explain why feature coverage remains complete.
- [ ] Deployment-environment E2E/smoke gates exist and pass where real runtime/config/infrastructure behavior matters.
- [ ] Regression manifest is current and derived from the test plan.
- [ ] Gate failures route back to the owning upstream stage.
- [ ] Closeout requires actual regression success, not status claims.
