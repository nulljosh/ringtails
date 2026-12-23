#!/usr/bin/env python3
"""Makes every sound and both tunes from scratch. Needs ffmpeg. Run: python3 tools/audio.py"""
import array, math, os, random, subprocess, sys, tempfile
R = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
random.seed(3)
sin, pi = math.sin, math.pi

def save(name, s):
    top = max(1e-6, max(abs(x) for x in s)); a = array.array("h", (int(max(-1, min(1, x / top * 0.85)) * 32767) for x in s))
    raw = os.path.join(tempfile.gettempdir(), "ringtails.raw")
    with open(raw, "wb") as f: a.tofile(f)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", raw, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(raw); print(name, round(len(s) / R, 2), "s")

def tone(secs, f0, f1=None, decay=6.0, harm=(1,), noise=0.0, attack=0.004):
    f1 = f1 or f0; n = int(secs * R); p = 0.0; out = []; low = 0.0
    for i in range(n):
        t = i / R; u = i / n; p += 2 * pi * f0 * (f1 / f0) ** u / R
        v = sum(a * sin(p * (k + 1)) for k, a in enumerate(harm))
        if noise: low += (random.uniform(-1, 1) - low) * 0.5; v = v * (1 - noise) + low * 2 * noise
        out.append(v * math.exp(-decay * t) * min(1, t / attack) * min(1, (n - i) / 200))
    return out
def mix(*parts):
    out = [0.0] * max(int(at * R) + len(s) for at, s in parts)
    for at, s in parts:
        o = int(at * R)
        for i, x in enumerate(s): out[o + i] += x
    return out

save("jump", tone(0.2, 260, 640, 9, (1, 0.3)))
save("whoosh", tone(0.26, 700, 200, 9, (0.2,), 0.95, 0.05))
save("bonk", mix((0, tone(0.22, 330, 120, 16, (1, 0.5, 0.2))), (0, tone(0.08, 900, 500, 40, (1,), 0.6))))
save("out", tone(0.75, 900, 130, 2.2, (1, 0.35, 0.15)))
save("pop", tone(0.1, 420, 980, 22, (1, 0.2)))
save("ding", mix((0, tone(0.5, 1175, decay=8, harm=(1, 0.3, 0.12))), (0.07, tone(0.6, 1568, decay=7, harm=(1, 0.3, 0.12)))))
save("tick", tone(0.06, 1500, 1100, 60, (1, 0.4)))
save("boom", mix((0, tone(1.0, 120, 34, 4, (1, 0.5), 0.35)), (0, tone(0.5, 400, 60, 9, (0.3,), 0.95))))
save("splat", mix((0, tone(0.35, 300, 70, 11, (1, 0.4), 0.7)), (0.06, tone(0.2, 700, 200, 18, (1,), 0.5))))
save("creak", mix(*[(i * 0.035, tone(0.04, 230 + i * 14, 260 + i * 14, 40, (1, 0.8, 0.6, 0.5))) for i in range(12)]))
save("alarm", mix(*[(i * 0.09, tone(0.085, 880 if i % 2 else 660, decay=3, harm=(1, 0, 0.33, 0, 0.2))) for i in range(6)]))
save("crack", mix((0, tone(0.07, 1800, 600, 40, (1,), 0.9)), (0.05, tone(0.12, 700, 250, 28, (1,), 0.8))))
save("squeak", mix((0, tone(0.12, 900, 1900, 8, (1, 0.5))), (0.13, tone(0.15, 1700, 1000, 9, (1, 0.5)))))
save("count", tone(0.22, 523, decay=10, harm=(1, 0.5, 0.3)))
save("go", mix(*[(0, tone(0.6, f, decay=4, harm=(1, 0.5, 0.3))) for f in (523, 659, 784, 1046)]))
save("win", mix(*[(at, tone(d, f, decay=3, harm=(1, 0.5, 0.33, 0.2))) for at, d, f in [(0, .2, 523), (.13, .2, 659), (.26, .2, 784), (.39, .9, 1046), (.39, .9, 784), (.39, .9, 659), (.65, .8, 1318)]]))

def hz(n): return 440 * 2 ** ((n - 69) / 12)
def song(name, bpm, chords, tune, swing):
    beat = 60 / bpm; total = int(len(chords) * 4 * beat * R); buf = [0.0] * total; cache = {}
    def put(b, key, vol, make):
        half = b * 2 % 1 == 0 and b % 1 != 0
        o = int((b + (swing if half else 0)) * beat * R); s = cache.get(key) or cache.setdefault(key, make())
        for i, x in enumerate(s): buf[(o + i) % total] += x * vol  # tails wrap round, so the loop has no seam
    def pluck(n): return tone(0.28, hz(n), decay=13, harm=(1, 0.45, 0.25, 0.1))
    def reed(n, d): return tone(d, hz(n), decay=2.2, harm=(1, 0.05, 0.5, 0.03, 0.22, 0, 0.1), attack=0.02)
    for bar, (root, kind) in enumerate(chords):
        b = bar * 4; third = 3 if kind == "m" else 4
        for k, step in enumerate([0, third, 7, 9 if kind == "m" else 10]): put(b + k, ("b", root + step), 0.95, lambda n=root + step: tone(0.42, hz(n), decay=5, harm=(1, 0.6, 0.25, 0.1)))
        for k in range(4):
            for n in (12, 12 + third, 19, 22): put(b + k + 0.5, ("p", root + n + 12), 0.17, lambda n=root + n + 12: pluck(n))
            put(b + k, "hat", 0.13, lambda: tone(0.05, 6000, decay=70, harm=(0.1,), noise=0.98)); put(b + k + 0.5, "hat2", 0.2, lambda: tone(0.08, 7000, decay=40, harm=(0.1,), noise=0.98))
            if k % 2 == 0: put(b + k, "kick", 0.95, lambda: tone(0.22, 130, 42, 13, (1,)))
            else: put(b + k, "snap", 0.42, lambda: mix((0, tone(0.13, 1200, 700, 26, (0.4,), 0.9)), (0.012, tone(0.1, 1500, 900, 32, (0.4,), 0.9))))
        if bar % 4 == 3: 
            for k in (3.0, 3.25, 3.5, 3.75): put(b + k, "snap", 0.3, lambda: tone(0.1, 1200, decay=30, noise=0.9))
    for b, n, d in tune: put(b, ("r", n, d), 0.42, lambda n=n, d=d: reed(n, d * beat * 0.95))
    save(name, buf)
def line(start, notes):
    out = []; b = start
    for n, d in notes:
        if n: out.append((b, n, d))
        b += d
    return out
D, G, A, Bb, C, F = 38, 43, 45, 46, 36, 41
sly = [(74, .5), (0, .5), (74, .5), (77, .5), (76, .5), (74, .5), (69, 1), (0, .5), (70, .5), (69, .5), (67, .5), (65, .5), (67, .5), (69, 1)]
answer = [(0, .5), (62, .5), (65, .5), (69, .5), (74, 1), (72, .5), (70, .5), (69, .5), (67, .5), (65, .5), (64, .5), (62, 1.5), (0, .5)]
high = [(81, .5), (0, .5), (81, .5), (79, .5), (77, 1), (74, 1), (77, .5), (76, .5), (74, .5), (73, .5), (74, 1.5), (0, .5)]
song("music_lounge", 126, [(D, "m"), (D, "m"), (G, "m"), (A, "7"), (D, "m"), (Bb, "7"), (A, "7"), (D, "m"), (G, "m"), (G, "m"), (D, "m"), (D, "m"), (Bb, "7"), (A, "7"), (D, "m"), (A, "7")],
     line(0, sly) + line(8, answer) + line(16, sly) + line(24, high) + line(40, answer) + line(48, high) + line(56, sly), 0.14)
run = [(74, .5), (77, .5), (81, .5), (77, .5), (74, .5), (77, .5), (81, 1), (79, .5), (77, .5), (76, .5), (74, .5), (76, .5), (73, .5), (69, 1)]
stab = [(86, .5), (0, .5), (86, .5), (0, .5), (84, .5), (82, .5), (81, 1), (82, .5), (81, .5), (79, .5), (77, .5), (76, 1), (81, 1)]
song("music_game", 164, [(D, "m"), (A, "7"), (Bb, "7"), (A, "7"), (D, "m"), (C, "7"), (F, "7"), (A, "7"), (G, "m"), (D, "m"), (G, "m"), (A, "7"), (D, "m"), (Bb, "7"), (A, "7"), (D, "m")],
     line(0, run) + line(8, stab) + line(16, run) + line(24, run) + line(32, stab) + line(40, answer) + line(48, run) + line(56, high), 0.06)
