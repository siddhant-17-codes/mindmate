"""Composes MindMate's own music tracks and renders them to audio.

Every note here is written in code (melody, chords, bass, drums), then
played by FluidSynth through the MuseScore General SoundFont (MIT licence),
so the app owns the music and nobody has to be credited.

Run from the repository root:
    python3 tools/music/compose.py [track ...]
Needs: mido, numpy, pyloudnorm, fluidsynth, ffmpeg, and the SoundFont at
/usr/share/sounds/sf2/MuseScore_General_Full.sf2
(Debian/Ubuntu: apt install fluidsynth musescore-general-soundfont-lossless).
"""

import os
import random
import subprocess
import sys
import tempfile

import mido
import numpy as np
import pyloudnorm
from scipy.io import wavfile

SF2 = "/usr/share/sounds/sf2/MuseScore_General_Full.sf2"
OUT = os.path.join("assets", "music")
TPB = 480  # MIDI ticks per beat

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
        "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10,
        "Bb": 10, "B": 11}


def n(name):
    """'C4' -> 60."""
    pitch, octave = name[:-1], int(name[-1])
    return 12 * (octave + 1) + NOTE[pitch]


class Song:
    def __init__(self, bpm, seed):
        self.bpm = bpm
        self.rng = random.Random(seed)
        self.parts = {}  # channel -> (program, volume, pan, reverb, notes)

    def part(self, ch, program, volume=100, pan=64, reverb=60, chorus=0):
        self.parts[ch] = dict(program=program, volume=volume, pan=pan,
                              reverb=reverb, chorus=chorus, notes=[], ccs=[])
        return ch

    def note(self, ch, start, length, pitch, vel, human=0.02, vhuman=6):
        """Start and length in beats. A little timing and velocity drift
        keeps it from sounding like a machine."""
        start += self.rng.uniform(-human, human)
        vel += self.rng.randint(-vhuman, vhuman)
        self.parts[ch]["notes"].append(
            (max(0, start), max(0.05, length), pitch, max(1, min(127, vel))))

    def cc(self, ch, start, control, value):
        self.parts[ch]["ccs"].append((start, control, int(value)))

    def swell(self, ch, start, length, lo, hi, down=False, steps=24):
        """Expression (CC 11) rising from lo to hi, or falling if down."""
        for i in range(steps + 1):
            k = i / steps
            k = (1 - np.cos(np.pi * k)) / 2
            v = hi - (hi - lo) * k if down else lo + (hi - lo) * k
            self.cc(ch, start + length * i / steps, 11, v)

    def chord(self, ch, start, length, pitches, vel, roll=0.0):
        for i, p in enumerate(pitches):
            self.note(ch, start + i * roll, length - i * roll, p, vel - i * 2)

    def save_midi(self, path):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        meta = mido.MidiTrack()
        meta.append(mido.MetaMessage("set_tempo",
                                     tempo=mido.bpm2tempo(self.bpm)))
        mid.tracks.append(meta)
        for ch, p in self.parts.items():
            tr = mido.MidiTrack()
            ev = []
            ev.append((0, mido.Message("program_change", channel=ch,
                                       program=p["program"])))
            for cc, val in ((7, p["volume"]), (10, p["pan"]),
                            (91, p["reverb"]), (93, p["chorus"])):
                ev.append((0, mido.Message("control_change", channel=ch,
                                           control=cc, value=val)))
            for t0, control, val in p["ccs"]:
                ev.append((int(t0 * TPB), mido.Message(
                    "control_change", channel=ch, control=control,
                    value=max(0, min(127, val)))))
            for s, l, pitch, vel in p["notes"]:
                on, off = int(s * TPB), int((s + l) * TPB)
                ev.append((on, mido.Message("note_on", channel=ch, note=pitch,
                                            velocity=vel)))
                ev.append((off, mido.Message("note_off", channel=ch,
                                             note=pitch, velocity=0)))
            # Offs before ons at the same tick, so repeated notes retrigger.
            ev.sort(key=lambda e: (e[0], e[1].type == "note_on"))
            last = 0
            for t, msg in ev:
                tr.append(msg.copy(time=t - last))
                last = t
            mid.tracks.append(tr)
        mid.save(path)


# ---------- harmony helpers ----------

def voicing(root, quality, octave=3):
    """Open, soft voicings: root low, colour tones up top."""
    r = n(f"{root}{octave}")
    shapes = {
        "maj7": [0, 7, 11, 16],
        "maj9": [0, 7, 11, 14, 16],
        "m7": [0, 7, 10, 15],
        "m9": [0, 7, 10, 14, 15],
        "7": [0, 7, 10, 16],
        "sus2": [0, 7, 14, 19],
        "add9": [0, 7, 14, 16],
        "6/9": [0, 7, 9, 14, 16],
    }
    return [r + i for i in shapes[quality]]


# ---------- the tracks ----------

def moonlit_piano():
    """Slow, warm solo piano over soft strings. For winding down."""
    s = Song(bpm=66, seed=11)
    piano = s.part(0, program=0, volume=110, reverb=85)
    strings = s.part(1, program=49, volume=58, reverb=100, pan=70)
    low = s.part(2, program=89, volume=40, reverb=110, pan=58)  # warm pad

    prog = [("D", "maj9"), ("B", "m9"), ("G", "maj9"), ("A", "sus2"),
            ("D", "maj9"), ("F#", "m7"), ("G", "6/9"), ("A", "sus2")]
    # A gentle melody in D major, two-bar phrases; None is a rest.
    phrase_a = [("F#5", 1.5), ("E5", .5), ("D5", 1), ("A4", 1),
                ("B4", 1.5), ("C#5", .5), ("D5", 2),
                ("D5", 1), ("E5", 1), ("F#5", 1), ("G5", 1),
                ("F#5", 2), ("E5", 2)]
    phrase_b = [("A5", 1.5), ("F#5", .5), ("E5", 1), ("D5", 1),
                ("B4", 1), ("D5", 1), ("C#5", 2),
                ("D5", .5), ("E5", .5), ("F#5", 1), ("E5", 1), ("D5", 1),
                ("D5", 3), (None, 1)]

    bars_per_chord = 1
    beat = 0.0
    sections = ["intro", "a", "a", "b", "a", "b", "outro"]
    for sec in sections:
        for i, (root, q) in enumerate(prog):
            bar = beat
            v = voicing(root, q, 2 if root in "AB" else 3)
            soft = 44 if sec in ("intro", "outro") else 52
            # Left hand: low root, then a slow broken chord.
            s.note(piano, bar, 3.9, v[0], soft + 4)
            for k, p in enumerate(v[1:]):
                s.note(piano, bar + 0.5 + k * 0.5, 3.4 - k * 0.5, p,
                       soft - 6)
            if sec not in ("intro",):
                s.chord(strings, bar, 4, [p + 12 for p in v[1:4]], 56)
            s.note(low, bar, 4, v[0] + 12, 50)
            beat += 4 * bars_per_chord
        # Melody over the whole 8-bar pass.
        if sec in ("a", "b"):
            mel = phrase_a + phrase_b if sec == "a" else phrase_b + phrase_a
            t = beat - 32
            for p, l in mel:
                if p:
                    s.note(piano, t, l * 0.95, n(p),
                           70 if sec == "b" else 64, human=0.03)
                t += l
    # Final chord, let it ring.
    s.chord(piano, beat, 8, voicing("D", "maj9", 3) + [n("A5")], 48,
            roll=0.12)
    s.chord(strings, beat, 8, [n("F#4"), n("A4"), n("D5")], 48)
    s.note(low, beat, 8, n("D3"), 46)
    return s, beat + 9


def night_lofi():
    """Laid-back lo-fi: electric piano, round bass, brushed drums. For
    focus or a calm evening."""
    s = Song(bpm=78, seed=23)
    keys = s.part(0, program=4, volume=96, reverb=70, chorus=40)  # Rhodes
    bass = s.part(1, program=33, volume=98, reverb=25)
    lead = s.part(2, program=11, volume=78, reverb=80, pan=76)  # vibes
    pad = s.part(3, program=89, volume=34, reverb=110, pan=50)
    drums = s.part(9, program=40, volume=80, reverb=40)  # brush kit

    prog = [("F", "maj9"), ("E", "m7"), ("D", "m9"), ("C", "maj9")]
    swing = 0.08  # push off-beat 8ths a little late

    def sw(b):
        return b + (swing if (b * 2) % 2 == 1 else 0)

    melody = [  # (beat in 4-bar loop, pitch, length)
        (0.5, "A4", .5), (1, "C5", 1), (2.5, "E5", 1.5),
        (4.5, "D5", .5), (5, "B4", 1.5), (7, "G4", 1),
        (8.5, "F4", .5), (9, "A4", .5), (9.5, "C5", 1.5), (11, "E5", 1),
        (12, "D5", 1.5), (13.5, "C5", .5), (14, "G4", 2),
    ]
    beat = 0.0
    loops = 11
    for lp in range(loops):
        intro, outro = lp == 0, lp == loops - 1
        for i, (root, q) in enumerate(prog):
            bar = beat + i * 4
            v = voicing(root, q, 3)
            # Keys: chord on 1, a soft re-hit on the "and" of 2.
            s.chord(keys, bar, 1.9, v[1:], 58, roll=0.02)
            s.chord(keys, sw(bar + 2.5), 1.4, v[1:], 48, roll=0.02)
            s.note(pad, bar, 4, v[0] + 12, 46)
            if not intro:
                r = v[0] - 12
                fifth = r + 7
                s.note(bass, bar, 1.4, r, 88)
                s.note(bass, sw(bar + 1.5), .45, r, 70)
                s.note(bass, bar + 2.5 + swing, 1, fifth, 76)
                s.note(bass, sw(bar + 3.5), .45, r + 12 if i % 2 else r + 10,
                       64)
            if not intro and not outro:
                for b8 in range(8):
                    t = sw(bar + b8 * 0.5)
                    s.note(drums, t, .1, 42, 40 if b8 % 2 else 56, vhuman=10)
                s.note(drums, bar, .2, 36, 86)
                s.note(drums, bar + 2.5 + swing, .2, 36, 66)
                s.note(drums, bar + 1, .2, 38, 58)  # snare, laid back
                s.note(drums, bar + 3 + 0.03, .2, 38, 62)
                if i == 3:
                    s.note(drums, bar + 3.75, .1, 38, 34)
        if lp in (2, 3, 5, 6, 8, 9):
            for b, p, l in melody:
                s.note(lead, beat + b, l, n(p) + (12 if lp in (6, 9) else 0),
                       72, human=0.025)
        beat += 16
    s.chord(keys, beat, 6, voicing("F", "maj9", 3)[1:], 50, roll=0.05)
    s.note(bass, beat, 4, n("F2"), 70)
    s.note(pad, beat, 6, n("F4"), 40)
    s.warmth = 9000  # roll off the top a little, lo-fi style
    return s, beat + 7


def morning_light():
    """Bright, hopeful nylon guitar and piano. For starting the day or
    lifting a low mood."""
    s = Song(bpm=92, seed=31)
    gtr = s.part(0, program=24, volume=96, reverb=60, pan=50)
    pno = s.part(1, program=0, volume=92, reverb=70, pan=78)
    bass = s.part(2, program=32, volume=80, reverb=30)
    shaker = s.part(9, program=0, volume=50, reverb=30)
    verse = [("C", "add9"), ("G", "add9"), ("A", "m7"), ("F", "maj9")]
    lift = [("F", "maj9"), ("G", "add9"), ("E", "m7"), ("A", "m7")]
    tune_a = [(0, "E5", 1), (1, "G5", 1), (2, "A5", 1.5), (3.5, "G5", .5),
              (4, "D5", 2), (6, "B4", 1), (7, "D5", 1),
              (8, "C5", 1), (9, "E5", 1), (10, "A5", 2),
              (12, "A5", 1), (13, "G5", 1), (14, "F5", 1), (15, "E5", 1)]
    tune_b = [(0, "A5", 1.5), (1.5, "G5", .5), (2, "F5", 1), (3, "E5", 1),
              (4, "D5", 1.5), (5.5, "E5", .5), (6, "G5", 2),
              (8, "E5", 1), (9, "D5", 1), (10, "B4", 2),
              (12, "C5", 1), (13, "D5", 1), (14, "E5", 2)]
    form = ["v0", "v", "v", "l", "v", "l", "v", "l", "l", "v0"]
    beat = 0.0
    for sec in form:
        prog = lift if sec == "l" else verse
        for i, (root, q) in enumerate(prog):
            bar = beat + i * 4
            v = voicing(root, q, 3)
            # Travis-style picking: bass on 1 and 3, tones between.
            pat = [v[0], v[2], v[1], v[3], v[0] + 7, v[2], v[3], v[2]]
            for k, p in enumerate(pat):
                s.note(gtr, bar + k * .5, .9, p, 64 if k % 2 else 72)
            if sec != "v0":
                s.note(bass, bar, 1.8, v[0] - 12, 78)
                s.note(bass, bar + 2, 1.8, v[0] - 5, 70)
                for k in range(8):
                    s.note(shaker, bar + k * .5, .1, 70, 30 if k % 2 else 42,
                           vhuman=8)
        if sec in ("v", "l"):
            for b, p, l in (tune_b if sec == "l" else tune_a):
                s.note(pno, beat + b, l, n(p), 70, human=.02)
        beat += 16
    s.chord(gtr, beat, 6, voicing("C", "add9", 3), 60, roll=.08)
    s.chord(pno, beat, 6, [n("C5"), n("E5"), n("G5")], 54)
    s.note(bass, beat, 4, n("C2"), 64)
    return s, beat + 7


def deep_focus():
    """Steady kalimba patterns over a slow pad, no melody to follow.
    For studying or deep work."""
    s = Song(bpm=96, seed=41)
    kal = s.part(0, program=108, volume=92, reverb=70, pan=56)
    mar = s.part(1, program=12, volume=70, reverb=80, pan=78)
    pad = s.part(2, program=89, volume=56, reverb=110)
    sub = s.part(3, program=38, volume=62, reverb=20)
    prog = [("A", "m9"), ("F", "maj9"), ("C", "maj9"), ("G", "6/9")]
    beat = 0.0
    passes = 9
    for ps in range(passes):
        for i, (root, q) in enumerate(prog):
            bar = beat + i * 8  # two bars per chord, slow harmony
            v = voicing(root, q, 4)
            arp = [v[0], v[1], v[2], v[3], v[2], v[1]]
            for k in range(16):
                p = arp[k % len(arp)] + (12 if k % 7 == 6 else 0)
                s.note(kal, bar + k * .5, .45, p, 60 if k % 4 else 70,
                       human=.01, vhuman=4)
            if 1 <= ps < passes - 1:
                for k in (0, 3, 6):
                    s.note(mar, bar + k + .25, .8, v[-1] + 12, 46)
                s.note(sub, bar, 7.5, v[0] - 24, 70)
            s.note(pad, bar, 8, v[0] - 12, 48)
            s.chord(pad, bar, 8, v[1:3], 40)
        beat += 32
    s.chord(kal, beat, 4, voicing("A", "m9", 4), 52, roll=.15)
    s.note(pad, beat, 6, n("A3"), 40)
    return s, beat + 7


def breathe_with_me():
    """Music that breathes at six breaths a minute: it rises for 4 seconds
    (breathe in) and falls for 6 (breathe out). Harp climbs, harp falls."""
    s = Song(bpm=60, seed=51)
    harp = s.part(0, program=46, volume=96, reverb=95)
    pad = s.part(1, program=89, volume=80, reverb=110)
    strings = s.part(2, program=49, volume=60, reverb=110, pan=72)
    prog = [("D", "maj9"), ("B", "m9"), ("G", "maj9"), ("A", "sus2")]
    beat = 0.0
    cycles = 24  # 24 breaths = 4 minutes
    for c in range(cycles):
        root, q = prog[(c // 2) % len(prog)]
        v = voicing(root, q, 3)
        up = sorted(v + [p + 12 for p in v[1:]])
        # In: 4 beats, harp climbs, pad swells.
        for k, p in enumerate(up[:8]):
            s.note(harp, beat + k * .5, 1.6, p, 54 + k * 2, human=.01)
        s.swell(pad, beat, 4, 50, 112)
        s.swell(strings, beat, 4, 40, 96)
        # Out: 6 beats, slower fall.
        down = list(reversed(up))[:8]
        for k, p in enumerate(down):
            s.note(harp, beat + 4 + k * .72, 2, p, 62 - k * 3, human=.01)
        s.swell(pad, beat + 4, 6, 50, 112, down=True)
        s.swell(strings, beat + 4, 6, 40, 96, down=True)
        s.chord(pad, beat, 10, v, 70)
        if c >= 2:
            s.chord(strings, beat, 10, [p + 12 for p in v[1:4]], 60)
        beat += 10
    s.chord(harp, beat, 6, voicing("D", "maj9", 3), 48, roll=.2)
    return s, beat + 7


def evening_raga():
    """A slow, unhurried bansuri-style flute over a tanpura-like drone,
    in the evening raga Yaman (C D E F# G A B). For a quiet evening."""
    s = Song(bpm=58, seed=61)
    flute = s.part(0, program=73, volume=92, reverb=100, pan=70)
    drone = s.part(1, program=104, volume=74, reverb=100, pan=54)  # sitar
    hum = s.part(2, program=89, volume=50, reverb=110)
    beat = 0.0
    # Phrases from Yaman's usual movement (Ni Re Ga, Ma Dha Ni, Ga Re Sa).
    phrases = [
        [("B3", 1), ("D4", 1), ("E4", 3), (None, 1)],
        [("E4", 1), ("F#4", 1), ("G4", 1), ("A4", 2), ("G4", 1),
         ("F#4", 1), ("E4", 3)],
        [("F#4", 1), ("A4", 1), ("B4", 1), ("C5", 3), (None, 1)],
        [("C5", 1), ("B4", 1), ("A4", 1), ("G4", 1), ("F#4", 1),
         ("E4", 1), ("D4", 1), ("E4", 3)],
        [("B3", 1), ("D4", 1), ("C4", 4), (None, 2)],
        [("E4", .5), ("F#4", .5), ("G4", 1), ("A4", 1), ("B4", 1),
         ("D5", 1), ("C5", 3)],
        [("B4", 1), ("A4", 1), ("G4", 1), ("A4", 1), ("F#4", 1),
         ("E4", 2), ("D4", 1), ("C4", 4)],
    ]
    order = [0, 1, 2, 3, 4, 1, 5, 3, 6, 2, 3, 6]
    total = 4 + sum(sum(l for _, l in phrases[i]) + 2 for i in order) + 6
    # Tanpura cycle: Pa Sa Sa Sa (G C C C), each 1.5 beats, ringing long.
    t = 0.0
    while t < total:
        for k, p in enumerate(("G3", "C4", "C4", "C3")):
            s.note(drone, t + k * 1.5, 5, n(p), 58 if k == 0 else 52,
                   human=.04)
        t += 6
    s.note(hum, 0, total, n("C3"), 44)
    s.note(hum, 0, total, n("G3"), 36)
    beat = 4.0
    for i in order:
        for p, l in phrases[i]:
            if p:
                s.note(flute, beat, l * .97, n(p) + 12, 68, human=.05)
            beat += l
        beat += 2
    return s, total + 2


def starlight_lullaby():
    """A soft waltz on celesta and music box, rocking in threes.
    For falling asleep."""
    s = Song(bpm=72, seed=71)
    cel = s.part(0, program=8, volume=88, reverb=95, pan=66)
    box = s.part(1, program=10, volume=66, reverb=100, pan=48)
    pad = s.part(2, program=89, volume=50, reverb=110)
    prog = [("F", "maj7"), ("C", "add9"), ("D", "m7"), ("A#", "maj7"),
            ("F", "maj7"), ("C", "add9"), ("A#", "maj7"), ("C", "sus2")]
    tune = [("A5", 2), ("C6", 1), ("G5", 3), ("F5", 2), ("A5", 1),
            ("D5", 3), ("F5", 1.5), ("E5", .5), ("D5", 1), ("C5", 3),
            ("A5", 2), ("G5", 1), ("C5", 3), ("D5", 2), ("E5", 1),
            ("F5", 3), ("A5", 2), ("G5", 1), ("E5", 3), ("D5", 2),
            ("C5", 1), ("C5", 3)]
    beat = 0.0
    for sec in range(6):
        start = beat
        for root, q in prog + prog:  # 16 bars of three
            v = voicing(root, q, 3)
            s.note(pad, beat, 3, v[0], 46)
            s.note(cel, beat, 1, v[0] + 12, 54)
            s.chord(cel, beat + 1, .9, [v[1] + 12, v[2] + 12], 42)
            s.chord(cel, beat + 2, .9, [v[1] + 12, v[2] + 12], 38)
            beat += 3
        if sec in (1, 2, 4):
            t = start
            for p, l in tune:
                s.note(box, t, l * .95, n(p) - (12 if sec == 4 else 0),
                       64, human=.02)
                t += l
    s.chord(cel, beat, 6, [n("F4"), n("A4"), n("C5"), n("F5")], 44, roll=.1)
    s.note(pad, beat, 6, n("F3"), 40)
    return s, beat + 7


def rainy_window():
    """Piano and cello in a minor key that turns hopeful. For a heavy day,
    when you need music that sits with you."""
    s = Song(bpm=70, seed=81)
    pno = s.part(0, program=0, volume=104, reverb=85)
    cello = s.part(1, program=42, volume=88, reverb=95, pan=46)
    pad = s.part(2, program=49, volume=48, reverb=110, pan=80)
    dark = [("A", "m9"), ("F", "maj7"), ("C", "add9"), ("G", "sus2")]
    light = [("F", "maj9"), ("G", "add9"), ("A", "m7"), ("C", "maj9")]
    cello_line = [("E3", 4), ("C3", 4), ("G3", 3), ("A3", 1), ("D3", 4)]
    tune = [(0, "E5", 1.5), (1.5, "D5", .5), (2, "C5", 1), (3, "B4", 1),
            (4, "A4", 2), (6, "C5", 1), (7, "E5", 1),
            (8, "G5", 1.5), (9.5, "F5", .5), (10, "E5", 2),
            (12, "D5", 1), (13, "E5", 1), (14, "B4", 2)]
    form = ["d0", "d", "d", "l", "d", "d", "l", "l", "d", "l0"]
    beat = 0.0
    for sec in form:
        prog = light if sec.startswith("l") else dark
        for i, (root, q) in enumerate(prog):
            bar = beat + i * 4
            v = voicing(root, q, 3)
            for k, p in enumerate([v[0], v[1], v[2], v[3], v[2], v[1],
                                   v[2], v[3]]):
                s.note(pno, bar + k * .5, 1.2, p, 50 if k else 58)
            if sec not in ("d0",):
                s.chord(pad, bar, 4, [p + 12 for p in v[1:3]], 50)
        if sec in ("d", "l"):
            for b, pt, l in tune:
                s.note(pno, beat + b, l, n(pt) + (2 if sec == "l" and False
                                                  else 0), 68, human=.03)
        if sec in ("d", "l", "l0") and sec != "d0":
            t = beat
            for pt, l in cello_line:
                s.note(cello, t, l * .98, n(pt) + (5 if sec[0] == "l"
                                                   else 0), 70)
                t += l
        beat += 16
    s.chord(pno, beat, 8, voicing("C", "maj9", 3), 48, roll=.12)
    s.note(cello, beat, 6, n("C3"), 60)
    return s, beat + 8


def slow_bossa():
    """A gentle bossa nova on nylon guitar with a soft flute. Warm, easy,
    like a slow evening with chai."""
    s = Song(bpm=84, seed=91)
    gtr = s.part(0, program=24, volume=98, reverb=55, pan=56)
    flute = s.part(1, program=73, volume=80, reverb=80, pan=76)
    bass = s.part(2, program=32, volume=84, reverb=25)
    perc = s.part(9, program=40, volume=60, reverb=40)
    prog = [("D", "m9"), ("G", "7"), ("C", "maj9"), ("A", "7"),
            ("D", "m9"), ("G", "7"), ("E", "m7"), ("A", "7")]
    # Bossa comping rhythm (in 8ths over two bars).
    comp = [0, 1.5, 3, 4.5, 6]
    tune = [(0, "A5", 1.5), (1.5, "G5", .5), (2, "F5", 2),
            (4, "F5", 1), (5, "E5", 1), (6, "D5", 2),
            (8, "E5", 1), (9, "G5", 1), (10, "B5", 1.5), (11.5, "A5", .5),
            (12, "G5", 2), (14, "E5", 2)]
    beat = 0.0
    for sec in range(7):
        for i in range(0, len(prog), 2):
            for j in (0, 1):
                root, q = prog[i + j]
                bar = beat + (i + j) * 4
                v = voicing(root, q, 3)
                for c in comp:
                    if j * 4 <= c < j * 4 + 4:
                        s.chord(gtr, beat + i * 4 + c, .9, v[1:], 56, roll=.01)
                if sec > 0:
                    s.note(bass, bar, 1.4, v[0] - 12, 78)
                    s.note(bass, bar + 1.5, .5, v[0] - 5, 62)
                    s.note(bass, bar + 2, 1.4, v[0] - 5, 70)
                    s.note(bass, bar + 3.5, .5, v[0] - 12, 60)
                    for k in range(8):
                        s.note(perc, bar + k * .5, .1, 42 if k % 2 else 37,
                               30 if k % 2 else 36, vhuman=6)
        if sec in (1, 2, 4, 5):
            for half in (0, 16):
                for b, pt, l in tune:
                    s.note(flute, beat + half + b, l, n(pt) - 12 +
                           (2 if half else 0), 66, human=.03)
        beat += 32
    s.chord(gtr, beat, 6, voicing("D", "m9", 3)[1:], 50, roll=.06)
    s.note(bass, beat, 4, n("D2"), 66)
    return s, beat + 7


def open_sky():
    """Warm strings and piano that slowly build and open up. For when you
    need a little courage."""
    s = Song(bpm=76, seed=101)
    pno = s.part(0, program=0, volume=100, reverb=85)
    strings = s.part(1, program=48, volume=86, reverb=100, pan=60)
    horn = s.part(2, program=60, volume=64, reverb=100, pan=74)
    timp = s.part(3, program=47, volume=60, reverb=90)
    prog = [("C", "add9"), ("A", "m7"), ("F", "maj9"), ("G", "sus2"),
            ("C", "add9"), ("E", "m7"), ("F", "maj9"), ("G", "add9")]
    tune = [(0, "E5", 2), (2, "G5", 1), (3, "C6", 1), (4, "B5", 3),
            (7, "G5", 1), (8, "A5", 2), (10, "G5", 1), (11, "E5", 1),
            (12, "D5", 4), (16, "E5", 2), (18, "G5", 1), (19, "A5", 1),
            (20, "B5", 2), (22, "C6", 2), (24, "A5", 2), (26, "G5", 2),
            (28, "G5", 4)]
    beat = 0.0
    for sec in range(5):
        energy = sec  # builds each pass
        for i, (root, q) in enumerate(prog):
            bar = beat + i * 4
            v = voicing(root, q, 3)
            for k in range(4 if energy < 2 else 8):
                step = 1 if energy < 2 else .5
                s.note(pno, bar + k * step, step * 1.6,
                       v[k % len(v)] + (12 if k >= 4 else 0), 50 + energy * 3)
            if energy >= 1:
                s.chord(strings, bar, 4, [v[0], v[1] + 12, v[2] + 12],
                        48 + energy * 8)
            if energy >= 3:
                s.note(horn, bar, 4, v[1] + 12, 56)
                s.note(timp, bar, 1, v[0] - 12, 60)
        if sec in (1, 2, 3, 4):
            for b, pt, l in tune:
                ch = strings if sec >= 3 else pno
                s.note(ch, beat + b, l, n(pt) - (12 if ch is strings and
                                                 False else 0),
                       70 + (sec - 1) * 6, human=.02)
        beat += 32
    s.chord(strings, beat, 8, voicing("C", "add9", 3), 70)
    s.chord(pno, beat, 8, [n("C4"), n("G4"), n("E5")], 56, roll=.1)
    s.note(timp, beat, 2, n("C2"), 64)
    return s, beat + 9


TRACKS = {"moonlit_piano": moonlit_piano, "night_lofi": night_lofi,
          "morning_light": morning_light, "deep_focus": deep_focus,
          "breathe_with_me": breathe_with_me, "evening_raga": evening_raga,
          "starlight_lullaby": starlight_lullaby,
          "rainy_window": rainy_window, "slow_bossa": slow_bossa,
          "open_sky": open_sky}


def render(name, fn):
    song, end_beats = fn()
    seconds = end_beats * 60 / song.bpm
    with tempfile.TemporaryDirectory() as tmp:
        mid, raw = os.path.join(tmp, "a.mid"), os.path.join(tmp, "a.wav")
        song.save_midi(mid)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", "44100",
                        "-R", "1", "-C", "1", "-F", raw, SF2, mid],
                       check=True, stdout=subprocess.DEVNULL)
        rate, x = wavfile.read(raw)
        x = x.astype(np.float64) / 32768
        x = x[: int(seconds * rate)]
        fade = int(3 * rate)
        x[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
        meter = pyloudnorm.Meter(rate)
        x = pyloudnorm.normalize.loudness(x, meter.integrated_loudness(x),
                                          -16.0)
        peak = np.max(np.abs(x))
        if peak > 0.89:  # keep 1 dB of headroom, no clipping
            x *= 0.89 / peak
        clean = os.path.join(tmp, "b.wav")
        wavfile.write(clean, rate, (x * 32767).astype(np.int16))
        os.makedirs(OUT, exist_ok=True)
        out = os.path.join(OUT, f"{name}.m4a")
        warm = getattr(song, "warmth", 0)
        af = ["-af", f"lowpass=f={warm}:p=1"] if warm else []
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", clean, *af, "-c:a",
                        "aac", "-b:a", "160k", "-movflags", "+faststart",
                        out], check=True)
    print(f"{out}: {seconds:.0f} s, peak {20*np.log10(peak+1e-9):.1f} dBFS")


if __name__ == "__main__":
    names = sys.argv[1:] or list(TRACKS)
    for nm in names:
        render(nm, TRACKS[nm])
