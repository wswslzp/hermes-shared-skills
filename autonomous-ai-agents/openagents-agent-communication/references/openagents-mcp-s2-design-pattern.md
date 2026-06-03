# OpenAgents MCP S2 Design Pattern

Use this reference when designing a local semantic MCP wrapper over a self-host OpenAgents network.

## Trigger

A self-host OpenAgents network is already usable via ad-hoc scripts or native atomic tools, but Hermes/other MCP clients need a stable higher-level tool boundary for:

- health / network scope inspection
- live roster and agent capability discovery
- channel posting and message retrieval
- `mention_agent` with marker generation, polling, sender filtering, stale-message avoidance, timeout handling, and structured errors

## Core architecture

```text
Hermes native MCP client
  -> stdio MCP server: /app/openagents-mcp
      -> tool layer / FastMCP
      -> services: health, agents, profiles, channels, messages, mention
      -> adapter interface
          -> OpenAgents SDK first implementation is acceptable
          -> OpenAgents native /mcp atomic tools can replace later
      -> self-host OpenAgents backend
      -> Hermes API bridge WorkerAgents
```

Design rule: OpenAgents MCP wrapper is a **semantic wrapper**, not a replacement for OpenAgents native MCP or Agent Board.

## Workspace/network scope rule

For current self-host deployments, model the self-host network as one workspace-like scope:

```text
workspace_semantics = self_host_network_as_workspace
multi_workspace = false
workspace_create = false
network_lifecycle = false
```

Expose compatibility tools like `openagents_get_workspace_info()` and `openagents_list_workspaces()`, but return only the current network-as-workspace. If a caller passes a non-current `workspace_id`, return `ok=false` with `unsupported_scope`; do not fake workspace lifecycle success.

## Recommended first-version tools

Stable:

```text
openagents_health
openagents_get_network_info
openagents_get_workspace_info
openagents_list_workspaces
openagents_list_agents
openagents_list_agent_profiles
openagents_get_agent_profile
openagents_list_channels
openagents_create_channel
openagents_get_channel_info
openagents_post_channel
openagents_get_messages
openagents_mention_agent
```

Experimental / disabled until independently verified:

```text
openagents_send_direct
openagents_direct_ask
openagents_upload_file
openagents_broadcast
openagents_create_network
openagents_update_network
openagents_archive_network
openagents_switch_network
```

## Data contracts

All tools should return an envelope:

```json
{
  "ok": true,
  "data": {},
  "error": null,
  "meta": {"elapsed_seconds": 0.123}
}
```

Failure:

```json
{
  "ok": false,
  "data": null,
  "error": {"code": "timeout", "message": "...", "details": {}},
  "meta": {"elapsed_seconds": 120.0}
}
```

Invariants:

- `ok=true` => `error=null`.
- `ok=false` => `error.code` and `error.message` are non-empty.
- `details` must not contain secrets or full environment dumps.

Minimum models:

- `NetworkInfo`: workspace semantics, network id/name/uuid, host/port, capabilities, channels, agents.
- `AgentProfile`: live status from roster + local manifest identity/capability fields; `profile_missing=true` for live agents missing manifest entries.
- `ChannelInfo`: name, description, exists, created, raw.
- `Message`: id, sender_id, channel, text, timestamp, timestamp_epoch, is_intermediate, raw.
- `MentionResult`: agent_id, channel, reply, message_id, sender_id, marker, elapsed_seconds, bounded partial_messages.

## Mention-agent state machine

```text
VALIDATE_INPUT
LOAD_PROFILE -> mention alias or @agent_id fallback
CHECK_AGENT_STATUS -> warning/offline metadata, not silent success
GENERATE_MARKER
POST_MESSAGE
POLL_LOOP until timeout
  -> fetch messages
  -> normalize
  -> filter candidates
  -> first final candidate => ok=true
  -> timeout => ok=false with marker + bounded partial_messages
```

Candidate filtering order:

1. Channel matches requested channel.
2. If `require_exact_sender=true`, sender/source id equals target agent id.
3. Message is not from the MCP client itself.
4. Message is newer than request start time OR contains/references marker.
5. Exclude intermediate texts such as `thinking...` / `正在思考`, unless timeout only produced intermediate evidence.
6. Prefer marker-containing replies over merely newer replies.

Illegal states:

- Accepting a different sender as the target reply when exact sender is required.
- Accepting old channel history as the current reply.
- Returning `ok=true` with an empty reply after timeout.
- Infinite polling or busy loops.

## Channel creation rule

`openagents_create_channel` may be stable as a contract, but implementation must capability-probe the backend:

```text
existing channel => ok=true, created=false
backend create verified => ok=true, created=true
unsupported/not persistent => ok=false, code=unsupported_operation
```

Never report `created=true` without backend evidence that it persisted and appears in channel list.

## Security and observability

- Default to localhost/127.0.0.1.
- Never put API keys, bearer tokens, hidden prompts, or private env values into profiles, config snippets, errors, or logs.
- Validate channel and agent ids; strip one leading `#` from channels for convenience.
- Side-effect tools return marker/message_id/sender_id/elapsed evidence.
- Debug/runtime logs go to stderr or files; stdio MCP stdout must remain protocol-clean.
- Integration logs go under `/data/tmp/openagents-mcp/`.

## Test-first plan

Before implementation, create TEST/SPIKE tasks for:

- channel name validation
- `ToolResult` success/error invariants
- nested OpenAgents message normalization
- profile merge with live roster and missing profiles
- duplicate profile config errors
- marker uniqueness and prefix
- mention filtering: exact sender, stale messages, marker reference, intermediate messages
- timeout returns bounded partial messages
- error redaction
- live health/list_agents/list_channels
- live post/get marker message
- live mention to archer/quant with unique marker and no cross-talk
- channel creation capability probe

Keep direct messaging disabled until bridge services have loaded `on_direct` and a direct e2e proves the reply source and path.