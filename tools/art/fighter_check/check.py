"""Fighter check: one fighter's move data measured against another fighter (docs/pipeline/NEW_FIGHTER.md).

    python tools/art/fighter_check/check.py ronin gladiator            the whole report
    python tools/art/fighter_check/check.py ronin gladiator --only ko  one part: file reach ko hit shield basics matches
    python tools/art/fighter_check/check.py ronin gladiator --out docs/fighters/ronin_check.md

Each name is a file in content/fighters/. It copies the game's rules (core/, the CPU, content/) into a scratch
folder, runs check.gd there with Godot, and prints its markdown report. Exit code 0 = no check failed.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
GODOT = Path(os.environ.get("GODOT") or Path(os.environ.get("LOCALAPPDATA", "")) / "Microsoft/WinGet/Packages"
             / "GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe")
COPY = ["core", "content", "addons/gut", "view/bot.gd", "tests/core/test_content.gd", "art/anims/timings.json"]

# shortcut: the game's Sim reads one move file and one weight for every player, so the scratch copy gets these
# three edits. Each must match exactly once or the run stops. Drop them, and the scratch copy, once core/ reads
# each fighter's own data (docs/pipeline/multi_fighter_proposal.md).
PATCHES = [
    ("core/sim.gd", "var mv: Moves.Move = moves.get_move(f.move)\n", "var mv: Moves.Move = f._moves.get_move(f.move)\n"),
    ("core/sim.gd", "var mv: Moves.Move = moves.get_move(f.move) if f.attacking() else null",
     "var mv: Moves.Move = f._moves.get_move(f.move) if f.attacking() else null"),
    ("core/sim.gd", "Combat.rage(r.a_percent), tuning)", "Combat.rage(r.a_percent), target._t)"),
]


def scratch() -> Path:
    """A fresh copy of the rules, patched; the Godot import cache beside it is kept between runs."""
    out = Path(tempfile.gettempdir()) / "relic_fighter_check"
    for name in COPY + ["check.gd"]:
        target = out / name
        if target.is_dir():
            shutil.rmtree(target)
        elif target.exists():
            target.unlink()
    for name in COPY:
        src, target = ROOT / name, out / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if src.is_dir():
            shutil.copytree(src, target, ignore=shutil.ignore_patterns("*.uid", "*.import"))
        else:
            shutil.copy2(src, target)
    shutil.copy2(HERE / "check.gd", out / "check.gd")
    (out / "project.godot").write_text('config_version=5\n\n[application]\n\nconfig/name="fighter_check"\n', "utf-8")
    for path, old, new in PATCHES:
        text = (out / path).read_text("utf-8")
        if text.count(new) == 1 and old not in text:
            continue  # core/ already does this
        assert text.count(old) == 1, f"{path}: expected exactly one {old!r} (found {text.count(old)}); see PATCHES"
        (out / path).write_text(text.replace(old, new), "utf-8", newline="\n")
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("fighter")
    ap.add_argument("opponent")
    ap.add_argument("--matches", type=int, default=40, help="CPU matches per row (0 = none)")
    ap.add_argument("--only", default="", help="file, reach, ko, hit, shield, basics or matches")
    ap.add_argument("--out", help="also write the report to this file")
    args = ap.parse_args()
    assert GODOT.exists(), f"Godot was not found at {GODOT}; set the GODOT environment variable"
    out = scratch()
    subprocess.run([str(GODOT), "--headless", "--path", str(out), "--import"], capture_output=True, timeout=600)
    cmd = [str(GODOT), "--headless", "--path", str(out), "-s", "res://check.gd", "--", args.fighter, args.opponent,
           f"matches={args.matches}"] + ([f"only={args.only}"] if args.only else [])
    run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=3600)
    report = run.stdout[run.stdout.find("# "):] if "# " in run.stdout else run.stdout
    errors = [line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line or "SCRIPT" in line]
    print(report)
    if errors:
        print("Godot reported:\n" + "\n".join(errors[:40]), file=sys.stderr)
    if args.out:
        Path(args.out).write_text(report, "utf-8", newline="\n")
    return run.returncode or (1 if errors else 0)


if __name__ == "__main__":
    sys.exit(main())
