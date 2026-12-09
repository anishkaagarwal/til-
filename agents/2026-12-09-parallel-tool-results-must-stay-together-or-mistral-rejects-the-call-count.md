# Parallel tool results must stay together or Mistral rejects the call count

**Date:** 2026-12-09 · **Topic:** agents

## What I learned

When an assistant message asks for N tool calls at once, Mistral expects the next N messages to be the N tool results, with nothing in between. Pipecat's Mistral adapter inserts a placeholder `{"role": "assistant", "content": " "}` after a tool result that isn't followed by an assistant message, because Mistral also rejects a tool result followed directly by a user message. The check looked at each tool message on its own, so with parallel calls it put a placeholder between the results and Mistral failed with "Not the same number of function calls and responses". It broke every conversation with parallel calls, even the normal flow where the model's reply follows the results. The fix treats a run of tool messages as one unit and adds the placeholder only after the last one.

## Snippet

```python
# Before: a placeholder after every tool message not followed by an assistant
if is_last or msgs[i + 1].get("role") != "assistant":
    insert_at.append(i + 1)

# After: only where the run of tool messages ends
if is_last or msgs[i + 1].get("role") not in ("assistant", "tool"):
    insert_at.append(i + 1)
```

Roles for user, assistant (2 calls), tool, tool, user:

```text
before: U A T A T A U   (results split)
after:  U A T T A U
```

## Source

- <https://github.com/pipecat-ai/pipecat/pull/5915>
