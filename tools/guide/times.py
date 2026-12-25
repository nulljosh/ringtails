#!/usr/bin/env python3
"""Measures each recorded line for the film: how long its shot runs, when each caption shows, how loud the voice is and when.
Writes tools/guide/times.json, which godot/src/guide.gd reads. uv run --with numpy tools/guide/times.py"""
import json, re, subprocess
from pathlib import Path
import numpy as np

here = Path(__file__).parent
RATE, FPS, WAIT = 48000, 30, .1
AFTER = {"cold": .5, "pies": .9, "pickles": .7, "lights": .7, "boom": 1.0, "mine": .3, "win": 1.6, "bye": 3.0}


def phrases(text):
    """The words as they go on screen: tags out, cut at the stops, and never longer than one line."""
    lines = []
    for p in (p.strip() for p in re.split(r"(?<=[.!?,])\s+", re.sub(r"\[[^\]]*\]\s*", "", text)) if p.strip()):
        if lines and len(lines[-1]) + len(p) < 25 and lines[-1][-1] == ",":
            lines[-1] += " " + p
            continue
        words, n = p.split(), -(-len(p) // 30)
        while words:  # long ones break into even pieces
            want, piece = len(" ".join(words)) / max(1, n), words.pop(0)
            while words and len(piece) + 1 + len(words[0]) <= max(want + 3, 12):
                piece += " " + words.pop(0)
            lines.append(piece)
            n -= 1
    return lines


def timed(lines, clip):
    """Spreads the phrases over the clip by length, then moves each cut to the nearest breath."""
    hop = RATE // 100
    loud = np.sqrt((clip[: len(clip) // hop * hop].reshape(-1, hop) ** 2).mean(1))
    on = loud > max(.012, loud.max() * .06)
    first, last = np.argmax(on) / 100, (len(on) - np.argmax(on[::-1])) / 100
    talk = np.cumsum(on) / max(1, on.sum())
    size = np.cumsum([0] + [len(x) + 2 for x in lines]) / sum(len(x) + 2 for x in lines)
    breaths, start = [], None
    for i, live in enumerate(on):
        if not live and start is None:
            start = i
        if live and start is not None:
            if i - start >= 9 and start / 100 > first:
                breaths.append(((start + i) / 200, i / 100))
            start = None
    cuts = [first]
    for s in size[1:-1]:
        t = np.searchsorted(talk, s) / 100
        near = [b for b in breaths if abs(b[0] - t) < .7 and b[1] > cuts[-1] + .25]
        cuts.append(min(near, key=lambda b: abs(b[0] - t))[1] if near else max(t, cuts[-1] + .25))
    return [[round(cuts[i] + WAIT, 2), round((cuts[i + 1] if i + 1 < len(cuts) else last + .25) + WAIT, 2), x] for i, x in enumerate(lines)], loud


out = {}
for line in json.loads((here / "script.json").read_text()):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", here / "voice" / (line["id"] + ".mp3"), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    clip = np.frombuffer(raw, np.float32)
    says, loud = timed(phrases(line["say"]), clip)
    live = clip[np.abs(clip) > .02]
    gain = -17.5 + line.get("gain", 0) - 20 * np.log10(max(1e-4, np.sqrt((live ** 2).mean())))
    frames = [round(float(loud[int(i * 100 / FPS):int(i * 100 / FPS) + 4].max() / loud.max()), 2) for i in range(int(len(loud) * FPS / 100))]
    secs = round(len(clip) / RATE + WAIT + AFTER.get(line["id"], .4), 2)
    out[line["id"]] = {"secs": secs, "gain": round(float(gain), 1), "mood": line["mood"], "moods": line.get("moods", []), "says": says, "loud": frames}
    print(line["id"], secs, " | ".join(f"{a} {x}" for a, _, x in says))
(here / "times.json").write_text(json.dumps(out) + "\n")
print("total", round(sum(x["secs"] for x in out.values()), 1), "seconds")
