"""The sound kit shared by build_audio.py: filters, envelopes, a formant voice, musical
instruments and drums, all made from numpy arrays, plus writing the results to disk.

Everything here is mono float arrays at SR unless it says otherwise. Stereo is (n, 2).
"""

import os
import wave
import zlib

import numpy as np

SR = 44100
TAU = 2 * np.pi


def rng_for(name):
    """A generator seeded from a name, so rebuilding a sound gives the same one."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def secs(duration):
    return int(round(duration * SR))


def times(duration):
    return np.arange(secs(duration)) / SR


def db(value):
    return 10 ** (value / 20)


# -- shaping -------------------------------------------------------------------

def filt(x, lo=0.0, hi=0.0, order=2, circular=False, sr=SR):
    """Band-limits x between lo and hi Hz (0 leaves that side open). circular treats x as a
    loop, so its ends still meet."""
    n = len(x)
    size = n if circular else n + secs(0.05)
    f = np.maximum(np.fft.rfftfreq(size, 1 / sr), 1e-3)
    gain = np.ones(len(f))
    if lo > 0:
        gain /= np.sqrt(1 + (lo / f) ** (2 * order))
    if hi > 0:
        gain /= np.sqrt(1 + (f / hi) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, size) * gain, size)[:n]


def env(n, attack, decay):
    """A quick rise, then an exponential fall. decay is the time to fall to about a third."""
    t = np.arange(n) / SR
    return np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-np.maximum(t - attack, 0) / decay)


def fade(x, fade_in=0.002, fade_out=0.01):
    x = x.copy()
    a, b = min(secs(fade_in), len(x)), min(secs(fade_out), len(x))
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def curve(n, points):
    """Straight lines through (position 0-1, value) points, over n samples."""
    p = np.array(points, float)
    return np.interp(np.linspace(0, 1, n), p[:, 0], p[:, 1])


def mix(duration, *parts):
    """Adds (start seconds, gain, sound) parts into one sound."""
    out = np.zeros(secs(duration))
    for start, gain, sound in parts:
        i = secs(start)
        m = min(len(sound), len(out) - i)
        if m > 0:
            out[i:i + m] += sound[:m] * gain
    return out


def modes(duration, freqs, amps, decays):
    """Something struck: each frequency rings and dies away by itself."""
    t = times(duration)
    out = np.zeros(len(t))
    for f, a, d in zip(freqs, amps, decays):
        out += a * np.sin(TAU * f * t) * np.exp(-t / d)
    return fade(out, 0.0008, 0.01)


def noise(duration, r):
    return r.standard_normal(secs(duration))


def reverb(x, seconds, amount, r, circular=False, bright=5000):
    """Room sound. Stereo in, stereo out. circular wraps the tail round to the start."""
    n = len(x)
    m = secs(seconds)
    size = n if circular else n + m
    out = np.zeros((size, 2))
    out[:n] += x
    for ch in range(2):
        tail = filt(r.standard_normal(m) * np.exp(-6.9 * np.arange(m) / m), 200, bright, 1)
        tail /= np.sqrt(np.sum(tail ** 2))
        wet = np.fft.irfft(np.fft.rfft(x[:, ch], size) * np.fft.rfft(tail, size), size)
        out[:, ch] += wet * amount
    return out


def stereo(x, pan=0.0):
    """pan runs from -1 (left) to 1 (right)."""
    a = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * np.sqrt(2)


# -- voices --------------------------------------------------------------------

# The first four resonances of the mouth for each sound, in Hz.
VOWELS = {
    "a": (730, 1090, 2440, 3400), "e": (530, 1840, 2480, 3500), "i": (270, 2290, 3010, 3700),
    "o": (570, 840, 2410, 3300), "u": (300, 870, 2240, 3300), "uh": (640, 1190, 2390, 3400),
    "m": (250, 1000, 2100, 3000),
}
_WIDTHS = np.array([90, 120, 170, 250])
_LEVELS = np.array([1.0, 0.6, 0.35, 0.2])


def voice(duration, pitch, mouth, loud, r, size=1.0, breath=0.05, growl=0.0, sr=SR):
    """Someone saying something without words.

    pitch and loud are (position, value) points. mouth is (position, VOWELS key) points, which
    it glides between. size scales the resonances: above 1 is a smaller head. growl roughens it.
    """
    n = int(duration * sr)
    f0 = curve(n, pitch)
    wobble = np.interp(np.arange(n), np.arange(0, n + 800, 400), r.standard_normal(len(np.arange(0, n + 800, 400))))
    f0 = f0 * (1 + 0.012 * wobble)
    phase = np.cumsum(f0) * TAU / sr
    at = [p[0] for p in mouth]
    shape = np.array([VOWELS[p[1]] for p in mouth], float) * size
    formants = [np.interp(np.linspace(0, 1, n), at, shape[:, j]) for j in range(4)]
    out = np.zeros(n)
    top = min(7000, sr * 0.45)
    for k in range(1, int(top / f0.min()) + 1):
        fk = k * f0
        amp = sum(_LEVELS[j] / np.sqrt(1 + ((fk - formants[j]) / _WIDTHS[j]) ** 2) for j in range(4))
        out += np.where(fk < top, amp, 0) * np.sin(k * phase + r.random() * TAU) / k ** 0.8
    if growl:
        out *= 1 - growl * (0.5 + 0.5 * np.sin(phase / 2)) * (0.8 + 0.2 * wobble)
    air = r.standard_normal(n)
    f = np.maximum(np.fft.rfftfreq(n, 1 / sr), 1)
    mid = shape.mean(0)
    colour = sum(_LEVELS[j] / np.sqrt(1 + ((f - mid[j]) / (_WIDTHS[j] * 3)) ** 2) for j in range(4))
    air = np.fft.irfft(np.fft.rfft(air) * colour, n)
    out = out + air * breath * 4
    return out * curve(n, loud)


# -- instruments ---------------------------------------------------------------

def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def _release(x, duration, tail=0.06):
    """Lets go of a note at its end."""
    n, m = min(secs(duration), len(x)), secs(tail)
    out = x[:n + m].copy()
    k = len(out) - n
    if k > 0:
        out[n:] *= np.linspace(1, 0, k) ** 2
    return fade(out, 0.001, 0.004)


def pluck(midi, duration, bright=0.8, ring=1.0, where=0.2, top=7000):
    """A plucked string. where is how far along it's plucked, bright how much edge it has."""
    f = hz(midi)
    t = times(duration + 0.06)
    out = np.zeros(len(t))
    for k in range(1, min(int(top / f), 28) + 1):
        amp = np.sin(np.pi * k * where) * bright ** (k - 1) / k ** 0.6
        out += amp * np.sin(TAU * f * k * np.sqrt(1 + 0.0002 * k * k) * t) * np.exp(-t * (1 + 0.35 * k) / ring)
    return _release(out, duration)


def upright_bass(midi, duration, r):
    out = pluck(midi, duration, 0.72, 1.3, 0.28, 2500)
    thump = filt(noise(0.03, r), 80, 900) * env(secs(0.03), 0.001, 0.008)
    out[:len(thump)] += thump * 0.5
    return out


def pizzicato(midi, duration, r):
    return pluck(midi, min(duration, 0.4), 0.7, 0.32, 0.33, 5000)


def nylon(midi, duration, r):
    return pluck(midi, duration, 0.75, 0.9, 0.25, 5000)


def twang(midi, duration, r):
    out = pluck(midi, duration, 0.9, 1.2, 0.12, 6500)
    t = np.arange(len(out)) / SR
    return np.tanh(out * 1.6) * (0.8 + 0.2 * np.sin(TAU * 5.5 * t))


def vibes(midi, duration, r):
    f, t = hz(midi), times(max(duration, 0.3) + 0.35)
    out = np.sin(TAU * f * t) * np.exp(-t / 1.3)
    out += 0.22 * np.sin(TAU * f * 4 * t) * np.exp(-t / 0.4)
    out += 0.05 * np.sin(TAU * f * 10 * t) * np.exp(-t / 0.08)
    return _release(out * (0.85 + 0.15 * np.sin(TAU * 5 * t)), len(t) / SR - 0.25, 0.25)


def music_box(midi, duration, r):
    """A comb of steel teeth: a pure note with a little tink on the front."""
    f = hz(midi)
    x = modes(1.4, [f, f * 2.0, f * 5.4, f * 9.1], [1, .25, .2, .08], [.5, .25, .06, .02])
    return fade(x, .001, .1)


def marimba(midi, duration, r):
    f = hz(midi)
    x = modes(.7, [f, f * 3.93, f * 9.4], [1, .35, .12], [.16, .05, .015])
    return fade(x, .001, .05)


def _blown(midi, duration, amps, attack, vibrato, sag=0.0):
    t = times(duration + 0.08)
    depth = vibrato * np.clip((t - 0.18) / 0.3, 0, 1)
    f = hz(midi) * (1 + depth * np.sin(TAU * 5.3 * t) - sag * np.exp(-t / 0.04))
    phase = np.cumsum(f) * TAU / SR
    out = np.zeros(len(t))
    for k, a in enumerate(amps, 1):
        if hz(midi) * k < 9000:
            out += a * np.sin(k * phase)
    return _release(out * np.minimum(t / attack, 1) * (0.8 + 0.2 * np.exp(-t / 0.15)), duration, 0.08)


def muted_trumpet(midi, duration, r):
    f = hz(midi)
    amps = [(0.25 + 1.0 / (1 + ((k * f - 1700) / 600) ** 2)) / k ** 0.35 for k in range(1, 14)]
    return _blown(midi, duration, amps, 0.03, 0.007, 0.03) * 0.5


def flute(midi, duration, r):
    out = _blown(midi, duration, [1, 0.28, 0.12, 0.04], 0.05, 0.006)
    air = filt(noise(len(out) / SR, r)[:len(out)], hz(midi), 6000, 1)
    return out + fade(air * 0.03, 0.03, 0.08)


def accordion(midi, duration, r):
    amps = [1 / k ** 1.1 * (1.3 if k % 2 else 0.8) for k in range(1, 12)]
    a = _blown(midi, duration, amps, 0.035, 0.0)
    b = _blown(midi + 0.12, duration, amps, 0.045, 0.0)
    return (a + b) * 0.4


def brass(midi, duration, r):
    """A stab from a small section: bright at the front, closing as it dies."""
    t = times(duration + 0.08)
    out = np.zeros(len(t))
    cut = 700 + 3600 * np.minimum(t / 0.03, 1) * np.exp(-t / 0.16)
    for detune in (-0.07, 0.0, 0.08):
        f = hz(midi + detune)
        for k in range(1, min(int(8000 / f), 24) + 1):
            out += np.exp(-k * f / cut) / k ** 0.4 * np.sin(TAU * k * f * t + r.random() * TAU)
    return _release(out * np.minimum(t / 0.012, 1) * 0.5, duration, 0.08)


def strings(midi, duration, r, tremolo=0.0):
    t = times(duration + 0.12)
    out = np.zeros(len(t))
    for detune in (-0.09, 0.02, 0.1):
        f = hz(midi + detune)
        wob = 0.02 * np.sin(TAU * 5 * t + r.random() * TAU)
        for k in range(1, min(int(5000 / f), 16) + 1):
            out += np.sin(TAU * k * f * t + k * wob + r.random() * TAU) / k ** 1.3
    out *= np.minimum(t / 0.08, 1)
    if tremolo:
        out *= 0.55 + 0.45 * np.sin(TAU * tremolo * t)
    return _release(out * 0.35, duration, 0.12)


# -- drums ---------------------------------------------------------------------

def kick(r):
    t = times(0.28)
    f = 46 + 75 * np.exp(-t / 0.025)
    return fade(np.sin(np.cumsum(f) * TAU / SR) * np.exp(-t / 0.09), 0.001)


def snare(r):
    body = modes(0.2, [185, 330], [0.6, 0.3], [0.05, 0.03])
    return body + filt(noise(0.2, r), 900, 9000) * env(secs(0.2), 0.001, 0.05) * 0.5


def brush(r, length=0.09):
    return filt(noise(length * 3, r), 1200, 8000, 1) * env(secs(length * 3), 0.012, length * 0.6) * 0.5


def hat(r, length=0.025):
    return filt(noise(length * 6, r), 6500, 15000) * env(secs(length * 6), 0.0008, length) * 0.6


def ride(r):
    f = np.array([3120, 4170, 5230, 6410, 7340, 8850])
    ping = modes(0.6, f, 0.12 / np.arange(1, 7) ** 0.3, 0.25 / np.arange(1, 7) ** 0.5)
    return ping + filt(noise(0.6, r), 5000, 13000) * env(secs(0.6), 0.001, 0.1) * 0.12


def rim(r):
    return modes(0.09, [1680, 2450, 820], [0.6, 0.35, 0.4], [0.012, 0.008, 0.016])


def anvil(r, up=1.0):
    """A hammer on steel."""
    return modes(.5, np.array([1180, 2370, 3190, 4870]) * up * r.uniform(.99, 1.01), [1, .6, .5, .25], [.11, .07, .05, .02])


def shaker(r):
    return filt(noise(0.1, r), 4500, 12000) * env(secs(0.1), 0.018, 0.022) * 0.6


def bongo(r, f=290):
    t = times(0.25)
    return fade(np.sin(TAU * (f * t + 1.2 * (1 - np.exp(-t / 0.015)))) * np.exp(-t / 0.07), 0.001)


def crash(r):
    return filt(noise(1.8, r), 2500, 14000, 1) * env(secs(1.8), 0.002, 0.45) * 0.5


# -- saving --------------------------------------------------------------------

def peak(x, level=-3.0):
    return x / max(np.abs(x).max(), 1e-9) * db(level)


def loudness(x, level=-20.0):
    """Sets the average level, and rounds off any peaks that would clip."""
    x = x / max(np.sqrt(np.mean(x ** 2)), 1e-9) * db(level)
    over = np.abs(x) > 0.7
    x[over] = np.sign(x[over]) * (0.7 + 0.28 * np.tanh((np.abs(x[over]) - 0.7) / 0.28))
    return x


def save_wav(path, x):
    """For short one-shots: mono, 16 bit."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(data.tobytes())


def save_ogg(path, x, kbps):
    """For loops and music, which keep their exact length, so they loop cleanly."""
    import aud  # Blender's audio module
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if x.ndim == 1:
        x = x[:, None]
    sound = aud.Sound.buffer(np.ascontiguousarray(x, np.float32), SR)
    sound.write(path, SR, x.shape[1], aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS,
                kbps * 1000, 1024)
