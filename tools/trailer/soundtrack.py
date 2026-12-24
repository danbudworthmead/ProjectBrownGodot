"""The trailer's sound: the game's own tune, scored to the cut, over the sound the game made
while each shot was filmed and a few noises it hasn't got. Run by trailer.ps1, in Blender's
Python for its numpy. Writes screenshots/trailer/soundtrack.wav.
"""

import json
import os
import struct
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path[:0] = [HERE, os.path.join(ROOT, "tools", "audio")]
import cut  # noqa: E402
import music  # noqa: E402
import synth as s  # noqa: E402

FILMS = os.path.join(ROOT, "screenshots", "trailer")
SOUNDS = os.path.join(ROOT, "assets", "audio", "sounds")
SR = s.SR
BAR = 2.0
KEY = 38

START = {shot: first / cut.FPS for shot, first, _, _ in cut.timeline()}
LENGTH = {shot: length for shot, _, length in cut.CUT}
track = np.zeros((s.secs(cut.total_frames() / cut.FPS), 2))


def put(at, x, gain=1.0, pan=0.0):
    """Lays a sound on the track at a time in seconds. gain is in dB."""
    if x.ndim == 1:
        x = s.stereo(x, pan)
    i = int(at * SR)
    if i < 0:
        x, i = x[-i:], 0
    x = x[:max(0, len(track) - i)]
    track[i:i + len(x)] += x * s.db(gain)


# -- what the game made --------------------------------------------------------

def film_sound(shot):
    """The sound of a film, from the frame the shot begins."""
    with open(os.path.join(FILMS, shot + ".json")) as f:
        begin = json.load(f)["begin"]
    parts, rate = [], 48000
    with open(os.path.join(FILMS, shot + ".avi"), "rb") as f:
        f.seek(12)
        while len(head := f.read(8)) == 8:
            kind, size = head[:4], struct.unpack("<I", head[4:])[0]
            if kind == b"LIST" and f.read(4) == b"movi":
                continue
            if kind == b"LIST":
                f.seek(size - 4 + size % 2, 1)
            elif kind[2:] == b"wb":
                parts.append(f.read(size))
                f.seek(size % 2, 1)
            else:
                f.seek(size + size % 2, 1)
    x = np.frombuffer(b"".join(parts), "<i2").reshape(-1, 2) / 32768
    x = x[int(begin / cut.FPS * rate):]
    # To the rate everything else is at.
    n = int(len(x) * SR / rate)
    grid = np.arange(n) * rate / SR
    return np.stack([np.interp(grid, np.arange(len(x)), x[:, i]) for i in (0, 1)], 1)


def recorded(name):
    """One of the game's sounds."""
    with wave.open(os.path.join(SOUNDS, name + ".wav")) as f:
        return np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768


# How loud each shot's own sound is, in dB. The rest are at -5, and the silences are silent.
FILMED = {"close_up": None, "stare": None, "cubicle": None, "badge": None, "street": -12, "quiet_diner": -4,
          "doors_burst": -2, "tackle": -4, "fly_restaurant": -14, "fly_office": -14, "fly_site": -14,
          "fly_museum": -14, "fly_hospital": -14, "dark": -2, "chef_chase": -3}
for shot, start, length in cut.CUT:
    level = FILMED.get(shot, -5)
    if level is None or shot.startswith("card"):
        continue
    x = film_sound(shot)[s.secs(start):s.secs(start + length)]
    put(START[shot], np.stack([s.fade(x[:, i], .01, .03) for i in (0, 1)], 1), level)


# -- noises --------------------------------------------------------------------

r = s.rng_for("trailer")


def gurgle(duration, deep=1.0):
    """A stomach with something to say: a string of bubbles in a wet pipe."""
    n = s.secs(duration)
    out = np.zeros(n)
    at = 0.0
    while at < duration - .1:
        through = at / duration
        f = deep * (95 + 130 * np.sin(np.pi * through) + r.uniform(-25, 25))
        length = r.uniform(.05, .13)
        t = s.times(length)
        bubble = np.sin(s.TAU * np.cumsum(f * (1 + 1.3 * (t / length) ** 2)) / SR) * np.sin(np.pi * t / length) ** .7
        i = s.secs(at)
        m = min(len(bubble), n - i)
        out[i:i + m] += bubble[:m] * r.uniform(.5, 1)
        at += length * r.uniform(.45, .9)
    t = s.times(duration)
    growl = s.voice(duration, [(0, 62 * deep), (.4, 88 * deep), (.75, 70 * deep), (1, 48 * deep)], [(0, "u"), (.5, "o"), (1, "u")],
                    [(0, 0), (.15, 1), (.6, .8), (1, 0)], r, size=.6, breath=.02, growl=.8)[:n]
    out = s.filt(out, 60, 900) + .5 * growl / max(np.abs(growl).max(), 1e-9)
    return s.peak(out * s.curve(n, [(0, 0), (.08, 1), (.8, .9), (1, 0)]), -3)


def scream(duration):
    """A grown man, an octave higher than he meant to go. It cracks on the way up, wobbles, and
    is cut off."""
    at = np.linspace(.12, .96, 60)
    held = 640 + 45 * np.sin(np.pi * at) + 24 * np.sin(s.TAU * 6.6 * at * duration) * np.clip(at * 3, 0, 1)
    pitch = [(0, 300), (.035, 430), (.05, 560), (.1, 660), *zip(at, held), (1, 560)]
    x = s.voice(duration, pitch, [(0, "e"), (.08, "a"), (.9, "a"), (1, "uh")],
                [(0, 0), (.03, .8), (.12, 1), (.93, .92), (.985, .5), (1, 0)], r, size=1.04, breath=.07, growl=.28)
    # Hoarse: driven harder than it can take.
    x = np.tanh(2.2 * x / np.abs(x).max())
    return s.peak(s.filt(x, 220, 7500), -3)


def whoosh(duration=.32):
    n = s.secs(duration)
    x = s.noise(duration, r)
    sweep = np.linspace(0, 1, n) ** 2
    return s.peak(s.filt(x, 300, 1500) * (1 - sweep) * sweep * 2 + s.filt(x, 1500, 9000) * sweep ** 2, -8)


def chord_hit(root, notes=(0, 3, 7, 12), big=False):
    """The band all at once, with a cymbal."""
    long = 1.3 if big else .5
    parts = [(0, .9, s.kick(r)), (0, .5, s.snare(r)), (0, .55 if big else .35, s.crash(r)),
             (0, .9, s.upright_bass(root, 1.2, r))]
    for i, note in enumerate(notes):
        parts.append((0, .34, s.brass(root + 12 + note, long, r)))
        parts.append((0, .2, s.brass(root + 24 + note, long, r)))
    x = s.mix(2.2, *parts)
    return s.reverb(s.stereo(s.peak(x, -3)), 1.8 if big else 1.0, .3, r)


def smash():
    """Crockery and cutlery, everywhere."""
    x = np.zeros((s.secs(2.2), 2))
    for i in range(16):
        name = f"cutlery_{i % 6 + 1}" if i % 3 else f"plate_down_{i % 3 + 1}"
        piece = recorded(name)
        at = s.secs(abs(r.normal(0, .22)) + .02 * i)
        x[at:at + len(piece)] += s.stereo(piece, r.uniform(-.8, .8))[:len(x) - at] * r.uniform(.4, 1)
    for i in range(14):
        f = r.uniform(2200, 6800)
        piece = s.stereo(s.modes(.4, [f, f * 1.51, f * 2.3], [1, .6, .3], [.09, .06, .03]), r.uniform(-.8, .8))
        at = s.secs(abs(r.normal(0.05, .3)))
        x[at:at + len(piece)] += piece[:len(x) - at] * .16
    return x


def thud():
    t = s.times(.5)
    low = np.sin(s.TAU * np.cumsum(38 + 60 * np.exp(-t / .04)) / SR) * np.exp(-t / .14)
    return s.peak(low + s.filt(s.noise(.5, r), 60, 1400) * np.exp(-t / .05) * .6, -2)


# The cab goes by.
t = s.times(4.2)
near = np.exp(-((t - 1.45) / .75) ** 2)
engine = np.sign(np.sin(s.TAU * np.cumsum(62 - 9 * np.tanh((t - 1.45) * 2)) / SR)) * .3
put(START["street"], s.filt(engine + s.noise(4.2, r)[:len(t)] * .5, 50, 900) * near, -9)
for i, at in enumerate((.75, 1.0)):
    m = s.times(.13 if i == 0 else .3)
    toot = sum(np.sin(s.TAU * f * k * m) / k for f in (415, 523) for k in (1, 2, 3, 5))
    put(START["street"] + at, s.fade(toot, .01, .05) * .12, -7, -.3 + .3 * i)

# He's in, and everything stops.
burst = START["doors_burst"] + 1.11
put(burst, recorded("door_shut_1"), 4)
put(burst, thud(), -3)
bang = s.mix(1.2, *[(0, .3, s.brass(KEY + n, .9, r)) for n in (12, 18, 23, 24, 30, 35)], (0, 1, s.kick(r)), (0, .6, s.crash(r)))
put(burst, s.reverb(s.stereo(s.peak(bang, -3)), 1.4, .35, r), -7)
# From the door flying open until he stops in the close-up.
put(burst + .06, s.reverb(s.stereo(scream(START["close_up"] + 1.25 - burst - .06)), .5, .14, r), -3)
put(burst + .02, recorded("door_bell_1"), -4, .2)

put(START["close_up"] + 2.07, gurgle(1.45), -3)
put(START["stare"] + .16, recorded("cutlery_2"), 2, -.3)
put(START["stare"] + .2, recorded("customer_gasp_1"), -9, -.2)
put(START["stare"] + 1.75, gurgle(.5, 1.5), -10)

# In the cubicle.
loo = START["cubicle"]
for i in range(14):
    put(loo + .08 + i * .083, recorded(f"step_tile_{i % 5 + 1}"), -12 + (i % 2) * 2, .1)
strain = s.voice(1.75, [(0, 105), (.5, 128), (.9, 185), (1, 190)], [(0, "m"), (.6, "m"), (1, "i")],
                 [(0, 0), (.2, .45), (.85, 1), (1, 0)], r, breath=.05, growl=.55)
put(loo + 1.55, s.peak(strain, -5), -3)
m = s.times(.11)
plop = np.sin(s.TAU * np.cumsum(260 + 900 * (m / .11) ** 2) / SR) * np.sin(np.pi * m / .11)
put(loo + 3.4, s.reverb(s.stereo(plop), .5, .3, r), -4)
put(loo + 3.47, recorded("splash_1"), -9)
relief = s.voice(1.35, [(0, 215), (.12, 235), (1, 95)], [(0, "a"), (.6, "a"), (1, "uh")],
                 [(0, 0), (.08, 1), (.5, .6), (1, 0)], r, breath=.22)
put(loo + 3.85, s.peak(relief, -5), -3)
flush = recorded("flush_1")
put(loo + 5.35, s.fade(flush[:s.secs(2.6)], .01, .8), 0)

# Shouts.
for shot, name, at, level in (
        ("sneak_museum", "watchman_hmph_1", 1.2, -4), ("key_kitchen", "cook_huh_1", 2.45, 0), ("key_office", "boss_hmph_1", .9, -6),
        ("disguise_pass", "nurse_hello_1", 1.0, 0), ("dark", "watchman_huh_1", .7, -3), ("dark", "watchman_huh_2", 2.4, -5),
        ("chase_title", "waiter_hey_1", .5, -2), ("chase_title", "cook_hey_2", 1.6, -2), ("chase_title", "waiter_hey_3", 2.9, -2),
        ("chef_chase", "cook_hey_1", .15, 0), ("chef_chase", "cook_hey_3", 1.5, 0),
        ("chase_boss", "boss_hey_1", .1, 0), ("chase_builder", "foreman_hey_1", .1, 0),
        ("chase_curator", "curator_hey_1", .1, 0), ("chase_nurse", "nurse_hey_1", .1, 0),
        ("tackle", "waiter_hey_2", .12, 2)):
    put(START[shot] + at, recorded(name), level)

hit = START["tackle"] + .66
put(hit, thud(), 1)
put(hit + .18, thud(), -3)
put(hit + .05, smash(), -4)
m = s.times(.7)
put(START["tackle"] + 1.92, s.modes(.7, [2650, 4100, 6900], [1, .5, .3], [.22, .12, .05]) * .4, -4, .3)


# -- the music -----------------------------------------------------------------

BAND = dict(key=KEY, bpm=120, swing=True, bass="walk", lead=s.muted_trumpet, lead_up=24, lead_gain=.46,
            comp="stabs", comp_with=s.pizzicato, drums="swing")
music.SONGS.update({
    "tr_trumpet": BAND,
    "tr_vibes": dict(BAND, lead=s.vibes, lead_up=24, bass="bossa", comp="bossa", comp_with=s.nylon, drums="bossa"),
    "tr_hammers": dict(BAND, lead=s.accordion, lead_gain=.34, bass="two", comp="chick", comp_with=s.twang, drums="hammers"),
    "tr_box": dict(BAND, lead=s.music_box, lead_up=36, lead_gain=.38, bass="two", comp="chick", drums="clock"),
    "tr_marimba": dict(BAND, lead=s.marimba, lead_gain=.46, comp_with=s.nylon, drums="monitor"),
})


def leveled(x):
    return x / max(np.sqrt(np.mean(x ** 2)), 1e-9) * s.db(-20)


STEMS = {name: leveled(music.calm("tr_" + name)) for name in ("trumpet", "vibes", "hammers", "box", "marimba")}
STEMS["chase"] = leveled(music.chase("tr_trumpet"))
STEMS["search"] = leveled(music.search("tr_trumpet"))

# From each shot on: how loud each stem is, in dB. Stems that aren't named are out.
MIX = [
    ("card_title", 0, dict(trumpet=0, chase=-1)),
    ("sneak_diner", 0, dict(trumpet=1, chase=-8)),
    ("sneak_office", 0, dict(vibes=1, chase=-8)),
    ("card_sneak", 0, dict(trumpet=0, chase=-3)),
    ("chef_chase", 0, dict(trumpet=0, chase=0)),
    ("sneak_crane", 0, dict(hammers=2, chase=-9)),
    ("sneak_museum", 0, dict(box=2, search=-7)),
    ("card_keys", 0, dict(trumpet=0, chase=-3)),
    ("key_kitchen", 0, dict(trumpet=1, chase=-12)),
    ("key_office", 0, dict(vibes=1, chase=-8)),
    ("card_bathroom", 0, dict(trumpet=0, chase=-2)),
    ("restroom_door", 0, dict(trumpet=0, chase=0)),
    ("card_disguises", 0, dict(marimba=1, chase=-3)),
    ("disguise_change", 0, dict(marimba=2, chase=-9)),
    ("disguise_pass", 0, dict(marimba=2, chase=-16)),
    ("card_lights", 0, dict(marimba=0, chase=-3)),
    ("lever", 0, dict(box=2, chase=-11)),
    # The lights go out.
    ("lever", 1.0, dict(box=-1, search=0)),
    ("chase_title", 0, dict(trumpet=-1, chase=2)),
    ("fly_restaurant", 0, dict(trumpet=1, chase=1, hammers=-8)),
]
# Where the tune is up to (bar) when the music starts, and when it stops.
RUNS = [("card_title", 0, START["cubicle"]), ("card_disguises", 16, hit), ("fly_restaurant", 28, START["badge"])]

marks = [(START[shot] + late, levels) for shot, late, levels in MIX]
for first, bar, stop in RUNS:
    begin = START[first]
    n = s.secs(stop - begin)
    source = s.secs(bar * BAR)
    now = begin + np.arange(n) / SR
    out = np.zeros((n, 2))
    for name, stem in STEMS.items():
        gain = np.zeros(n)
        for i, (at, levels) in enumerate(marks):
            until = marks[i + 1][0] if i + 1 < len(marks) else 1e9
            if name in levels:
                gain[(now >= at) & (now < until)] = s.db(levels[name])
        # A quick crossfade rather than a click.
        smooth = s.secs(.025)
        total = np.cumsum(np.concatenate([np.full(smooth, gain[0]), gain]))
        gain = (total[smooth:] - total[:-smooth]) / smooth
        out += stem[(source + np.arange(n)) % len(stem)] * gain[:, None]
    out[-s.secs(.012):] *= np.linspace(1, 0, s.secs(.012))[:, None]
    put(begin, out, 1)

# The diner's own song, until he comes in.
import aud  # noqa: E402
song = aud.Sound(os.path.abspath(os.path.join(ROOT, "assets", "audio", "music", "diner_calm.ogg"))).data()[:s.secs(burst)].astype(float)
song[-s.secs(.01):] *= np.linspace(1, 0, s.secs(.01))[:, None]
put(0, song, 0)

# Every card lands on a hit. (The bar it's in decides the chord.)
for shot, bar, big in (("card_title", 0, True), ("card_sneak", 4, False), ("card_keys", 9, False), ("card_bathroom", 13, False),
                       ("card_disguises", 16, True), ("card_lights", 20, False), ("chase_title", 24, True), ("fly_restaurant", 28, True)):
    root, notes = music.CHORDS[bar]
    put(START[shot], chord_hit(music.folded(KEY + root, KEY - 3), notes[:3] + (12,), big), -5 if big else -8)
    if shot not in ("card_title", "fly_restaurant"):
        put(START[shot] - .3, whoosh(), -8)

# The last chord, then "shave and a haircut"...
end = START["badge"]
put(end, chord_hit(KEY, (0, 4, 7, 9), True), -3)
beat = .36


def tune(at, notes):
    for when, note in notes:
        put(at + when * beat, s.muted_trumpet(KEY + 36 + note, .22, r), -9, .15)
        put(at + when * beat, s.pizzicato(KEY + 24 + note, .4, r), -8, -.15)
        put(at + when * beat, s.upright_bass(KEY + (note if note < 6 else note - 12), .3, r), -8)


tune(end + .95, [(0, 0), (1, -5), (1.5, -5), (2, -3), (3, -5)])
# ...but somebody else answers, and he's off.
put(end + 3.02, gurgle(1.2), -3)
for i in range(9):
    put(end + 4.38 + i * .115, recorded(f"step_tile_{i % 5 + 1}"), 3 - i * 1.3, min(1, .3 + i * .15))
put(end + 5.3, recorded("door_shut_2"), -3, .7)
# Two bits.
tune(end + 5.72, [(0, -1), (1, 0)])

# -- finishing -----------------------------------------------------------------

# Round the peaks off, evenly, so it's as loud as a trailer should be.
track *= s.db(-3.0)
rounded = np.mean(np.abs(track) > .65) * 100
track = np.sign(track) * np.where(np.abs(track) < .65, np.abs(track), .65 + .26 * np.tanh((np.abs(track) - .65) / .26))
track[-s.secs(.15):] *= np.linspace(1, 0, s.secs(.15))[:, None]
path = os.path.join(FILMS, "soundtrack.wav")
with wave.open(path, "wb") as f:
    f.setnchannels(2)
    f.setsampwidth(2)
    f.setframerate(SR)
    f.writeframes((np.clip(track, -1, 1) * 32767).astype("<i2").tobytes())

print("edit: soundtrack %.1f s, peak %.1f dB, average %.1f dB, %.2f%% rounded off" % (
    len(track) / SR, 20 * np.log10(np.abs(track).max()), 20 * np.log10(np.sqrt(np.mean(track ** 2))), rounded))
for shot, first, _, length in cut.timeline():
    x = track[s.secs(first / cut.FPS):s.secs((first + length) / cut.FPS)]
    print("edit:  %5.1f s  %-16s %6.1f dB, peak %5.1f" % (first / cut.FPS, shot, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9),
                                                      20 * np.log10(np.abs(x).max() + 1e-9)))
