# A registered adapter must win over default Pydantic serialization on a JSON message bus

**Date:** 2026-12-10 · **Topic:** agents

## What I learned

A serializer that checks `isinstance(value, BaseModel)` before it looks up registered adapters will never call the adapter on the send side. Meanwhile the receive side looks the adapter up first. So the sender writes the model's own field names and the receiver's adapter fails with a `KeyError`. The fix is to put the registry lookup before the generic Pydantic branch. Then it also covers nested values and subclasses, because lookup walks the MRO. Keep the encode and decode lookup orders symmetric, and check that the output is unchanged when nothing is registered.

## Snippet

```python
# pipecat JSONMessageSerializer._serialize_value, after the fix
adapter = self._find_adapter(type(value))   # registered adapter first
if adapter is not None:
    return {"__type__": qualname, "__data__": adapter.serialize(value, self._serialize_value)}
if isinstance(value, BaseModel):            # default Pydantic handling only as the fallback
    ...
```

## Source

- pipecat-ai/pipecat#7124: <https://github.com/pipecat-ai/pipecat/pull/7124>
