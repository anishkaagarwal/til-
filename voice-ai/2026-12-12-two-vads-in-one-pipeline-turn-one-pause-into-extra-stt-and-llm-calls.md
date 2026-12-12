# Two VADs in one pipeline turn one pause into extra STT and LLM calls

**Date:** 2026-12-12 · **Topic:** voice-ai

## What I learned

A pipeline should have exactly one voice activity detector (VAD). Since pipecat#7226, a pipeline with a `VADProcessor` quietly gets a second one: `LLMUserAggregator`, having no `vad_analyzer` of its own, starts the default Silero VAD with default parameters. Both push speech-started and speech-stopped frames to the whole pipeline. The `VADProcessor` was set to `stop_secs=0.8` so that a short pause wouldn't end the turn, but the default VAD runs with its own parameters and ends the turn at the pause anyway.

So one sentence with a 0.5 s pause in the middle became three turns: 3 STT requests and 3 LLM runs instead of 1 each. The bot could also start answering mid-sentence. The open fix (#7360) has the aggregator turn off its default VAD when a `SpeechControlParamsFrame` arrives from upstream. `VADProcessor` already sends that frame at start to announce its parameters. Lesson: when a tuned setting "stops mattering", look for a second component doing the same job with defaults.

## Snippet

```text
VADParams(stop_secs=0.8), one sentence with a 0.5 s pause:

            STT requests   LLM runs
v1.18.0          1             1
main             3             3      <- VADProcessor + the aggregator's default Silero VAD
PR #7360         1             1
```

## Source

- PR: <https://github.com/pipecat-ai/pipecat/pull/7360> (open)
- Change that added the default VAD: pipecat#7226
