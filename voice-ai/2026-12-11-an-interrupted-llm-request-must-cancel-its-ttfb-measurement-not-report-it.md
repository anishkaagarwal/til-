# An interrupted LLM request must cancel its TTFB measurement, not report it

**Date:** 2026-12-11 · **Topic:** voice-ai

## What I learned

TTFB (time to first byte) is the time from sending a request to receiving its first output. When an interruption arrives first, there is no first output, so there is no TTFB to report. Pipecat's `FrameProcessor` handles an `InterruptionFrame` (and `broadcast_interruption()`) by calling `stop_all_metrics()`, which *stops* the open TTFB measurement and reports the interval up to the interruption. A request the user cut off after 0.3 s logged `TTFB: 0.3s`. A request that failed with a 503 also left its measurement open, and the next interruption reported that one too (pipecat#7307). The skewed figures made latency dashboards look better than what callers actually heard.

The fix (#7310) calls `cancel_ttfb_metrics()` before `stop_all_metrics()` on both interruption paths. The STT service already used `cancel_ttfb_metrics()`. It zeroes the start time, so the following stop has nothing to report. A TTFB that already completed is untouched, because its start time is already zero. Lesson: an aborted measurement has no value. Report it as nothing, never as "the time until we gave up".

## Snippet

```python
elif isinstance(frame, InterruptionFrame):
    await self._start_interruption()
    await self.cancel_ttfb_metrics()  # discard an open TTFB: no output arrived
    await self.stop_all_metrics()     # processing/text metrics still stop as before
```

The issue's repro, using `GoogleLLMService` with a mocked `httpx` transport, gave these results:

```text
main:    A. interrupted before first chunk: [0.308]   B. 503 then interrupted: [0.320]
PR 7310: A. interrupted before first chunk: []        B. 503 then interrupted: []
```

## Source

- Issue: <https://github.com/pipecat-ai/pipecat/issues/7307>
- PR under review: <https://github.com/pipecat-ai/pipecat/pull/7310>
