# Use weakrefs in signal handlers so a finished runner can be garbage collected

**Date:** 2026-12-01 · **Topic:** python

## What I learned

`loop.add_signal_handler(sig, lambda: self.on_signal())`, and the `signal.signal` fallback on Windows, keep a strong reference to the closure, and through it to `self`. If nothing removes the handler, the object and everything it reaches stay alive after its job is done, even through `gc.collect()`, because the event loop (or the process signal table) is a GC root. Making the closure hold only `weakref.ref(self)` lets the object be collected even while the handler is still registered.

The weakref fixes memory, not behaviour. A handler whose referent is gone is still installed, and now silently does nothing: in pipecat#6957, when setup failed before the `try/finally` started, Ctrl-C stopped working for the rest of the process. "Save the previous handler and restore it later" also breaks when two owners finish out of order: A restores over B's handler, and B later restores A's dead one. So remove handlers in a `finally` that covers the install, only restore if your handler is still the current one, and let a dead handler pass the signal on to the previous one. The test should also check `signal.getsignal()` afterwards: the collection test passed with either half of the fix alone.

## Snippet

```python
import signal, weakref

def install(owner, sig):
    ref = weakref.ref(owner)
    previous = signal.getsignal(sig)
    def on_signal(*args):
        o = ref()
        if o is not None:
            o.on_signal()
        elif callable(previous):
            previous(*args)          # owner is gone: pass the signal on
    signal.signal(sig, on_signal)
    def remove():
        if signal.getsignal(sig) is on_signal:   # don't clobber a newer handler
            signal.signal(sig, previous if previous is not None else signal.SIG_DFL)
    return remove
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/6957>
- Issue: <https://github.com/pipecat-ai/pipecat/issues/6874>
- `signal.getsignal` returns `None` for handlers not set from Python: <https://docs.python.org/3/library/signal.html#signal.getsignal>
