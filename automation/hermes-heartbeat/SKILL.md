---
name: hermes-heartbeat
description: Hermes 自主心跳机制。启动后台 sleep+echo 进程，利用 notify_on_complete 注入唤醒消息；醒来后执行任务、评估进展、决定：静默续跳 / 改变间隔 / 结束并汇报。用于周期性监控、轮询状态、等待异步结果等场景。
version: 1.2.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [automation, heartbeat, monitoring, gateway, background-process]
    related_skills: [hermes-agent]
---

# Hermes Heartbeat — 自主心跳机制

利用 `terminal(background=true, notify_on_complete=true)` 构建的闭环心跳：Hermes 自己启动心跳、醒来执行任务、自主决定下一步。

## 核心循环

```
启动心跳 (terminal background + notify)
    │
    ▼
[进程 sleep Ns → echo 唤醒消息 → exit 0]
    │
    ▼
[系统注入 IMPORTANT 通知到对话]
    │
    ▼
Hermes 醒来 → 读取唤醒消息 → 执行任务
    │
    ├── 任务完成 → 汇报用户，结束心跳
    ├── 有进展但未完 → 调整间隔，静默续跳
    ├── 无变化 → 静默续跳（相同间隔）
    └── 异常/需要用户 → 汇报，暂停心跳
```

## 心跳脚本模板

每次心跳启动一个小 shell 脚本。运行文件和状态文件不要放在共享单文件 `/tmp/hermes-hb-state.json`；使用按 profile + heartbeat_id 隔离的目录，避免多个心跳互相覆盖：

```text
/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/
  wakeup.sh
  state.json
  last_result.json   # 可选：记录上次检查摘要，避免长上下文塞进唤醒消息
```

临时脚本仍可以是短生命周期文件，但默认优先放 `/data/tmp/hermes-heartbeat/...`，不要依赖 `/tmp` 的跨重启持久性。

脚本模板：

```bash
#!/bin/bash
sleep {INTERVAL}
cat <<'HERMES_WAKEUP'
HEARTBEAT_ID: {unique_id}
HEARTBEAT_SEQ: {sequence_number}
TASK: {what_hermes_should_do_on_wakeup}
INTERVAL: {current_interval_seconds}
STATE_FILE: /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/state.json
CONTEXT: {short_context_only}
HERMES_WAKEUP
```

唤醒消息应只放「下一步要做什么」和最小状态；大状态写入 `state.json` / `last_result.json`，醒来后读取文件或 Board，而不是把长 JSON 全塞进通知正文。

## 启动心跳的标准步骤

```bash
# 1. 写入心跳脚本
mkdir -p /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}
cat > /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/wakeup.sh << 'SCRIPT'
#!/bin/bash
sleep {INTERVAL}
cat <<'HERMES_WAKEUP'
...唤醒消息字段...
HERMES_WAKEUP
SCRIPT
chmod +x /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/wakeup.sh

# 2. Hermes 调用 terminal(background=true, notify_on_complete=true)
terminal(command="bash /data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/wakeup.sh", background=true, notify_on_complete=true)
```

详细脚本模板见 `references/heartbeat-script.sh`。

### 启动边界：必须用顶层 `terminal(background=true)` 注册唤醒

可以用 `execute_code` / Python helper 生成 `state.json` 和 `wakeup.sh`，但**不要在 `execute_code` 内通过其 `terminal()` wrapper 启动 sleep 心跳**。`execute_code` 的 terminal wrapper 是前台调用，不会注册 `notify_on_complete`，还容易因为 `sleep` 超时产生无意义的 timeout 结果。正确模式是：

1. helper 只负责原子写状态文件和脚本；
2. helper 返回后，立刻用顶层 `terminal(command="bash .../wakeup.sh", background=true, notify_on_complete=true)` 启动；
3. final 回复若可见，明确写 `下一轮心跳: 已启动` 和间隔。

## 状态文件维护

每次心跳前更新 `/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/state.json`，心跳醒来后读取：

```json
{"heartbeat_id": "hb-xxx", "profile": "archer", "task": "...", "interval": 60, "seq": 5, "last_check": "ISO时间", "status": "running", "result": "上轮结果摘要", "next_action": "continue|finish|pause"}
```

- 启动前写 `status: "running"`
- 醒来后先读旧状态，执行任务后写新状态（更新 seq、last_check、result、next_action）
- 任务完成时写 `status: "done"`；清理脚本/状态属于破坏性文件操作，除非用户明确授权，否则只给出清理命令，不自行执行
- 支持多个并发心跳：每个 heartbeat_id 独立目录，不共享单个 state 文件

## 多 Agent 共享

共享自定义 Skill 统一放在 `/app/shared_skills`，各 Hermes profile 通过 `skills.external_dirs` 引用同一份内容，避免多 profile 手动复制导致漂移。

已知约束：如果同名 Skill 同时存在于本地 skills 目录和 external_dirs，`skill_view` 会拒绝猜测并报 Ambiguous。共享 Skill 生效前，应避免在各 profile 的本地 skills 目录保留同名副本；如果需要保留历史版本，应改名归档而不是继续使用同名目录。

## 触发条件

用户说：
- 「帮我盯着 xxx，每 N 秒/分钟看一下」
- 「启动心跳监控 xxx」
- 「等我那个任务跑完了通知我」
- 或 Hermes 自主判断某个异步任务需要周期性跟进

## Hermes 醒来后的决策逻辑

收到通知后，解析 `TASK` 和 `CONTEXT` 字段，执行任务，然后按以下规则决定：

1. **任务完成**：「任务已完成，结果适合汇报」→ 向用户报告结果，此心跳结束（不再续跳）
2. **有进展，需继续**：「还在进行中，有新进展但没有完成」→ 默认不刷屏；根据进展调整间隔（加速/减速），启动下一次心跳。只有阶段收口、用户要求逐轮汇报、或需要决策时才向用户可见汇报
3. **无变化**：「状态和上次一样，没有新信息」→ **不打扰用户**，静默启动下一次相同间隔的心跳
4. **异常**：「出了问题，需要用户知晓或决策」→ 汇报用户，暂停心跳等待用户指示

## 静默续跳

续跳时，Hermes 在后台启动下一次心跳。默认避免长篇汇报；如果本轮产生任何用户可见回复，末尾必须明确写出：**是否已启动下一轮心跳、下一轮间隔是多少**。

允许「纯静默续跳」：只调用 `terminal(background=true, notify_on_complete=true)` 启动下一轮，不发送用户可见总结。不要发送“仍在运行”之类噪音消息。

**但不要把 final response 写成空字符串。** 某些 gateway / orchestrator 会把“工具已执行但 final 为空”视为未处理结果并触发纠错提示。若平台强制需要 final，可用极短状态占位，例如 `已静默续跳。下一轮心跳: 已启动；间隔: 120 秒。`；只有在平台明确支持完全无可见消息时，才真正不发送 final。

**IMPORTANT 背景进程完成通知本身不等于用户主动询问。** 收到 `Background process ... completed` / `HEARTBEAT_ID` 唤醒后，如果检查结果只是“仍在 doing / 有正常进展 / 无状态转换”，应更新状态文件并启动下一轮心跳，然后尽量保持低噪声。不要为了说明“已续跳”而长篇汇报；只有发生 DAG 推进、阶段收口、异常、阻塞或需要用户确认时才汇报。若确实产生用户可见回复，回复末尾必须写清是否已启动下一轮心跳及间隔。

**Discord/Gateway 心跳降噪纪律：** 用户偏好是“正常进展不汇报”。因此在自动唤醒轮次里，即使检查到 step count 增加（例如 80→103→134），只要 Board column/assignee/阻塞状态没有变化，也属于正常进展，必须纯续跳，不要发送“已处理上一轮心跳 / progress 最新到 N 步 / 已续跳”的可见消息。这类摘要只写入 `state.json` / `last_result.json`。

如果是跨 turn 续跳（用户可能已经离开对话），优先确认是否仍需要“注入当前聊天会话”。需要会话连续性时继续使用 terminal 心跳；不需要会话连续性、可独立调度时才考虑 cronjob 或后续 heartbeat manager。

## 长期心跳与 cronjob 的边界

长期心跳不应简单等同于 cronjob。

- `terminal(background=true, notify_on_complete=true)` 心跳的核心价值是：睡眠进程完成后，结果会作为 IMPORTANT 通知注入**当前聊天会话**，从而保留当前会话上下文和用户所在 thread/topic。
- `cronjob` 更适合独立调度、固定日报、外部轮询、无需依赖当前会话上下文的任务。cronjob 的运行上下文是新 session，不能天然替代“把下一次检查结果注入当前对话”的心跳语义。
- 因此：短中期、需要当前会话连续性的监控，优先继续使用 terminal 心跳；跨重启、跨天、可独立汇报的任务，才考虑 cronjob 或后续专用 heartbeat manager。

cronjob 可以作为 fallback 或外层 watchdog，但不应递归创建新的 cronjob，也不应默认替代 terminal 心跳。

## 心跳管理方式

### CLI 管理脚本（优先使用）

本机已安装 heartbeat 管理入口：

```bash
/data/scripts/hermes-heartbeat --help
```

边界：`/data/scripts/hermes-heartbeat` 是 thin entrypoint，主要源码/测试/文档在 `/app/hermes-heartbeat`。使用或排障时不要把设计/源码塞进 `/data/scripts`。

常用命令：

```bash
# 查看当前运行中的心跳（默认隐藏 done/archived）
/data/scripts/hermes-heartbeat list --profile archer

# 查看所有状态，包括 done/archived
/data/scripts/hermes-heartbeat list --profile archer --all

# 查看单个心跳摘要；默认脱敏，不展开脚本/结果正文
/data/scripts/hermes-heartbeat inspect <heartbeat_id>

# 必要时展开脚本或 last_result
/data/scripts/hermes-heartbeat inspect <heartbeat_id> --show-script --show-result

# 查 stale 心跳
/data/scripts/hermes-heartbeat stale --profile archer --grace 120

# 标记生命周期（原子写 state.json，保留未知字段）
/data/scripts/hermes-heartbeat mark-done <heartbeat_id> --reason "completed"
/data/scripts/hermes-heartbeat mark-paused <heartbeat_id> --reason "waiting for user"
/data/scripts/hermes-heartbeat mark-failed <heartbeat_id> --reason "blocked"

# 安全停止：默认只生成 stop_plan，不 kill、不改 state
/data/scripts/hermes-heartbeat stop <heartbeat_id>

# 只打印人工确认后可执行的停止命令；仍不执行
/data/scripts/hermes-heartbeat stop <heartbeat_id> --print-command

# 若只是让心跳自然到期后不再续跳，可标记 paused
/data/scripts/hermes-heartbeat stop <heartbeat_id> --mark-paused

# GC 默认 dry-run，不删除文件
/data/scripts/hermes-heartbeat gc --status done,failed --ttl 7d

# 只打印 rm 命令；仍不删除
/data/scripts/hermes-heartbeat gc --status done,failed --ttl 7d --print-rm
```

重要参数约定：子命令也支持 `--base-dir`。为避免 argparse/subparser 覆盖问题，**脚本内测试和 smoke 一律把 `--base-dir` 放在子命令后面**：

```bash
/data/scripts/hermes-heartbeat list --base-dir "$TMPDIR" --json
/data/scripts/hermes-heartbeat inspect hb-test --base-dir "$TMPDIR" --json
```

不要写成：

```bash
/data/scripts/hermes-heartbeat --base-dir "$TMPDIR" list --json
```

验证入口脚本时，它是 Python 文件，不是 shell 脚本：

```bash
python -m py_compile /data/scripts/hermes-heartbeat
python -m py_compile /app/hermes-heartbeat/hermes_heartbeat/cli.py
```

不要用 `bash -n /data/scripts/hermes-heartbeat` 判定语法。

### 状态目录约定

当前推荐的轻量管理方式：

1. 每个 heartbeat_id 一个目录：`/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/`
2. `state.json` 记录可读状态，`wakeup.sh` 负责下一次唤醒，`last_result.json` 记录摘要
3. 已完成/暂停的心跳可以先保留，供排障和恢复；不必每次完成都立即清理
4. 对已有心跳的查询、标记、stale 检查和 dry-run GC，优先用 `/data/scripts/hermes-heartbeat`，少手写 JSON

后续如果心跳数量增多，建议引入 SQLite 管理索引，而不是只靠扫目录：

```text
/data/hermes-heartbeat/heartbeat.db
/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/...
```

建议表结构：

```sql
CREATE TABLE heartbeats (
  heartbeat_id TEXT PRIMARY KEY,
  profile TEXT NOT NULL,
  session_id TEXT,
  platform TEXT,
  chat_id TEXT,
  thread_id TEXT,
  task TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('running','paused','done','failed','orphaned')),
  interval_seconds INTEGER NOT NULL,
  seq INTEGER NOT NULL DEFAULT 0,
  state_file TEXT NOT NULL,
  process_session_id TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  last_wakeup_at TEXT,
  next_due_at TEXT,
  last_result TEXT,
  error TEXT
);
```

SQLite 只负责“索引、查询、生命周期、恢复”；具体唤醒注入仍由 terminal background + notify_on_complete 完成。

常用管理动作：

- `list`: 查询 running/paused/done
- `mark-done`: 标记完成但保留文件
- `gc`: 清理超过 TTL 的 done/failed 文件（需要用户授权）
- `adopt-orphan`: gateway/session 重启后识别 orphaned 心跳

## 心跳状态追踪

在 `/data/tmp/hermes-heartbeat/{profile}/{heartbeat_id}/state.json` 记录当前活跃的心跳：

```json
{
  "heartbeat_id": "hb-20260519-001",
  "profile": "archer",
  "task": "检查 Board 上 task_xxx 的状态",
  "interval": 60,
  "seq": 5,
  "last_check": "2026-05-19T00:05:48",
  "status": "running"
}
```

## 参考文件

- `references/heartbeat-script.sh` — 可复用的心跳脚本模板，demo 验证通过
- `references/heartbeat-s5-q4-closeout-lessons.md` — Agent Board S5/Q4/S7 心跳收口细节：正常进展静默、safe-test-run Q4、Python entrypoint 语法检查、subcommand `--base-dir` smoke、收尾 checklist

## 示例

用户：「帮我盯着 Board 上那些 rapper 任务，每分钟看一眼，全部 done 了告诉我」

1. Hermes 创建心跳脚本，`TASK` 写「检查 Agent Board 所有 doing 状态的任务是否全部 done」
2. `terminal(background=true, notify_on_complete=true)` 启动
3. 60s 后通知到来 → Hermes 查 Board → 还有 2 个 doing → 无变化 → 静默续跳
4. 下一个 60s → 查 Board → 全部 done → 任务完成 → 汇报用户

## 停止/清理策略

用户说「停止心跳」时：

1. 先用 `process(action="list")` 或状态文件确认活跃心跳。
2. 先用 `/data/scripts/hermes-heartbeat stop <heartbeat_id>` 生成安全 stop_plan；该命令默认不 kill、不改 state。
3. `kill` / `rm` / 清理状态属于用户定义的破坏性操作：不要直接执行；只贴出 `/data/scripts/hermes-heartbeat stop <heartbeat_id> --print-command` 或 `gc --print-rm` 输出的命令，或等待用户明确授权。
4. 如果只是让心跳自然到期、不再续跳，可用 `/data/scripts/hermes-heartbeat stop <heartbeat_id> --mark-paused` 或在下一次醒来后写 `status: "paused"` 并停止创建下一轮。

## 注意事项

- 心跳脚本必须短小精悍，不能阻塞
- 间隔不能太短（建议 ≥ 30s），避免通知风暴
- `notify_on_complete` 的 watch_patterns 有限制（3 次限速），心跳用 exit 0 通知即可
- 如果用户说「停止心跳」，不要直接 `rm`/`kill`；先用 `/data/scripts/hermes-heartbeat stop <heartbeat_id>` 生成安全计划，按「停止/清理策略」处理
- 管理已有心跳状态时优先使用 `/data/scripts/hermes-heartbeat`，避免手写 JSON 出错；但创建下一轮唤醒脚本仍按上方模板写 `wakeup.sh` 并用 `terminal(background=true, notify_on_complete=true)` 启动
- CLI 入口 `/data/scripts/hermes-heartbeat` 是 Python entrypoint；验证语法用 `python -m py_compile`，不要用 `bash -n`

## 已知风险与优化点

1. **睡眠进程不是持久调度器。** `terminal(background=true, notify_on_complete=true)` 的唤醒依赖当前 Hermes/gateway 进程的后台进程注册表和 watcher。gateway 重启、进程崩溃、机器重启、会话被 reset 时，可能丢失唤醒或变成 orphan。需要跨天/跨重启可靠性的任务，应使用 `cronjob` 或后续 heartbeat manager 做外层持久调度。
2. **状态写入要原子化。** 更新 `state.json` / `last_result.json` 时优先写临时文件再 `mv` 到目标，避免心跳醒来读取半截 JSON；并记录 `updated_at` / `next_due_at`，便于发现 stale heartbeat。
3. **唤醒输出会进入模型上下文。** gateway 注入 completion 时只截取后台输出尾部，但仍可能污染上下文。脚本 stdout 只输出固定字段和短摘要；详细日志写文件，不要 `set -x`，不要输出长 JSON、secret、cookie、token。
4. **脚本参数需要安全引用。** 任务文本、上下文、路径不要直接拼进 shell 命令；优先写入文件或用单引号 heredoc。reference 脚本里的环境变量模式只适合可信短文本。
5. **并发续跳需要避免重复。** 唤醒后启动下一轮前，应检查 `state.json` 中的 `status`、`seq`、`next_due_at` 和已有 background process，避免同一 heartbeat_id 被多个通知/重试同时续跳。
6. **通知路由依赖创建时的 gateway session metadata。** 从 cron 内部启动 terminal heartbeat 不会继承 live chat 的 `HERMES_SESSION_*` 路由；需要当前对话连续性时，在用户消息处理 turn 内启动；不需要连续性时直接用 cronjob。
7. **可观测性不足时不易排障。** 建议每轮记录 `process_session_id`、`last_exit_code`、`last_wakeup_at`、`last_error`，并提供 list/inspect 命令或轻量脚本查看活跃心跳。
