# asyncio wait_for at the deadline can drop a queued item

**Date:** 2026-12-19 · **Topic:** python

## What I learned

`await asyncio.wait_for(queue.get(), timeout)` can raise `TimeoutError` while the queue has an item in it. `put_nowait()` stores the item and wakes the waiting `get()`, but `get()` only takes the item when its task next runs. If the timeout fires in the same pass of the event loop, the cancellation reaches `get()` first. `Queue.get()` handles that correctly: it leaves the item in the queue and re-raises. So nothing is lost by asyncio. The item is lost by the caller, if it reads `TimeoutError` as "nothing arrived" and throws the queue away.

That is what happened in pipecat (#7217). A TTS provider yielded its audio just as the idle wait expired, the service saw a timeout with no request running, reported "completed with no audio", and removed the context with the audio and the spoken text still queued. With a real 100 ms idle wait and a provider that took 100 ms, 10 of 10 replies were dropped in my runs.

The fix in pipecat#7526 is to look at the queue again before believing the timeout: if it isn't empty, take the item with `get_nowait()`, and only re-raise when it is empty. There is no `await` between the check and the `get_nowait()`, so no other task can take the item in between, and the item comes out once and in order.

The race does not need a mocked clock to show up. Arming a second timer for the same delay right after the wait starts puts the `put` in the same loop pass as the timeout. That lost the item in 200 of 200 runs on Python 3.11 and 3.15 (Windows), so `asyncio.timeout()` in newer versions does not change this.

## Snippet

```python
import asyncio

async def get(queue, timeout, recheck):
    try:
        return await asyncio.wait_for(queue.get(), timeout)
    except TimeoutError:
        if not recheck or queue.empty():
            raise
        return queue.get_nowait()          # it arrived as the wait expired

async def trial(recheck):
    queue, loop, t = asyncio.Queue(), asyncio.get_running_loop(), 0.05
    task = asyncio.create_task(get(queue, t, recheck))
    await asyncio.sleep(0)                 # the wait has started; its timer is armed
    loop.call_later(t, queue.put_nowait, "item")   # runs right behind that timer
    try:
        return await task
    except TimeoutError:
        return f"TimeoutError, {queue.qsize()} item left in the queue"

async def main():
    for recheck in (False, True):
        print(f"recheck={recheck}: {await trial(recheck)}")

asyncio.run(main())

# Windows, Python 3.11 and 3.15:
# recheck=False: TimeoutError, 1 item left in the queue
# recheck=True: item
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7526>
- Issue: <https://github.com/pipecat-ai/pipecat/issues/7217>
- `asyncio.wait_for()`: <https://docs.python.org/3/library/asyncio-task.html#asyncio.wait_for>
- `Queue.get()` on cancellation: <https://github.com/python/cpython/blob/3.11/Lib/asyncio/queues.py>
