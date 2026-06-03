---
name: agentic-delivery-workflow
description: Use when orchestrating multi-agent engineering delivery independent of a specific board, issue tracker, or runtime. Defines PM/Worker/Reviewer/QA roles, S1-S7 lifecycle, checkpoints, DAG/wave dispatch, monitoring, feedback loops, and closeout gates.
version: 1.4.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agentic-workflow, pm, orchestration, delivery, qa, reviewer]
    related_skills: [agentic-task-contract, agentic-design-protocol, agentic-qa-gates, agentic-bug-workflow]
---

# Agentic Delivery Workflow

## Overview

This is the tool-neutral delivery workflow for multi-agent engineering projects. It separates engineering discipline from any specific execution backend. A concrete adapter may map the workflow to a Kanban board, issue tracker, mission system, chatroom, CI pipeline, or custom agent runtime.

The workflow value is the discipline:

```text
PM/Worker/Reviewer/QA role separation
requirements and design gates
TDD and test-first repair
review before done
checkpoint recovery
DAG/wave dispatch
full regression plus 100% feature coverage, followed by risk-reviewed code coverage closeout before release
feedback loops when downstream work exposes upstream gaps
```

## When to Use

Use this skill when:

- A project requires multiple steps, tasks, agents, or checkpoints.
- PM must decompose work and dispatch to Workers.
- Independent review and QA gates are needed.
- Work can be parallelized but has dependencies or merge risk.
- A long-running project needs recovery across sessions.

Do not use this skill for:

- Single-turn answers or trivial edits.
- Tool-specific task creation, API calls, daemon operations, or deployment commands.
- Replacing the adapter skill for a concrete backend.

## Role Model

| Role | Responsibility | Boundary |
|------|----------------|----------|
| User | Goal, constraints, business approval. | Does not need to make low-level technical decisions. |
| PM | Decomposition, design constraints, task orchestration, risk control, final acceptance. | Does not directly implement code in standard flow. |
| Worker | Executes implementation, tests, docs, spikes, or diagnosis. | Does not decide product scope silently. |
| Reviewer | Independently verifies task output against contract. | Does not write code. |
| QA | Validates requirements, design, test plan, and regression readiness. | Not limited to per-task review. |

## Lifecycle

```text
S1: Execution readiness
S2: Requirements decomposition
S3: Design protocol + test plan authoring
S4: Task planning and dispatch plan
S5: Worker execution and review gate
S7: Closeout, regression, merge/release/archive
```

Stage naming is part of the contract. Do not relabel a design artifact as S2 when requirements are already S2. Design outputs and the QA-authored test plan are S3 artifacts; Q2 validates both design coverage and test-plan coverage before S4 task planning. If a project uses local numbering, explicitly map it to this lifecycle before writing filenames, checkpoint names, or PROGRESS.md.

There is intentionally no mandatory S6. Feedback loops can return from any later stage to an earlier owner stage.

## S1: Execution Readiness

Goal: confirm the chosen backend, Workers, Reviewers, permissions, workspace, and monitoring path are ready.

Output:

```text
.checkpoints/S1-readiness.md
- backend/adapter selected
- available Workers/Reviewers
- workspace and artifact locations
- known operational risks
- monitoring plan
```

Gate:

```text
[ ] PM can create/update/read tasks.
[ ] Workers can execute released tasks.
[ ] Reviewer path exists or manual review fallback is defined.
[ ] Checkpoint directory/location exists.
[ ] Monitoring approach is selected.
```

## S2: Requirements Decomposition

Goal: convert the user's goal into clear requirements, constraints, acceptance criteria, and dependency graph.

Output:

```text
requirements.md
- goal
- scope / non-goals
- acceptance criteria
- constraints
- risks and assumptions
- DAG sketch
```

QA pair: Q1 validates requirements.

Gate:

```text
[ ] ACs are measurable.
[ ] Scope boundaries are explicit.
[ ] Dependencies and assumptions are named.
[ ] User or PM has approved enough detail to design.
```

## S3: Design Protocol + Test Plan Authoring

Goal: define architecture contracts, state/data models, interfaces, UI behavior, risk mitigations, and the QA test plan needed before dispatch.

Outputs:

```text
design.md
- data model
- state machine
- interfaces/contracts
- edge cases and illegal states
- security/reliability/observability notes
- prototypes or mockups when needed

test-plan.md
- requirements/design traceability matrix
- per-feature test coverage with an explicit 100% in-scope feature coverage target
- feature-combination / interaction coverage
- end-to-end user journey coverage
- code coverage tooling, source scope, exclusions, report artifacts, and a high-coverage goal followed by late-stage P0/P1/P2 residual-hole review
- risk-based priorities and waivers
- intended TEST / TEST-SUPPLEMENT tasks
- regression candidates
```

QA pair: Q2 validates design coverage and test-plan coverage together. The test plan is not deferred to S4; S4 converts the approved test plan into executable tasks.

Gate:

```text
[ ] Design covers every AC.
[ ] Test plan covers every feature, important feature combinations, and key end-to-end journeys.
[ ] Test plan requires 100% feature coverage for the declared in-scope feature inventory.
[ ] Test plan selects coverage tooling and requires high code coverage for declared in-scope project-owned source, with late-stage P0/P1/P2 review of residual code holes after 100% feature coverage is reached.
[ ] Illegal states and error behavior are addressed in both design and tests.
[ ] UI/interaction ambiguity is resolved or prototyped and reflected in E2E/acceptance tests.
[ ] Open questions are not silently delegated to Workers.
```

## S4: Task Planning

Goal: convert the approved design and test plan into a task graph using the generic task contract. Keep planned tasks non-executable until ready.

Input:

```text
requirements.md
  + design.md
  + test-plan.md
  -> task plan / project board / issue set / markdown task list
  -> regression-tests.md
```

Output:

```text
Task plan / project board / issue set / markdown task list
regression-tests.md             # executable closeout/regression manifest derived from test-plan.md
.checkpoints/Q3-task-plan.md    # QA decision record for task-plan readiness
```

Rules:

- S4 does not invent the test strategy; it translates the S3/Q2-approved `test-plan.md` into executable TEST / TEST-SUPPLEMENT / IMPL / BUG / DOC tasks.
- The task graph preserves coverage from the test plan: per-feature, feature-combination, and end-to-end coverage, with 100% in-scope feature coverage maintained as a closeout invariant.
- The task graph includes coverage-tooling/configuration tasks when the repository lacks an enforced code coverage gate for in-scope project-owned source, plus a late-stage COV-REVIEW/TEST-SUPPLEMENT path for residual holes after feature coverage reaches 100%.
- The task graph includes deployment-environment E2E/smoke tasks for systems whose real runtime, configuration, gateway, plugin/MCP loading, service topology, or infrastructure cannot be fully represented by local tests.
- Use task types: TEST, IMPL, BUG, TEST-SUPPLEMENT, COV-REVIEW, DEPLOY-VERIFY, DOC, SPIKE.
- TEST before IMPL for unimplemented behavior.
- TEST-SUPPLEMENT before BUG for escaped defects.
- Draft/Backlog is planning state; Ready/Todo is release signal.
- Encode dependencies even if the backend lacks native dependency support.

QA pair: Q3 validates task-plan readiness, dependency ordering, and regression manifest extraction before executable work is released.

Gate:

```text
[ ] Each AC/test-plan row maps to a TEST/check task or explicit waiver.
[ ] Planned feature coverage for in-scope rows is 100%.
[ ] Code coverage tooling/configuration tasks exist when needed, and the plan includes a post-feature-complete coverage review that classifies residual holes as P0/P1/P2 before final closeout.
[ ] Deployment-environment E2E/smoke gates exist for real runtime/config/infrastructure behavior that local tests cannot fully represent.
[ ] DAG/waves are clear.
[ ] Parallel tasks have isolation strategy.
[ ] First executable wave is small and safe.
```

## S5: Execution and Review

Goal: release tasks by wave, let Workers execute, route completed work through independent review, and handle rework using description-first updates.

Flow:

```text
PM releases Ready/Todo wave
  -> Worker claims Doing
  -> Worker produces artifacts and submits Review
  -> Reviewer validates
     -> PASS: task may become Done
     -> FAIL: PM/automation writes rework directive into primary description, then redispatches
  -> QA monitors cross-task gates
```

Monitoring rules:

- Long-running execution must have a monitor, heartbeat, schedule, webhook, or equivalent.
- Normal progress should not spam the user.
- Notify on blockers, required approvals, phase completion, or closeout decisions.
- Monitoring output should update durable progress when state changes.

Output:

```text
.checkpoints/S5-execution-log.md
.checkpoints/PROGRESS.md
```

Gate:

```text
[ ] Worker self-report is not treated as final proof.
[ ] Reviewer failure causes description-first rework.
[ ] Downstream tasks wait for review-approved upstream outputs.
[ ] Bugs discovered during execution enter bug workflow.
```

## S7: Closeout

Goal: prove the project is truly complete, integrate artifacts, run regression gates, verify 100% feature coverage, review residual code coverage holes by risk, document accepted waivers, and archive or hand off.

Output:

```text
.checkpoints/S7-closeout.md
.checkpoints/Q4-qa-report.md
final summary / archive note
```

Gate:

```text
[ ] All required tasks are Done through the expected review path.
[ ] Artifacts are integrated into the intended mainline/location.
[ ] Regression manifest gates pass or have explicit approved waivers.
[ ] Feature coverage matrix proves 100% of in-scope features / ACs / design risks / illegal states / important combinations / key E2E journeys are covered by passing tests/checks.
[ ] Code coverage report has been reviewed after feature coverage reached 100%; all P0 holes are covered, P1 holes are covered or risk-accepted, and P2 waivers are documented with rationale.
[ ] Deployment-environment E2E/smoke gates pass in the real target environment when applicable.
[ ] Escape recaps are complete for escaped bugs.
[ ] PROGRESS.md current state is updated.
[ ] User-facing summary includes what changed, verification, and remaining risks.
```

Reviewer PASS or focused GREEN does not replace PM closeout, full regression, 100% feature coverage evidence, code coverage risk review, or documented waiver evidence.

## Checkpoint Structure

Recommended durable structure:

```text
requirements.md

design.md

test-plan.md

regression-tests.md

.checkpoints/
  PROGRESS.md
  S1-readiness.md
  S5-execution-log.md
  S7-closeout.md
  Q1-qa-requirements.md
  Q2-qa-design-and-test-plan-review.md
  Q3-task-plan.md
  Q4-qa-report.md
  escape-recap-<bug-id>.md
```

`PROGRESS.md` is the recovery entrypoint. It should be append-only and end with a current-state summary:

```text
## <timestamp> | Current Progress
- Stage:
- Latest valid requirements/design/checkpoints:
- Active tasks/waves:
- Blockers:
- Next decision:
```

When feedback loops return to earlier stages, `PROGRESS.md` is more reliable than file numbering.

### Coverage feedback rule

Coverage failures are workflow signals, not just local test-run failures:

- If Reviewer/Q4 reports code coverage **below 90%** for in-scope project-owned source, treat it as a **test-plan coverage escape**. The S3/Q2 test plan and S4 task graph did not cover enough feature/edge/error surface.
- Stop cycling the failed IMPL/CHECK task. Return it to a non-executable/blocked planning state and create TEST-SUPPLEMENT coverage work before resuming that task.
- If coverage is **90% or higher**, the gap may be localized only when the missing files/lines/branches are exact and narrow; otherwise still use TEST-SUPPLEMENT.
- Never resolve coverage failures by lowering thresholds, excluding project-owned files, deleting/weakening/skipping tests, or treating live-environment skips as product PASS.
- If true dead/unreachable project-owned code is discovered, create a separate refactor/BUG task under PM control; do not modify production code inside a tests-only supplement.

## DAG and Wave Dispatch

Dispatch rules:

```text
1. Build the dependency graph before releasing work.
2. Release only tasks whose dependencies passed review/QA gates.
3. Parallelize independent tasks, not tasks likely to conflict in the same workspace.
4. Split tasks expected to exceed one focused execution window.
5. Keep downstream tasks in Draft/Backlog until upstream outputs are verified.
```

If the backend does not support dependencies, encode them in task descriptions and manage release manually or via adapter automation.

## Feedback Loops

When downstream work reveals an upstream defect:

| Discovery | Return to |
|-----------|-----------|
| Requirement ambiguity | S2 / Q1 |
| Data/state/interface design gap | S3 / Q2 |
| Missing test coverage in plan | S3 / Q2 |
| Test plan not translated into executable tasks | S4 / Q3 |
| Implementation defect | S5 + bug workflow |
| Regression failure at closeout | S5/Q4 or upstream owner stage |

Do not patch around upstream gaps without updating the owning artifact.

## Common Pitfalls

1. **Tool coupling.** Workflow skills should describe discipline and contracts, not concrete API commands.
2. **Skipping design.** Small-seeming state or UI changes can create large rework if illegal states are not modeled.
3. **Releasing all tasks at once.** Draft tasks become accidental execution prompts. Release by wave.
4. **Trusting status over evidence.** Done status without artifacts, tests, and review evidence is not closeout.
5. **No recovery log.** Long projects become unrecoverable after context loss without PROGRESS.md.
6. **Normal monitoring spam.** Report only meaningful state changes or decisions.
7. **No full regression.** Focused tests and review approval do not prove system-level readiness.
8. **No code coverage review evidence.** A project cannot sign off without 100% feature coverage evidence plus a reviewed code coverage report showing all P0 holes covered and any P1/P2 residual holes explicitly accepted or waived.
9. **No deployment-environment E2E.** For systems involving real services, gateways, plugins/MCP servers, SDKs, infrastructure, or config reloads, local tests and tool discovery do not prove target-environment readiness.

## Verification Checklist

- [ ] Requirements, design, task plan, QA gates, and closeout are separated.
- [ ] Concrete backend details are handled by an adapter skill.
- [ ] Task descriptions follow `agentic-task-contract`.
- [ ] Design follows `agentic-design-protocol` when required.
- [ ] QA follows Q1-Q4 gates.
- [ ] Bugs follow `agentic-bug-workflow`.
- [ ] PROGRESS.md can restore the project after context loss.
