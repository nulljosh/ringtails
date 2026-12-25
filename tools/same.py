#!/usr/bin/env python3
"""Keeps every device playing the same party. Run: python3 tools/same.py, and --write after raising PLAY in online.gd.

1. The files that decide a game may only use sums from same.gd: the built-in ones round differently on different chips.
2. If those files change what happens, PLAY has to go up, or an old app and a new one would try to play together.
"""
import hashlib, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
SRC, KEPT = ROOT / "godot/src", ROOT / "tools/play.txt"
BANNED = re.compile(r"(?<![\w.])(sin|cos|tan|asin|acos|atan|atan2|pow|exp|log|lerpf|lerp_angle|wrapf|randf_range|randfn|smoothstep|ease)\("
                    r"|\.(length|length_squared|normalized|distance_to|distance_squared_to|dot|cross|rotated|limit_length|slerp|direction_to|angle|angle_to|angle_to_point)\("
                    r"|(position|vel)\.(lerp|move_toward)\(| \*\* ")
LOOKS = ("title()", "how()", "teach()", "Kit.", "main.sound.play(", "main.hud.", "main.fx.text(")
bad, sim = 0, []
for f in [SRC / "same.gd", SRC / "critter.gd", *sorted((SRC / "games").glob("*.gd"))]:
    text = f.read_text()
    if f.name == "critter.gd": text = text[text.index("func fresh("):text.index("func animate(")]
    for n, line in enumerate(text.splitlines(), 1):
        code = line.split(" #")[0].rstrip()
        if f.name != "same.gd" and BANNED.search(re.sub(r'Same\.\w+\(', '(', code)):
            bad += 1; print(f"{f.relative_to(ROOT)}: {code.strip()[:120]}\n    use same.gd here, or phones and computers drift apart")
        if code.strip() and not code.strip().startswith("#") and not any(x in code for x in LOOKS): sim.append(code)
if bad: sys.exit(1)
play = re.search(r"const PLAY := (\d+)", (SRC / "online.gd").read_text())[1]
now = f"{play} {hashlib.sha256(chr(10).join(sim).encode()).hexdigest()[:16]}"
if "--write" in sys.argv: KEPT.write_text(now + "\n"); print("kept", now); sys.exit()
was = KEPT.read_text().strip() if KEPT.exists() else ""
if now == was: print("same rules, same number:", now); sys.exit()
print(f"The rules changed ({was} is now {now}). If an app with PLAY {play} is already out, raise PLAY in online.gd. Then: python3 tools/same.py --write"); sys.exit(1)
