---
name: agentic-delivery-workflow
description: Use when orchestrating multi-agent engineering delivery independent of a specific board, issue tracker, or runtime. Defines PM/Worker/Reviewer/QA roles, S1-S7 lifecycle, checkpoints, DAG/wave dispatch, monitoring, feedback loops, and closeout gates.
version: 1.0.0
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
full regression before closeout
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
S3: Design protocol
S4: Task planning and dispatch plan
S5: Worker execution and review gate
S7: Closeout, regression, merge/release/archive
```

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

## S3: Design Protocol

Goal: define architecture contracts, state/data models, interfaces, UI behavior, and risk mitigations needed before dispatch.

Output:

```text
design.md
- data model
- state machine
- interfaces/contracts
- edge cases and illegal states
- security/reliability/observability notes
- test strategy
- prototypes or mockups when needed
```

QA pair: Q2 validates design coverage.

Gate:

```text
[ ] Design covers every AC.
[ ] Illegal states and error behavior are addressed.
[ ] UI/interaction ambiguity is resolved or prototyped.
[ ] Open questions are not silently delegated to Workers.
```

## S4: Task Planning

Goal: create a task graph using the generic task contract. Keep planned tasks non-executable until ready.

Output:

```text
Task plan / project board / issue set / markdown task list
regression-tests.md
.checkpoints/Q3-test-plan.md
```

Rules:

- Use task types: TEST, IMPL, BUG, TEST-SUPPLEMENT, DOC, SPIKE.
- TEST before IMPL for unimplemented behavior.
- TEST-SUPPLEMENT before BUG for escaped defects.
- Draft/Backlog is planning state; Ready/Todo is release signal.
- Encode dependencies even if the backend lacks native dependency support.

QA pair: Q3 validates coverage matrix and regression manifest.

Gate:

```text
[ ] Each AC has a test/check or explicit waiver.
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

Goal: prove the project is truly complete, integrate artifacts, run regression gates, summarize decisions, and archive or hand off.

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
[ ] Escape recaps are complete for escaped bugs.
[ ] PROGRESS.md current state is updated.
[ ] User-facing summary includes what changed, verification, and remaining risks.
```

Reviewer PASS or focused GREEN does not replace PM closeout and full regression.

## Checkpoint Structure

Recommended durable structure:

```text
requirements.md

design.md

regression-tests.md

.checkpoints/
  PROGRESS.md
  S1-readiness.md
  S5-execution-log.md
  S7-closeout.md
  Q1-qa-requirements.md
  Q2-qa-design-review.md
  Q3-test-plan.md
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
| Missing test coverage | S4 / Q3 |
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

## Verification Checklist

- [ ] Requirements, design, task plan, QA gates, and closeout are separated.
- [ ] Concrete backend details are handled by an adapter skill.
- [ ] Task descriptions follow `agentic-task-contract`.
- [ ] Design follows `agentic-design-protocol` when required.
- [ ] QA follows Q1-Q4 gates.
- [ ] Bugs follow `agentic-bug-workflow`.
- [ ] PROGRESS.md can restore the project after context loss.
