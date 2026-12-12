"""Makes MindMate's soundscapes from scratch, so the app owns every sound.

Each sound is synthesised here (noise, filters and sine tones), made into a
seamless loop and saved in stereo as AAC (.m4a, 192 kbps) in
assets/sounds/, a format every phone, tablet and desktop can play. Nothing is sampled
from anyone else's recordings, so no credit or licence is needed.

Run from the repository root:
    python3 tools/sounds/make_sounds.py
Needs numpy, scipy, pyloudnorm and ffmpeg.
"""

import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
import pyloudnorm
from scipy import signal

RATE = 44100
OUT = os.path.join("assets", "sounds")
rng = np.random.default_rng(7)


def sos(kind, freq, order=2):
    return signal.butter(order, freq, btype=kind, fs=RATE, output="sos")


def filt(x, kind, freq, order=2):
    return signal.sosfilt(sos(kind, freq, order), x)


def white(n):
    return rng.standard_normal(n)


def pink(n):
    # Voss-style approximation: white noise through a -3 dB/octave filter.
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, white(n))


def brown(n):
    x = np.cumsum(white(n))
    x = filt(x, "highpass", 20)  # remove drift
    return x


def norm(x, peak=0.5):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def loop(x, seconds, fade=4.0):
    """Cuts [x] to [seconds] and crossfades its tail into its head so it
    repeats with no seam."""
    n, f = int(seconds * RATE), int(fade * RATE)
    assert len(x) >= n + f
    body = x[:n].copy()
    tail = x[n : n + f]
    ramp = np.linspace(0, 1, f)
    body[:f] = body[:f] * np.sqrt(ramp) + tail * np.sqrt(1 - ramp)
    return body


def slow_lfo(n, period, depth, phase=0.0):
    t = np.arange(n) / RATE
    return 1 - depth / 2 + depth / 2 * np.sin(2 * np.pi * t / period + phase)


# ---------- the sounds ----------


def rain(sec):
    n = int((sec + 5) * RATE)
    bed = filt(pink(n), "bandpass", [400, 7000])
    bed *= slow_lfo(n, 23, 0.25)
    rumble = filt(brown(n), "lowpass", 180) * 0.6
    drops = np.zeros(n)
    t = 0
    while t < n - RATE:
        t += int(rng.exponential(RATE / 38))
        length = int(RATE * rng.uniform(0.004, 0.02))
        burst = white(length) * np.exp(-np.linspace(0, 7, length))
        f0 = rng.uniform(1500, 6000)
        burst = filt(burst, "bandpass", [f0 * 0.7, min(f0 * 1.4, 18000)])
        drops[t : t + length] += burst * rng.uniform(0.2, 1.0)
    x = norm(bed) + norm(rumble, 0.25) + norm(drops, 0.35)
    return loop(norm(x, 0.6), sec)


def ocean(sec):
    n = int((sec + 5) * RATE)
    noise = pink(n)
    # Waves: smooth swells every 7–12 seconds.
    env = np.zeros(n)
    t = 0
    while t < n:
        period = rng.uniform(7, 12)
        length = int(period * RATE)
        k = np.linspace(0, 1, length)
        swell = (np.sin(np.pi * k) ** 2) * (k ** 0.6) * rng.uniform(0.7, 1.0)
        end = min(n, t + length)
        env[t:end] = np.maximum(env[t:end], swell[: end - t])
        t += int(length * rng.uniform(0.55, 0.8))
    env = filt(env, "lowpass", 2) * 0.85 + 0.15
    dark = filt(noise, "lowpass", 500)
    bright = filt(noise, "bandpass", [800, 5000])
    x = norm(dark) * env + norm(bright) * env ** 2.2 * 0.6
    return loop(norm(x, 0.6), sec)


def night(sec):
    n = int((sec + 5) * RATE)
    wind = filt(pink(n), "bandpass", [150, 1200]) * slow_lfo(n, 17, 0.6)
    crickets = np.zeros(n)
    t = np.arange(n) / RATE
    for voice in range(3):
        f = rng.uniform(4200, 5200)
        tone = np.sin(2 * np.pi * f * t)
        gate = np.zeros(n)
        pos = int(rng.uniform(0, 2) * RATE)
        while pos < n:
            # A chirp: 3–5 quick pulses.
            for _ in range(rng.integers(3, 6)):
                ln = int(0.018 * RATE)
                if pos + ln >= n:
                    break
                gate[pos : pos + ln] = np.hanning(ln)
                pos += int(0.045 * RATE)
            pos += int(rng.uniform(0.5, 1.6) * RATE)
        pan = rng.uniform(0.4, 1.0)
        crickets += tone * gate * pan
    x = norm(wind, 0.4) + norm(crickets, 0.12)
    return loop(norm(x, 0.5), sec)


def drone(sec):
    n = int((sec + 8) * RATE)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    # A soft open chord around D: D2, A2, D3, E3, A3, F#4.
    for f, amp in [(73.42, 1), (110, 0.8), (146.83, 0.6), (164.81, 0.35),
                   (220, 0.4), (369.99, 0.15)]:
        for detune in (-0.25, 0.25):
            phase = rng.uniform(0, 2 * np.pi)
            x += amp * np.sin(2 * np.pi * (f + detune) * t + phase) * \
                slow_lfo(n, rng.uniform(9, 19), 0.5, phase)
    air = filt(pink(n), "bandpass", [300, 2500]) * 0.02
    x = filt(x, "lowpass", 1200) + air * np.max(np.abs(x))
    return loop(norm(x, 0.5), sec, fade=6)


def bowl_strike(f, seconds, gain=1.0):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    # Singing-bowl partials are not whole multiples of the base note.
    for ratio, amp, decay in [(1, 1, 0.35), (2.71, 0.5, 0.6), (5.15, 0.25, 1.0),
                              (8.43, 0.1, 1.6)]:
        beat = 1 + 0.15 * np.sin(2 * np.pi * rng.uniform(0.6, 1.8) * t)
        x += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-decay * t) * beat
    attack = np.minimum(1, t / 0.004)
    return x * attack * gain


def bowls(sec):
    n = int((sec + 8) * RATE)
    bed = drone(sec + 8)
    bed = np.pad(bed, (0, max(0, n - len(bed))))[:n] * 0.35
    x = bed.copy()
    notes = [196.0, 261.63, 220.0, 293.66]
    pos, i = int(1.0 * RATE), 0
    while pos < n:
        strike = bowl_strike(notes[i % len(notes)], 12, rng.uniform(0.25, 0.4))
        end = min(n, pos + len(strike))
        x[pos:end] += strike[: end - pos]
        pos += int(rng.uniform(9, 13) * RATE)
        i += 1
    return loop(norm(x, 0.55), sec, fade=6)


def brown_noise(sec):
    n = int((sec + 5) * RATE)
    x = filt(brown(n), "lowpass", 900)
    return loop(norm(x, 0.5), sec)


def chime():
    x = bowl_strike(392.0, 5, 1.0)
    fade = np.linspace(1, 0, len(x)) ** 0.5
    return norm(x * fade, 0.6)


def cue(f0, f1, seconds):
    """A soft glass-like tone gliding from f0 to f1: the breath cues. Rising
    means breathe in, falling means breathe out."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    k = t / seconds
    f = f0 + (f1 - f0) * (k * k * (3 - 2 * k))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    env = np.minimum(1, t / 0.08) * np.exp(-2.2 * t)
    return norm(x * env, 0.6)


def breath(seconds, inhale, sip=False):
    """A natural breath, made from air noise shaped the way a breath sounds:
    breathing in through the nose is lighter and higher, with the airflow
    building then easing; breathing out through the mouth is a softer,
    lower "haaa" that starts full and slowly fades. [sip] is the short
    extra breath in of the calm sigh."""
    n = int(seconds * RATE)
    t = np.linspace(0, 1, n)
    noise = pink(n) + 0.35 * white(n)
    if inhale:
        air = filt(noise, "bandpass", [700, 5200], order=2)
        body = filt(noise, "bandpass", [1800, 3200], order=2)  # nasal hiss
        x = norm(air) + 0.55 * norm(body)
        rise = 0.35 if sip else 0.6
        env = np.where(t < rise, np.sin(np.pi / 2 * t / rise) ** 1.6,
                       np.cos(np.pi / 2 * (t - rise) / (1 - rise)) ** 1.2)
    else:
        air = filt(noise, "bandpass", [180, 2200], order=2)
        breathy = filt(noise, "bandpass", [600, 1400], order=2)  # soft "haa"
        x = norm(air) + 0.6 * norm(breathy)
        env = np.minimum(1, t / 0.08) * (1 - t) ** 1.4
    # The flow of air is never perfectly steady.
    wobble = 1 + 0.12 * filt(white(n), "lowpass", 6)
    x = x * env * np.clip(wobble / (np.abs(wobble).max() + 1e-9), 0.6, 1)
    fade = int(0.03 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    return norm(x, 0.6)


# ---------- saving ----------


def stereo(make, noisy):
    """Noise-based sounds: two independent takes, blended, so the sound
    is wide and natural. Tonal sounds: the same take with a tiny delay
    on one side, so it is wide but still in tune with itself."""
    a = make()
    if noisy:
        b = make()
        m = min(len(a), len(b))
        a, b = a[:m], b[:m]
        return np.stack([0.8 * a + 0.2 * b, 0.2 * a + 0.8 * b], axis=1)
    d = int(0.011 * RATE)
    right = np.concatenate([a[-d:], a[:-d]])  # wraps, so the loop stays seamless
    return np.stack([a, 0.85 * right + 0.15 * a], axis=1)


def save(name, x, lufs=-20.0):
    os.makedirs(OUT, exist_ok=True)
    meter = pyloudnorm.Meter(RATE)
    x = pyloudnorm.normalize.loudness(x, meter.integrated_loudness(x), lufs)
    peak = np.max(np.abs(x))
    if peak > 0.89:  # 1 dB of headroom: never clips on any speaker
        x *= 0.89 / peak
    pcm = (x * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm.tobytes())
        out = os.path.join(OUT, name + ".m4a")
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "aac",
             "-b:a", "192k", "-movflags", "+faststart", out],
            check=True,
        )
    print(f"{out}: {os.path.getsize(out) // 1024} KB")


def main():
    sounds = {  # name: (maker, noise-based?)
        "rain": (lambda: rain(60), True),
        "ocean": (lambda: ocean(72), True),
        "night": (lambda: night(60), True),
        "brown": (lambda: brown_noise(45), True),
        "drone": (lambda: drone(60), False),
        "bowls": (lambda: bowls(72), False),
        "chime": (chime, False),
    }
    # Breath sounds, one for each step length the breathing patterns use.
    for secs in (1.5, 2, 3, 4):
        sounds[f"breath_in_{int(secs * 10)}"] = (
            lambda secs=secs: breath(secs, inhale=True), True)
    for secs in (3, 4, 4.5, 5, 6):
        sounds[f"breath_out_{int(secs * 10)}"] = (
            lambda secs=secs: breath(secs, inhale=False), True)
    sounds["breath_sip"] = (lambda: breath(1, inhale=True, sip=True), True)
    for name in sys.argv[1:] or list(sounds):
        make, noisy = sounds[name]
        save(name, stereo(make, noisy),
             -18.0 if name == "chime" else -23.0 if name.startswith("breath")
             else -20.0)


if __name__ == "__main__":
    main()
