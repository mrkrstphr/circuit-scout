#!/usr/bin/env python3
"""Run Godot checks, treating logged engine errors as failures even on exit 0."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--godot", default=shutil.which("godot") or shutil.which("godot4"))
parser.add_argument("--ui", action="store_true", help="Run native rendered UI tests as well")
args = parser.parse_args()
if not args.godot:
    parser.error("Provide --godot /absolute/path/to/godot")

project = Path(__file__).resolve().parents[1]
godot = str(Path(args.godot).resolve())
base = [godot, "--path", str(project)]
commands = [
    ("Import", base + ["--headless", "--editor", "--import", "--quit"]),
    ("Rules and campaign", base + ["--headless", "--script", "res://tests/rules_test.gd"]),
]
if args.ui:
    ui = base + ["--audio-driver", "Dummy", "--script", "res://tests/ui_test.gd"]
    if sys.platform.startswith("linux"):
        xvfb = shutil.which("xvfb-run")
        if not xvfb:
            parser.error("--ui on Linux requires xvfb-run")
        ui = [xvfb, "-a"] + ui
    commands.append(("Rendered UI", ui))

for name, command in commands:
    print(f"\n== {name} ==", flush=True)
    try:
        result = subprocess.run(command, cwd=project, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=120)
    except (OSError, subprocess.TimeoutExpired) as exc:
        raise SystemExit(f"{name} could not finish: {exc}") from exc
    print(result.stdout, end="", flush=True)
    if result.returncode or re.search(r"(?m)^(?:SCRIPT ERROR:|ERROR:|FAIL:)", result.stdout):
        raise SystemExit(f"{name} failed (exit {result.returncode})")
print("\nAll requested checks passed.")
if not args.ui:
    print("Rendered UI checks skipped. Add --ui to run them.")
