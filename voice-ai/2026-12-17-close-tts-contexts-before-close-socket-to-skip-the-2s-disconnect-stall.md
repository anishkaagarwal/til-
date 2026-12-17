# Close TTS contexts before close_socket to skip the 2s disconnect stall

**Date:** 2026-12-17 · **Topic:** voice-ai

## What I learned

A multi-context TTS WebSocket (ElevenLabs `multi-stream-input`) is closed politely: the client sends `{"close_socket": true}` and waits for the server to close, so the two sides don't race the closing handshake. pipecat waits up to 2 s for that close and then closes from its own side. The author of pipecat#7443 measured on the live endpoint that the server ignores `close_socket` while any context is still open. That includes the default context, which a keepalive with no `context_id` (`{"text": ""}`) opens as a side effect. So any session that has sent one keepalive waits the full 2 s on every disconnect.

The wait runs inside the TTS processor. A voice, model or language change reconnects inline, so everything downstream of TTS stops for 2 s on each change. The fix is to send `close_context` for the default context and for every open context, and only then `close_socket`.

What I found reviewing it: "every open context" has to mean what the server has open, not what the client still tracks. pipecat's base class drops its audio contexts before the socket teardown runs, so the list the fix loops over was already empty. A finished turn is fine, because its context was closed at the end of the turn. A voice change in the middle of a turn still waited 2 s, because that turn's context was open on the server and no longer in the client's list. Taking the IDs before the base class removes them fixes it.

I had no API key, so I measured against a local server that follows the author's rule: 2.01 s on main and 2 ms with the fix when idle after a keepalive; 2.0 s on both in the middle of a turn. The docs say `close_socket` closes all contexts, which is not what the author measured.

## Snippet

```python
import asyncio, json, time
import websockets

async def server(ws):                       # stands in for the TTS provider
    open_contexts = set()
    async for raw in ws:
        msg = json.loads(raw)
        ctx = msg.get("context_id", "default")
        if msg.get("close_socket"):
            if not open_contexts:           # honored only when nothing is open
                await ws.close(1000)
        elif msg.get("close_context"):
            open_contexts.discard(ctx)
        elif "text" in msg:                 # any text, even "", opens the context
            open_contexts.add(ctx)

async def disconnect(port: int, close_contexts_first: bool) -> float:
    ws = await websockets.connect(f"ws://127.0.0.1:{port}")
    await ws.send(json.dumps({"text": ""}))                  # keepalive: opens "default"
    await ws.send(json.dumps({"text": "Hi. ", "context_id": "turn-1"}))
    start = time.perf_counter()
    if close_contexts_first:
        await ws.send(json.dumps({"close_context": True}))
        await ws.send(json.dumps({"context_id": "turn-1", "close_context": True}))
    await ws.send(json.dumps({"close_socket": True}))
    try:
        await asyncio.wait_for(ws.wait_closed(), timeout=2.0)   # wait for the server's close
    except TimeoutError:
        pass                                                    # it never came
    await ws.close()
    return time.perf_counter() - start

async def main():
    async with websockets.serve(server, "127.0.0.1", 0) as s:
        port = s.sockets[0].getsockname()[1]
        print(f"close_socket only:      {await disconnect(port, False):.3f}s")
        print(f"close contexts first:   {await disconnect(port, True):.3f}s")

asyncio.run(main())

# Windows, Python 3.11, websockets:
# close_socket only:      2.008s
# close contexts first:   0.001s
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7443>
- My review: <https://github.com/pipecat-ai/pipecat/pull/7443#pullrequestreview-6387669181>
- ElevenLabs multi-context WebSocket reference: <https://elevenlabs.io/docs/api-reference/text-to-speech/v-1-text-to-speech-voice-id-multi-stream-input>
