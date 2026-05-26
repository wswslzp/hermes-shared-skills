# Agent Board 专属部分与独特价值

## 核心判断

Agent Board 的价值不只是“看板”，而是它把“看板状态”变成了“Agent 执行总线”。

普通看板工具通常只负责记录任务；Agent Board 当前承担了更多运行时职责：任务状态驱动 Worker 执行、Worker 更新任务状态、Reviewer gate、worktree/merge、daemon 健康与执行日志等。

这些属于 Agent Board adapter / ops 层，不应混入通用 workflow skill。

---

## 1. 明显 Agent Board 专属的内容

```text
类别                 Agent Board 专属内容
API/MCP              mcp_agent_board_* 工具、REST endpoint、API key
基础设施             localhost:3456、agent-board.service、Caddy/Tailscale
存储实现             tasks.json、SQLite、/app/agent-board/data
Daemon 实现          rapper-daemons.service、daemon.py、poll_columns
Rapper 细节          rapper-1/2/3、~/.rapper/tasks.db、daemon_picked.json
Reviewer 实现        reviewer-1/2/3、route_completed_to=review、sentinel verdict
Board bugs           /move 不持久化、MCP 缺 workdir/assignee、UI 拖拽不设 assignee
运行陷阱             rogue daemon、duplicate agent id、zombie tasks、global running count
命令细节             rapper --merge、rapper --tasks、board-health-check.py
```

这些内容应移动到：

```text
agent-board-adapter
agent-board-ops
```

---

## 2. Agent Board 独特价值清单

```text
能力                     普通看板常见吗   Agent Board 当前价值
任务状态驱动 Agent 执行    通常没有         todo -> daemon 自动 claim/execute
Worker 自动更新任务状态    通常没有         doing/review/done 自动流转
Reviewer daemon gate       通常没有         review 列自动验证 PASS/FAIL
任务 description 直连执行   通常没有         description 就是 prompt 真相源
Rapper 运行日志/心跳        通常没有         每个任务有执行痕迹
Worktree 执行隔离          通常没有         并行工程任务可安全落地
自动 commit/merge 支持      通常没有         连接代码交付链路
Hermes MCP 直接操作         不一定          PM 可程序化建任务/改状态/读 thread
本地自托管可改             取决于工具       可以按我们的 workflow 深改
```

一句话：

> Agent Board 是为“Agent 执行”设计的任务系统，而不是为“人类项目管理”设计的任务系统。

---

## 3. Agent Board 当前强能力

### 3.1 工程执行链路硬

当前链路：

```text
task todo
  -> daemon claim
  -> worker execute
  -> task status update
  -> reviewer gate
  -> done/todo
  -> PM full regression
```

这比普通 UI 看板更接近 runtime。

### 3.2 Reviewer daemon 是强价值

Agent Board 支持或正在支持：

```text
Worker 完成后自动进入 review
Reviewer 自动接手
Reviewer 只验收不写代码
Parse failure fail-closed
FAIL 后自动打回 todo
```

这是多 Agent 工程执行中的关键机制。

### 3.3 Worktree / merge / commit 生命周期

Agent Board + Rapper 体系关心普通看板不关心的工程细节：

```text
每个任务在哪个 worktree
哪个 branch
是否 auto-commit
是否 merge 到 main
是否残留 stale worktree
是否全量回归
```

这些是工程执行专用能力。

### 3.4 可按我们 workflow 深改

因为 Agent Board 是 fork 后可控系统，很多 workflow-specific 能力可以直接实现进去：

```text
description-first requeue
reviewer metadata
route_completed_to=review
idempotencyKey
auto-archive
task reports
daemon health
worktree lifecycle
```

这也是它相对外部产品的长期价值。

---

## 4. Agent Board 具体耦合点应如何处理

### 应保留在 adapter 中

```text
- Board column 到通用状态语义的映射
- Task 创建/更新/查询 API
- task.description / comments / metadata 字段映射
- backlog/todo/doing/review/done/failed 的实际实现
- Rapper daemon 如何 claim todo
- Reviewer daemon 如何 claim review
- PM 如何通过 MCP/REST 执行编排
```

### 应保留在 ops 中

```text
- systemd 服务名
- 端口 3456
- API key 注入方式
- Caddy/Tailscale 暴露
- rogue daemon / duplicate daemon 检查
- SQLite zombie / global running count 等运行问题
- 部署/重启/回滚命令
```

### 不应保留在通用 workflow 中

```text
- 具体 API key
- 具体端口
- MCP tool 名
- rapper-1/2/3 名称
- reviewer-1/2/3 名称
- daemon_picked.json
- /home/zliao/.rapper 路径
- /app/agent-board 路径
- Agent Board 已知 bug workaround
```

---

## 5. SwarmClaw 与 Agent Board 的边界

根据当前 SwarmClaw PoC：

```text
通用能力                   SwarmClaw 当前状态
多 Agent 注册               已满足
单 Agent UI 对话              已满足
Chatroom 多 Agent 讨论       初步满足
Task 创建                   已满足
Task 分配                   已满足
Agent 自动执行 Task          已满足
Task 看板状态更新            已满足
Mission 项目级目标           待验证
Schedule 定时触发            待验证
Reviewer gate               未验证
TEST/IMPL/TDD 表达           未验证
DAG 依赖                    未验证
Worktree/代码隔离            未验证
全量回归/验收链路             未验证
任务执行日志/产物追踪          待验证
```

因此当前建议：

```text
SwarmClaw    适合作为团队控制台 / 会议室 / PM 视图 / 多 Agent 协作 UI
Agent Board  继续作为工程施工现场 / 执行后端 / reviewer gate / worktree runtime
```

---

## 6. Agent Board 不可替代风险点

如果未来考虑用其他工具替代 Agent Board，需要重点验证：

```text
[ ] 是否支持任务状态触发 Agent 自动执行
[ ] 是否支持 Worker 真实执行日志和产物追踪
[ ] 是否支持 Reviewer 独立 gate
[ ] Reviewer 失败是否能 fail-closed 并打回
[ ] 是否支持 description-first rework
[ ] 是否支持 workdir / branch / worktree / container 隔离
[ ] 是否支持 merge / commit 生命周期
[ ] 是否支持全量回归 gate
[ ] 是否支持 PM 程序化编排 API
[ ] 是否可控、可扩展、可本地 debug
```

如果这些不满足，就不要把它定义为工程执行主后端。
