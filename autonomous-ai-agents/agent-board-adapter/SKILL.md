---
name: agent-board-adapter
description: Use when applying the generic agentic delivery workflow to Agent Board. Maps tool-neutral projects, tasks, statuses, comments, review gates, DAG release, and closeout semantics onto Agent Board APIs and Rapper/Reviewer runtime behavior.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agent-board, adapter, agentic-workflow, task-backend, reviewer, rapper]
    related_skills: [agentic-delivery-workflow, agentic-task-contract, agentic-qa-gates, agentic-bug-workflow, agent-board-ops]
---

# Agent Board Adapter

## Overview

This skill maps the tool-neutral Agentic Delivery Workflow onto Agent Board. It is an adapter layer, not the workflow itself and not the operational runbook.

Use Layer 1 skills for the universal discipline:

```text
agentic-delivery-workflow
agentic-task-contract
agentic-design-protocol
agentic-qa-gates
agentic-bug-workflow
```

Use this skill to answer: “How do those generic concepts become Agent Board projects, tasks, columns, comments, assignees, and daemon-driven execution?”

Use `agent-board-ops` for service health, ports, systemd, rogue daemon diagnosis, deployment, and storage issues.

## When to Use

Use this skill when:

- Creating an Agent Board project from generic requirements/design/task plans.
- Mapping generic task states to Agent Board columns.
- Releasing tasks to Rapper workers.
- Handling Reviewer PASS/FAIL in Agent Board.
- Translating Q1-Q4 or bug workflow outputs into Agent Board tasks.
- Closing an Agent Board project after regression gates pass.

Do not use this skill for:

- General workflow decisions that belong in Layer 1.
- Service start/stop/restart, port diagnosis, daemon process cleanup, storage repair, or deployment.
- Storing secrets, API keys, passwords, or machine-local credentials in shared skills.

## Concept Mapping

| Generic workflow concept | Agent Board mapping |
|--------------------------|---------------------|
| Project / Mission | Agent Board Project |
| Task | Agent Board Task |
| Primary description truth | `task.description` |
| Audit trail | Task comments/thread |
| Draft / Backlog | `column=backlog` |
| Ready / Todo | `column=todo` plus executable assignee |
| Doing | `column=doing` claimed by Worker daemon |
| Review | `column=review` claimed by Reviewer daemon |
| Done | `column=done` after Reviewer/PM gates |
| Failed / Blocked | `column=failed` or backlog with blocker tag/comment |
| Worker | Rapper daemon agent, normally `rapper-N` |
| Reviewer | Reviewer daemon agent, normally `reviewer-N` |
| QA checkpoint | Markdown checkpoint plus Board task/comment evidence |
| Regression manifest | `regression-tests.md` or equivalent project artifact |

## Column Semantics

Agent Board columns must preserve the generic state semantics:

```text
backlog  = planning / not executable
ready    = executable if daemon is configured to poll it; use cautiously
 todo    = executable release signal
 doing   = Worker implementation in progress
 review  = Worker submitted, independent verification pending
 done    = approved/accepted by required gates
 failed  = execution failed or PM intervention required
```

Hard rules:

1. Create tasks in `backlog` unless they are intentionally ready to run.
2. Release by setting both executable assignee and `column=todo` in the same operation when possible.
3. Worker completion should route to `review` when Reviewer gate is enabled.
4. Downstream DAG dependencies are satisfied only by review-approved `done`, not Worker self-report.
5. `done` is not final project closeout; PM still runs S7 merge/regression/acceptance gates.

## Field Contract

Agent Board task fields should carry the generic task contract:

| Field | Adapter usage |
|-------|---------------|
| `title` | Prefix with task type when useful: `[TEST]`, `[IMPL]`, `[BUG]`, `[TEST-SUPPLEMENT]`, `[DOC]`. |
| `description` | Self-contained executable truth source. Include workdir, artifacts, AC, verification, dependencies, prohibited actions. |
| `column` | State machine column. Do not use as a vague label. |
| `assignee` | Worker/reviewer routing. `unassigned` or empty means not executable unless adapter rules say otherwise. |
| `priority` | Map severity/urgency: urgent/high/medium/low. |
| `tags` | Type, feature, severity, wave, dependency, risk labels. |
| `workdir` | Concrete repository/workspace for execution when supported. |
| `metadata` | Review state, implemented-by, attempt count, idempotency, or adapter-specific machine state when supported. |
| comments | Audit log, PM release note, Reviewer verdict, execution evidence summary. |

## Project Creation Flow

From Layer 1 artifacts:

```text
requirements.md
  -> Agent Board Project description

design.md
  -> Project comment or referenced artifact

regression-tests.md
  -> QA closeout manifest

DAG / coverage matrix
  -> Agent Board tasks in backlog, dependencies encoded in description/tags/comments
```

Recommended project description:

```text
# Goal
<one sentence>

# Source artifacts
- requirements.md:
- design.md:
- regression-tests.md:
- checkpoints:

# Workflow
Uses agentic-delivery-workflow with Agent Board adapter.
```

## Task Creation Flow

Default creation policy:

```text
1. Create full task graph in backlog.
2. Keep assignee unassigned or non-executable while planning.
3. Add PM context comment only as audit; ensure description is self-contained.
4. After Q3 test plan passes, release first wave by assigning Worker and moving to todo.
```

Executable task description must follow `agentic-task-contract`. For Agent Board specifically, include:

```text
# Workdir
/path/to/repo-or-workspace

# Output
Expected file/report/artifact paths.

# Verification
Commands/checks to run or evidence to produce.

# Agent Board adapter notes
- Dependencies:
- Wave:
- Reviewer expectations:
```

## TDD Mapping

Generic TDD discipline maps to Agent Board tasks:

| Generic task | Agent Board representation | Release rule |
|--------------|----------------------------|--------------|
| TEST | `[TEST] ...`, tag `test` | Release before dependent IMPL. |
| IMPL | `[IMPL] ...`, tag `impl` | Release after relevant TEST exists and is valid. |
| TEST-SUPPLEMENT | `[TEST-SUPPLEMENT] ...`, tags `test`, `escape` | Release before escaped BUG. Must prove valid RED. |
| BUG | `[BUG] ...`, tags `bug`, severity tag | Release after triage; escaped BUG waits for TEST-SUPPLEMENT RED. |
| DOC | `[DOC] ...`, tag `doc` | Release after upstream behavior/design is stable. |

If Agent Board lacks native dependency support for a scenario, encode dependencies in both task description and release wave plan. PM/heartbeat controls actual release.

## Release / Dispatch Protocol

Before moving a task to executable state:

1. Read the latest task thread.
2. Confirm description is self-contained and current.
3. Confirm dependencies are review-approved done.
4. Confirm workdir and artifact paths are correct.
5. Set assignee and `column=todo` together when possible.
6. Add a short PM release comment with dependency rationale.
7. Ensure monitor/heartbeat/watchdog is active for long-running waves.

Release comment template:

```text
PM release: dependencies satisfied (<ids/checkpoints>). Workdir and AC are in the task description. Released to <worker> for Wave <N>. Reviewer gate required before downstream release.
```

## Reviewer Gate Mapping

Preferred Agent Board path:

```text
todo -> doing -> review -> done
                 \-> todo on FAIL, with rework directive in description
```

Reviewer PASS requirements:

```text
[ ] Reviewer verdict is parseable or otherwise unambiguous.
[ ] AC coverage is checked.
[ ] Required artifacts exist.
[ ] Focused tests/checks are evidenced.
[ ] Build/lint/regression checks are either run or explicitly scoped.
```

Reviewer FAIL handling:

1. Read task thread and Reviewer evidence.
2. Update `task.description` with a top-level PM rework directive.
3. Restore assignee to the original Worker or explicit new Worker.
4. Move to `todo` only after the description is updated.
5. Add an audit comment summarizing the requeue.

Never rely on a comment-only rejection.

## DAG / Wave Promotion

Agent Board adapter release policy:

```text
- Keep all future waves in backlog.
- Promote only tasks whose upstream dependencies are review-approved done.
- Do not promote based on Worker “completed” comments or `review` column alone.
- Parallelize only when workdir/repo isolation is safe.
- For same-repo parallel execution, require proven worktree/container/branch isolation or use conservative waves.
```

Wave promotion comment:

```text
PM DAG promotion: upstream <task/checkpoint> is review-approved done. This task is now released as part of Wave <N>. Do not start unrelated scope.
```

## Q1-Q4 Mapping

| QA gate | Agent Board evidence |
|---------|----------------------|
| Q1 requirements | `requirements.md`, project comment, Q1 checkpoint. |
| Q2 design | `design.md`, prototype artifacts, Q2 checkpoint. |
| Q3 test plan | `[TEST]` and `[TEST-SUPPLEMENT]` tasks, coverage matrix, regression manifest. |
| Q4 execution | task statuses, Reviewer evidence, focused tests, safe regression logs, Q4 report. |

Q4 failure becomes either:

- caught BUG: existing valid test/regression caught it;
- escaped BUG: missing test allowed it, so create TEST-SUPPLEMENT first.

## S7 Closeout Mapping

Agent Board project closeout is allowed only after Layer 1 closeout gates pass:

```text
[ ] Required tasks are done through expected review path.
[ ] Worktree/branch/artifacts are merged or integrated into the intended mainline.
[ ] Regression manifest active checks pass or documented waivers are approved.
[ ] Escape recaps are complete.
[ ] Board has no misleading active backlog/todo/doing/review tasks for the closed scope.
[ ] Final PM summary comment exists.
[ ] Project status/archive policy applied if supported.
```

Agent Board `done` is evidence, not the whole closeout.

## API Usage Boundary

This shared adapter intentionally avoids storing credentials. Use environment-injected credentials or the active Hermes MCP tools configured for the environment.

Preferred operation order:

1. Use native Agent Board MCP tools when available and correct for the needed fields.
2. Use REST API only for fields or idempotency not exposed by MCP.
3. Keep secrets out of prompts, comments, and shared skill files.
4. For repeated task creation, use an idempotency mechanism where supported.
5. Prefer update/patch operations that set assignee and column atomically.

## Common Pitfalls

1. **Confusing workflow with adapter.** The adapter maps states and fields; Layer 1 defines the discipline.
2. **Releasing draft tasks.** `todo` is executable. Incomplete descriptions will be executed literally.
3. **Comment-only rework.** Worker paths may read only `task.description`.
4. **Treating `review` as done.** Review is a pending verification state.
5. **Reviewer PASS as final closeout.** PM still owns merge/integration and regression gates.
6. **Missing workdir.** Worker may execute in the wrong repository or workspace.
7. **Parallel same-repo dispatch without isolation.** Causes merge conflicts or overwritten work.
8. **Secrets in shared skills.** Public or shared repos must not contain API keys, tokens, or passwords.

## Verification Checklist

- [ ] All generic statuses have an Agent Board column mapping.
- [ ] Task descriptions follow `agentic-task-contract`.
- [ ] TEST before IMPL and TEST-SUPPLEMENT before escaped BUG are represented.
- [ ] Reviewer FAIL path updates description before redispatch.
- [ ] DAG release waits for review-approved done.
- [ ] S7 closeout uses regression evidence, not only Board status.
- [ ] Operational concerns are delegated to `agent-board-ops`.
