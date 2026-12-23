#!/usr/bin/env python3
"""Makes every sound and both tunes from scratch. Needs ffmpeg. Run: python3 tools/audio.py"""
import array, math, os, random, subprocess, sys, tempfile
R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
random.seed(3)
sin, pi = math.sin, math.pi

def save(name, s, right=None): # give it a right side too and it comes out in stereo
    top = max(1e-6, max(abs(x) for x in s), max(abs(x) for x in right) if right else 0)
    if right: s = [x for both in zip(s, right) for x in both]
    a = array.array("h", (int(max(-1, min(1, x / top * 0.85)) * 32767) for x in s))
    raw = os.path.join(tempfile.gettempdir(), "ringtails.raw")
    with open(raw, "wb") as f: a.tofile(f)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(R), "-ac", "2" if right else "1", "-i", raw, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(raw); print(name, round(len(s) / R / (2 if right else 1), 2), "s")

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

def gain(k, s): return [x * k for x in s]
def hiss(secs, f0, f1, q=3.0, decay=6.0, attack=0.004): # noise through a filter that slides from f0 to f1
    n = int(secs * R); low = band = 0.0; out = []
    for i in range(n):
        t = i / R; f = 2 * sin(pi * min(7000, f0 * (f1 / f0) ** (i / n)) / R)
        low += f * band; high = random.uniform(-1, 1) - low - band / q; band += f * high
        out.append(band * math.exp(-decay * t) * min(1, t / attack) * min(1, (n - i) / 300))
    return out
def voice(secs, pitch, mouth, decay=2.0, breath=0.05): # a little throat: buzz through three moving filters
    n = int(secs * R); p = 0.0; st = [[0.0, 0.0] for _ in range(3)]; out = []
    def at(pts, u):
        x = u * (len(pts) - 1); k = min(int(x), len(pts) - 2); return pts[k] + (pts[k + 1] - pts[k]) * (x - k)
    for i in range(n):
        u = i / n; t = i / R; p += at(pitch, u) * (1 + 0.02 * sin(2 * pi * 6.5 * t)) / R; p -= int(p)
        x = (1 - 2 * p) * 0.6 + random.uniform(-1, 1) * breath; v = 0.0
        for k in range(3):
            f = 2 * sin(pi * at([m[k] for m in mouth], u) / R); lo, bd = st[k]
            lo += f * bd; bd += f * (x - lo - bd * 0.16); st[k] = [lo, bd]; v += bd * (1, 0.7, 0.35)[k]
        out.append(v * math.exp(-decay * t) * min(1, t / 0.012) * min(1, (n - i) / (0.05 * R)))
    return out
OO, UH, AH, EE = (320, 800, 2300), (600, 1150, 2500), (820, 1300, 2700), (330, 2300, 3100)
def room(s, wet=0.22, long=0.6, seed=0): # a small living room
    n = len(s) + int(long * 0.7 * R); dry = s + [0.0] * (n - len(s)); sumd = [0.0] * n
    for ms in (29.7, 37.1, 41.1, 43.7):
        d = int((ms + seed) * R / 1000); g = 10 ** (-3 * ms / 1000 / long); buf = [0.0] * d; k = 0; soft = 0.0
        for i in range(n):
            y = buf[k]; soft += (y - soft) * 0.45; buf[k] = dry[i] + soft * g; sumd[i] += y; k = k + 1 if k + 1 < d else 0
    return [a + b * wet for a, b in zip(dry, sumd)]
def boing(f, secs=0.4): # a ruler on a desk
    n = int(secs * R); p = 0.0; out = []
    for i in range(n):
        t = i / R; p += 2 * pi * f * (1 + 0.35 * sin(2 * pi * (26 - 22 * t) * t) * math.exp(-5 * t)) / R
        out.append((sin(p) + 0.35 * sin(2 * p) + 0.15 * sin(3 * p)) * math.exp(-9 * t) * min(1, t / 0.003))
    return out
def bonk(f): # hollow head, soft paw, a bit of spring
    return room(mix((0, tone(0.18, f, f * 0.55, 20, (1, 0.5, 0.25, 0.1))), (0, gain(0.9, tone(0.16, 120, 48, 16, (1, 0.2)))), (0, gain(0.5, hiss(0.03, 3200, 1500, 2, 60, 0.001))), (0.03, gain(0.3, boing(f * 0.8, 0.3)))), 0.16, 0.35)
def drip(at, f): return (at, gain(0.35, tone(0.07, f, f * 2.4, 34, (1, 0.2))))

save("jump", mix((0, gain(0.8, tone(0.17, 240, 620, 11, (1, 0.35, 0.1)))), (0, gain(0.25, hiss(0.12, 700, 2200, 2, 18)))))
save("whoosh", room(hiss(0.32, 500, 2600, 2.2, 7, 0.07), 0.1, 0.3))
for name, f in (("bonk", 340), ("bonk2", 285), ("bonk3", 410)): save(name, bonk(f))
save("oof", voice(0.3, [300, 250, 170], [OO, UH, OO], 4, 0.12))
save("yip", mix((0, voice(0.16, [420, 760, 700], [UH, EE, EE], 3)), (0.17, voice(0.2, [520, 900, 560], [UH, EE, UH], 4))))
save("out", room(mix((0, voice(0.85, [560, 640, 420, 190], [AH, AH, OO, OO], 1.2)), (0, gain(0.25, tone(0.85, 1100, 160, 1.6, (1, 0.2))))), 0.25, 0.6))
save("pop", mix((0, tone(0.09, 380, 1150, 26, (1, 0.25))), (0, gain(0.4, hiss(0.02, 2500, 4000, 2, 80, 0.001)))))
save("ding", room(mix(*[(at, tone(0.6, f, decay=d, harm=(1, 0, 0.3, 0, 0.12))) for at, f, d in ((0, 1175, 9), (0.075, 1568, 7), (0.075, 3136, 14))]), 0.2, 0.5))
save("tick", mix((0, tone(0.035, 2100, 1700, 90, (1, 0.4))), (0, gain(0.6, hiss(0.02, 4000, 3000, 4, 120, 0.001)))))
save("boom", room(mix((0, gain(1.3, tone(1.1, 110, 30, 3.6, (1, 0.35)))), (0, gain(0.9, hiss(0.9, 2600, 120, 1.2, 5, 0.001))), *[(0.12 + i * 0.045 + random.random() * 0.03, gain(0.22, hiss(0.05, 1500 + random.random() * 2500, 900, 5, 50, 0.001))) for i in range(12)]), 0.28, 0.9))
save("splat", room(mix((0, gain(0.9, hiss(0.24, 2400, 260, 3, 13, 0.001))), (0, gain(0.8, tone(0.18, 210, 60, 16, (1, 0.4)))), (0.05, gain(0.5, hiss(0.2, 900, 350, 6, 14))), drip(0.16, 480), drip(0.23, 620), drip(0.33, 410)), 0.14, 0.35))
save("fizz", mix((0, [x * (0.25 + 0.75 * i / (1.1 * R)) for i, x in enumerate(hiss(1.1, 2600, 6500, 1.6, 0, 0.03))]), *[(random.random() * 1.0, gain(0.2, tone(0.04, 900 + random.random() * 1500, 2600, 50))) for _ in range(40)], (0, gain(0.5, tone(0.05, 1800, 700, 60, (1, 0.6), 0.5)))))
save("step", mix((0, tone(0.05, 170, 90, 60, (1, 0.3))), (0, gain(0.5, hiss(0.035, 900, 500, 2, 70, 0.001)))))
save("creak", room(mix(*[(i * 0.03 + 0.0006 * i * i, tone(0.035, 210 + i * 17, 250 + i * 17, 45, (1, 0.8, 0.7, 0.5, 0.3), 0.1)) for i in range(15)]), 0.2, 0.5))
save("alarm", room(mix(*[(i * 0.045, tone(0.05, 1950 if i % 2 else 1650, decay=16, harm=(1, 0.2, 0.5, 0.1, 0.25))) for i in range(13)]), 0.14, 0.4))
save("crack", mix((0, hiss(0.05, 4200, 1500, 3, 45, 0.001)), (0.03, gain(0.8, hiss(0.07, 1800, 700, 4, 35, 0.001))), (0.02, tone(0.12, 420, 130, 28, (1, 0.5), 0.3)), (0.1, gain(0.4, hiss(0.06, 2600, 900, 4, 50, 0.001)))))
save("squeak", mix((0, tone(0.11, 850, 1900, 7, (1, 0.45, 0.2))), (0.12, tone(0.16, 1750, 950, 9, (1, 0.45, 0.2)))))
save("count", room(mix((0, tone(0.2, 523, decay=13, harm=(1, 0.5, 0.3))), (0, gain(0.6, tone(0.1, 180, 90, 28)))), 0.2, 0.4))
def brass(f, d): # three horns, none quite in tune, opening up as they blow
    n = int(d * R); out = [0.0] * n
    for off in (0.996, 1.0, 1.005):
        for k in range(1, 9):
            w = 2 * pi * f * off * k / R; bite = 26 / k
            for i in range(n): out[i] += sin(w * i) / k * (1 - math.exp(-bite * i / R)) 
    return [x * min(1, i / (0.012 * R)) * min(1, (n - i) / (0.06 * R)) * (0.55 + 0.45 * math.exp(-5 * i / R)) for i, x in enumerate(out)]
def crash(d=1.2): return gain(0.6, hiss(d, 6500, 4200, 0.8, 4, 0.001))
save("go", room(mix(*[(0, brass(f, 0.5)) for f in (294, 370, 440, 587)], (0, crash(0.8)), (0, tone(0.25, 130, 45, 12))), 0.2, 0.6))
save("win", room(mix(*[(at, brass(f, d)) for at, d, fs in [(0, .14, (294, 370)), (.15, .14, (370, 440)), (.3, .14, (440, 587)), (.45, .22, (587, 740)), (.75, .75, (294, 440, 587, 740, 880))] for f in fs], (0.75, crash()), (0.75, tone(0.3, 130, 45, 10))), 0.24, 0.8))
crowd = []
for i in range(11):
    f = random.uniform(230, 520); crowd.append((random.random() * 0.14, voice(random.uniform(0.9, 1.4), [f * 0.8, f * 1.25, f * 1.2, f * 0.85], [UH, AH, AH, EE], 0.7, 0.1)))
crowd += [(0.1 + random.random() * 1.35, gain(0.9, hiss(0.03, random.uniform(1100, 2400), 900, 3, 70, 0.001))) for _ in range(75)]
save("cheer", room(mix(*crowd), 0.25, 0.7))

def hz(n): return 440 * 2 ** ((n - 69) / 12)
def song(name, bpm, chords, tune, swing, band): # band: the bars where the horns join in
    beat = 60 / bpm; total = int(len(chords) * 4 * beat * R); L = [0.0] * total; Rt = [0.0] * total; cache = {}
    def put(b, key, vol, make, pan=0.0):
        half = b * 2 % 1 == 0 and b % 1 != 0
        o = int((b + (swing if half else 0)) * beat * R); s = cache.get(key) or cache.setdefault(key, make())
        l = vol * (1 - max(0, pan)); r = vol * (1 + min(0, pan))
        for i, x in enumerate(s): k = (o + i) % total; L[k] += x * l; Rt[k] += x * r  # tails wrap round, so the loop has no seam
    def pluck(n): return mix((0, tone(0.3, hz(n), decay=14, harm=(1, 0.45, 0.3, 0.15, 0.08))), (0, gain(0.15, hiss(0.015, 3500, 2500, 2, 120, 0.001))))
    def bass(n): return mix((0, tone(0.46, hz(n) * 0.985, hz(n), 4.5, (1, 0.7, 0.35, 0.18, 0.08))), (0, gain(0.35, hiss(0.03, 1400, 500, 2, 80, 0.001))))
    def reed(n, d): # clarinet, with breath and a wobble once it settles
        m = int(d * R); p = 0.0; out = []; low = 0.0
        for i in range(m):
            t = i / R; p += 2 * pi * hz(n) * (1 - 0.03 * math.exp(-45 * t)) * (1 + 0.006 * sin(2 * pi * 5.6 * t) * min(1, t * 4)) / R; low += (random.uniform(-1, 1) - low) * 0.3
            out.append((sin(p) + 0.06 * sin(2 * p) + 0.42 * sin(3 * p) + 0.2 * sin(5 * p) + 0.09 * sin(7 * p) + low * 0.09) * min(1, t / 0.018) * min(1, (m - i) / (0.03 * R)) * math.exp(-1.3 * t))
        return out
    snap = lambda: mix((0, hiss(0.12, 1500, 1100, 3, 28, 0.001)), (0.011, hiss(0.1, 1900, 1300, 3, 32, 0.001)))
    for bar, (root, kind) in enumerate(chords):
        b = bar * 4; third = 3 if kind == "m" else 4
        for k, step in enumerate([0, third, 7, 9 if kind == "m" else 10]): put(b + k, ("b", root + step), 0.8, lambda n=root + step: bass(n))
        for k in range(4):
            for j, n in enumerate((12, 12 + third, 19, 22)): put(b + k + 0.5, ("p", root + n + 12), 0.16, lambda n=root + n + 12: pluck(n), -0.55 + j * 0.1)
            put(b + k, "ride", 0.16, lambda: hiss(0.22, 6800, 6200, 3, 16, 0.001), 0.5)
            if k % 2: put(b + k + 0.5, "ride2", 0.1, lambda: hiss(0.12, 6900, 6500, 3, 28, 0.001), 0.5)
            if k % 2 == 0: put(b + k, "kick", 0.85, lambda: tone(0.22, 135, 44, 14, (1, 0.15)))
            else: put(b + k, "snap", 0.5, snap, 0.15)
        if bar % 4 == 3:
            for i, k in enumerate((3.0, 3.25, 3.5, 3.75)): put(b + k, "tom%d" % i, 0.42, lambda i=i: tone(0.16, 260 - i * 38, 120 - i * 14, 18, (1, 0.3), 0.15), -0.5 + i * 0.33)
        if bar % 8 == 0: put(b, "crash", 0.16, crash, -0.4)
        if bar in band:
            for k in ((0, 1.5) if bar % 2 == 0 else (0.5, 2.5)):
                for j, n in enumerate((24, 24 + third, 31, 36)): put(b + k, ("h", root + n), 0.075, lambda n=root + n: brass(hz(n), 0.16), 0.45 - j * 0.12)
    for b, n, d in tune: put(b, ("r", n, d), 0.36, lambda n=n, d=d: reed(n, d * beat * 0.95), -0.1)
    def wrap(s, seed): # the room's tail goes back to the start, for the same reason
        out = room(s, 0.07, 0.5, seed)
        for i, x in enumerate(out[total:]): out[i] += x
        return out[:total]
    save(name, wrap(L, 0), wrap(Rt, 1.9))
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
     line(0, sly) + line(8, answer) + line(16, sly) + line(24, high) + line(40, answer) + line(48, high) + line(56, sly), 0.14, {4, 5, 6, 7, 10, 11, 14, 15})
run = [(74, .5), (77, .5), (81, .5), (77, .5), (74, .5), (77, .5), (81, 1), (79, .5), (77, .5), (76, .5), (74, .5), (76, .5), (73, .5), (69, 1)]
stab = [(86, .5), (0, .5), (86, .5), (0, .5), (84, .5), (82, .5), (81, 1), (82, .5), (81, .5), (79, .5), (77, .5), (76, 1), (81, 1)]
song("music_game", 164, [(D, "m"), (A, "7"), (Bb, "7"), (A, "7"), (D, "m"), (C, "7"), (F, "7"), (A, "7"), (G, "m"), (D, "m"), (G, "m"), (A, "7"), (D, "m"), (Bb, "7"), (A, "7"), (D, "m")],
     line(0, run) + line(8, stab) + line(16, run) + line(24, run) + line(32, stab) + line(40, answer) + line(48, run) + line(56, high), 0.06, {2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15})
