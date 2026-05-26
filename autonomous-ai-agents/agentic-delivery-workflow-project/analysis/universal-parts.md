# 通用部分：从 Agent Board Skills 抽离出的 Agentic Delivery Workflow

## 核心结论

当前 `agent-board-*` skills 中有大量内容并不依赖 Agent Board。它们本质上是一套多 Agent 工程交付流程：如何拆解需求、设计、派发任务、验证、处理 bug、做回归、收尾。

这些内容应被抽象成工具无关的 workflow skill。Agent Board、SwarmClaw、Linear、Jira、GitHub Projects、Notion 或自研 Kanban 都可以作为不同 adapter 承载这套流程。

---

## 1. 通用角色分工

```text
角色       通用职责
User       提供目标、确认边界、做最终业务判断
PM         需求拆解、设计约束、任务编排、风险控制、最终验收
Worker     执行具体实现/测试/调研任务
Reviewer   独立验证任务是否真实完成，不写代码
QA         验证需求、设计、测试计划、回归结果
```

关键纪律：

- PM 不直接写代码；PM 定 what + constraints。
- Worker 定 how，执行具体实现。
- Reviewer 不写代码，只验证。
- QA 不是事后补救，而是并行质量门。

---

## 2. 通用阶段流 S1-S7

```text
阶段    通用含义
S1      基础设施/执行环境确认
S2      需求拆解，明确目标、约束、AC、DAG
S3      设计讨论，确定数据模型、状态机、API、边界、竞品参考
S4      创建任务计划，分 TEST/IMPL/BUG，明确依赖
S5      Worker 执行，PM 监控，不直接插手
S7      收尾，合并、回归、验收、归档
```

工具映射示例：

```text
Agent Board   Project + Task + Column + Rapper daemon
SwarmClaw     Mission + Task + Chatroom + Agent + Schedule
Linear/Jira   Project/Epic + Issue + Status + Automation
GitHub        Milestone/Project + Issue + Action/External runner
Markdown      requirements/design/task files + external runner
```

---

## 3. 通用 QA 并行验证流 Q1-Q4

```text
QA阶段   对应执行阶段   通用检查
Q1       S2             需求是否完整、可测试、无歧义
Q2       S3             设计是否覆盖全部 AC、边界、非法状态
Q3       S4             每个 AC 是否有测试计划 / TEST task
Q4       S5             执行测试、回归、产出 QA report
```

原则：

- QA 与执行流并行，而不是最后补测。
- 每个阶段都有 gate。
- Gate fail 时回退对应上游阶段，而不是继续往前推。

---

## 4. Task Contract：description 是执行真相源

通用原则：

> 任务主描述必须是执行真相源。评论、聊天、讨论只做审计和补充，不能承载唯一有效指令。

任务主描述必须包含：

```text
- 目标
- 背景/上下文
- 约束
- 验收标准 AC
- 依赖
- workdir / 产出路径 / 交付物
- 验证命令或验证方式
- 失败现象和返工要求（返工时）
- 禁止事项
```

适配到不同工具：

```text
Agent Board      task.description
SwarmClaw        task description / mission task prompt
Linear           issue description
Jira             issue description
GitHub Issues    issue body
Notion           task page body
Markdown         task.md
```

---

## 5. 通用状态语义

Agent Board 的列名可以抽象为状态语义：

```text
状态语义        通用含义
Draft/Backlog   还在计划，Agent 不应执行
Ready/Todo      PM 已放行，可以执行
Doing           Worker 已领取，正在做
Review          Worker 交付，等待独立验证
Done            已通过验证和验收
Failed/Blocked  执行失败或需要人工决策
```

核心纪律：

- 创建任务 ≠ 放行任务。
- Draft/Backlog 是计划态。
- Ready/Todo 是明确的执行信号。
- Worker 完成不等于 Done，只能进入 Review。
- Done 必须表示已通过对应 gate。

---

## 6. TDD / Test-first 通用纪律

```text
原则
1. 每个 IMPL 必须有对应 TEST
2. 未实现功能，先 TEST 后 IMPL
3. 已实现但缺覆盖，先补 TEST-SUPPLEMENT
4. BUG 尤其是 escape bug，必须先补 RED 测试，再修
5. 修复完成后，新测试 GREEN + 全量回归 PASS
```

这套纪律不依赖 Agent Board。工具只需要能表达：

- 测试任务；
- 实现任务；
- 二者依赖关系；
- 测试结果；
- 回归清单。

---

## 7. Bug 生命周期

```text
Bug 发现
  -> Triage
     -> 严重度 P0/P1/P2/P3
     -> caught / escaped 判断
     -> 根因归因：设计遗漏 / 测试计划 gap / 实现失误 / 环境差异
  -> Test-first
     -> escape bug 先建 TEST-SUPPLEMENT
     -> RED 验证
     -> 加入回归集
  -> Fix
  -> Verify
     -> focused test
     -> full regression
  -> Recap
     -> escape recap
     -> 长期经验沉淀
  -> Close
```

关键原则：

- Escaped bug 是流程失败，不只是代码失败。
- Caught bug 说明已有测试捕获，可直接修，但仍需全量回归。
- Escape bug 必须先补测试，并验证 RED。
- Focused GREEN / Reviewer APPROVED 不等于可关闭。
- Close 前必须 full regression PASS。

---

## 8. Reviewer Gate 通用原则

```text
Worker 完成
  -> Review
  -> Reviewer 独立验证
     -> PASS: Done
     -> FAIL: 回到 Ready/Todo，并把失败原因写回任务主描述
```

Reviewer 纪律：

- 不写代码。
- 只验证产出、AC、测试、构建、回归相关证据。
- 无法解析结果时 fail-closed。
- FAIL 时必须恢复给原 Worker 或明确重新分配。
- Reviewer PASS 不替代 PM 最终验收。

---

## 9. Checkpoint / 恢复机制

长任务不能只依赖聊天上下文和看板状态。通用 checkpoint 结构：

```text
requirements.md
设计文档 design.md
regression-tests.md
.checkpoints/PROGRESS.md
.checkpoints/Q1-qa-requirements.md
.checkpoints/Q2-qa-design-review.md
.checkpoints/Q3-qa-test-plan.md
.checkpoints/Q4-qa-report.md
.checkpoints/escape-recap-<bug-id>.md
```

原则：

- `PROGRESS.md` 是恢复入口。
- 反馈环导致阶段编号回退时，以 PROGRESS 最后一条“当前进度”为准。
- checkpoint 文件记录决策，不记录流水账。
- 工具中的 task 状态和 checkpoint 必须相互校验。

---

## 10. DAG / Wave 派发

通用编排原则：

```text
1. 先画任务依赖图
2. 无依赖任务可并行
3. 有依赖任务必须等上游验证通过
4. 同 repo / 同文件冲突任务需要分 wave
5. 下游放行只能基于 review-approved done，而不是 Worker 自报完成
```

如果工具不支持原生依赖：

- 在 Mission/Project 文档中维护 DAG；
- 在任务主描述中写清依赖；
- PM 手动/脚本控制放行。

---

## 11. 长任务监控纪律

通用原则：

```text
1. 长任务必须有监控
2. 正常进展不刷屏
3. 只在 blocker / approval / 阶段收口时通知用户
4. 监控醒来后必须知道下一步是继续、暂停、放行还是收尾
5. 监控不是替代 PM 判断；它只提供状态和触发点
```

工具映射：

```text
Hermes heartbeat      当前会话连续推进
SwarmClaw Schedule    低频巡检/团队例会/状态摘要
Cronjob               跨会话机械 watchdog
外部 CI               测试/构建状态触发
```
