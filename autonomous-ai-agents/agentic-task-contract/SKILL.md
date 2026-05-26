---
name: agentic-task-contract
description: Use when defining or dispatching agentic work items across any task backend. Establishes tool-neutral task description, status, review, rework, and handoff contracts.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agentic-workflow, task-contract, pm, worker, reviewer, tdd]
    related_skills: [agentic-delivery-workflow, agentic-qa-gates, agentic-bug-workflow]
---

# Agentic Task Contract

## Overview

This skill defines the reusable contract for tasks in an agentic delivery workflow. It is intentionally tool-neutral: a task may live in a Kanban board, issue tracker, mission system, markdown file, database row, or custom runtime.

The central rule is simple:

> The task's primary description is the execution source of truth. Comments, chat messages, and side discussions are audit trails unless their durable decisions are folded back into the primary description.

## When to Use

Use this skill when:

- Creating or revising tasks for Worker agents.
- Moving work from planning into execution.
- Requeuing failed or rejected work.
- Designing an adapter from a concrete tool to the generic workflow.
- Reviewing whether a task is safe to dispatch.

Do not use this skill for:

- Tool-specific API commands, service operations, or daemon troubleshooting.
- Writing implementation details that should be decided by the Worker.
- Replacing project requirements, design docs, or regression manifests.

## Role Boundaries

| Role | Contract responsibility |
|------|--------------------------|
| User | Provides goals, constraints, and business decisions. |
| PM | Defines task intent, constraints, dependencies, acceptance criteria, and release gates. |
| Worker | Executes the task, decides low-level implementation, records output. |
| Reviewer | Independently validates output against the task contract without writing code. |
| QA | Validates requirements, design, test plan, and regression outcome across tasks. |

## Primary Description Contract

Every executable task description should be self-contained. At minimum include:

```text
# Goal
What this task must accomplish.

# Context
Relevant requirement/design/checkpoint links and current state.

# Scope
In-scope and out-of-scope work.

# Constraints
Architectural boundaries, compatibility rules, security rules, performance/cost limits.

# Acceptance Criteria
Observable outcomes that prove the task is complete.

# Dependencies
Upstream tasks/checkpoints that must be approved before this task runs.

# Work Location / Output
Repository, workspace, document path, artifact path, or other delivery target.

# Verification
Commands, checks, review criteria, or manual validation steps.

# Prohibited Actions
Things the Worker must not do.
```

For rework or rejection, add a top section before all older material:

```text
# PM Final Context / Rework Directive
- Current failure:
- Evidence:
- Required fix:
- Must preserve:
- Do not:
- Verification required before resubmission:
```

This prevents Workers from following stale instructions buried in comments.

## Status Semantics

Concrete tools may use different names. Map them to these generic states:

| Generic state | Meaning | Execution allowed? |
|---------------|---------|--------------------|
| Draft / Backlog | Planning state. Task may be incomplete. | No |
| Ready / Todo | PM has explicitly released the task. | Yes |
| Doing | Worker has claimed the task. | Already executing |
| Review | Worker claims completion; independent verification pending. | Reviewer only |
| Done | Verification and required gates passed. | No further execution |
| Failed / Blocked | Work cannot proceed without rework, diagnosis, or PM decision. | No, until triaged |

Hard rules:

1. Creating a task is not the same as releasing it.
2. Draft/Backlog tasks must not be picked up by Workers.
3. Ready/Todo is an explicit execution signal.
4. Worker completion should normally transition to Review, not directly to Done.
5. Done must mean the relevant verification gate has passed.

## Task Types

| Type | Purpose | Special contract |
|------|---------|------------------|
| TEST | Create or update tests before implementation. | Must define expected RED/GREEN behavior. |
| IMPL | Implement a feature or behavior. | Must depend on relevant TEST tasks when possible. |
| BUG | Diagnose and fix an observed defect. | Must include reproduction, expected vs actual, and verification. |
| TEST-SUPPLEMENT | Add missing coverage for escaped behavior. | Must prove RED before the fix when possible. |
| DOC | Create/update durable documentation. | Must identify source of truth and acceptance criteria. |
| SPIKE | Validate uncertainty with minimal throwaway work. | Must define decision output, not production code. |

## Description-First Rework

When a Reviewer, QA pass, or PM validation finds a problem:

1. Read the latest task thread or audit trail.
2. Summarize the actual failure and evidence.
3. Update the primary description with the new rework directive.
4. Add a short audit comment pointing to the description update.
5. Move the task back to Ready/Todo and assign it to the appropriate Worker.
6. Ensure the Worker will read the updated primary description before executing.

Never rely on a comment-only rejection if the Worker path reads only the primary task body.

## Reviewer Handoff Contract

When a Worker submits for review, the task should contain or link to:

```text
- What changed
- Artifacts produced
- Tests/checks run
- Known limitations
- Any follow-up tasks needed
```

Reviewer verdict should be structured enough to drive state transitions:

```text
Verdict: PASS | FAIL
Reason:
Evidence:
Required rework if FAIL:
```

Reviewer rules:

- Do not write code or mutate production artifacts.
- Validate acceptance criteria, artifacts, tests, and safety constraints.
- Fail closed when evidence is missing or the verdict cannot be parsed.
- On FAIL, ensure the rework directive is written back into the primary description before release.

## Dispatch Checklist

Before moving a task into Ready/Todo:

- [ ] Goal is clear and singular.
- [ ] Acceptance criteria are observable.
- [ ] Dependencies are satisfied or explicitly encoded.
- [ ] Work location and expected artifacts are specified.
- [ ] Verification method is defined.
- [ ] Prohibited actions are listed.
- [ ] Task is not larger than one focused execution window.
- [ ] If it is an IMPL task, relevant TEST coverage exists or is explicitly waived.
- [ ] If it is BUG/escape work, test-first order is respected.

## Common Pitfalls

1. **Comment-only instructions.** Workers may not read comments. Fold durable decisions into the primary description.
2. **Draft tasks released too early.** A Worker may execute incomplete planning notes. Keep drafts in non-executable state.
3. **Worker done treated as final done.** Completion claims require independent verification and final PM gates.
4. **Huge tasks.** Tasks spanning many files, decisions, or hours should be split into dependency-aware subtasks.
5. **No explicit prohibited actions.** Workers may “simplify” tests, bypass constraints, or change unrelated behavior.
6. **Rework without evidence.** “Fix it” is not enough. Include failure command, log path, screenshot, or reproduction.

## Verification Checklist

- [ ] Task description is self-contained.
- [ ] Generic state semantics are mapped to the concrete backend.
- [ ] Review and Done are distinct.
- [ ] Rework path updates the primary description before redispatch.
- [ ] Comments are audit trail, not the only source of instruction.
