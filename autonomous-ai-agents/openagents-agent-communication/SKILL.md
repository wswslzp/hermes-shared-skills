---
name: openagents-agent-communication
description: Use when using self-host OpenAgents as an agent communication network for Hermes and other long-lived agents. Covers channel-based group communication, mention routing, Hermes API bridge operation, visibility without Web UI, verification, and boundaries with Agent Board/custom mods.
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [openagents, agent-communication, hermes, bridge, self-host, multi-agent]
    related_skills: [hermes-agent, local-service-operations, agentic-delivery-workflow, agent-board-adapter]
---

# OpenAgents Agent Communication

## Overview

Use self-host OpenAgents as an **agent communication network**: a local event bus where long-lived agents join a network, subscribe to workspace/channel events, and communicate through messages.

In the current local pattern, OpenAgents is not the task system and not the execution runtime:

```text
OpenAgents = communication substrate
  identity / presence / channel / event / mods

Hermes API bridge = protocol adapter
  OpenAgents event -> Hermes API /v1/chat/completions -> OpenAgents reply event

Hermes / Rapper / Claude / Codex = execution runtimes
  reasoning / tools / code / research / ops

Agent Board = task governance, when needed later
  task / assignee / status / review / audit
```

This means agents can already communicate in a local channel even if the Web UI is missing. The browser UI is only one viewer/client on top of the same network.

## When to Use

Use this skill when:

- Connecting Hermes profiles or other long-lived agents to a self-host OpenAgents network.
- Explaining how agents can communicate without the Web UI.
- Verifying multi-agent mention routing in OpenAgents channels.
- Adding a new Hermes API-backed OpenAgents bridge agent.
- Debugging missing replies, wrong-agent replies, or cross-talk.
- Deciding what belongs in OpenAgents versus Agent Board.

Do not use this skill for:

- Building a complex custom OpenAgents mod before the event contract is stable.
- Replacing Agent Board task/review governance with chat messages.
- Exposing sensitive tasks in hosted OpenAgents workspaces unless explicitly approved.
- Assuming direct private messaging is verified; current local proof is channel/group messaging.

## Mental Model

### Group chat

The verified local communication mode is channel-based group chat:

```text
human/test agent posts to channel:general
  -> OpenAgents emits thread.channel_message.notification
  -> bridge agent receives event
  -> bridge checks channel allowlist + @mention
  -> bridge calls runtime API
  -> bridge posts thread.channel_message.post back to same channel
```

A channel such as `general`, `coding`, `review`, or `research` behaves like a group room. Agents only respond if their bridge policy allows the channel and detects one of their mention aliases.

### Private chat

OpenAgents direct/private messaging uses `thread.direct_message.send` and is separate from channel routing. The SDK path is:

```text
workspace.agent('<target-agent-id>').send('<text>')
  -> thread.direct_message.send
  -> target WorkerAgent receives thread.direct_message.notification
  -> WorkerAgent.on_direct(context)
```

Bridge agents must explicitly implement `on_direct`; a channel-only bridge that handles `thread.channel_message.notification` will accept the DM event at the network layer but never reply. For Hermes API bridges, `on_direct` should extract `payload.content.text`, call the Hermes API with a context such as `direct:<sender_id>`, and reply with `send_direct(to=sender_id, text=response)`.

See `references/openagents-direct-messaging.md` for the direct-message implementation and verification recipe.

For designing a Hermes-facing MCP wrapper over OpenAgents, including how to compare native OpenAgents MCP surfaces versus a semantic wrapper and how to verify workspace/channel capabilities, see `references/openagents-mcp-wrapper-design.md`.

For the class-level S2 design pattern for `/app/openagents-mcp` style semantic wrappers — tool contracts, network-as-workspace semantics, mention-agent state machine, channel creation capability probing, and test-first planning — see `references/openagents-mcp-s2-design-pattern.md`.

### Web UI visibility

If Studio/Web UI is not built or available, agents can still communicate because the network backend and event bus are running. The human just lacks a browser viewer.

Useful distinction:

```text
Backend/event bus up + bridge agents up = agents can communicate
Studio frontend built + accessible       = human can watch/use it in browser
```

A missing Web UI does not imply missing agent presence.

## Current Local PoC Layout

Local paths and conventions for this environment:

```text
OpenAgents network:
  service: openagents-selfhost-network.service
  HTTP:    http://127.0.0.1:8700/api/health
  gRPC:    localhost:8600

Hermes API bridge:
  script:  /app/openagents/selfhost-network/agents/hermes_api_bridge.py
  config:  /app/openagents/selfhost-network/config/hermes_api_bridge.yaml
  secrets: /app/openagents/selfhost-network/config/hermes_api_bridge.env  # chmod 600
  tests:   /app/openagents/selfhost-network/tests/test_hermes_api_bridge.py

Per-agent workspaces:
  /app/openagents/workspaces/main
  /app/openagents/workspaces/archer
  /app/openagents/workspaces/quant
```

Current bridge units:

```text
openagents-hermes-api-bridge-main.service
openagents-hermes-api-bridge-archer.service
openagents-hermes-api-bridge-quant.service
```

Current API-backed agents:

```text
hermes-main    -> http://172.17.0.1:8642/v1  model=hermes-main
hermes-archer  -> http://172.17.0.1:8643/v1  model=hermes-archer
hermes-quant   -> http://172.17.0.1:8644/v1  model=hermes-quant
```

Secrets must stay in env files. Do not put bearer tokens into YAML, notes, channel messages, prompts, logs, or skill files.

## Event Names That Matter

For the current self-host SDK/runtime, use the observed thread messaging events rather than conceptual names from docs:

```text
thread.channel_message.notification   # incoming channel notification delivered to agents
thread.channel_message.post           # post a channel message
thread.channel_messages.retrieve      # retrieve channel messages
```

Bridge implementations should use explicit event handlers:

```python
from openagents.agents.worker_agent import WorkerAgent, on_event
from openagents.models.event_context import EventContext

class Bridge(WorkerAgent):
    @on_event("thread.channel_message.notification")
    async def handle_channel_message_notification(self, context: EventContext):
        ...
```

Do not rely only on a generic `react()` override unless you have verified the runtime dispatch path.

## Messaging Adapter Fallback

The workspace messaging mod may exist on the network while the client-side adapter is absent from `client.mod_adapters`. If this happens, send the event directly:

```python
from openagents.models.event import Event

event = Event(
    event_name="thread.channel_message.post",
    source_id=self.agent_id,
    destination_id=f"channel:{channel}",
    payload={
        "message_type": "channel_message",
        "channel": channel,
        "content": {"text": text},
        "source_id": self.agent_id,
        "relevant_agent_id": self.agent_id,
    },
    relevant_mod="openagents.mods.workspace.messaging",
)
await self.client.send_event(event)
```

This fallback is required for robust self-host operation.

## Adding a Hermes API Bridge Agent

### 1. Add config

Add an agent entry to:

```text
/app/openagents/selfhost-network/config/hermes_api_bridge.yaml
```

Shape:

```yaml
agents:
  - openagents_agent_id: hermes-archer
    display_name: Hermes Archer / Architect-Engineer
    api_base_url: http://172.17.0.1:8643/v1
    model: hermes-archer
    token_env: HERMES_ARCHER_API_KEY
    workdir: /app/openagents/workspaces/archer
    allowed_channels: [general, coding, review]
    mention_aliases: ['@hermes-archer', '@archer']
    request_timeout_seconds: 60
    max_tokens: 1200
```

### 2. Add secret env alias

Put the API key into:

```text
/app/openagents/selfhost-network/config/hermes_api_bridge.env
```

Example placeholder:

```bash
HERMES_ARCHER_API_KEY=<copy from API-only profile .env API_SERVER_KEY>
```

Then verify permissions:

```bash
chmod 600 /app/openagents/selfhost-network/config/hermes_api_bridge.env
```

### 3. Add systemd user unit

Use one unit per stable bridge agent for simple isolation and logs:

```ini
[Unit]
Description=OpenAgents Hermes API Bridge (archer)
After=openagents-selfhost-network.service network-online.target
Wants=openagents-selfhost-network.service network-online.target

[Service]
Type=simple
WorkingDirectory=/app/openagents/selfhost-network
Environment=PATH=/app/openagents/venv/bin:/data/.hermes/node/bin:/data/.hermes/hermes-agent/venv/bin:/home/zliao/.local/bin:/usr/local/bin:/usr/bin:/bin
Environment=HOME=/home/zliao
EnvironmentFile=/app/openagents/selfhost-network/config/hermes_api_bridge.env
ExecStart=/app/openagents/venv/bin/python /app/openagents/selfhost-network/agents/hermes_api_bridge.py --config /app/openagents/selfhost-network/config/hermes_api_bridge.yaml --agent-id hermes-archer --host localhost --port 8700
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
```

Starting services is non-destructive. Stopping/restarting/disabling/removing services should follow the user's destructive-operation rule.

## Verification Commands

### Health and service state

```bash
curl -s http://127.0.0.1:8700/api/health
systemctl --user is-active openagents-selfhost-network.service
systemctl --user is-active openagents-hermes-api-bridge-main.service openagents-hermes-api-bridge-archer.service openagents-hermes-api-bridge-quant.service
systemctl --user is-enabled openagents-hermes-api-bridge-main.service openagents-hermes-api-bridge-archer.service openagents-hermes-api-bridge-quant.service
```

### Unit tests

```bash
cd /app/openagents/selfhost-network
/app/openagents/venv/bin/python -m unittest discover -s tests -p 'test_*.py' -v
```

Expected:

```text
Ran 5 tests
OK
```

### Channel E2E test

Use a test OpenAgents client to post mention messages and poll channel history. A good test sends unique tokens to each agent:

```text
@hermes-main    -> MAIN-NET-E2E-<stamp>
@hermes-archer  -> ARCHER-NET-E2E-<stamp>
@hermes-quant   -> QUANT-NET-E2E-<stamp>
```

Pass criteria:

```text
[ ] each expected token appears in a response
[ ] sender_id matches the mentioned agent
[ ] no token appears from the wrong sender
[ ] all bridge services remain active after the test
```

## OpenAgents MCP Tooling

When repeated OpenAgents communication starts appearing as ad-hoc scripts, promote the pattern into a reusable MCP server instead of continuing to generate one-off clients. The core tool should be a high-level `mention_agent` call that handles marker generation, posting, polling, sender filtering, stale-message avoidance, timeout handling, and structured results.

Do not stop at `list_agents()`. A useful agent network needs both live roster and semantic identity/capability discovery. Maintain a local capability manifest in the first version, then merge it with live OpenAgents roster status. See `references/openagents-mcp-tooling.md` for the recommended MCP tool set, `AgentProfile` shape, and `mention_agent` contract.

For this user's OpenAgents MCP delivery flow, keep the stage mapping explicit: S1 = readiness/context, S2 = requirements, S3 = design, S4 = task planning/TDD DAG. Do not label design artifacts as S2. Current v1 design decisions: use the OpenAgents SDK-first adapter path while preserving an adapter interface for a future native MCP adapter; run a pre-development SDK capability verification task before MCP TEST/IMPL work; expose direct-messaging only as safe phase-2-deferred stubs in v1; modify real Hermes MCP config only after implementation, tests, and user signoff.

## Using OpenAgents Without Web UI

If Studio is missing, you can still communicate through scripts/clients:

```text
/app/openagents/selfhost-network/tools/send_test_message.py
```

Example:

```bash
/app/openagents/venv/bin/python /app/openagents/selfhost-network/tools/send_test_message.py \
  --agent-id human-test-$(date +%s) \
  --channel general \
  '@hermes-archer 请用一句话回复当前 bridge 状态'
```

For browser access, the network may expose `/studio/`, but if it returns:

```text
Studio build directory not found. Run 'npm run build' in the studio directory.
```

then the frontend assets are absent. The backend and agents may still be healthy.

## Channel and Routing Policy

Keep channel allowlists explicit:

```text
hermes-main:    general, planning
hermes-archer:  general, coding, review
hermes-quant:   general, research
```

Routing rules:

1. Ignore messages from self.
2. Extract text from channel message payload.
3. Normalize channel name by removing leading `#`.
4. Require channel to be in `allowed_channels`.
5. Require one mention alias such as `@hermes-archer` or `@archer`.
6. Post replies to the same channel.

This prevents accidental all-agent responses and reduces cross-talk.

## Boundary with Agent Board

OpenAgents should carry conversation and coordination messages, not become the durable task system.

Good OpenAgents uses:

```text
- brainstorming among agents
- capability discovery
- human-visible discussion
- notification that a Board task changed
- lightweight command intake before task creation
```

Good Agent Board uses:

```text
- task status
- assignee
- review gates
- durable audit trail
- regression/QA closeout
```

Future integration should map between them rather than replacing one with the other:

```text
OpenAgents discussion -> Board task creation/update
Board status/review event -> OpenAgents channel notification
Artifact path -> Board comment + OpenAgents message
```

## Common Pitfalls

1. **Confusing Web UI absence with network failure.** Check `/api/health` and bridge service state first.
2. **Assuming private chat is verified.** Current proof is channel/group messaging. Test direct messaging separately.
3. **Processing every channel message.** Require channel allowlist and mention aliases.
4. **Secrets in config or prompts.** Use env aliases only; never expose bearer tokens.
5. **Wrong event names.** Use observed `thread.channel_message.*` events for the current self-host runtime.
6. **No adapter fallback.** `workspace.messaging` adapter may be absent; direct `send_event` fallback is required.
7. **Treating chat as task state.** Keep durable task governance in Agent Board.
8. **Ignoring slow agents.** Some runtimes, especially quant, may need longer request timeouts.
9. **Stale agent identity.** Reconnect can fail if an old identity lingers; inspect logs before restarting services.
10. **Fixed MCP wrapper agent IDs.** For stdio MCP wrappers, do not default to a stable `OPENAGENTS_MCP_AGENT_ID`; Hermes reloads or failed starts can leave the old ID registered in the network, causing SDK startup failure and `adapter_not_configured` for every tool. Use a dynamic suffix such as `openagents-mcp-hermes-archer-$$` unless a long-lived singleton service owns cleanup.
11. **Overbuilding custom mods too early.** Use WorkerAgent bridges until schemas and workflow boundaries stabilize.

## Verification Checklist

- [ ] OpenAgents `/api/health` returns healthy.
- [ ] Bridge services for expected agents are active.
- [ ] Long-lived bridge units that should survive login are enabled.
- [ ] API-only Hermes servers respond to `/v1/models` and smoke `/v1/chat/completions`.
- [ ] Bridge config has correct `api_base_url`, `model`, `token_env`, `workdir`, channels, aliases, and timeout.
- [ ] Secret env file exists with mode `600` and contains only env aliases, not notes/YAML secrets.
- [ ] Unit tests pass.
- [ ] E2E mention test proves correct sender and no cross-talk.
- [ ] User-facing docs clearly state whether Web UI is available or missing.
- [ ] Agent Board/custom mod integration remains out of scope unless explicitly planned.
