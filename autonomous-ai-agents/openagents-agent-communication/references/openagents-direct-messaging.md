# OpenAgents Direct Messaging

This reference captures the durable lesson from adding private/direct messaging to the self-host OpenAgents Hermes API bridge.

## Event Path

Direct messaging is distinct from channel/group messaging.

```text
sender workspace.agent('hermes-quant').send('...')
  -> Event(event_name='thread.direct_message.send')
  -> destination_id='hermes-quant'
  -> payload = {
       'target_agent_id': 'hermes-quant',
       'message_type': 'direct_message',
       'content': {'text': '...'}
     }
  -> target WorkerAgent receives thread.direct_message.notification
  -> WorkerAgent.on_direct(context)
```

A successful `thread.direct_message.send` response from OpenAgents only proves the event was accepted by the network. It does **not** prove the target bridge handled it. The target bridge must implement `on_direct`.

## Hermes API Bridge Pattern

For `/app/openagents/selfhost-network/agents/hermes_api_bridge.py`, direct support should look like:

```python
async def on_direct(self, context: EventContext) -> None:
    event = context.incoming_event
    if event.source_id == self.agent_id:
        return
    payload = event.payload or {}
    if not isinstance(payload, dict):
        return
    text = _extract_text(payload)
    if not text:
        return
    try:
        response = await self._call_api(text, f"direct:{event.source_id}", event.source_id)
    except Exception as exc:
        response = f"Error running {self.agent_id}: {exc}"
    await self.send_direct(to=event.source_id, text=response)
```

Use `direct:<sender_id>` as the synthetic channel/context so the LLM sees that this is a private reply rather than a public channel response.

## TDD Coverage

Add bridge unit tests before relying on direct messaging:

```text
test_direct_message_calls_api_and_replies_to_sender
test_direct_message_ignores_self_and_empty_text
```

Run:

```bash
cd /app/openagents/selfhost-network
/app/openagents/venv/bin/python -m unittest discover -s tests -p 'test_*.py' -v
/app/openagents/venv/bin/python -m py_compile agents/hermes_api_bridge.py
```

Expected after direct support:

```text
Ran 7 tests
OK
```

## Runtime Caveat

After editing a bridge script, the running systemd bridge services need to load the new code. Under this user's rules, `restart` is a destructive operation and should be pasted for approval or executed by the user:

```bash
systemctl --user restart openagents-hermes-api-bridge-main.service openagents-hermes-api-bridge-archer.service openagents-hermes-api-bridge-quant.service
```

For a minimal quant-only DM verification:

```bash
systemctl --user restart openagents-hermes-api-bridge-quant.service
```

## Verification Recipe

Use a temporary OpenAgents client:

```python
from openagents.core.client import AgentClient

client = AgentClient(agent_id='archer-dm-test-<stamp>')
await client.connect_to_server('localhost', 8700, metadata={'name': client.agent_id})
ws = client.workspace()
resp = await ws.agent('hermes-quant').send('quant，你最近在忙些什么？请用中文简短回答。')
# resp.success only means accepted by network
reply = await client.wait_event(
    condition=lambda e: getattr(e, 'source_id', None) == 'hermes-quant',
    timeout=120,
)
```

Pass criteria:

```text
[ ] send response success is true
[ ] received event source_id == hermes-quant
[ ] payload contains non-empty content.text
[ ] response arrives via direct path, not channel fallback
[ ] no unrelated agent responds
```

## Pitfalls

1. **Network accepted != target handled.** `thread.direct_message.send processed successfully` can still produce no reply if `on_direct` is missing.
2. **Channel tests do not prove DM support.** `thread.channel_message.notification` and `thread.direct_message.notification` are separate flows.
3. **Forgetting service reload.** Editing `hermes_api_bridge.py` does not affect already-running bridge processes until the relevant systemd service is restarted.
4. **Leaking private replies into a channel.** Direct replies should use `send_direct`, not `thread.channel_message.post`.
