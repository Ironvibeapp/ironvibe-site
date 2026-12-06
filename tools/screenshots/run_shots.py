#!/usr/bin/env python3
"""Run the Windows shot harness once per locale.

Each run sets IV_SHOT_LANG=<lang> so the app seeds SharedPreferences from
assets/demo_backup_<lang>.json and captures only that locale's 20 shots.
"""
import os
import subprocess
import sys
import time
from pathlib import Path

EXE = Path(r"C:\Users\user\Desktop\fitnessapp\Flutter\build\windows\x64\runner\Debug\fitness_app.exe")
LANGS = ["ar", "de", "en", "es", "fr", "hi", "it", "pl", "pt", "ru", "uk", "zh"]
TIMEOUT = 600  # seconds per locale


def run_lang(lang: str) -> bool:
    env = dict(os.environ)
    env["IV_SHOT_LANG"] = lang
    proc = subprocess.Popen(
        [str(EXE)],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        env=env,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    # Give the window a moment to appear, then resize it into a phone-portrait
    # canvas (the harness waits ~5s before the first capture).
    time.sleep(3)
    subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(Path(__file__).with_name("resize_window.ps1")),
        ],
        capture_output=True,
    )
    deadline = time.time() + TIMEOUT
    done = False
    try:
        for line in proc.stdout:
            line = line.rstrip()
            low = line.lower()
            if "IRONSHOT" in line or "exception" in low or "error" in low or "failed" in low:
                print(f"  [{lang}] {line}", flush=True)
            if "IRONSHOT done" in line:
                done = True
                break
            if time.time() > deadline:
                print(f"  [{lang}] TIMEOUT", flush=True)
                break
    finally:
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
    return done


def main():
    only = sys.argv[1:] or LANGS
    for lang in only:
        print(f"=== {lang} ===", flush=True)
        ok = run_lang(lang)
        print(f"=== {lang} {'OK' if ok else 'FAILED'} ===", flush=True)


if __name__ == "__main__":
    main()
