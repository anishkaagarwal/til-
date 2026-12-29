# Provider-specific messages in a switched LLM context

**Date:** 2026-12-29 · **Topic:** agents

## What I learned

When several LLMs share one conversation, the context holds more than plain role/content messages. In pipecat, Gemini stores its thought signatures as `LLMSpecificMessage` objects, which aren't dicts. They stay in the context after an `LLMSwitcher` moves to another provider.

Each provider's adapter filters out the others' messages before a request, so Mistral's requests were fine. The crash came later: `MistralLLMService` reads the raw context to skip tool calls that already have a result, and it called `.get()` on every message. Mistral asked for the tool, but the tool never ran. The Gemini message never leaves the context, so every later tool call failed too.

Anything that reads the raw context needs its own check, because the adapter's filter doesn't protect it. Testing each provider alone won't find this. The test needs a context with another provider's message in it.

## Snippet

```python
for msg in context.get_messages():
    if isinstance(msg, LLMSpecificMessage):
        continue  # another provider's data, never a tool result
    if msg.get("role") == "tool" and msg.get("tool_call_id"):
        executed_call_ids.add(msg["tool_call_id"])
```

## Source

- <https://github.com/pipecat-ai/pipecat/pull/7741>
- <https://github.com/pipecat-ai/pipecat/pull/3794> (the same bug in context summarization)
