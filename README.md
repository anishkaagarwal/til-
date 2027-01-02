# Today I Learned 📒

Short daily notes on what I learn while building agentic AI, RAG and voice AI systems, plus a log of my open-source work.

Each note is a few lines: what I learned, a snippet if useful, and a link. No essays.

## Layout

| Folder | What goes in it |
| --- | --- |
| [`agents/`](agents) | LangGraph, CrewAI, Google ADK, multi-agent patterns |
| [`rag/`](rag) | Retrieval, embeddings, vector DBs, chunking |
| [`voice-ai/`](voice-ai) | STT/TTS, latency, prompts and state for voice agents |
| [`llmops/`](llmops) | Evals, tracing, cost, p95 latency |
| [`python/`](python) | Python, FastAPI, async |
| [`cloud/`](cloud) | GCP, Docker, Kubernetes, CI/CD |
| [`dsa/`](dsa) | Patterns behind problems (solutions live in [daily-dsa](https://github.com/anishkaagarwal/daily-dsa)) |
| [`oss-log/`](oss-log) | One file per month: issues, PRs, reviews and docs fixes in open-source repos |
| [`daily/`](daily) | One checklist per day from the morning Slack brief: own-repo task, open-source picks, PR to review, TIL |

## Requirements & setup

- **PowerShell**: Windows PowerShell 5.1 (ships with Windows 10 and 11) or PowerShell 7+. Check with `$PSVersionTable.PSVersion`.
- **Git**, with push access to your copy of this repo.
- Nothing to install: both scripts use only what PowerShell ships with.

```powershell
git clone https://github.com/anishkaagarwal/til-.git
cd til-
```

If PowerShell refuses to run the scripts ("running scripts is disabled on this system"), allow local scripts once:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Run the scripts in this order each day:

1. `./today.ps1` first. It creates `daily/<date>.md` from [`daily/TEMPLATE.md`](daily/TEMPLATE.md) and links it under [Daily log](#daily-log). Running it again on the same day changes nothing.
2. `./new.ps1 <topic> "<title>"` once you have something to write down. It creates the note and links it under [Notes](#notes). `<topic>` must be one of `agents`, `rag`, `voice-ai`, `llmops`, `python`, `cloud`, `dsa`.

Both scripts add their link to `README.md` right after the hidden `daily:start` and `notes:start` HTML comments, so leave those comments in place.

## Adding a note

```powershell
./new.ps1 rag "hybrid search beats pure vector search on short queries"
```

This creates `rag/2026-11-24-hybrid-search-beats-pure-vector-search-on-short-queries.md` from [`TEMPLATE.md`](TEMPLATE.md) and adds it to the list below.

## Daily routine

1. At 9 AM a GitHub brief arrives on Slack.
2. Run `./today.ps1` to create `daily/<date>.md` and paste the brief's items into it.
3. Work through them. Tick each one and paste the link to your commit, PR, issue comment or review.
4. Write the TIL note with `./new.ps1`, then commit and push.

## Daily log
<!-- daily:start -->
- [2027-01-02](daily/2027-01-02.md)
- [2026-12-30](daily/2026-12-30.md)
- [2026-12-29](daily/2026-12-29.md)
- [2026-12-28](daily/2026-12-28.md)
- [2026-12-27](daily/2026-12-27.md)
- [2026-12-24](daily/2026-12-24.md)
- [2026-12-23](daily/2026-12-23.md)
- [2026-12-22](daily/2026-12-22.md)
- [2026-12-21](daily/2026-12-21.md)
- [2026-12-20](daily/2026-12-20.md)
- [2026-12-19](daily/2026-12-19.md)
- [2026-12-17](daily/2026-12-17.md)
- [2026-12-16](daily/2026-12-16.md)
- [2026-12-15](daily/2026-12-15.md)
- [2026-12-14](daily/2026-12-14.md)
- [2026-12-12](daily/2026-12-12.md)
- [2026-12-11](daily/2026-12-11.md)
- [2026-12-10](daily/2026-12-10.md)
- [2026-12-09](daily/2026-12-09.md)
- [2026-12-08](daily/2026-12-08.md)
- [2026-12-02](daily/2026-12-02.md)
- [2026-12-01](daily/2026-12-01.md)
- [2026-11-30](daily/2026-11-30.md)
- [2026-11-29](daily/2026-11-29.md)
- [2026-11-28](daily/2026-11-28.md)
- [2026-11-27](daily/2026-11-27.md)
- [2026-11-26](daily/2026-11-26.md)
- [2026-11-24](daily/2026-11-24.md)
<!-- daily:end -->

## Notes
<!-- notes:start -->
- 2027-01-02 - [ElevenLabs dynamic variables: required vs optional at call start](voice-ai/2027-01-02-elevenlabs-dynamic-variables-required-vs-optional-at-call-start.md) - `voice-ai`
- 2026-12-30 - [Detected language vs configured language on STT frames](voice-ai/2026-12-30-detected-language-vs-configured-language-on-stt-frames.md) - `voice-ai`
- 2026-12-29 - [Provider-specific messages in a switched LLM context](agents/2026-12-29-provider-specific-messages-in-a-switched-llm-context.md) - `agents`
- 2026-12-28 - [Resampler held audio vs interruption: which flag wins](voice-ai/2026-12-28-resampler-held-audio-vs-interruption-which-flag-wins.md) - `voice-ai`
- 2026-12-27 - [Cancelled tool calls: why the model needs 'outcome unknown', not 'cancelled'](agents/2026-12-27-cancelled-tool-calls-why-the-model-needs-outcome-unknown-not-cancelled.md) - `agents`
- 2026-12-24 - [Stale held-back sample when recreating a TTS audio context](voice-ai/2026-12-24-stale-held-back-sample-when-recreating-a-tts-audio-context.md) - `voice-ai`
- 2026-12-23 - [Why TTS word timestamps split numbers into digit tokens](voice-ai/2026-12-23-why-tts-word-timestamps-split-numbers-into-digit-tokens.md) - `voice-ai`
- 2026-12-23 - [Interruption flush drops the frames queued behind the transcript that opened the user turn](agents/2026-12-23-interruption-flush-drops-the-frames-queued-behind-the-transcript-that-opened-the-user-turn.md) - `agents`
- 2026-12-21 - [Deferring tool results while the user is speaking](agents/2026-12-21-deferring-tool-results-while-the-user-is-speaking.md) - `agents`
- 2026-12-20 - [Bedrock Converse needs toolConfig when history has tool blocks](llmops/2026-12-20-bedrock-converse-needs-toolconfig-when-history-has-tool-blocks.md) - `llmops`
- 2026-12-19 - [asyncio wait_for at the deadline can drop a queued item](python/2026-12-19-asyncio-wait-for-at-the-deadline-can-drop-a-queued-item.md) - `python`
- 2026-12-17 - [Close TTS contexts before close_socket to skip the 2s disconnect stall](voice-ai/2026-12-17-close-tts-contexts-before-close-socket-to-skip-the-2s-disconnect-stall.md) - `voice-ai`
- 2026-12-16 - [classifier turn detection must wait for the pending interim STT tail](voice-ai/2026-12-16-classifier-turn-detection-must-wait-for-the-pending-interim-stt-tail.md) - `voice-ai`
- 2026-12-15 - [Reap subprocesses on interrupt: terminate, wait, then kill](python/2026-12-15-reap-subprocesses-on-interrupt-terminate-wait-then-kill.md) - `python`
- 2026-12-14 - [KV cache size per token for Qwen2.5-1.5B and why PagedAttention](llmops/2026-12-14-kv-cache-size-per-token-for-qwen2-5-1-5b-and-why-pagedattention.md) - `llmops`
- 2026-12-12 - [Two VADs in one pipeline turn one pause into extra STT and LLM calls](voice-ai/2026-12-12-two-vads-in-one-pipeline-turn-one-pause-into-extra-stt-and-llm-calls.md) - `voice-ai`
- 2026-12-11 - [An interrupted LLM request must cancel its TTFB measurement, not report it](voice-ai/2026-12-11-an-interrupted-llm-request-must-cancel-its-ttfb-measurement-not-report-it.md) - `voice-ai`
- 2026-12-10 - [A registered adapter must win over default Pydantic serialization on a JSON message bus](agents/2026-12-10-a-registered-adapter-must-win-over-default-pydantic-serialization-on-a-json-message-bus.md) - `agents`
- 2026-12-09 - [Parallel tool results must stay together or Mistral rejects the call count](agents/2026-12-09-parallel-tool-results-must-stay-together-or-mistral-rejects-the-call-count.md) - `agents`
- 2026-12-08 - [An interruption event must not drop the pending user_started_speaking event](voice-ai/2026-12-08-an-interruption-event-must-not-drop-the-pending-user-started-speaking-event.md) - `voice-ai`
- 2026-12-02 - [asyncio.create_task copies ContextVars, so a spawned task can look like it is still inside the tool call](python/2026-12-02-asyncio-create-task-copies-contextvars-so-a-spawned-task-can-look-like-it-is-still-inside-the-tool-call.md) - `python`
- 2026-12-01 - [Use weakrefs in signal handlers so a finished runner can be garbage collected](python/2026-12-01-use-weakrefs-in-signal-handlers-so-a-finished-runner-can-be-garbage-collected.md) - `python`
- 2026-11-30 - [A flushed partial audio chunk must keep its own channel count](voice-ai/2026-11-30-a-flushed-partial-audio-chunk-must-keep-its-own-channel-count.md) - `voice-ai`
- 2026-11-29 - [Reset the resampler on interruption so stale audio doesn't leak into the next reply](voice-ai/2026-11-29-reset-the-resampler-on-interruption-so-stale-audio-doesn-t-leak-into-the-next-reply.md) - `voice-ai`
- 2026-11-28 - [Force-completing TTS context: keep LLM text, not SSML markup](voice-ai/2026-11-28-force-completing-tts-context-keep-llm-text-not-ssml-markup.md) - `voice-ai`
- 2026-11-27 - [Idempotent async cleanup: close the client after tool cleanups](python/2026-11-27-idempotent-async-cleanup-close-the-client-after-tool-cleanups.md) - `python`
- 2026-11-26 - [Running crewAI and pipecat tests on Windows: two traps](python/2026-11-26-running-crewai-and-pipecat-tests-on-windows-two-traps.md) - `python`
- 2026-11-26 - [Word timestamps for HTTP TTS: speech marks plus a cumulative offset](voice-ai/2026-11-26-word-timestamps-for-http-tts-speech-marks-plus-a-cumulative-offset.md) - `voice-ai`
- 2026-11-26 - [Nested try/finally so restore runs even if cleanup raises](python/2026-11-26-nested-try-finally-so-restore-runs-even-if-cleanup-raises.md) - `python`
<!-- notes:end -->

## Author / License

- Author: [Anishka Agarwal](https://github.com/anishkaagarwal)
- License: [MIT](LICENSE)
