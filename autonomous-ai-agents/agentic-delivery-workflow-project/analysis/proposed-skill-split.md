# Proposed Skill Split

## 目标结构

把当前混合在 `agent-board-*` skills 中的内容拆成三层：

```text
Layer 1: 通用流程 skills       不绑定任何工具
Layer 2: 工具 adapter skills   把通用流程映射到具体工具
Layer 3: 工具 ops skills       部署、端口、服务、故障处理
```

---

## Layer 1: 通用流程 skills

### 1. agentic-delivery-workflow

用途：总流程编排。

内容：

```text
- 角色分工：User / PM / Worker / Reviewer / QA
- S1-S7 生命周期
- QA 并行流概览
- feedback loop
- checkpoint 结构
- PM 不写代码 / Worker 执行 / Reviewer 验证
- DAG / wave / monitor 高层原则
```

不包含：

```text
- Agent Board API
- SwarmClaw UI 操作
- Rapper daemon
- systemd 命令
```

### 2. agentic-task-contract

用途：定义任务契约和状态语义。

内容：

```text
- description 是执行真相源
- task description 模板
- comment 只做审计
- Draft/Ready/Doing/Review/Done/Failed 状态语义
- 放行规则
- description-first rework
- reviewer fail 后如何写回任务主描述
```

### 3. agentic-design-protocol

用途：通用设计阶段协议。

来源：主要来自 `agent-board-design`。

内容：

```text
- 需求读取
- 数据模型
- 字段关系
- 合法/非法状态
- 状态机
- API 契约
- UI mockup 先行
- 竞品/同类产品调研
- 设计反模式
```

工具无关化处理：

```text
- 删除 Agent Board 专属参考文档路径
- 保留“调研同类产品、做原型、明确非法状态”的原则
```

### 4. agentic-qa-gates

用途：通用 QA gate。

来源：`agent-board-qa`。

内容：

```text
- Q1 requirements verification
- Q2 design review
- Q3 test plan
- Q4 test execution/report
- AC coverage matrix
- regression-tests.md manifest
- feedback loop protocol
```

### 5. agentic-bug-workflow

用途：通用 bug 生命周期。

来源：`agent-board-bug-workflow`。

内容：

```text
- bug 来源：Q4 / 用户反馈 / 生产监控
- P0/P1/P2/P3 分级
- caught / escaped 判断
- Test-first 顺序
- TEST-SUPPLEMENT RED
- regression suite 维护
- full regression gate
- escape recap
```

---

## Layer 2: 工具 adapter skills

### 6. agent-board-adapter

用途：把 Layer 1 workflow 映射到 Agent Board。

内容：

```text
- 通用状态语义 -> Agent Board columns
- Project/Task/comment/metadata 字段映射
- MCP/REST API 使用方式
- 创建任务、更新 description、设 assignee + column
- Rapper daemon claim/execute 行为
- Reviewer daemon review gate
- worktree / merge lifecycle
- Agent Board 已知 API 陷阱
```

应从旧 skills 移入：

```text
- agent-board-exec 中 S4/S5/S7 的具体 Board 操作
- agent-board-pitfalls 中 Board API / daemon / reviewer 相关问题
- agent-board-worktree 中和 Rapper/Board 绑定的部分
```

### 7. swarmclaw-adapter

用途：把 Layer 1 workflow 映射到 SwarmClaw。

当前状态：待补充，基于 PoC 继续沉淀。

初始内容：

```text
- Hermes API provider 接入
- Agent 创建：CyberOwl / 架构夜鹰 / 量化夜枭
- Chatroom 映射为 All hands / team discussion
- Task 映射为执行单元
- Mission 映射为 project/goal
- Schedule 映射为 low-frequency monitor / standup
- 当前已验证能力与未验证能力
- 缺失 reviewer gate / worktree / full regression 时的补偿策略
```

---

## Layer 3: 工具 ops skills

### 8. agent-board-ops

用途：Agent Board 部署和运维。

内容：

```text
- /app/agent-board 路径
- systemd --user service
- port 3456
- Caddy/Tailscale
- API key 注入
- rogue daemon / duplicate daemon 诊断
- SQLite zombie / global running count
- board-health-check
- 部署/回滚/日志
```

### 9. swarmclaw-ops

用途：SwarmClaw 部署和运维。

内容：

```text
- /app/swarmclaw 路径
- Docker Compose
- port 3458/3459
- Hermes API-only profiles
- 8642/8643/8644
- provider credentials 本地敏感文件
- backup/upgrade/rollback
- schedule 风暴防护
```

---

## 迁移顺序建议

### Phase 1: 写通用分析和契约

当前目录已完成初稿：

```text
analysis/universal-parts.md
analysis/agent-board-specific.md
analysis/migration-contract.md
analysis/proposed-skill-split.md
```

### Phase 2: 创建 Layer 1 skills

优先顺序：

```text
1. agentic-task-contract
2. agentic-bug-workflow
3. agentic-qa-gates
4. agentic-design-protocol
5. agentic-delivery-workflow
```

原因：task contract 和 bug workflow 最容易独立，且最能立即复用。

### Phase 3: 创建 Agent Board adapter / ops

把旧 Agent Board skills 中的工具绑定内容迁过去。

迁移后旧 `agent-board-pm-workflow` 可以变薄：

```text
load agentic-delivery-workflow
load agentic-task-contract
load agentic-qa-gates
load agentic-bug-workflow when needed
load agent-board-adapter
load agent-board-ops
```

### Phase 4: 创建 SwarmClaw adapter / ops

基于 PoC 验证补充：

```text
- Mission 行为
- Schedule 行为
- Task 自动执行边界
- Reviewer pattern 是否可实现
- 是否支持 API 自动创建任务/agent/mission
```

### Phase 5: 瘦身旧 Agent Board skills

旧 skills 暂时不要删除，先改成 wrapper：

```text
agent-board-pm-workflow = 通用 workflow + agent-board adapter 的组合入口
agent-board-exec        = 逐步拆到 adapter
agent-board-pitfalls    = 逐步拆到 ops / adapter references
```

---

## 风险

```text
风险                         对策
抽象过度导致不可执行           保留 adapter 层，通用层只讲契约和纪律
旧 workflow 被破坏             先新增，不删旧 skill
SwarmClaw 能力未验证就设计过深  adapter 标注待验证，不强行承诺
通用 skill 太大                拆成 task/design/qa/bug/delivery 五个小 skill
```
