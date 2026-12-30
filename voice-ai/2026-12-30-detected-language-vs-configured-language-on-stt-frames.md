# Detected language vs configured language on STT frames

**Date:** 2026-12-30 · **Topic:** voice-ai

## What I learned

An STT service has two languages. The configured one is what I ask for (`en`, or `auto`). The detected one is what the model says it heard. With a fixed language, the setting can label the transcript. With `auto` it can't, because `auto` is an instruction and not a language.

Pipecat's FunASR service mixed the two up. It built `TranscriptionFrame.language` from the setting, so in auto mode every frame said `None`. SenseVoice had already answered in its raw output (`<|yue|><|NEUTRAL|>...`), but the postprocessing step strips those tags. The fix reads the tag first, then cleans the text.

This matters downstream because the frame is all the later steps see. Picking a TTS voice, or telling the LLM which language to reply in, needs the language of this utterance. Pipecat doesn't do that switching by itself, so a processor of mine would read `frame.language`, and it has to handle `None`.

`None` is also the right answer sometimes. If the tags are mixed, missing or `nospeech`, "unknown" is safer than a guess, because a wrong language would switch the voice. An explicit setting still wins over the tag.

## Snippet

```python
import re

LANGS = {"zh", "en", "ja", "ko", "yue"}

def frame_language(configured, raw):
    if configured != "auto":
        return configured                       # an explicit choice wins
    tags = set(re.findall(r"<\|([a-z]+)\|>", raw)) - {"withitn", "woitn"}
    return tags.pop() if len(tags) == 1 and tags <= LANGS else None

print(frame_language("auto", "<|yue|><|NEUTRAL|><|withitn|>你好"))
print(frame_language("auto", "<|zh|>你好<|en|>hello"))
print(frame_language("en", "<|zh|>你好"))

# yue
# None
# en
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7781>
