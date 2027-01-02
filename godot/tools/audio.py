#!/usr/bin/env python3
"""Makes the sound effects and the animals' voices from scratch. Needs ffmpeg. Run: python3 tools/audio.py [folder]
The tunes and fanfares come from music.py."""
import array, math, os, random, subprocess, sys, tempfile
R = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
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

def wobble(s, hz, deep=0.7): # a flutter in the throat
    return [x * (1 - deep + deep * (0.5 + 0.5 * sin(2 * pi * hz * i / R))) for i, x in enumerate(s)]
def warm(s, k=1.6): return [math.tanh(x * k) for x in s] # louder without clipping
def after(*parts, gap=0.0): # one after the other
    out = []; t = 0.0
    for s in parts: out.append((t, s)); t += len(s) / R + gap
    return mix(*out)
AA, NN, ER = (700, 1750, 2600), (420, 1500, 2500), (500, 1000, 1700)

# Things that happen
save("jump", room(mix((0, gain(0.8, tone(0.19, 230, 660, 10, (1, 0.4, 0.15, 0.05)))), (0, gain(0.35, hiss(0.14, 600, 2600, 2, 16))), (0, gain(0.5, tone(0.05, 160, 90, 50)))), 0.08, 0.25))
save("land", mix((0, tone(0.09, 150, 62, 36, (1, 0.4))), (0, gain(0.45, hiss(0.06, 1000, 350, 2, 45, 0.001)))))
save("whoosh", room(mix((0, hiss(0.3, 450, 3000, 2.4, 7, 0.06)), (0.02, gain(0.4, hiss(0.24, 1400, 5200, 3, 10, 0.08)))), 0.1, 0.3))
def smack(f): # a soft paw on a hollow head: slap, knock, thump, and a spring wobbling off
    return room(warm(mix((0, gain(0.9, hiss(0.018, 5200, 2200, 1.6, 90, 0.0005))), (0.004, gain(1.1, tone(0.2, f, f * 0.52, 18, (1, 0.55, 0.3, 0.14)))), (0, gain(1.3, tone(0.2, 150, 44, 13, (1, 0.3)))), (0.05, gain(0.34, boing(f * 0.7, 0.36))))), 0.15, 0.35)
for name, f in (("bonk", 330), ("bonk2", 270), ("bonk3", 405)): save(name, smack(f))
save("out", room(mix((0, voice(0.85, [560, 640, 420, 190], [AH, AH, OO, OO], 1.2)), (0, gain(0.25, tone(0.85, 1100, 160, 1.6, (1, 0.2))))), 0.25, 0.6))
save("pop", mix((0, tone(0.1, 340, 1250, 24, (1, 0.3, 0.1))), (0, gain(0.5, hiss(0.02, 2500, 4500, 2, 80, 0.001))), (0.06, gain(0.35, tone(0.06, 900, 1900, 40)))))
save("tick", mix((0, tone(0.035, 2100, 1700, 90, (1, 0.4))), (0, gain(0.6, hiss(0.02, 4000, 3000, 4, 120, 0.001)))))
save("boom", room(mix((0, gain(1.3, tone(1.1, 110, 30, 3.6, (1, 0.35)))), (0, gain(0.9, hiss(0.9, 2600, 120, 1.2, 5, 0.001))), *[(0.12 + i * 0.045 + random.random() * 0.03, gain(0.22, hiss(0.05, 1500 + random.random() * 2500, 900, 5, 50, 0.001))) for i in range(12)]), 0.28, 0.9))
save("splat", room(warm(mix((0, gain(1.0, hiss(0.2, 3000, 240, 3, 14, 0.0008))), (0, gain(0.9, tone(0.2, 230, 52, 15, (1, 0.45)))), (0.045, gain(0.6, hiss(0.24, 1000, 300, 7, 11))), (0.09, gain(0.35, hiss(0.16, 700, 1500, 9, 14))), drip(0.17, 470), drip(0.22, 640), drip(0.29, 540), drip(0.38, 400))), 0.14, 0.35))
save("fizz", mix((0, [x * (0.25 + 0.75 * i / (1.1 * R)) for i, x in enumerate(hiss(1.1, 2600, 6500, 1.6, 0, 0.03))]), *[(random.random() * 1.0, gain(0.2, tone(0.04, 900 + random.random() * 1500, 2600, 50))) for _ in range(40)], (0, gain(0.5, tone(0.05, 1800, 700, 60, (1, 0.6), 0.5)))))
save("step", mix((0, tone(0.05, 170, 90, 60, (1, 0.3))), (0, gain(0.5, hiss(0.035, 900, 500, 2, 70, 0.001)))))
save("step2", mix((0, tone(0.05, 145, 80, 58, (1, 0.35))), (0, gain(0.45, hiss(0.04, 760, 420, 2, 64, 0.001)))))
save("creak", room(mix(*[(i * 0.03 + 0.0006 * i * i, tone(0.035, 210 + i * 17, 250 + i * 17, 45, (1, 0.8, 0.7, 0.5, 0.3), 0.1)) for i in range(15)]), 0.2, 0.5))
save("alarm", room(mix(*[(i * 0.045, tone(0.05, 1950 if i % 2 else 1650, decay=16, harm=(1, 0.2, 0.5, 0.1, 0.25))) for i in range(13)]), 0.14, 0.4))
save("crack", mix((0, hiss(0.05, 4200, 1500, 3, 45, 0.001)), (0.03, gain(0.8, hiss(0.07, 1800, 700, 4, 35, 0.001))), (0.02, tone(0.12, 420, 130, 28, (1, 0.5), 0.3)), (0.1, gain(0.4, hiss(0.06, 2600, 900, 4, 50, 0.001)))))
save("squeak", mix((0, tone(0.11, 850, 1900, 7, (1, 0.45, 0.2))), (0.12, tone(0.16, 1750, 950, 9, (1, 0.45, 0.2)))))
save("tap", mix((0, tone(0.05, 620, 480, 60, (1, 0.3))), (0, gain(0.3, hiss(0.012, 3000, 2000, 2, 150, 0.0005)))))
def crash(d=1.2): return gain(0.6, hiss(d, 6500, 4200, 0.8, 4, 0.001))
crowd = []
for i in range(11):
    f = random.uniform(230, 520); crowd.append((random.random() * 0.14, voice(random.uniform(0.9, 1.4), [f * 0.8, f * 1.25, f * 1.2, f * 0.85], [UH, AH, AH, EE], 0.7, 0.1)))
crowd += [(0.1 + random.random() * 1.35, gain(0.9, hiss(0.03, random.uniform(1100, 2400), 900, 3, 70, 0.001))) for _ in range(75)]
save("cheer", room(mix(*crowd), 0.25, 0.7))

# What each animal says when somebody shoves it
def call(name, s, wet=0.12): save("cry_" + name, room(warm(s, 1.3), wet, 0.3))
call("raccoon", after(*[voice(0.055, [520 + i * 60, 760 + i * 50, 600], [UH, EE, UH], 5, 0.1) for i in range(5)], gap=0.022))
call("penguin", wobble(voice(0.42, [250, 340, 330, 215], [OO, AH, AH, OO], 1.6, 0.12), 38, 0.45))
call("duck", after(voice(0.15, [250, 235, 190], [NN, AA, AA], 4, 0.16), voice(0.2, [245, 225, 165], [NN, AA, NN], 5, 0.18), gap=0.045), 0.08)
call("bear", wobble(mix((0, voice(0.5, [96, 120, 82, 60], [OO, AH, ER, OO], 1.8, 0.3)), (0, gain(0.5, tone(0.45, 70, 44, 5, (1, 0.6, 0.3))))), 27, 0.5))
call("cat", voice(0.52, [430, 690, 640, 390], [NN, EE, AH, OO], 1.5, 0.05), 0.16)
call("fox", after(voice(0.13, [640, 1050, 720], [UH, EE, AA], 5, 0.14), voice(0.17, [600, 940, 480], [UH, AA, UH], 5, 0.16), gap=0.05))
call("frog", after(wobble(voice(0.16, [150, 165], [OO, ER], 1.5, 0.08), 58, 0.95), wobble(voice(0.24, [175, 240, 225], [ER, AH, AA], 2.2, 0.08), 52, 0.95), gap=0.03), 0.18)
call("rabbit", mix((0, tone(0.1, 1150, 2150, 6, (1, 0.5, 0.22, 0.1))), (0.1, tone(0.15, 2050, 1180, 8, (1, 0.5, 0.22, 0.1))), (0, gain(0.18, hiss(0.24, 3000, 2200, 3, 9)))), 0.08)
call("elephant", mix((0, wobble(voice(0.6, [290, 520, 610, 400], [NN, AA, EE, NN], 1.3, 0.1), 31, 0.35)), (0.03, gain(0.3, tone(0.5, 420, 660, 2.5, (1, 0.7, 0.5, 0.3))))), 0.2)
call("crocodile", after(wobble(voice(0.4, [70, 92, 64], [OO, ER, OO], 1.2, 0.35), 24, 0.85), gain(0.7, hiss(0.03, 2600, 1400, 2, 70, 0.0008)), gap=0.02))
call("pig", after(*[wobble(voice(d, [210, f, 170], [NN, AA, NN], 3, 0.35), 44, 0.8) for d, f in ((0.12, 290), (0.2, 380))], gap=0.035), 0.08)
call("owl", after(voice(0.13, [330, 350, 320], [OO, OO, OO], 2, 0.04), voice(0.34, [360, 380, 290], [OO, OO, OO], 1.8, 0.04), gap=0.07), 0.25)
call("hedgehog", after(*[mix((0, tone(0.05, 1500 + i * 120, 1900, 20, (1, 0.3))), (0, gain(0.6, hiss(0.05, 2600, 1800, 2, 30)))) for i in range(4)], gap=0.03), 0.06)
call("sheep", wobble(voice(0.6, [300, 345, 330, 270], [NN, AA, AA, ER], 1.2, 0.08), 11, 0.55))
call("moose", voice(0.65, [130, 215, 205, 120], [OO, NN, AH, OO], 1.1, 0.2), 0.22)
call("turtle", after(voice(0.1, [420, 360], [ER, OO], 4, 0.25), gain(0.5, hiss(0.25, 1800, 900, 2, 8, 0.03)), gap=0.01), 0.1)
