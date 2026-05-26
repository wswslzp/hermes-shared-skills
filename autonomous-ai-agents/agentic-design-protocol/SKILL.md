---
name: agentic-design-protocol
description: Use when turning requirements into a durable, reviewable design before dispatching agentic implementation work. Covers data models, state machines, API/interface contracts, UI prototypes, prior-art checks, and design QA without binding to any backend.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agentic-workflow, design, architecture, state-machine, api, ui]
    related_skills: [agentic-delivery-workflow, agentic-qa-gates, agentic-task-contract]
---

# Agentic Design Protocol

## Overview

This skill defines the design stage for agentic delivery. The goal is not to over-specify implementation details; it is to make the system boundary, state model, contracts, and risks clear enough that Worker agents can execute safely and Reviewers can validate objectively.

PM owns the design constraints and architecture contract. Workers own low-level implementation choices unless the design explicitly constrains them.

## When to Use

Use this skill when:

- Requirements are non-trivial or affect architecture, data, state, API, or UX.
- Multiple tasks or Workers will execute in parallel.
- A bug reveals a design or state-model gap.
- UI/interaction behavior needs user confirmation before implementation.
- External systems, migrations, permissions, or operational constraints are involved.

Do not use this skill when:

- The user explicitly asks to skip design and accepts the risk.
- The work is a tiny, isolated text/doc edit with no behavior change.
- You are trying to write low-level code instructions better left to the Worker.

## Design Outputs

A durable design should usually contain:

```text
# Problem and Goals
What user/business outcome this design serves.

# Non-goals
What this design intentionally does not solve.

# Requirements Mapping
AC -> design element.

# System Boundary
Components, external systems, owned vs not owned areas.

# Data Model
Entities, fields, relationships, lifecycle, persistence rules.

# State Machine
States, transitions, illegal states, recovery paths.

# Interfaces
API, CLI, events, files, UI contracts, or integration points.

# Error and Edge Cases
Invalid input, races, retries, permissions, partial failure, rollback.

# Security / Reliability / Observability
Auth, secrets, logging, metrics, alerts, audit, privacy.

# Migration / Compatibility
Data migration, backward compatibility, rollout/rollback.

# Test Strategy
How design risks map to tests and regression gates.

# Open Questions
Decisions needed before dispatch.
```

## Data Model Review

Ask:

```text
- What are the primary entities?
- Which fields are required, optional, derived, or deprecated?
- What owns each field?
- What invariants must always hold?
- What happens when related entities are deleted, archived, or migrated?
- What data must be indexed, cached, encrypted, or audited?
```

Document illegal or ambiguous data states explicitly. A design that only lists the happy-path schema is incomplete.

## State Machine Review

For any workflow with statuses, phases, approvals, retries, or async execution, define:

```text
State           Meaning
Transition      Trigger / actor / guard
Illegal move    Why invalid and how system responds
Recovery        How to repair stuck or inconsistent state
```

Questions:

- Can a task/item jump from draft to done?
- What happens if execution succeeds but status update fails?
- What happens if review rejects work?
- Is retry idempotent?
- How are stale, duplicate, or concurrent actors handled?

## Interface Contract Review

For APIs, CLIs, events, files, or UI boundaries:

```text
- Inputs and validation
- Outputs and error format
- Auth/permission model
- Idempotency and retries
- Compatibility and versioning
- Rate limits or performance expectations
- Observability: logs/metrics/traces that prove behavior
```

Avoid locking Workers into function-level implementation unless it is required for compatibility or safety.

## UI / Interaction Protocol

For user-facing changes:

1. Define the user journey and states.
2. Create a lightweight interactive prototype or mockup when layout/interaction risk exists.
3. Validate empty, loading, error, success, and permission states.
4. Get user confirmation before implementation when the interaction is ambiguous.
5. Translate confirmed behavior into task acceptance criteria.

Do not treat a screenshot or verbal description as sufficient when interaction flow matters.

## Prior-Art and Competitive Check

When the design space is uncertain, inspect comparable products, frameworks, or established patterns.

Capture:

```text
- Comparable system/pattern
- What it does well
- Failure modes or complaints to avoid
- What we will adopt
- What we intentionally reject
```

The goal is engineering risk reduction, not novelty.

## Design QA Gate

Before dispatching implementation tasks:

```text
[ ] Every AC maps to design behavior.
[ ] Data invariants and illegal states are covered.
[ ] State transitions and failure recovery are defined.
[ ] Interface contracts include errors and permissions.
[ ] UI states are prototyped or explicitly low-risk.
[ ] Security, observability, migration, and rollback risks are named.
[ ] Test strategy covers the highest-risk design points.
[ ] Open questions are resolved or blocked from dispatch.
```

If this gate fails, update the design before task planning.

## Task Handoff

When converting design to tasks, include in each task description only the design constraints relevant to that task:

```text
- Relevant design section/link
- Invariants this task must preserve
- Interface/state contract this task must satisfy
- Acceptance criteria and verification
- Prohibited shortcuts
```

Avoid dumping the full design into every task unless the Worker truly needs it.

## Common Pitfalls

1. **Implementation plan disguised as design.** Design should define contracts and constraints, not micromanage every function.
2. **No illegal states.** Most workflow bugs hide outside the happy path.
3. **No failure recovery.** Async systems fail between state transitions; design the repair path.
4. **UI without prototype.** Ambiguous interactions become expensive rework.
5. **No prior-art check.** Teams repeat known product or architecture mistakes.
6. **Design not mapped to tests.** Untested design risk becomes escaped bugs.
7. **Open questions dispatched as tasks.** Workers may make product decisions silently.

## Verification Checklist

- [ ] Design is durable and accessible.
- [ ] Requirements-to-design mapping exists.
- [ ] Data and state models include invalid cases.
- [ ] Interfaces include error/permission behavior.
- [ ] UI risks have prototype or explicit waiver.
- [ ] Design QA passed before implementation dispatch.
