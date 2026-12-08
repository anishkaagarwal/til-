# An interruption event must not drop the pending user_started_speaking event

**Date:** 2026-12-08 · **Topic:** voice-ai

## What I learned

When the user talks over the bot, Pipecat sends three reports back to back: `vad-user-started-speaking`, `user-started-speaking`, then `bot-interrupted`. The eval harness used to empty its event queue on every interruption report, to throw away the bot's stale output. But the reports that open the user's turn are the ones that cause the interruption, so each later report dropped the earlier ones before the test script could read them. The scenario then timed out waiting for `user_started_speaking`, even though the bot opened the turn correctly (pipecat#6040). It was flaky: it failed every time on a fast machine and about half the time on a slower one, depending on whether all three arrived in one batch.

The narrow fix (#6043) kept `user_started_speaking` only when `bot_interrupted` followed it, which still lost `vad_user_started_speaking`. The merged fix (#6913) takes a different approach: an interruption only discards the bot's unfinished response and leaves the queue alone. Stale events are cleared when the user's input is *sent*, because that's the real boundary between turns. Lesson: clear queued events at the turn boundary, not every time something interrupts. An interruption is caused by the user's events, so it shouldn't delete them.

## Snippet

```python
def _interrupted(self) -> None:
    # Was: self.drop_pending_bot_output("on interruption"), which emptied the queue
    self._text_buffer = []      # drop the bot's unfinished response
    self._awaiting_reply = True # hold back its late text/turn until the next reply starts
    self._bot_quiet.set()
    # Queued user events stay put; a send clears whatever is left before it.
```

## Source

- Issue: <https://github.com/pipecat-ai/pipecat/issues/6040>
- Merged fix: <https://github.com/pipecat-ai/pipecat/pull/6913> (shipped in v1.17.0)
- Narrower PR, closed in favour of #6913: <https://github.com/pipecat-ai/pipecat/pull/6043>
