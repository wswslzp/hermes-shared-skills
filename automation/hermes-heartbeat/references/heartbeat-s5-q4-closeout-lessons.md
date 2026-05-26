# Heartbeat S5/Q4 Closeout Lessons

Use this reference when a terminal heartbeat is monitoring Agent Board S5 execution and Q4/S7 closeout.

## 1. Normal progress must be silent

A heartbeat wakeup is not a user asking for a status update. If Board state is still `doing`/`review` and there is only normal progress such as step count increasing or recent tool changing:

- update `state.json` / `last_result.json`
- start the next heartbeat
- produce no user-visible message

Only report to the user when there is a state transition that matters: task complete, reviewer fail, Q4 pass/fail, S7 closeout, blocker, or a command requiring user approval.

## 2. Reviewer approval does not replace PM Q4

Reviewer comments may say APPROVED, but PM must still rerun Q4 with bounded output before S7. Use `safe-test-run` in Discord/Gateway sessions:

```bash
/data/scripts/safe-test-run --timeout 180 --tail 120 --name <name> -- python -m pytest -q
```

Record the full log path in Q4 report and Board comment.

## 3. Python entrypoints: use Python syntax check, not `bash -n`

If `/data/scripts/<tool>` is a Python script with a shebang, `bash -n /data/scripts/<tool>` will report shell syntax errors even though the script is valid. Use:

```bash
python -m py_compile /data/scripts/<tool>
python -m py_compile <package>/cli.py
```

Reserve `bash -n` for actual shell scripts.

## 4. CLI smoke for subcommand-specific globals

Some CLIs define options such as `--base-dir` on each subcommand. Smoke tests should verify the documented invocation form. If root-level `--base-dir` and subcommand-level `--base-dir` differ, prefer the form shown by `subcommand --help` and file a follow-up design/test task if root-level behavior should be supported.

Example smoke shape:

```bash
BASE=$(mktemp -d /data/tmp/hermes-heartbeat-s7-smoke.XXXXXX)
/data/scripts/hermes-heartbeat list --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat inspect hb-smoke --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat stale --base-dir "$BASE" --grace 0 --json
/data/scripts/hermes-heartbeat mark-paused hb-smoke --base-dir "$BASE" --reason s7-smoke --json
/data/scripts/hermes-heartbeat stop hb-smoke --base-dir "$BASE" --json
/data/scripts/hermes-heartbeat gc --base-dir "$BASE" --json
```

## 5. Closeout checklist

- Q4 all pass via `safe-test-run`
- S7 smoke covers help/list/inspect/stale/mark/stop/gc against temporary `--base-dir`
- entrypoint is a thin wrapper and project code remains in `/app/<project>`
- update Q4 report, S7 report, PROGRESS, and regression manifest
- remove cronjob watchdog if created
- mark heartbeat `status=done` and do not start a next heartbeat
