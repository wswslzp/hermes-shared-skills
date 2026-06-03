# OpenAgents MCP Tooling Reference

Use this reference when wrapping a self-host OpenAgents network as MCP tools for Hermes or other agent runtimes.

## Why wrap OpenAgents as MCP

A working OpenAgents network often starts with ad-hoc scripts that:

```text
connect AgentClient
post channel message
poll channel history
filter sender / marker / stale messages
extract reply
```

Once this path is proven, promote it into a reusable MCP server rather than continuing to generate scripts per session. MCP gives Hermes, Claude Code, Codex, and other clients a shared tool boundary.

## Recommended first-class tools

Stable first version:

```text
openagents_health
openagents_list_agents
openagents_list_agent_profiles
openagents_get_agent_profile
openagents_list_channels
openagents_post_channel
openagents_get_messages
openagents_mention_agent
```

Keep direct/private messaging experimental until the target bridge implements and has loaded `on_direct`, and direct E2E has been verified:

```text
openagents_send_direct
openagents_direct_ask
```

## Agent roster is not enough

`list_agents()` only answers “who is online”. A useful multi-agent network also needs semantic discovery:

```text
who is this agent?
what does it do well?
what should I ask it?
what should I avoid asking it?
which channels/aliases should I use?
```

Use a local capability manifest in the first version, then merge it with the live roster:

```text
live OpenAgents roster -> online/offline/unknown status
agent_profiles.yaml    -> identity, roles, strengths, limitations, routing guidance
merged output          -> AgentProfile[] for MCP callers
```

Suggested path:

```text
/app/openagents-mcp/config/agent_profiles.yaml
```

Suggested profile shape:

```yaml
agents:
  - agent_id: hermes-archer
    display_name: Hermes Archer / 架构夜鹰
    kind: hermes-api-bridge
    identity: 资深软件工程师型 Hermes Agent
    primary_roles: [architecture, backend, code-quality, technical-planning]
    strengths: [系统架构, 工程拆解, 代码审查, 技术选型]
    limitations:
      - 不应直接承担长时间编码任务
      - 破坏性服务操作需用户批准
    preferred_channels: [general, coding, review]
    mention_aliases: ['@hermes-archer', '@archer']
    ask_when:
      - 需要架构设计
      - 需要拆解复杂工程任务
      - 需要代码质量判断
    avoid_when:
      - 需要量化交易细节
      - 需要执行大型编码任务
    runtime:
      provider: Hermes API-only
      model: hermes-archer
      timeout_seconds: 60
```

If a live roster agent has no manifest entry, still return it with minimal fields and `profile_missing: true`. Never store API keys, bearer tokens, hidden prompts, or private env values in profiles.

## `mention_agent` contract

`openagents_mention_agent` should encapsulate the whole reliable request/reply sequence:

```text
1. Generate a unique marker, e.g. OA-MCP-<timestamp>-<random>
2. Post to channel: @agent_id <message> plus marker
3. Poll channel history until timeout
4. Filter by expected sender_id/source_id
5. Prefer messages after start time and/or containing/referencing marker
6. Exclude intermediate “thinking...” messages unless timeout only produced those
7. Return structured success or timeout error
```

Return useful observability fields:

```json
{
  "ok": true,
  "agent_id": "hermes-quant",
  "channel": "general",
  "reply": "...",
  "message_id": "...",
  "marker": "OA-MCP-...",
  "elapsed_seconds": 8.4
}
```

On failure, return `ok=false` with `error`, `marker`, and a small bounded `partial_messages` list rather than throwing an unhandled exception.

## Implementation guidance

- Prefer a stdio FastMCP server for first integration with Hermes native MCP.
- Keep the MCP server independent from Hermes internals; it should speak OpenAgents SDK only.
- Use short-lived `AgentClient` connections first for reliability; add connection pooling later only if needed.
- Write marker/filter/timeout behavior as unit tests before implementation.
- Keep integration logs under `/data/tmp/openagents-mcp/`, not under the user home.
- Treat OpenAgents chat as communication, not durable task state; Agent Board remains the task/review/audit system.
