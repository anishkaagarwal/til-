# asyncio.create_task copies ContextVars, so a spawned task can look like it is still inside the tool call

**Date:** 2026-12-02 · **Topic:** python

## What I learned

`asyncio.create_task()` runs the new task in a *copy* of the caller's context. If a tool handler sets `IN_CALL` and starts a background task, that task keeps `IN_CALL` set for as long as it lives. The handler's `finally: IN_CALL.reset(token)` only resets the handler's own copy. In pipecat's `LLMWorker` (#7017), this meant frames from such a task were deferred "until the tool call finishes" after it had already finished, so they were never sent.

A ContextVar tells you where a task *came from*, not whether that thing is still happening. The fix in pipecat#7043 stores a per-call token in the var and keeps a set of live tokens on the worker. "Am I inside a call?" becomes "is my token still live?", and `finally` removes the token, which every copy sees. Another way, if a task should not inherit anything, is `asyncio.create_task(coro, context=contextvars.Context())` (Python 3.11+).

Reviewing the PR also showed that state shared between overlapping async operations needs a counter, not a bool. Its `_flushing` flag was a bool: when two flushes overlapped, the first one to finish cleared it while the second was still waiting, and a later frame got ahead of a frame that was still held.

## Snippet

```python
import asyncio, contextvars

IN_CALL = contextvars.ContextVar("in_call", default=None)
active: set[object] = set()

def inside_a_call() -> bool:
    token = IN_CALL.get()
    return token is not None and token in active   # the flag alone is not enough

async def report(label):
    await asyncio.sleep(0.01)                       # runs after the call returned
    print(label, "flag:", IN_CALL.get() is not None, "| inside a call:", inside_a_call())

async def tool_call():
    token = object()
    active.add(token)
    reset = IN_CALL.set(token)
    try:
        asyncio.create_task(report("copied context"))                               # inherits IN_CALL
        asyncio.create_task(report("fresh context"), context=contextvars.Context())  # 3.11+
    finally:
        IN_CALL.reset(reset)                        # resets only this task's copy
        active.discard(token)

async def main():
    await tool_call()
    await asyncio.sleep(0.05)

asyncio.run(main())
# copied context flag: True | inside a call: False
# fresh context flag: False | inside a call: False
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7043>
- Issue: <https://github.com/pipecat-ai/pipecat/issues/7017>
- `asyncio.create_task(..., context=)`: <https://docs.python.org/3/library/asyncio-task.html#asyncio.create_task>
- Context copying for tasks: <https://docs.python.org/3/library/contextvars.html#asyncio-support>
