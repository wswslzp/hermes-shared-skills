# Agentic Delivery Workflow Skill 分层项目

创建时间：2026-05-25 23:11:12 JST / 2026-05-25 22:11:12 CST

## 项目目标

把当前 `agent-board-*` skills 中的通用工程执行纪律抽离出来，形成不绑定单一工具的 reusable skills。

核心判断：

> Agent Board 不是 workflow 本身，它只是 workflow 的一个执行后端。真正有价值的是 PM/Worker/Reviewer/QA 分工、TDD、Review gate、Bug escape 分析、Checkpoint、Full regression、DAG 派发等通用工程纪律。

本目录是后续 Skill 分层工作的 project workspace，不是立即替换现有 Agent Board workflow。

## 当前不做什么

- 不迁移现有 Agent Board 项目到 SwarmClaw。
- 不删除或重写现有 `agent-board-*` skills。
- 不改变当前 Hermes + Agent Board + Rapper + Reviewer 生产流程。
- 不把 SwarmClaw 立即定义为工程执行主后端。

## 计划分层

```text
Layer 1: 通用流程 skills
  agentic-delivery-workflow
  agentic-design-protocol
  agentic-qa-gates
  agentic-bug-workflow
  agentic-task-contract

Layer 2: 工具 adapter skills
  agent-board-adapter
  swarmclaw-adapter

Layer 3: 环境/运维 skills
  agent-board-ops
  swarmclaw-ops
```

## 目录内容

```text
README.md
analysis/
  universal-parts.md          # 通用 workflow 抽象
  agent-board-specific.md     # Agent Board 专属/独特价值
  migration-contract.md       # 任意工具承载 workflow 的能力契约
  proposed-skill-split.md     # 后续 skill 拆分建议
```

## Layer 1 产出

已创建通用流程 skills（工具无关，不包含 Agent Board / SwarmClaw 具体命令）：

```text
../agentic-task-contract/SKILL.md
../agentic-bug-workflow/SKILL.md
../agentic-qa-gates/SKILL.md
../agentic-design-protocol/SKILL.md
../agentic-delivery-workflow/SKILL.md
```

## Layer 2 / 3 产出

已创建 Agent Board adapter / ops skills：

```text
../agent-board-adapter/SKILL.md
../agent-board-ops/SKILL.md
```

边界：

```text
agent-board-adapter  # 通用 workflow -> Agent Board Project/Task/Column/Assignee/Reviewer gate 的映射
agent-board-ops      # Agent Board 服务、daemon、reviewer runtime、部署、健康检查、故障诊断
```

## 后续工作建议

1. Review Layer 1 五个通用 skills，确认抽象边界不过度、不遗漏现有 workflow 纪律。
2. Review `agent-board-adapter` / `agent-board-ops`，确认 adapter 与 ops 边界足够清晰。
3. 基于当前 SwarmClaw PoC，逐步沉淀 `swarmclaw-adapter` / `swarmclaw-ops`。
4. 最后再回头瘦身旧 `agent-board-pm-workflow`，让它引用通用 workflow + adapter，而不是继续混合所有内容。
