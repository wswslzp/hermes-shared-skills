# 工具承载 Agentic Delivery Workflow 的能力契约

## 目标

定义一个工具要承载我们的多 Agent 工程执行 workflow，最低需要满足哪些能力。

这个 contract 用于评估：

```text
Agent Board
SwarmClaw
Linear
Jira
GitHub Projects
Notion
自研 Kanban
纯 Markdown + scripts
```

不要问“某工具能否替代 Agent Board”，而应问：

> 这个工具满足多少 workflow adapter contract？缺失部分能否通过外部脚本/Agent/CI 补齐？

---

## 1. 核心对象能力

```text
能力                  最低要求
Project/Mission        能承载一个长期目标和上下文
Task                   有 title/description/status/assignee/tags/priority
Description truth       主描述可编辑，Worker 会稳定读取
Comments/Thread         支持审计日志和补充讨论
Artifacts               能记录产物路径、报告、日志链接
```

说明：

- 没有 Project/Mission，长任务会散。
- 没有可编辑主描述，description-first rework 无法落地。
- 只有 chat，没有 task/thread，不适合工程执行。

---

## 2. 状态机能力

最低状态语义：

```text
Draft/Backlog   计划态，不执行
Ready/Todo      放行态，可执行
Doing           执行中
Review          已交付，待验证
Done            验证通过
Failed/Blocked  失败或阻塞
```

要求：

```text
[ ] 状态可被 PM/API 修改
[ ] 状态变化能被 Worker/automation 观察
[ ] Done 与 Review 有明确区分
[ ] Failed/Blocked 不会被误认为完成
[ ] 能表达“打回返工”
```

---

## 3. 程序化 API 能力

PM/Orchestrator 至少需要：

```text
[ ] 创建 Project/Mission
[ ] 创建 Task
[ ] 更新 Task description
[ ] 更新 status / assignee / priority / tags
[ ] 添加 comment
[ ] 查询 task thread
[ ] 列出 project tasks
[ ] 查询最近执行结果
```

如果只能 UI 操作，无法承载自动化 PM flow。

---

## 4. Worker 执行能力

```text
[ ] 分配给 Agent 后，Agent 能自动或半自动执行
[ ] Worker 能读取任务主描述
[ ] Worker 能更新状态或产出结果
[ ] Worker 失败时能记录错误
[ ] Worker 不应跳过 Ready/Todo gate 抢跑 Draft 任务
```

可选增强：

```text
[ ] Worker 支持指定 workdir
[ ] Worker 支持指定工具权限
[ ] Worker 支持独立会话/上下文
[ ] Worker 支持超时/重试/取消
```

---

## 5. Reviewer Gate 能力

最低要求：

```text
[ ] Worker 完成后可以进入 Review 而不是直接 Done
[ ] Reviewer 可以独立读取原任务、产出、日志和 AC
[ ] Reviewer 不写代码
[ ] Reviewer 可输出 PASS/FAIL
[ ] FAIL 时任务可回到 Ready/Todo
[ ] FAIL 原因能写回任务主描述或被 PM 写回
[ ] 无法解析 Reviewer 结果时 fail-closed
```

强能力：

```text
[ ] Reviewer daemon/automation 自动拾取 Review 任务
[ ] Reviewer verdict 结构化、可机器解析
[ ] PASS/FAIL 自动驱动状态流转
[ ] FAIL 后自动恢复原 Worker assignee
```

---

## 6. TDD / Test-first 能力

工具需要能表达：

```text
[ ] TEST task
[ ] IMPL task
[ ] BUG task
[ ] TEST-SUPPLEMENT task
[ ] 任务依赖：TEST before IMPL / TEST-SUPP before BUG
[ ] 测试命令和结果
[ ] regression-tests manifest 链接
```

如果工具没有原生依赖，至少要支持在 description/metadata 中表达依赖，由 PM/脚本控制放行。

---

## 7. DAG / Wave 编排能力

```text
[ ] 能标记依赖关系，或外部文档可维护 DAG
[ ] PM 能按 wave 放行任务
[ ] 能区分上游“worker done”和“review-approved done”
[ ] 能防止下游基于未验证产物启动
[ ] 能批量查看状态，判断下一波是否可放行
```

---

## 8. 工程执行隔离能力

对代码任务尤其重要：

```text
[ ] 可指定 repo/workdir
[ ] 可隔离并行任务：worktree / branch / container / VM
[ ] 可记录 branch/worktree/container id
[ ] 可合并产物
[ ] 可清理残留工作区
[ ] 可验证所有产物进入主线
```

如果没有这层，工具更适合“计划与协作”，不适合作为工程执行 runtime。

---

## 9. 验收与回归能力

```text
[ ] 可记录每个任务的验证命令
[ ] 可保存测试日志路径
[ ] 可区分 focused test 与 full regression
[ ] 可阻断 Done/Close，直到 full regression PASS
[ ] 可维护 regression-tests.md 或等价 manifest
[ ] 可将 escape bug 的补测纳入回归集
```

硬规则：

> Reviewer APPROVED / focused GREEN 不等于 Close。Close 必须 full regression PASS。

---

## 10. 监控与恢复能力

```text
[ ] 长任务可被 heartbeat / schedule / webhook 监控
[ ] 正常进展可静默
[ ] blocker / approval / final closeout 可通知用户
[ ] 工具状态和 checkpoint 可相互校验
[ ] 新会话可从 PROGRESS.md + tool state 恢复
```

---

## 11. 评分建议

```text
满足度       定位建议
90%+         可作为工程执行主后端候选
70%-90%      可作为上层控制台 + 部分执行后端
50%-70%      适合协作/会议/计划，不适合独立承载工程执行
<50%         只适合轻量任务管理或展示
```

当前初步判断：

```text
Agent Board   工程执行主后端，强在 daemon/reviewer/worktree，但产品 UI/通用性弱
SwarmClaw     上层多 Agent 控制台潜力强，工程执行 gate 仍需验证
Linear/Jira   人类项目管理强，Agent 执行 runtime 需外部补齐
GitHub        代码与 CI 强，Agent 协作和 PM UI 需补齐
```
