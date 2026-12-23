# Interruption flush drops the frames queued behind the transcript that opened the user turn

**Date:** 2026-12-23 · **Topic:** agents

## What I learned

In pipecat, a user turn that starts fires an interruption, and the interruption empties the aggregator's own queue of pending frames. That is right when a system frame (VAD, an external start proposal) opens the turn: whatever is queued is older than the turn. It is wrong when a queued frame opens it, such as a transcript with `TranscriptionUserTurnStartStrategy`. The frames behind that transcript arrived after it and belong to the same turn, so the flush drops the rest of the user's words (`"Ja."` instead of `"Ja. Tack."`) or the stop proposal, and the turn hangs until a timeout. The fix in #6155 does not make transcripts uninterruptible. It asks "am I running inside my own queue-processing task?" and, if so, broadcasts the interruption without clearing its own queue.

A side lesson from testing it: system frames skip the queue, so in a test a system frame sent 30 ms after two queued frames can reach the processor before them if pipeline startup is slow. The test then checks nothing it meant to.

## Snippet

```python
async def _interrupt_for_user_turn(self):
    if asyncio.current_task() is self._process_queue_task:
        # a queued frame opened the turn: what is behind it is part of the turn
        await self.stop_all_metrics()
        await self.broadcast_frame(InterruptionFrame)
    else:
        # a system frame or a timer opened it: the queue is stale, flush it
        await self.broadcast_interruption()
```

## Source

- <https://github.com/pipecat-ai/pipecat/pull/6155>
- <https://github.com/pipecat-ai/pipecat/issues/5683>
