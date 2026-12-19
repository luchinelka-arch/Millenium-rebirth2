#!/usr/bin/env python3
"""Run three complete solo attempts and one synchronized two-client co-op attempt."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOG_DIR = ROOT / "full-playthrough-logs"
TIMEOUT_SECONDS = 6600


def isolated_env(home: Path, profile_key: str, profile_value: str) -> dict[str, str]:
    home.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update(
        {
            "HOME": str(home),
            "APPDATA": str(home),
            "LOCALAPPDATA": str(home),
            "GODOT_SILENCE_ROOT_WARNING": "1",
            profile_key: profile_value,
        }
    )
    for key in ("DATA", "CONFIG", "CACHE", "STATE"):
        path = home / ("xdg-" + key.lower())
        path.mkdir(parents=True, exist_ok=True)
        env["XDG_" + key + "_HOME"] = str(path)
    return env


def tail(path: Path, limit: int = 7000) -> str:
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
        return text[-limit:]
    except OSError as exc:
        return f"<cannot read log: {exc}>"


def run_solo(executable: Path) -> bool:
    log_path = LOG_DIR / "solo-three-runs.log"
    home = LOG_DIR / "isolated-solo-home"
    env = isolated_env(home, "FULL_RUN_TEST_PROFILE", "isolated")
    command = [
        str(executable),
        "--headless",
        "--path",
        str(ROOT / "game"),
        "--script",
        "res://tools/tests/full_playthrough_qa.gd",
    ]
    print("Starting three complete solo runs with isolated user data.", flush=True)
    try:
        with log_path.open("w", encoding="utf-8") as log:
            completed = subprocess.run(
                command,
                cwd=ROOT,
                env=env,
                stdout=log,
                stderr=subprocess.STDOUT,
                timeout=TIMEOUT_SECONDS,
                check=False,
            )
    except subprocess.TimeoutExpired:
        print(f"Solo playthroughs exceeded {TIMEOUT_SECONDS}s.", flush=True)
        print(tail(log_path), flush=True)
        return False

    output = tail(log_path)
    print(output, flush=True)
    passed = "FULL_RUN_SUMMARY passed=3 failed=0" in log_path.read_text(
        encoding="utf-8", errors="replace"
    )
    return completed.returncode == 0 and passed


def run_duo(executable: Path) -> bool:
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="runi-full-duo-", dir=LOG_DIR) as tmp:
        work = Path(tmp).resolve()
        jobs: list[tuple[subprocess.Popen[bytes], Path, str]] = []
        for role in ("host", "guest"):
            home = work / role / "home"
            env = isolated_env(home, "DUO_FULL_TEST_PROFILE", "isolated")
            log_path = LOG_DIR / f"duo-full-{role}.log"
            command = [
                str(executable),
                "--headless",
                "--path",
                str(ROOT / "game"),
                "--script",
                "res://tools/tests/duo_full_playthrough_qa.gd",
                "--",
                role,
                str(work),
            ]
            stream = log_path.open("wb")
            process = subprocess.Popen(
                command,
                cwd=ROOT,
                env=env,
                stdout=stream,
                stderr=subprocess.STDOUT,
            )
            jobs.append((process, log_path, role))
            # Keep the stream handle on the process until the child exits.
            setattr(process, "_qa_log_stream", stream)

        print("Started host and guest Godot clients for one full co-op run.", flush=True)
        deadline = time.monotonic() + TIMEOUT_SECONDS
        failed_role = ""
        try:
            while time.monotonic() < deadline:
                running = [item for item in jobs if item[0].poll() is None]
                failed = [item for item in jobs if item[0].poll() not in (None, 0)]
                if failed:
                    failed_role = failed[0][2]
                    for process, _, _ in jobs:
                        if process.poll() is None:
                            process.terminate()
                    break
                if not running:
                    break
                time.sleep(0.5)
            else:
                print(f"Co-op playthrough exceeded {TIMEOUT_SECONDS}s.", flush=True)
                for process, _, _ in jobs:
                    if process.poll() is None:
                        process.terminate()
        finally:
            for process, _, _ in jobs:
                if process.poll() is None:
                    try:
                        process.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()
                stream = getattr(process, "_qa_log_stream", None)
                if stream is not None:
                    stream.close()

        all_passed = not failed_role
        for process, log_path, role in jobs:
            output = tail(log_path)
            print(f"--- {role} log ---\n{output}", flush=True)
            text = log_path.read_text(encoding="utf-8", errors="replace")
            marker = f"DUO_FULL_RUN_PASS role={role}"
            if process.returncode != 0 or marker not in text:
                all_passed = False
        return all_passed


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: python3 tools/full_playthrough_qa.py /path/to/Godot", file=sys.stderr)
        return 2

    executable = Path(sys.argv[1]).resolve()
    if not executable.is_file():
        print(f"Godot executable does not exist: {executable}", file=sys.stderr)
        return 2

    if LOG_DIR.exists():
        shutil.rmtree(LOG_DIR)
    LOG_DIR.mkdir(parents=True)

    solo_ok = run_solo(executable)
    duo_ok = run_duo(executable)
    print(
        "FULL_PLAYTHROUGH_QA_SUMMARY "
        f"solo_three={'PASS' if solo_ok else 'FAIL'} "
        f"coop_one={'PASS' if duo_ok else 'FAIL'}",
        flush=True,
    )
    return 0 if solo_ok and duo_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
