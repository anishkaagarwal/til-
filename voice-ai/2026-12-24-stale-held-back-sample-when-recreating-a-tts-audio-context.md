# Stale held-back sample when recreating a TTS audio context

**Date:** 2026-12-24 · **Topic:** voice-ai

## What I learned

16-bit PCM uses two bytes per sample, but a TTS provider can cut its stream at any byte. pipecat's `AudioContextManager` therefore holds back the odd byte at the end of a chunk and puts it in front of the next chunk of the same audio context. That byte is state, and it has to go when the context's queue goes.

`create()` replaced the queue for an existing context ID but kept the held byte. The new audio then started with a byte from the old audio. The damage isn't limited to the first sample: the extra byte shifts everything after it by one, and the last byte of each chunk is held back in turn, so every later frame is misaligned too. Each sample is built from the high byte of one sample and the low byte of the next, which should sound like noise, not a click.

What I found reviewing the fix: `remove()` already cleared the byte, and both an interruption and an idle timeout go through `remove()`, so those paths were clean before. `reset()` keeps it on purpose, because the contexts it drops from the play order stay available until they are removed. Only calling `create()` on a context that still exists was broken, and none of pipecat's own services do that: each checks that the context is gone first.

## Snippet

```python
def play(clear):
    held, out = b"\x01", []            # one odd byte left from the old context
    if clear:
        held = b""
    for chunk in [b"\x10\x00\x20\x00", b"\x30\x00\x40\x00"]:   # samples 16, 32, 48, 64
        data = held + chunk
        cut = len(data) - len(data) % 2
        out.append(data[:cut])
        held = data[cut:]
    pcm = b"".join(out)
    return [int.from_bytes(pcm[i:i + 2], "little", signed=True) for i in range(0, len(pcm), 2)]

print("stale byte kept:   ", play(False))
print("stale byte cleared:", play(True))

# stale byte kept:    [4097, 8192, 12288, 16384]
# stale byte cleared: [16, 32, 48, 64]
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7044>
- My review: <https://github.com/pipecat-ai/pipecat/pull/7044#pullrequestreview-6492075909>
