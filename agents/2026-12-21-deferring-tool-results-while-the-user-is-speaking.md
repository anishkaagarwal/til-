# Deferring tool results while the user is speaking

**Date:** 2026-12-21 · **Topic:** agents

## What I learned

Defer it, don't drop it. In pipecat, `LLMAssistantAggregator` skipped the post-tool-call context push when `_user_speaking` was true, and unlike the `_bot_speaking` branch it set no retry flag. So the result sat in the context, the LLM never ran, and the bot stayed silent for 73 s in one live call (#5823). The race is only about 1 ms wide: it depends on whether the user-turn-stop lands before or after `FunctionCallsStartedFrame`. External-VAD setups are more exposed because speaking frames and turn boundaries come from different sources. The fix in #7391 mirrors the bot case: a `_push_context_on_user_stopped_speaking` flag, flushed on `UserStoppedSpeakingFrame`. It is also cleared on interruption, cancel, and a new LLM response. The tricky part is avoiding a double inference when the user's own turn also triggers the LLM.

## Snippet

```python
# the bug (simplified): skipped, never retried
if run_llm and not self._user_speaking:
    await self._maybe_push_context_after_function_result()

# the fix: remember it, flush when the user stops
if run_llm and self._user_speaking:
    self._push_context_on_user_stopped_speaking = True
```

## Source

- <https://github.com/pipecat-ai/pipecat/issues/5823>
- <https://github.com/pipecat-ai/pipecat/pull/7391>
