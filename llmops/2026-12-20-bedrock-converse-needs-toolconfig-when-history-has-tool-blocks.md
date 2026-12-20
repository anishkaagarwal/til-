# Bedrock Converse needs toolConfig when history has tool blocks

**Date:** 2026-12-20 · **Topic:** llmops

## What I learned

Bedrock's Converse API validates the history, not just the new turn. If any message holds a `toolUse` or `toolResult` block and the request has no `toolConfig`, it fails with `ValidationException: The toolConfig field must be defined when using toolUse and toolResult content blocks`. This happens on Nova and on Claude alike. So a one-off call on a conversation that once used tools, like a summary, breaks even though it wants no tools. The usual fix is a placeholder tool (pipecat's `no_operation`, "Do not call this function") so `toolConfig` isn't empty.

The placeholder isn't free. In live runs posted on pipecat#7228, Nova Lite with the placeholder present started its reply with a `<thinking>...</thinking>` text block in 8 of 10 runs, and sometimes called `no_operation` partway through. That splits the reply into `[text: thinking, toolUse, text: answer]`. Code that returns "the first text block" then hands back only the thinking and loses the answer. Strip leading `<thinking>` from each text block and join what remains.

## Snippet

```python
from pipecat.utils.text.tagged_llm_text_parser import (
    TaggedLLMTextParser, TaggedLLMTextParsedOutputChunkKind as K,
)

def reply_text(content):  # Converse output.message.content
    parts = []
    for item in content:
        if item.get("text"):
            p = TaggedLLMTextParser("<thinking>", "</thinking>")
            chunks = p.parse_next_chunk(item["text"]) + p.flush()
            parts.append("".join(c.text for c in chunks if c.kind == K.TEXT))
    return "".join(parts).strip() or None

# [thinking, toolUse(no_operation), text] -> "It was sunny in Paris."
```

## Source

- <https://github.com/pipecat-ai/pipecat/pull/7228>
- <https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_Converse.html>
