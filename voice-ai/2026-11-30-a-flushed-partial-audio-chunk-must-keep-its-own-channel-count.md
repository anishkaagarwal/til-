# A flushed partial audio chunk must keep its own channel count

**Date:** 2026-11-30 · **Topic:** voice-ai

## What I learned

An output transport cuts audio into fixed-size chunks and labels each one with the channel count of the frame it came from. The last chunk of a turn is the special case: it's padded with silence and built in a different place, and in Pipecat that path labelled it with the transport's configured `audio_out_channels` instead. With mono TTS on a 2-channel transport, the last chunk's label didn't match its bytes (pipecat#7036).

Whether that matters depends on the transport. SIP and the Vonage Video Connector both upmix only a chunk labelled mono. Fed mono bytes labelled stereo, they send them as is and count half the frames, so 10 ms of speech goes out as 5 ms with its samples split across the two channels. Daily and the WebSocket transports ignore the label when writing, so they never showed it. Lesson: when a value travels with a buffer, every place that builds a frame from that buffer has to use the buffer's value, not a config default. The padding/flush path is the one that gets forgotten.

Store the label next to whatever else you remember about the buffered audio, and set it before buffering. Then a new stream can't inherit a stale label. It's still per-buffer, not per-run, so if one turn mixes channel counts, the leftover takes the last frame's label.

## Snippet

```text
SIP / Vonage, 10 ms mono chunk on a 2-channel call:
  labelled 1 -> upmixed  -> 160 stereo frames = 10 ms
  labelled 2 -> as is    ->  80 stereo frames =  5 ms   (the old padded tail)
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7036>
