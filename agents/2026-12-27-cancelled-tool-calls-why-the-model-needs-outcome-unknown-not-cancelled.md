# Cancelled tool calls: why the model needs 'outcome unknown', not 'cancelled'

**Date:** 2026-12-27 · **Topic:** agents

## What I learned

Cancelling a tool call stops the handler, not the request it already sent. If a user interrupts while a refund is in flight, the refund can still commit, but pipecat recorded the call's result as `CANCELLED`. The model reads that as "this didn't happen" and tells the user no refund was issued. In the issue's test that happened with the refund committed 5 times out of 5.

The framework can't know which side of the commit it stopped on, so the honest result is that the outcome is unknown and the action may already have taken effect. The cause of the stop doesn't change this: a timeout leaves the same doubt as an interruption, so the text should fit both.

The wording has to survive every route to the model. An adapter that turns the result into a provider's own `cancelled` status drops the explanation again.

## Snippet

```text
Before: CANCELLED

After:  INTERRUPTED: this tool call was interrupted before it returned a result.
        Its action may already have taken effect, so the outcome is unknown;
        do not assume it failed.
```

## Source

- <https://github.com/pipecat-ai/pipecat/issues/6383>
- <https://github.com/pipecat-ai/pipecat/pull/6623>
