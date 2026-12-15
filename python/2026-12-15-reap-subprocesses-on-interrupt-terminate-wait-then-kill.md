# Reap subprocesses on interrupt: terminate, wait, then kill

**Date:** 2026-12-15 · **Topic:** python

## What I learned

`subprocess.Popen` does not stop its child when the parent's code raises. If a poll loop around the child is interrupted (Ctrl-C, or any exception in the loop body), the child keeps running with whatever it inherited, including open file handles. In pipecat's `pipecat init` (#7271) the child's stdout was a log file inside a `TemporaryDirectory`. On Windows an open file can't be deleted, so the directory cleanup failed and the user's `KeyboardInterrupt` was replaced by a `PermissionError`, with the child and the temp directory both left behind.

The fix in pipecat#7272 is a `try/finally` around the loop: `terminate()`, `wait(timeout=5)`, and if that times out, `kill()` then `wait()`. The `wait()` is the important part. It reaps the child, and only after that are its handles released. The `finally` has to sit inside the `with` blocks that own what the child is using, so the child is gone before the temp directory is removed.

Two platform details. On Windows `terminate()` and `kill()` are the same call (`TerminateProcess`), so the escalation only matters on POSIX, where a child can catch or ignore SIGTERM. And killing a Windows venv's `python.exe` (a launcher that starts the real interpreter as its own child) also took down the real interpreter in my runs, for both `python -m venv` and `uv venv`, so the log handle was released there too.

## Snippet

```python
import subprocess, sys, tempfile, time
from pathlib import Path

def run(reap: bool):
    with tempfile.TemporaryDirectory() as tmp:
        with open(Path(tmp) / "child.log", "w") as log:
            child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(30)"], stdout=log)
            try:
                time.sleep(0.2)
                raise KeyboardInterrupt            # stand-in for Ctrl-C in the poll loop
            finally:
                if reap and child.poll() is None:
                    child.terminate()              # SIGTERM; on Windows TerminateProcess, same as kill()
                    try:
                        child.wait(timeout=5)      # reap it, so its handle on child.log is gone
                    except subprocess.TimeoutExpired:
                        child.kill()               # SIGKILL can't be ignored
                        child.wait()

for reap in (False, True):
    try:
        run(reap)
    except BaseException as e:
        print(f"reap={reap}: {type(e).__name__}")

# Windows, Python 3.11:
# reap=False: PermissionError      <- the Ctrl-C is lost, child and temp dir are left behind
# reap=True: KeyboardInterrupt
```

## Source

- PR I reviewed: <https://github.com/pipecat-ai/pipecat/pull/7272>
- Issue: <https://github.com/pipecat-ai/pipecat/issues/7271>
- `Popen.terminate()` / `Popen.kill()` / `Popen.wait()`: <https://docs.python.org/3/library/subprocess.html#subprocess.Popen.terminate>
