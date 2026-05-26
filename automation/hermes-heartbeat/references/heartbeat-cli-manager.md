# Heartbeat CLI Manager Reference

`/data/scripts/hermes-heartbeat` 是本机 heartbeat 管理 CLI。它只管理 `/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/` 下的状态文件与安全计划，不替代 `terminal(background=true, notify_on_complete=true)` 的会话唤醒语义。

## Install/Layout

```text
/app/hermes-heartbeat/                 # project source, tests, docs
  hermes_heartbeat/cli.py
  tests/
  README.md
/data/scripts/hermes-heartbeat          # thin Python entrypoint
/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/
  state.json
  wakeup.sh
  last_result.json
```

## Commands

```bash
/data/scripts/hermes-heartbeat --help
/data/scripts/hermes-heartbeat list [--profile archer] [--status running] [--all] [--json]
/data/scripts/hermes-heartbeat inspect <heartbeat_id> [--show-script] [--show-result] [--json]
/data/scripts/hermes-heartbeat stale [--profile archer] [--grace 120] [--json]
/data/scripts/hermes-heartbeat mark-done <heartbeat_id> --reason "completed" [--json]
/data/scripts/hermes-heartbeat mark-paused <heartbeat_id> --reason "waiting" [--json]
/data/scripts/hermes-heartbeat mark-failed <heartbeat_id> --reason "blocked" [--json]
/data/scripts/hermes-heartbeat stop <heartbeat_id> [--mark-paused] [--print-command] [--json]
/data/scripts/hermes-heartbeat gc [--ttl 7d] [--status done,failed] [--print-rm] [--json]
```

## Important arg order

Use subcommand-local `--base-dir` after the subcommand in tests/smoke:

```bash
/data/scripts/hermes-heartbeat list --base-dir "$TMPDIR" --json
/data/scripts/hermes-heartbeat inspect hb-test --base-dir "$TMPDIR" --json
```

Avoid relying on global-before-subcommand form in automation:

```bash
/data/scripts/hermes-heartbeat --base-dir "$TMPDIR" list --json
```

## Safety semantics

- `stop` default: read-only, returns `stop_plan`; no kill, no state change.
- `stop --print-command`: prints commands for a human to approve; does not execute.
- `stop --mark-paused`: marks state paused; does not kill a process.
- `gc` default: dry-run; no deletion.
- `gc --print-rm`: prints rm commands; does not delete.
- `inspect` redacts sensitive keys and does not expand script/result unless asked.

## Verification snippets

```bash
# Syntax: Python, not shell
python -m py_compile /data/scripts/hermes-heartbeat
python -m py_compile /app/hermes-heartbeat/hermes_heartbeat/cli.py

# Full project regression
cd /app/hermes-heartbeat
/data/scripts/safe-test-run --timeout 180 --tail 120 --name hermes-heartbeat-q4-rerun -- python -m pytest -q

# Smoke with temporary base dir
BASE=$(mktemp -d /data/tmp/hermes-heartbeat-smoke.XXXXXX)
mkdir -p "$BASE/archer/hb-smoke"
cat > "$BASE/archer/hb-smoke/state.json" <<'JSON'
{"heartbeat_id":"hb-smoke","profile":"archer","status":"running","interval":60,"last_check":"2026-05-20T00:00:00+00:00","next_due_at":"2026-05-20T00:01:00+00:00","api_key":"fake"}
JSON
/data/scripts/hermes-heartbeat list --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat inspect hb-smoke --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat stale --base-dir "$BASE" --grace 0 --json
/data/scripts/hermes-heartbeat mark-paused hb-smoke --base-dir "$BASE" --reason smoke --json
/data/scripts/hermes-heartbeat stop hb-smoke --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat gc --base-dir "$BASE" --json
```
