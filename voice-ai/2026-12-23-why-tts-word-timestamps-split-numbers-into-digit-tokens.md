# Why TTS word timestamps split numbers into digit tokens

**Date:** 2026-12-23 · **Topic:** voice-ai

## What I learned

Some TTS providers time "words" by their input tokens, not by the words you'd read. Inworld reports `250` as three entries, `"2"`, `"5"`, `"0"`, and reports the space and punctuation between words as entries of their own (`" "`, `", "`). A number can also be cut across two provider messages (`["20"]`, then `["26", " "]`). My guess at the cause, not checked against Inworld's code: the text is normalized ("250" is spoken as "two hundred fifty"), and the spoken words don't map one-to-one back onto the characters. So the provider reports a time for each token it got, and many tokenizers split a number into single digits.

The audio is fine. The damage is downstream: pipecat turns each entry into its own `TTSTextFrame`, and the assistant aggregator joins frames with spaces. The transcript and the LLM context get `"2 5 0"`, and on the next turn the model reads its own reply with the numbers broken up (pipecat#5893).

Joining digits back together means holding state. While no space entry has come since the last digit, the number may still be growing, and the next message may continue it. So the client has to hold the last number until it sees a space, a word, or the end of the generation. Reviewing pipecat#7208, the hard part was where that hold is released. If it's released only when the audio context is removed, the word comes after `TTSStoppedFrame`. By then the frame sequencer treats it as stale, the frame has no PTS, and an interruption in that gap loses digits the user already heard. The provider's end-of-generation signal (`flushCompleted` for Inworld) is the place to let it go.

## Snippet

```python
import re

NUMBER = re.compile(r"[\d.,:]+")  # digits plus separators found inside a number

def join_digits(tokens: list[str]) -> list[str]:
    """Join a digit onto the number before it unless a space token came between them."""
    out: list[str] = []
    for tok in tokens:
        if tok.isdigit() and out and NUMBER.fullmatch(out[-1]):
            out[-1] += tok                      # still the same number
        elif tok.strip() == "" or not any(c.isalnum() for c in tok):
            if out:
                out[-1] += tok                  # space or punctuation ends on the previous word
        else:
            out.append(tok)
    return [t.strip() for t in out]

print(join_digits(["We", " ", "have", " ", "2", "5", "0", " ", "plans"]))  # ['We', 'have', '250', 'plans']
print(join_digits(["at", " ", "9", ":", "0", "0"]))                        # ['at', '9:00']
```

## Source

- <https://github.com/pipecat-ai/pipecat/issues/5893>
- <https://github.com/pipecat-ai/pipecat/pull/7208>
- <https://github.com/pipecat-ai/pipecat/pull/7357>
