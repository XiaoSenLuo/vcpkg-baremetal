"""Shared helpers for build-test.py / run-test.py. Copy this file verbatim
into every test/<port> directory so each port stays self-contained."""

import os
import subprocess
import sys
from pathlib import Path

PORT_DIR = Path(__file__).resolve().parent
LOG_DIR = PORT_DIR / "test-logs"

_failures = 0


def write_pass(name: str) -> None:
    print(f"PASS  {name}")


def write_fail(name: str, detail: str = "") -> None:
    global _failures
    _failures += 1
    print(f"FAIL  {name}  {detail}".rstrip())


def complete_test_run() -> None:
    print()
    if _failures > 0:
        print(f"{_failures} case(s) failed")
        sys.exit(1)
    print("all cases passed")
    sys.exit(0)


def run_logged(argv, log_name: str, env=None, timeout=None):
    """Run a command appending all output to test-logs/<log_name>. Returns the
    exit code, or None if the command timed out or could not start."""
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    log_path = LOG_DIR / log_name
    with open(log_path, "a", encoding="utf-8", errors="replace") as log:
        log.write(f"\n$ {' '.join(str(a) for a in argv)}\n")
        log.flush()
        try:
            result = subprocess.run(
                [str(a) for a in argv],
                cwd=PORT_DIR,
                env=env if env is not None else os.environ.copy(),
                timeout=timeout,
                stdout=log,
                stderr=subprocess.STDOUT,
            )
            return result.returncode
        except subprocess.TimeoutExpired:
            log.write(f"<timeout after {timeout}s>\n")
            return None
        except OSError as exc:
            log.write(f"<failed to start: {exc}>\n")
            return None


def run_capture(argv, log_name: str, timeout: int):
    """Run a command capturing stdout+stderr; the combined output is also
    appended to test-logs/<log_name>. Returns (timed_out, output)."""
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    try:
        result = subprocess.run(
            [str(a) for a in argv],
            cwd=PORT_DIR,
            capture_output=True,
            timeout=timeout,
        )
        output = (result.stdout + result.stderr).decode("utf-8", errors="replace")
        timed_out = False
    except subprocess.TimeoutExpired as exc:
        parts = []
        for stream in (exc.stdout, exc.stderr):
            if stream:
                parts.append(stream.decode("utf-8", errors="replace"))
        output = "".join(parts)
        timed_out = True
    with open(LOG_DIR / log_name, "a", encoding="utf-8", errors="replace") as log:
        log.write(f"\n$ {' '.join(str(a) for a in argv)}\n{output}")
    return timed_out, output


def log_contains(log_name: str, text: str) -> bool:
    log_path = LOG_DIR / log_name
    if not log_path.exists():
        return False
    return text in log_path.read_text(encoding="utf-8", errors="replace")
