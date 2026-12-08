# Reset the resampler on interruption so stale audio doesn't leak into the next reply

**Date:** 2026-11-29 · **Topic:** voice-ai

## What I learned

A streaming resampler always holds the last few milliseconds of whatever you fed it. Pipecat's sinc stream resampler doesn't hold output back; it delays it, so every call returns exactly as much audio as its input amounts to. That means interrupted TTS audio can be gone from every buffer and queue but still sit inside the filter. On a 24 kHz → 8 kHz phone line, the next reply then starts with a click of the old one (pipecat#6806). The cleanup sat behind an "is the bot speaking?" check, so it never ran when the reply was cut off before playback started.

The fix isn't "always reset on interruption". Uninterruptible audio still plays through an interruption, and the filter holds its tail too. Checking "is any uninterruptible audio left in the leftover buffer?" isn't enough: if that audio has already gone out as whole chunks, the buffer is empty and a reset cuts its last few ms. What the filter holds depends on what you fed it last, so track that flag and reset only when the last input was interruptible.

## Snippet

```python
# when feeding the resampler
resampled = await self._resample(frame)
self._resampler_holds_uninterruptible = not frame.interruptible

# on interruption
if self._resampler and not self._resampler_holds_uninterruptible:
    await self._resampler.reset()   # drop the interrupted reply's tail
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/6866> (issue #6806)
