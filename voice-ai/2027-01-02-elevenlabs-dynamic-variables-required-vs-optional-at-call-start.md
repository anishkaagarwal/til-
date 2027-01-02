# ElevenLabs dynamic variables: required vs optional at call start

**Date:** 2027-01-02 · **Topic:** voice-ai

## What I learned

There is no "optional" dynamic variable in ElevenLabs Agents. Writing `{{user_first_name}}` in the first message or the system prompt makes it required, and nothing in the agent config marks a variable as optional or gives it a live default. The Twilio personalization doc says the start payload "must contain all dynamic variables defined for the agent".

I expected a missing one to leave a gap in the greeting ("Hi , calling about..."). It doesn't get that far. The conversation fails before the agent speaks, with `Missing required dynamic variables in first message: {'user_first_name'}`. The help center says this shows up "when no transcript or call is generated", and the reason appears in red on the Call History page. So one missing key costs the whole call, not one awkward sentence.

The dashboard placeholder values don't save a live call. The docs describe them as defaults "for testing". Testing is also where the behaviour differs: preview and simulation runs don't call the conversation initiation webhook, so an unset variable stays as literal `{{user_first_name}}` text there. A test that looks merely ugly can be a call that fails in production.

For inbound calls the values come from the conversation initiation webhook, and `dynamic_variables` has to sit at the top level of the JSON it returns. A response wrapped in `statusCode` / `body` (an n8n default) reads as "nothing supplied" and gives the same error.

What I'd do: treat every variable as required, and make it optional on my side by always sending every key with a fallback value. `system__` variables are filled by the platform and can't be sent.

Not verified on a live agent, this is from the docs and one forum thread. That thread also has an unanswered report that an empty string still counts as missing, so the fallback should be a real word ("there"), not `""`.

## Snippet

```python
import re

def missing_variables(texts, supplied):
    used = set()
    for text in texts:
        used |= set(re.findall(r"\{\{\s*([\w.]+)\s*\}\}", text))
    mine = {name.split(".")[0] for name in used if not name.startswith("system__")}
    return sorted(mine - supplied.keys())

first_message = "Hi {{user_first_name}}, calling about order {{order_id}}."
prompt = "It is {{system__time}}. The customer's plan is {{plan}}."

print(missing_variables([first_message, prompt], {"user_first_name": "Robert"}))

defaults = {"user_first_name": "there", "order_id": "your recent order", "plan": "unknown"}
print(missing_variables([first_message, prompt], {**defaults, "user_first_name": "Robert"}))

# ['order_id', 'plan']
# []
```

The webhook response that works for inbound calls, keys at the top level:

```json
{
  "type": "conversation_initiation_client_data",
  "dynamic_variables": { "user_first_name": "Robert" }
}
```

## Source

- Dynamic variables: <https://elevenlabs.io/docs/agents-platform/customization/personalization/dynamic-variables>
- Twilio personalization (webhook request and response): <https://elevenlabs.io/docs/agents-platform/customization/personalization/twilio-personalization>
- Help center, the error and where it shows: <https://elevenlabs.io/docs/help-center/product/eleven-agents/where-can-i-locate-the-reason-for-my-call-failing>
- Forum thread with the first-message error and the wrapped-response cause: <https://community.n8n.io/t/conversation-initiation-client-data-webhook-n8n-example/269321>
