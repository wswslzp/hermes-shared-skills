#!/bin/bash
# Hermes Heartbeat script — replace placeholders before launching
# Usage: bash /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/wakeup.sh

set -euo pipefail

INTERVAL=${INTERVAL:-30}  # seconds between heartbeats
HEARTBEAT_ID=${HEARTBEAT_ID:-demo-001}
HEARTBEAT_SEQ=${HEARTBEAT_SEQ:-1}
PROFILE=${PROFILE:-archer}
STATE_FILE=${STATE_FILE:-/data/tmp/hermes-heartbeat/${PROFILE}/${HEARTBEAT_ID}/state.json}
TASK_FILE=${TASK_FILE:-/data/tmp/hermes-heartbeat/${PROFILE}/${HEARTBEAT_ID}/task.txt}
CONTEXT_FILE=${CONTEXT_FILE:-/data/tmp/hermes-heartbeat/${PROFILE}/${HEARTBEAT_ID}/context.txt}
TASK=${TASK:-}
CONTEXT=${CONTEXT:-}

# Prefer file-backed task/context for non-trivial text. This avoids shell quoting
# bugs and keeps secrets/large JSON out of the process command line.
if [[ -z "$TASK" && -f "$TASK_FILE" ]]; then
  TASK=$(head -c 500 "$TASK_FILE")
fi
if [[ -z "$CONTEXT" && -f "$CONTEXT_FILE" ]]; then
  CONTEXT=$(head -c 1000 "$CONTEXT_FILE")
fi

sleep "$INTERVAL"

cat <<HERMES_WAKEUP
HEARTBEAT_ID: ${HEARTBEAT_ID}
HEARTBEAT_SEQ: ${HEARTBEAT_SEQ}
TASK: ${TASK:-读取 STATE_FILE 并执行下一次检查}
INTERVAL: ${INTERVAL}
STATE_FILE: ${STATE_FILE}
CONTEXT: ${CONTEXT:-}
HERMES_WAKEUP
