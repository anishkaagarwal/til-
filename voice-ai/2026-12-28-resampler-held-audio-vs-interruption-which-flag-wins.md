# Resampler held audio vs interruption: which flag wins

**Date:** 2026-12-28 · **Topic:** voice-ai

## What I learned

A streaming resampler always holds back the last few milliseconds of what it was fed, until more audio arrives or it is flushed. In pipecat's output transport, uninterruptible audio (a "please hold" before a transfer) and ordinary audio share one resampler. So the held audio has an owner, and the owner is whichever frame was fed last, not whichever frame is fed next.

If nobody tracks that, the tail comes out with the next frame and takes that frame's `interruptible` flag. Protected speech followed by ordinary speech then loses its last few milliseconds on an interruption, because its tail was relabelled as interruptible. The reverse also happens: the end of interrupted speech stays in the filter and plays at the start of the next audio.

The fix I reviewed keeps one extra flag next to the resampler: was the last audio fed to it uninterruptible? Three rules follow from it. When the flag changes, flush first, so the tail goes into the buffer under its own flag. On an interruption, reset the filter only if it was last fed interruptible audio. At the end of a run, the flushed tail takes that flag, not a guess from what is left in the buffer.

Reviewing note: a test that asserts a precondition like "the bot is speaking" right after feeding frames depends on the audio task having had a turn. It passed in CI and failed on my machine until I added one `await asyncio.sleep(0)`.

## Snippet

```python
class Delay:                                   # a stream resampler, reduced to its delay
    def __init__(self): self.held = []
    def process(self, x):
        data = self.held + x
        self.held = data[-2:]                  # the last 2 samples wait for more input
        return data[:-2]
    def flush(self):
        tail, self.held = self.held, []
        return tail

def play(flush_on_flag_change):
    r, runs, last = Delay(), [], None
    for samples, protected in [([1, 1, 1, 1], True), ([-1, -1, -1, -1], False)]:
        if flush_on_flag_change and last is not None and protected != last:
            runs.append((r.flush(), last))     # the tail keeps the flag of its own audio
        runs.append((r.process(samples), protected))
        last = protected
    # interruption: drop interruptible audio, and the filter if it was last fed some
    kept = [s for audio, protected in runs if protected for s in audio]
    return kept + (r.flush() if last else [])

print("tail takes the next frame's flag:", play(False))
print("flush when the flag changes:     ", play(True))

# tail takes the next frame's flag: [1, 1]
# flush when the flag changes:      [1, 1, 1, 1]
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/6788>
- Issue it fixes: <https://github.com/pipecat-ai/pipecat/issues/6806>
