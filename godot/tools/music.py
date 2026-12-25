#!/usr/bin/env python3
"""Writes the soundtrack as MIDI, then plays it with a sampled band. Runs on GitHub (.github/workflows/audio.yml).

  python3 music.py OUT_DIR SOUNDFONT.sf2

Everything is in D minor or F major, so a sound effect never clashes with the tune. The band plays each loop twice and only
the second time is kept: that way the last chord's echo is already ringing when the loop comes round, and there's no seam.
"""
import array, random, struct, subprocess, sys, wave
from pathlib import Path
PPQ = 480
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
KIND = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "dim": (0, 3, 6, 9), "9": (0, 4, 10, 14)}
KICK, SNARE, RIM, CLAP, HAT, OPEN, RIDE, CRASH, BRUSH, SWISH = 36, 38, 37, 39, 42, 46, 51, 49, 38, 40
SHAKER, TAMB, COWBELL, BONGO_H, BONGO_L, CONGA_H, CONGA_L, TIMB, WOOD_H, WOOD_L, TRI, VIBRA = 70, 54, 56, 60, 61, 62, 64, 65, 76, 77, 81, 58
TOM = (50, 48, 45, 43)


def chord(s):
    root = NOTE[s[0]]; s = s[1:]
    if s[:1] in "#b" and s[:1]: root += 1 if s[0] == "#" else -1; s = s[1:]
    return root % 12, KIND[s]


def vary(n, seed): return random.Random(seed).uniform(-1, 1) * n


class Song:
    def __init__(self, bpm, bars, swing=0.0, beats=4):
        self.bpm, self.bars, self.swing, self.beats, self.ev, self.used = bpm, bars, swing, beats, [], {}

    def player(self, ch, program, volume, pan, reverb=40, bank=0):
        self.used[ch] = (program, volume, pan, reverb, bank)

    def at(self, beat):  # swung eighths lean late
        whole, part = int(beat), beat - int(beat)
        if self.swing and part: part = part * (0.5 + self.swing) / 0.5 if part <= 0.5 else 0.5 + self.swing + (part - 0.5) * (0.5 - self.swing) / 0.5
        return whole + part

    def play(self, ch, beat, note, long, loud, loose=0.012):
        k = len(self.ev)
        a = max(0, self.at(beat) + vary(loose, k)); b = self.at(beat + long) - 0.02
        self.ev.append((a, max(a + 0.05, b), ch, int(note), max(1, min(127, int(loud + vary(6, k + 9999))))))

    def tune(self, ch, start, notes, loud, up=0):  # "D5:1 .:.5 F5:.5"
        beat = start
        for x in notes.split():
            name, d = x.split(":"); d = float(d)
            if name != ".":
                for n in name.split("+"):
                    k = NOTE[n[0]] + (1 if "#" in n else -1 if "b" in n else 0) + 12 * (int(n[-1]) + 1)
                    self.play(ch, beat, k + up, d * 0.92, loud + (6 if beat % 1 == 0 else 0))
            beat += d
        return beat

    def write(self, path):
        end, tracks = self.bars * self.beats, []
        head = [(0, b"\xff\x51\x03" + struct.pack(">I", int(60e6 / self.bpm))[1:])]
        for ch, (prog, vol, pan, rev, bank) in self.used.items():
            head += [(0, bytes([0xB0 | ch, 0, bank])), (0, bytes([0xC0 | ch, prog])), (0, bytes([0xB0 | ch, 7, vol])), (0, bytes([0xB0 | ch, 10, pan])), (0, bytes([0xB0 | ch, 91, rev]))]
        ev = list(head)
        for turn in (0, end):
            for a, b, ch, n, v in self.ev:
                ev += [(int((a + turn) * PPQ), bytes([0x90 | ch, n, v])), (int((b + turn) * PPQ), bytes([0x80 | ch, n, 0]))]
        ev.sort(key=lambda e: (e[0], e[1][0] & 0xF0 == 0x90))
        out, last = b"", 0
        for t, m in ev:
            d, last, v = t - last, t, []
            v = [d & 127]; d >>= 7
            while d: v.append(d & 127 | 128); d >>= 7
            out += bytes(reversed(v)) + m
        out += b"\x00\xff\x2f\x00"
        Path(path).write_bytes(b"MThd" + struct.pack(">IHHH", 6, 0, 1, PPQ) + b"MTrk" + struct.pack(">I", len(out)) + out)


BASS, PIANO, LEAD, BRASS, PLUCK, PAD, BELL, LOW, DRUM = 0, 1, 2, 3, 4, 5, 6, 7, 9
def near(pc, low): return low + (pc - low) % 12
def voicing(c, low): root, k = chord(c); return sorted(near((root + i) % 12, low) for i in k)
def walk(s, chords, loud=88):  # a double bass that always knows where it's going
    for bar, c in enumerate(chords):
        root, k = chord(c); nxt = near(chord(chords[(bar + 1) % len(chords)])[0], 33); r = near(root, 33)
        line = [r, r + k[1], r + k[2], nxt + (1 if bar % 2 else -1)]
        for i, n in enumerate(line): s.play(BASS, bar * 4 + i, n, 0.95, loud + (8 if i == 0 else 0))
def stabs(s, chords, hits, ch, low, loud, long=0.3):
    for bar, c in enumerate(chords):
        for h in hits[bar % len(hits)]:
            for n in voicing(c, low): s.play(ch, bar * 4 + h, n, long, loud)
def beat(s, bars, rows, fill=8):  # rows: drum, loudness, sixteen steps, x hit X accent
    for bar in bars:
        for d, loud, pat in rows:
            for i, x in enumerate(pat):
                if x != ".": s.play(DRUM, bar * 4 + i * 4 / len(pat), d, 0.2, loud + (18 if x == "X" else 0), 0.006)
        if fill and bar % fill == fill - 1:
            for i, d in enumerate((38, 38, TOM[0], TOM[1], TOM[2], TOM[3])): s.play(DRUM, bar * 4 + 2.5 + i * 0.25, d, 0.2, 74 + i * 6, 0.005)
        if fill and bar % fill == 0: s.play(DRUM, bar * 4, CRASH, 1, 74)


def lounge():  # everybody's sneaking in: lazy swing, clarinet and vibes
    s = Song(116, 32, swing=0.165)
    s.player(BASS, 32, 112, 60); s.player(PIANO, 0, 70, 40); s.player(LEAD, 71, 104, 70, 55); s.player(BRASS, 59, 84, 88, 50); s.player(BELL, 11, 84, 30, 60); s.player(DRUM, 40, 96, 64, 30)
    A, B = "Dm6 Dm6 Gm6 A7 Dm6 Bb7 A7 Dm6".split(), "Gm6 C7 Fmaj7 Bbmaj7 Gm6 A7 Dm6 A7".split()
    ch = A + A + B + A; walk(s, ch)
    stabs(s, ch, [(1.5,), (0.5, 2.5)], PIANO, 57, 58)
    a = "D5:.5 .:.5 D5:.5 F5:.5 E5:.5 D5:.5 A4:1 .:.5 Bb4:.5 A4:.5 G4:.5 F4:.5 G4:.5 A4:1 Bb4:.5 D5:.5 G5:1 F5:.5 D5:.5 Bb4:1 A4:.5 C#5:.5 E5:.5 G5:.5 F5:.5 E5:.5 C#5:1 "
    b = "D5:.5 .:.5 D5:.5 F5:.5 A5:1 F5:.5 D5:.5 Ab5:1 F5:.5 D5:.5 Bb4:1 .:1 A4:.5 Bb4:.5 C#5:.5 E5:.5 G5:.5 F5:.5 E5:1 D5:2 .:2 "
    s.tune(LEAD, 0, a + b, 84)
    s.tune(BELL, 32, a + b, 76); s.tune(LEAD, 48, b, 70)
    s.tune(BRASS, 64, "Bb4:1.5 D5:.5 G5:2 E5:1.5 C5:.5 Bb4:2 A4:1.5 C5:.5 F5:2 D5:1 F5:1 A5:2 Bb5:1.5 G5:.5 D5:2 C#5:1 E5:1 G5:2 F5:1.5 D5:.5 A4:2 E5:.5 .:.5 E5:.5 .:.5 C#5:1 .:1", 86)
    s.tune(LEAD, 96, a + b, 88); s.tune(BELL, 96, a + b, 60, 12)
    beat(s, range(32), [(RIDE, 58, "x..xx.x..xx.".replace("x..xx.x..xx.", "x..x.xx..x.x")), (44, 56, "...x.....x.."), (BRUSH, 34, "...x.....x.."), (KICK, 50, "x.....x.....")], 8)
    return s


def brawl():  # table, clock, doughnut: a big band falling down the stairs
    s = Song(176, 32)
    s.player(BASS, 32, 110, 62); s.player(PIANO, 3, 78, 44); s.player(LEAD, 65, 104, 74, 40); s.player(BRASS, 61, 104, 54, 45); s.player(LOW, 57, 96, 34, 45); s.player(DRUM, 0, 104, 64, 25)
    A, B = "Dm Dm A7 A7 Bb7 Bb7 A7 Dm".split(), "Gm Gm Dm Dm Bb C7 F A7".split()
    ch = A + A + B + A
    for bar, c in enumerate(ch):
        r = near(chord(c)[0], 33); f = r + chord(c)[1][2]
        for i, n in enumerate((r, f, r + 12, f)): s.play(BASS, bar * 4 + i, n, 0.7, 98)
        for h in (0.5, 1.5, 2.5, 3.5):
            for n in voicing(c, 60): s.play(PIANO, bar * 4 + h, n, 0.25, 70)
    a = "D5:.5 F5:.5 A5:.5 F5:.5 D5:.5 F5:.5 A5:1 G5:.5 F5:.5 E5:.5 D5:.5 E5:.5 C#5:.5 A4:1 A4:.5 C#5:.5 E5:.5 G5:.5 F5:.5 E5:.5 C#5:1 A4:.5 B4:.5 C#5:.5 D5:.5 E5:1 .:1 "
    b = "F5:.5 F5:.5 .:.5 D5:.5 Bb4:1 D5:1 Ab5:.5 F5:.5 D5:.5 Bb4:.5 Ab4:1 .:1 G5:.5 E5:.5 C#5:.5 A4:.5 Bb4:.5 C#5:.5 E5:1 D5:1 A4:1 D5:1 .:1 "
    s.tune(LEAD, 0, a + b, 92); s.tune(LEAD, 32, a + b, 92); s.tune(BRASS, 32, a + b, 74, -12)
    s.tune(BRASS, 64, "D5+G5:.5 .:1 D5+G5:.5 .:1 Bb4+D5:1 G5:.5 F5:.5 D5:.5 Bb4:.5 G4:2 D5+F5:.5 .:1 D5+F5:.5 .:1 A4+D5:1 F5:.5 E5:.5 D5:.5 A4:.5 F4:2 D5+F5:1.5 D5+F5:.5 F5+Bb5:2 E5+G5:1.5 E5+G5:.5 G5+Bb5:2 A5:.5 G5:.5 F5:.5 E5:.5 F5:2 C#5+E5:.5 .:.5 C#5+E5:.5 .:.5 E5+G5:1 A5:1", 98)
    s.tune(LEAD, 96, a + b, 98); s.tune(BRASS, 96, a + b, 84, -12)
    for t in (4, 12, 20, 28): s.tune(LOW, t * 4, "D3:.5 .:.5 D3:.5 .:.5 A2:1 C#3:1 D3:1.5 .:.5 A2:1 .:1" if t != 20 else "F3:1 D3:1 Bb2:2 C3:1 E3:1 G3:2", 96)
    stabs(s, ch[8:16], [(1.5, 3.5), (1.5,)], LOW, 48, 78)
    beat(s, range(32), [(KICK, 88, "x...x...x...x..."), (SNARE, 78, "..x...x...x...x."), (HAT, 54, "x.x.x.x.x.x.x.x."), (SNARE, 92, "....X.......X...")], 4)
    return s


def bounce():  # tiles and mops: marimba and slap bass, always one foot in the air
    s = Song(138, 32)
    s.player(BASS, 36, 98, 62, 20); s.player(PLUCK, 12, 112, 44, 45); s.player(LEAD, 75, 92, 78, 55); s.player(PIANO, 7, 74, 88, 20); s.player(BRASS, 61, 88, 54, 40); s.player(BELL, 13, 84, 30, 45); s.player(DRUM, 0, 100, 64, 20)
    A, B = "F F Dm7 Dm7 Gm7 C7 F C7".split(), "Bb Bb F F Gm7 A7 Dm C7".split()
    ch = A + A + B + A
    for bar, c in enumerate(ch):
        r = near(chord(c)[0], 29)
        for h, n, d in ((0, r, .5), (.75, r, .2), (1.5, r + 12, .3), (2, r, .4), (2.75, r + 7, .2), (3.5, r + 10 if "7" in c else r + 12, .3)): s.play(BASS, bar * 4 + h, n, d, 96)
        for h in (1, 3): [s.play(PIANO, bar * 4 + h + 0.25, n, 0.15, 64) for n in voicing(c, 60)]
    a = "F5:.5 A5:.5 C6:.5 A5:.5 .:.5 F5:.5 G5:.5 A5:.5 F5:1 C5:.5 D5:.5 F5:1 .:1 D5:.5 F5:.5 A5:.5 F5:.5 .:.5 D5:.5 E5:.5 F5:.5 D5:1 A4:.5 C5:.5 D5:1 .:1 "
    b = "G5:.5 Bb5:.5 D6:.5 Bb5:.5 .:.5 G5:.5 A5:.5 Bb5:.5 C6:.5 Bb5:.5 G5:.5 E5:.5 C5:1 E5:1 F5:.5 .:.5 F5:.5 G5:.5 A5:.5 G5:.5 F5:1 E5:.5 G5:.5 C5:1 .:2 "
    s.tune(PLUCK, 0, a + b, 90); s.tune(PLUCK, 32, a + b, 90); s.tune(LEAD, 32, a + b, 78)
    s.tune(BRASS, 64, "D5+F5:1 .:.5 D5+F5:.5 Bb4+D5:1 .:1 F5:.5 G5:.5 F5:.5 D5:.5 Bb4:2 C5+F5:1 .:.5 C5+F5:.5 A4+C5:1 .:1 F5:.5 G5:.5 F5:.5 C5:.5 A4:2 Bb4+D5:1 D5+G5:1 G5+Bb5:2 C#5+E5:1 E5+G5:1 A5:2 F5:.5 E5:.5 D5:.5 C5:.5 D5:2 E5:.5 .:.5 E5:.5 .:.5 G5:1 .:1", 88)
    s.tune(PLUCK, 96, a + b, 94); s.tune(BELL, 96, a + b, 74); s.tune(LEAD, 112, b, 80)
    beat(s, range(32), [(KICK, 96, "x.....x.x..x...."), (SNARE, 92, "....X.......X..."), (HAT, 56, "x.xxx.xxx.xxx.xx"), (OPEN, 52, "..............x."), (COWBELL, 46, "x...x...x...x..."), (CLAP, 60, "....x.......x...")], 8)
    return s


def romp():  # snacks and paint: a street band, everybody grab something
    s = Song(126, 32)
    s.player(BASS, 32, 108, 60, 25); s.player(PLUCK, 24, 88, 34, 35); s.player(LEAD, 73, 100, 76, 50); s.player(BRASS, 56, 94, 50, 45); s.player(PIANO, 0, 78, 92, 35); s.player(LOW, 58, 84, 40, 40); s.player(DRUM, 0, 96, 64, 25)
    A, B = "F6 F6 D7 D7 Gm7 C7 F6 C7".split(), "Dm Dm Gm Gm C7 C7 F6 C7".split()
    ch = A + A + B + A
    for bar, c in enumerate(ch):
        r = near(chord(c)[0], 33); f = r + 7 if r + 7 < 48 else r - 5
        for h, n, d in ((0, r, 1.4), (1.5, f, .45), (2, f, 1.4), (3.5, r, .45)): s.play(BASS, bar * 4 + h, n, d, 94)
        for h in ((0, .75, 1.5, 2.5, 3.25) if bar % 2 == 0 else (.5, 1.25, 2, 3, 3.5)): [s.play(PLUCK, bar * 4 + h, n, 0.35, 66) for n in voicing(c, 57)]
        if bar >= 8:
            for i, h in enumerate((0, .75, 1.5, 2.25, 3, 3.5)): v = voicing(c, 72); s.play(PIANO, bar * 4 + h, v[i % len(v)], 0.3, 68)
    a = "C6:.75 A5:.25 .:.5 F5:.5 A5:.5 C6:.5 D6:1 C6:.5 A5:.5 F5:.5 A5:.5 G5:2 F#5:.75 A5:.25 .:.5 C6:.5 A5:.5 F#5:.5 D5:1 Eb6:.5 D6:.5 C6:.5 A5:.5 D6:2 "
    b = "Bb5:.75 G5:.25 .:.5 D5:.5 G5:.5 Bb5:.5 D6:1 C6:.5 Bb5:.5 G5:.5 E5:.5 C5:1 E5:1 F5:.5 A5:.5 C6:.5 F6:.5 .:.5 D6:.5 C6:1 Bb5:.5 G5:.5 E5:.5 G5:.5 F5:1 .:1 "
    s.tune(LEAD, 0, a + b, 90); s.tune(BRASS, 32, a + b, 84, -12); s.tune(LEAD, 32, a + b, 76)
    s.tune(BRASS, 64, "D5:1.5 F5:.5 A5:1 F5:1 E5:.5 F5:.5 E5:.5 D5:.5 A4:2 Bb4:1.5 D5:.5 G5:1 D5:1 F5:.5 G5:.5 F5:.5 D5:.5 Bb4:2 C5:1 E5:1 G5:1 Bb5:1 A5:.5 G5:.5 E5:.5 C5:.5 E5:2 F5:.5 .:.5 A5:.5 .:.5 C6:1 A5:1 G5:.5 .:.5 E5:.5 .:.5 C5:1 .:1", 94)
    s.tune(LEAD, 96, a + b, 94); s.tune(BRASS, 96, a + b, 86, -12)
    s.tune(LOW, 96, "F2:1 .:1 C3:1 .:1 F2:1 .:1 C3:1 .:1 D2:1 .:1 A2:1 .:1 D2:1 .:1 A2:1 .:1 G2:1 .:1 D3:1 .:1 C2:1 .:1 G2:1 .:1 F2:1 .:1 C3:1 .:1 C2:1 D2:1 E2:1 .:1", 88)
    beat(s, range(32), [(KICK, 82, "x..xx..xx..xx..x"), (SHAKER, 58, "xxXxxxXxxxXxxxXx"), (CONGA_H, 70, "..x..x....x..x.."), (CONGA_L, 74, "......xx......xx"), (RIM, 62, "x..x..x...x..x.."), (TAMB, 48, "....x.......x...")], 8)
    return s


def sneak():  # the homeowner is right there: plucked strings, bassoon, a triangle
    s = Song(108, 32, swing=0.12)
    s.player(BASS, 32, 104, 62, 45); s.player(PLUCK, 45, 112, 40, 60); s.player(LEAD, 70, 108, 74, 55); s.player(BELL, 8, 86, 92, 70); s.player(PAD, 44, 60, 64, 70); s.player(LOW, 71, 90, 30, 55); s.player(DRUM, 0, 86, 64, 45)
    A, B = "Dm Dm Bb7 A7 Dm Dm Bb7 A7".split(), "Gm Gm Dm Dm Bb Gm A7 A7".split()
    ch = A + A + B + A
    for bar, c in enumerate(ch):
        r = near(chord(c)[0], 33)
        s.play(BASS, bar * 4, r, 0.5, 92); s.play(BASS, bar * 4 + 2, r + 7 if bar % 2 else r, 0.5, 82); s.play(BASS, bar * 4 + 3.5, r + 11 if c == "Dm" else r + 1, 0.35, 70)
        for h in (1, 3): [s.play(PLUCK, bar * 4 + h, n, 0.3, 74) for n in voicing(c, 60)]
        if 16 <= bar < 24: [s.play(PAD, bar * 4, n, 3.9, 52) for n in voicing(c, 60)]
    a = "D3:.5 .:.5 E3:.5 .:.5 F3:.5 E3:.5 D3:1 .:.5 A3:.5 G#3:.5 A3:.5 F3:1 .:1 Ab3:.5 .:.5 F3:.5 .:.5 D3:.5 F3:.5 Bb2:1 .:.5 A2:.5 C#3:.5 E3:.5 G3:1 .:1 "
    s.tune(LEAD, 0, a + a, 92); s.tune(LEAD, 32, a + a, 92); s.tune(PLUCK, 32, a + a, 70, 24)
    s.tune(LOW, 64, "G4:.5 .:.5 Bb4:.5 .:.5 D5:1 C#5:1 D5:.5 Bb4:.5 G4:.5 F#4:.5 G4:2 F4:.5 .:.5 A4:.5 .:.5 D5:1 C#5:1 D5:.5 A4:.5 F4:.5 E4:.5 F4:2 D5:1 F5:1 E5:.5 D5:.5 Bb4:1 G4:1 Bb4:1 A4:.5 G4:.5 E4:1 C#5:1.5 E5:.5 G5:1 E5:1 C#5:.5 .:.5 A4:.5 .:.5 A4:1 .:1", 82)
    s.tune(LEAD, 96, a + a, 96); s.tune(LOW, 96, a + a, 76, 24)
    for bar in range(32):
        if bar % 4 == 3: s.tune(BELL, bar * 4 + 2, "A5:.25 E6:.25 G6:.5 .:1", 66)
    beat(s, range(32), [(WOOD_H, 54, "..x...x...x...x."), (WOOD_L, 58, "x.......x......."), (TRI, 40, "............x..."), (BRUSH, 26, "....x.......x..."), (KICK, 52, "x.......x.......")], 0)
    return s


def win():  # the podium: a marching band that can't believe it either
    s = Song(132, 16)
    s.player(LOW, 58, 104, 60, 45); s.player(BRASS, 56, 108, 52, 50); s.player(LEAD, 73, 92, 80, 50); s.player(PAD, 61, 96, 38, 50); s.player(BELL, 9, 80, 92, 50); s.player(DRUM, 48, 108, 64, 45)
    ch = "F F Bb F Dm Gm C7 F F A7 Dm Bb F C7 F F".split()
    for bar, c in enumerate(ch):
        r = near(chord(c)[0], 29); f = r + 7 if r + 7 < 42 else r - 5
        for i, n in enumerate((r, f, r, f)): s.play(LOW, bar * 4 + i, n, 0.6, 96)
        for h in (0.5, 1.5, 2.5, 3.5): [s.play(PAD, bar * 4 + h, n, 0.3, 74) for n in voicing(c, 57)]
    t = "C5:.75 C5:.25 F5:1 A5:1 F5:1 C6:1.5 A5:.5 F5:1 .:1 D6:.75 D6:.25 Bb5:1 F5:1 Bb5:1 A5:1.5 G5:.5 F5:1 .:1 F5:.75 E5:.25 D5:1 A5:1 F5:1 G5:1 Bb5:1 D6:1 Bb5:1 C6:.5 Bb5:.5 A5:.5 G5:.5 E5:1 G5:1 F5:2 .:2 "
    u = "C5:.75 C5:.25 F5:1 A5:1 F5:1 C#6:1 A5:1 G5:1 E5:1 F5:1 A5:1 D6:1 A5:1 Bb5:1 D6:1 F6:1 D6:1 C6:1 A5:1 F5:1 A5:1 G5:.5 A5:.5 Bb5:.5 G5:.5 E5:1 C5:1 F5:1 A5:.5 C6:.5 F6:2 F5:1 .:3"
    s.tune(BRASS, 0, t + u, 98); s.tune(LEAD, 0, t + u, 80, 12); s.tune(BELL, 32, u, 70)
    beat(s, range(16), [(KICK, 92, "x...x...x...x..."), (SNARE, 74, "x.xxX.x.x.xxX.xx"), (CRASH, 50, "x...............")], 4)
    return s


def sting(notes, bpm, players, drums=()):  # a few bars that play once
    s = Song(bpm, 0)
    for ch, (prog, vol, pan) in players.items(): s.player(ch, prog, vol, pan, 50)
    for ch, line, up in notes: s.tune(ch, 0, line, 104, up)
    for b, d, v in drums: s.play(DRUM, b, d, 0.3, v, 0)
    return s


STINGS = {
    "win": sting([(BRASS, "C5:.25 C5:.25 C5:.25 F5:.75 C5:.5 F5+A5:2", 0), (LEAD, "C5:.25 C5:.25 C5:.25 F5:.75 C5:.5 C6:2", 0), (LOW, ".:.75 F2:.75 C2:.5 F2:2", 0)], 160, {BRASS: (56, 112, 50), LEAD: (61, 100, 80), LOW: (58, 104, 60), DRUM: (0, 100, 64)}, [(0, 38, 80), (.25, 38, 84), (.5, 38, 88), (.75, 36, 110), (1.5, 38, 100), (2, 49, 110), (2, 36, 112)]),
    "go": sting([(BRASS, "D5+F5+A5:.25 .:.25 D5+F5+A5+D6:1.5", 0), (LOW, "D3:.25 .:.25 D2+D3:1.5", 0)], 176, {BRASS: (61, 118, 60), LOW: (57, 110, 50), DRUM: (0, 112, 64)}, [(0, 38, 110), (.5, 49, 116), (.5, 36, 118)]),
    "count": sting([(BELL, "D5+D6:.5", 0)], 120, {BELL: (12, 120, 64), DRUM: (0, 100, 64)}, [(0, WOOD_H, 110)]),
    "ding": sting([(BELL, "A5:.125 D6:.125 F6:.75", 0)], 126, {BELL: (9, 112, 64)}),
    "card": sting([(LOW, "D3:.5 F3:.5 G#3:.5 A3:1", 0), (PLUCK, "D4:.5 F4:.5 G#4:.5 A4:1", 0)], 168, {LOW: (70, 112, 60), PLUCK: (45, 118, 64), DRUM: (0, 90, 64)}, [(1.5, TRI, 80)]),
    "sad": sting([(LOW, "D4:.5 C#4:.5 C4:.5 B3:1.5", 0)], 132, {LOW: (59, 116, 64)}),
}


def seam(whole, cut, start, n=441):
    with wave.open(str(whole)) as w: w.setpos(start - n); lead = array.array("h", w.readframes(n)); ch = w.getnchannels()
    with wave.open(str(cut)) as w: how, x = w.getparams(), array.array("h", w.readframes(w.getnframes()))
    top = lambda s: max(1, sum(abs(v) for v in s))
    g = min(2, top(x[-n * ch:]) / top(lead))  # the cut has been through the compressor, the lead-in hasn't
    for i in range(n * ch):
        k = (i // ch + 1) / n; j = len(x) - n * ch + i
        x[j] = max(-32768, min(32767, round(x[j] * (1 - k) + lead[i] * g * k)))
    with wave.open(str(cut), "wb") as w: w.setparams(how); w.writeframes(x.tobytes())


def main():
    out, font = Path(sys.argv[1]), sys.argv[2]
    out.mkdir(parents=True, exist_ok=True)
    def run(*a): subprocess.run([str(x) for x in a], check=True)
    for name, make in {"music_lounge": lounge, "music_brawl": brawl, "music_bounce": bounce, "music_romp": romp, "music_sneak": sneak, "music_win": win}.items():
        s = make(); mid, wav = out / f"{name}.mid", out / f"{name}.wav"; s.write(mid)
        run("fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-F", wav, font, mid)
        n = s.bars * s.beats * 60 / s.bpm  # the second time round, to the sample
        a, b = round(n * 44100), round(2 * n * 44100)
        run("ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-af", f"atrim=start_sample={a}:end_sample={b},asetpts=N/SR/TB,acompressor=threshold=-20dB:ratio=2.5:attack=15:release=200,volume=GAINdB".replace("GAIN", "0"), out / f"{name}.cut.wav")
        # no two passes ring out quite alike, so the last hundredth of a second fades into what came just before the cut
        seam(wav, out / f"{name}.cut.wav", a)
        # level by a fixed gain: a loudness filter that rides the volume would leave a step at the seam
        r = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(out / f"{name}.cut.wav"), "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
        tail = r[r.rindex("Summary:"):]; loud = float(tail.split("I:")[1].split()[0]); peak = float(tail.split("Peak:")[1].split()[0])
        gain = min(-16 - loud, -1 - peak)
        run("ffmpeg", "-loglevel", "error", "-y", "-i", out / f"{name}.cut.wav", "-af", f"volume={gain:.2f}dB", "-c:a", "libvorbis", "-q:a", "4", out / f"{name}.ogg")
        print(f"{name}: {n:.1f} s, was {loud} LUFS peak {peak}, gain {gain:+.1f} dB")
    for name, s in STINGS.items():
        mid, wav = out / f"{name}.mid", out / f"{name}.wav"; s.write(mid)
        run("fluidsynth", "-ni", "-g", "0.8", "-r", "44100", "-F", wav, font, mid)
        run("ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-af", "silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,afade=d=0.05,areverse,dynaudnorm=p=0.85:m=20:f=500:g=31", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", out / f"{name}.ogg")
        print(name)
if __name__ == "__main__": main()
