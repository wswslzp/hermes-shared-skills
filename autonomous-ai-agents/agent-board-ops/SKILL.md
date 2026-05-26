---
name: agent-board-ops
description: Use when operating or troubleshooting an Agent Board backend for the agentic delivery workflow. Covers service boundaries, health checks, daemon/reviewer runtime, storage, deployment, safety rules, and known operational failure modes without embedding secrets.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [agent-board, ops, systemd, daemon, health-check, deployment, troubleshooting]
    related_skills: [agent-board-adapter, agentic-delivery-workflow]
---

# Agent Board Ops

## Overview

This skill is the operational runbook for Agent Board as an execution backend. It deliberately excludes generic PM workflow rules that belong in Layer 1 and excludes task/status mapping that belongs in `agent-board-adapter`.

Use this skill for service health, daemon runtime, deployment, logs, storage, rogue process detection, and safe operational boundaries.

Shared skills must not contain real secrets. Use environment variables, local `.env` files, systemd environment files, or profile configuration for credentials.

## When to Use

Use this skill when:

- Checking whether Agent Board is available before dispatch.
- Diagnosing Board API, MCP, dashboard, or daemon failures.
- Validating Rapper/Reviewer daemon process topology.
- Investigating tasks stuck in todo/doing/review.
- Preparing deployment, restart, rollback, or health checks.
- Recovering from storage, worktree, or concurrency anomalies.

Do not use this skill for:

- Deciding PM workflow gates, task contracts, or bug triage policy.
- Creating normal project tasks; use `agent-board-adapter`.
- Executing destructive cleanup without user approval.

## Safety Boundary

Operational actions fall into three classes:

| Class | Examples | Agent behavior |
|-------|----------|----------------|
| Read-only | status, logs, process listing, API GET, git diff | Execute directly. |
| Low-risk start | `systemctl --user start <service>` when clearly needed | May execute directly if it only starts a stopped service. |
| Disruptive/destructive | stop, kill, disable, restart, delete data, clear DB, remove worktree, cancel tasks | Do not execute autonomously; present commands or ask for approval. |

Prefer systemd user services for long-lived processes. Avoid unmanaged `nohup`, shell `&`, `disown`, or ad hoc background daemons for production runtime.

## Core Components

| Component | Responsibility |
|-----------|----------------|
| Agent Board HTTP service | Serves API/dashboard and persists projects/tasks. |
| Agent Board MCP server | Hermes-facing adapter/proxy for Board operations. |
| Rapper daemon launcher | Supervises Worker daemons. |
| Worker daemon | Polls executable task columns, claims tasks, runs Worker agent. |
| Reviewer daemon | Polls review column, validates tasks, emits verdict. |
| Task storage | Board project/task data plus Worker runtime task DB/logs. |
| Dashboard/reverse proxy | Optional browser access path. |

## Configuration Inventory

Maintain a local inventory outside shared skill text:

```text
# Agent Board local inventory template
Board local URL:
Public URL:
Service name:
Repo path:
Data path:
MCP config path:
Daemon launcher service:
Worker config files:
Reviewer config files:
Credential source:
Reverse proxy path:
```

Do not paste API keys, passwords, or tokens into shared repo docs.

## S1 Health Check

Before releasing tasks:

```text
[ ] Board service responds locally.
[ ] MCP tools or REST API can list projects/tasks.
[ ] PM credential is available through environment/profile config.
[ ] Worker daemons are registered/online.
[ ] Reviewer daemons are registered/online if review gate is required.
[ ] No duplicate daemon processes use the same agent id.
[ ] Board data path is the official configured data path.
[ ] Recent logs show polling, not a startup hang.
[ ] Disk space and repository worktree state are sane.
```

Read-only command patterns:

```bash
systemctl --user status <agent-board-service>
systemctl --user status <daemon-launcher-service>
ss -tlnp | grep '<board-port>'
ps -eo pid,ppid,cmd | grep -E 'agent-board|daemon.py|launch_daemons' | grep -v grep
```

If a service is merely stopped and starting it is the obvious low-risk action, `systemctl --user start <service>` is acceptable. Restart/stop/kill remains disruptive.

## Board API / MCP Checks

Use environment-provided credentials. Do not hardcode credentials in shared docs.

Example shape:

```bash
curl -sS -H "X-API-Key: $AGENT_BOARD_API_KEY" "$AGENT_BOARD_URL/api/projects" > /tmp/agent-board-projects.json
python3 - <<'PY'
import json
from pathlib import Path
p = Path('/tmp/agent-board-projects.json')
data = json.loads(p.read_text())
assert isinstance(data, list), data
print('projects', len(data))
PY
```

Avoid `curl | jq 'length'` as a sole health check because JSON error objects can look non-empty. Validate response shape.

## Daemon Topology Check

For live execution and Reviewer validation, process topology matters more than config files alone.

Check:

```bash
python3 - <<'PY'
import glob, os
for proc in glob.glob('/proc/[0-9]*'):
    pid = proc.rsplit('/', 1)[1]
    try:
        cmd = open(proc + '/cmdline','rb').read().replace(b'\0', b' ').decode(errors='ignore')
    except Exception:
        continue
    if 'daemon.py' not in cmd and 'launch_daemons' not in cmd and 'agent-board' not in cmd:
        continue
    try:
        cgroup = open(proc + '/cgroup').read().strip().replace('\n', ' | ')
    except Exception as e:
        cgroup = str(e)
    print(f'PID={pid} CMD={cmd}')
    print(f'CGROUP={cgroup}')
PY
```

Expected properties:

```text
[ ] Exactly one official daemon launcher/supervisor for the runtime.
[ ] Each Worker agent id has at most one live daemon process.
[ ] Each Reviewer agent id has at most one live daemon process.
[ ] Daemons belong to the expected systemd user service cgroup.
[ ] No old gateway/session-spawned supervisor is still running.
```

If duplicate agent ids exist, live E2E results are invalid until cleaned up.

## Reviewer Runtime Checks

Reviewer gate requires all of these:

```text
[ ] Workers route completed implementation tasks to review.
[ ] Reviewers poll the review state/column.
[ ] Reviewer claim does not collapse review semantics back into implementation doing state.
[ ] Reviewer verdict is parseable or fail-closed.
[ ] FAIL returns the task to executable state with assignee restored to an implementer.
[ ] PASS moves to done or equivalent approved terminal state.
```

Do not trust final done alone. For live-path validation, capture intermediate evidence:

```text
- Worker log says routed to review.
- Board task entered review.
- Reviewer claimed or commented with review evidence.
- Verdict was parsed.
- Board state changed according to verdict.
```

## Storage and Runtime State

Track two distinct storage domains:

| Domain | Meaning |
|--------|---------|
| Board data | Projects, tasks, comments, metadata. Source of PM-visible state. |
| Worker runtime state | Local execution records, logs, running task counters, worktrees/branches. |

Common checks:

```bash
# Board data path sanity: compare service args/cwd/env with intended data path
systemctl --user status <agent-board-service>

# Runtime task DB/log sanity: use the daemon's real HOME/config, not a sandbox HOME
python3 - <<'PY'
import os, sqlite3
p = os.path.expanduser('~/.rapper/tasks.db')
print('db', p, 'exists', os.path.exists(p))
if os.path.exists(p):
    c = sqlite3.connect(p)
    for row in c.execute('SELECT status, COUNT(*) FROM tasks GROUP BY status'):
        print(row)
PY
```

Hermes profile HOME may differ from the daemon user's HOME. When in doubt, inspect the daemon process environment and service unit rather than assuming `~` is correct.

## Stuck Task Diagnosis

| Symptom | Likely area | First checks |
|---------|-------------|--------------|
| Board unavailable | HTTP service / port / data path | service status, port owner, logs. |
| MCP empty or wrong projects | Wrong data path or rogue service on port | port owner cgroup, service ExecStart data arg. |
| todo tasks not picked | daemon poll/config/assignee | daemon logs, agent id, assignee, poll columns. |
| doing forever | Worker crashed or completion update failed | Worker runtime logs, Board API availability at completion time. |
| review forever | Reviewer offline/starved/config mismatch | Reviewer process, logs, concurrency count, poll columns. |
| done without review evidence | route bypass or duplicate daemon | route config, logs, duplicate agent id scan. |
| FAIL returned but no Worker picks it | local picked/cache/requeue issue | daemon dedupe cache, assignee, task description updated. |

## Worktree / Repo Hygiene

For same-repo parallel execution:

```text
[ ] Current daemon path is proven to create/use isolated worktrees or equivalent.
[ ] Branch/worktree names are recorded in runtime metadata/logs.
[ ] Auto-commit includes untracked files.
[ ] Merge happens sequentially in DAG order.
[ ] Worktree list is clean after closeout.
[ ] Build/test artifacts are ignored or cleaned before commit.
```

Read-only checks:

```bash
git -C <repo> status --short
git -C <repo> worktree list
git -C <repo> branch --list '*rapper*' '*agent*' '*bug*'
```

Removing worktrees or deleting branches is disruptive; present commands or ask approval first unless user already authorized cleanup.

## Deployment / Restart Discipline

Build and restart are separate concerns:

```text
1. Inspect current git diff and branch.
2. Run build/test with bounded output/logging.
3. Confirm generated artifacts are expected.
4. Present restart command if restart is required to load new code.
5. After user-approved restart, run live health and E2E checks.
```

In Discord/Gateway sessions, avoid running large test/build output through context-heavy tools. Use a safe test runner or redirect full logs to files and return bounded tails.

Restart is disruptive because it can interrupt active Worker/Reviewer tasks. Coordinate with PM workflow before restarting daemon or Board services.

## Secret Hygiene

Never store these in shared skills or project docs committed to remote repositories:

```text
- API keys
- Basic Auth passwords
- tokens / PATs
- private SSH keys
- cookies
- full webhook secrets
```

Use placeholders and environment variable names instead:

```text
$AGENT_BOARD_API_KEY
$AGENT_BOARD_URL
$AGENT_BOARD_SERVICE
$AGENT_BOARD_DAEMON_SERVICE
```

Also avoid prompts that include secret-like strings; automation safety scanners may block them.

## Known Operational Failure Modes

| Failure mode | Signal | Correct response |
|--------------|--------|------------------|
| Rogue/duplicate daemon | Same agent id in multiple cgroups or supervisors. | Treat live results as invalid; stop duplicate only with approval. |
| Wrong data path | API shows empty/old projects despite data existing elsewhere. | Inspect port owner and service args; restore official service/data path. |
| Reviewer starvation | Reviewers alive but logs show concurrency limit due to unrelated running task. | Diagnose runtime DB count scope; do not spawn duplicate reviewers as workaround. |
| Completion update lost | Worker finished locally but Board still doing due to Board/API outage. | Verify local completion, then restore Board state carefully; do not blindly re-run implementation. |
| Service not reloaded | Source/dist changed but live API still old behavior. | User-approved restart, then live probe. |
| Sandbox HOME confusion | CLI shows empty task state because Hermes HOME differs from daemon HOME. | Inspect daemon env and explicit runtime paths. |
| Output OOM risk | Gateway killed while capturing huge test output. | Use bounded-output runner/log files. |

## Ops Report Template

```text
# Agent Board Ops Report

## Scope
What was checked.

## Service status
Board:
Daemon launcher:
Workers:
Reviewers:

## API/MCP health
Projects/tasks reachable:
Credential source present:
Data path verified:

## Runtime topology
Duplicate agent ids:
Rogue supervisors:
Port owner:

## Risks / blockers
- ...

## Recommended action
- Read-only / start / requires user-approved disruptive command
```

## Common Pitfalls

1. **Reading config but not live process state.** Live daemons may still run old code/config.
2. **Killing child daemon instead of supervisor.** Supervisor may immediately respawn it.
3. **Restarting during active tasks.** Can create stale doing/running state.
4. **Using sandbox HOME.** You may inspect the wrong runtime DB.
5. **Treating final done as proof of Reviewer path.** Need intermediate evidence.
6. **Pasting secrets into shared repo.** Use env vars and local config.
7. **Using unbounded test output in gateway sessions.** Can OOM the gateway process.

## Verification Checklist

- [ ] Service and daemon health are verified with live process state.
- [ ] No duplicate agent ids or rogue supervisors exist before live E2E.
- [ ] Board data path and port owner are correct.
- [ ] Reviewer path has intermediate evidence, not just final done.
- [ ] Runtime state checks use the daemon user's real paths.
- [ ] Disruptive commands are not executed without user approval.
- [ ] No secrets are committed to shared skills.
