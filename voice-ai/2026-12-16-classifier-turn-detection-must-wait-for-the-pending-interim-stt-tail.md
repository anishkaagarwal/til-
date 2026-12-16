# classifier turn detection must wait for the pending interim STT tail

**Date:** 2026-12-16 · **Topic:** voice-ai

## What I learned

A turn-completion classifier judges the text it has when the user pauses. If the STT has sent "book a" as a transcript and "table" only as an interim, the classifier sees "book a", may call it complete, and the turn ends. "table" then arrives as the first words of a new turn and interrupts the reply. pipecat's `ClassifierUserTurnStopStrategy` already waited for the STT's p99 latency after the pause, but that is a 99th percentile: the tail is late by definition about once in a hundred turns, and more often on a bad network.

An interim transcription is a promise that a transcript is coming. The fix in pipecat#7396 treats it that way: if an interim is still unresolved when the p99 wait ends, wait up to one more p99 window for a non-empty transcript or a finalization, then classify whatever is in hand. The bound is fixed when the wait starts, so a stream of interims cannot push it out. I measured it with p99 = 0.3 s and a VAD stop reported 0.2 s after speech ended: classification at 0.12 s with no interim, 0.42 s with an interim that never resolves (including one repeated every 50 ms), and 0.27 s when the transcript lands at 0.25 s, as one classification of "book a table".

Two things it does not cover, both the same as before the fix. If the VAD's `stop_secs` is longer than the p99 latency, the wait is already over at the stop, so an interim that arrives just after it is too late: the classifier is already running on "book a". And a transcript that arrives after the bound still starts a new turn. The cost of the fix is one extra p99 on any turn where an interim never gets its transcript.

## Snippet

```python
import asyncio, time

P99 = 0.3                                   # the STT's p99 time to a final transcript

async def classify_after_pause(resolved: asyncio.Event, text: list[str], t0: float):
    await asyncio.sleep(P99)                # normal wait: the words are usually in by now
    if not resolved.is_set():               # an interim is still waiting for its transcript
        try:
            async with asyncio.timeout(P99):    # one more window, fixed when the wait starts
                await resolved.wait()
        except TimeoutError:
            pass                            # nothing came: judge the text in hand
    print(f"{time.monotonic() - t0:.1f}s classify {' '.join(text)!r}")

async def run(transcript_at: float | None):
    resolved, text, t0 = asyncio.Event(), ["book a"], time.monotonic()
    task = asyncio.create_task(classify_after_pause(resolved, text, t0))
    for i in range(12):                     # interims keep coming; they clear the flag, not the clock
        await asyncio.sleep(0.05)
        resolved.clear()
        if transcript_at and abs(i * 0.05 + 0.05 - transcript_at) < 0.01:
            text.append("table")
            resolved.set()
            break
    await task

asyncio.run(run(transcript_at=0.4))         # the transcript arrives late
asyncio.run(run(transcript_at=None))        # interims only, no transcript

# Windows, Python 3.11 (sleeps run a little long, so the late transcript lands near 0.5 s):
# 0.5s classify 'book a table'
# 0.6s classify 'book a'
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7396>
- Issue: <https://github.com/pipecat-ai/pipecat/issues/7364>
- The same fix for the turn-analyzer strategy: <https://github.com/pipecat-ai/pipecat/pull/7362>
- `asyncio.timeout`: <https://docs.python.org/3/library/asyncio-task.html#asyncio.timeout>
