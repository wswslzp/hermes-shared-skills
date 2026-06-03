# OpenAgents MCP Wrapper Design Notes

Use this reference when designing or implementing an MCP layer over OpenAgents for Hermes / multi-agent orchestration.

## Key lesson

OpenAgents may already expose MCP capabilities. Before building a new MCP server, inspect the installed package and the running self-host backend.

Two MCP surfaces observed in this environment:

1. `openagents.mcp_server.create_mcp_server(workspace_id, channel_name, token, agent_name, ...)`
   - stdio MCP server factory in the Python package.
   - Hosted/workspace adapter style.
   - Requires workspace_id + channel_name + token.
   - Exposes workspace-scoped tools such as history, agents, status, files, browser.

2. Self-host network HTTP `/mcp`
   - Network-level MCP endpoint when HTTP transport has `serve_mcp=true`.
   - Initialize + tools/list returned a DefaultNetwork MCP server with tools such as:
     - `list_channels`
     - `send_channel_message`
     - `retrieve_channel_messages`
     - `send_direct_message`
     - `retrieve_direct_messages`
     - `send_event`
     - plus forum/wiki/project/game tools depending on enabled mods.

## Wrapper vs native OpenAgents MCP

Do not blindly duplicate OpenAgents native tools. Treat native MCP or SDK methods as the atomic layer, and build a semantic wrapper only where needed.

Native/OpenAgents layer usually provides:

- list channels
- send channel/direct message
- retrieve messages
- raw event send
- mod tools

Hermes orchestration wrapper should add:

- agent identity/profile/capability manifest
- “which agent should I ask?” semantic discovery
- mention-and-wait workflow
- marker generation and reply correlation
- sender filtering to avoid cross-talk
- normalized message/result/error shapes
- workspace/channel scope clarity
- safe defaults for timeouts and slow agents

## Workspace capability verification

Do not assume hosted workspace APIs exist on self-host backend.

Recommended verification sequence:

1. Static inspect installed package:
   - `WorkspaceClient` methods (`create_workspace`, `get_workspace_metadata`, etc.)
   - `AgentClient.workspace()` facade methods (`channels`, `agents`, `channel`, `create_channel`)
   - network transport MCP exposure (`serve_mcp`, `/mcp`).

2. Probe running backend non-destructively:
   - `GET /api/health` for network id/name/mods/transports.
   - MCP initialize + `tools/list` on `/mcp` to enumerate actual tools.
   - route probes for hosted-style endpoints such as `/v1/workspaces`, `/v1/workspaces/{id}`, `/v1/discover?network=...`; record status only.

3. Treat capability as real only after e2e:
   - workspace lifecycle (`create_workspace`, `archive_workspace`, `switch_workspace`) must be backed by actual SDK/backend support.
   - if self-host only exposes a single network-as-workspace scope, return `multi_workspace=false` and expose current workspace/network info instead of faking lifecycle success.

## Workspace/channel design guidance

Expose workspace awareness even if only one workspace exists:

- `openagents_get_workspace_info()`
- `openagents_list_workspaces()` returning current/default workspace with capabilities like `multi_workspace=false` when appropriate.

Channel tools should accept `workspace_id` even if first implementation only supports default/current workspace:

- `openagents_list_channels(workspace_id="default")`
- `openagents_create_channel(name, description=None, workspace_id="default")`
- `openagents_post_channel(channel, text, workspace_id="default")`
- `openagents_get_messages(channel, limit=20, workspace_id="default")`
- `openagents_mention_agent(agent_id, message, channel="general", workspace_id="default")`

Channel creation should be idempotent for automation: existing channel returns `ok=true` and `created=false`.

## Security and accuracy

- Never put tokens, API keys, or hidden prompts in agent profiles or MCP config.
- Do not report unsupported workspace/channel operations as successful.
- If an operation is only local/cache-level in the SDK, document it as such and keep it out of stable tools until backend persistence is verified.
