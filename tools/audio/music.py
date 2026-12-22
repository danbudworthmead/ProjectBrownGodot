"""The score. Every level plays the same sneaky tune in its own style.

A song is 32 bars (A A B A) in three stems that are always in step: `calm` plays all the
time, `search` creeps in on top when a guard is looking for the player, and `chase` when one
is after him. The game mixes them (scenes/audio/soundtrack.gd).

The tune is written as steps through whatever chord is playing, with chromatic leaning notes,
so it always fits the harmony. It leaves whole bars empty: the player has to hear footsteps.
"""

import numpy as np

import synth as s

BEATS = 4
BARS = 32

# Chords: semitones above the key note, then the notes of the chord above that.
MINOR, MINOR6, DOM, MAJ7, HALF_DIM = (0, 3, 7, 10), (0, 3, 7, 9), (0, 4, 7, 10), (0, 4, 7, 11), (0, 3, 6, 10)
_A = [(0, MINOR6), (0, MINOR), (5, MINOR), (0, MINOR6), (2, HALF_DIM), (7, DOM), (0, MINOR6), (7, DOM)]
_B = [(5, MINOR), (5, MINOR6), (0, MINOR), (0, MINOR6), (8, MAJ7), (8, MAJ7), (7, DOM), (7, DOM)]
CHORDS = _A + _A + _B + _A

# Bars of melody: (beat, length, step of the chord, lean). A lean is a half step below.
_DROP = [(0, .5, 2, 0), (.5, .5, 1, 0), (1, 1.2, 0, 0), (2.5, .5, 0, -1), (3, .9, 0, 0)]
_RUN = [(0, .5, 0, 0), (.5, .5, 1, 0), (1, .5, 2, 0), (1.5, .5, 3, 0), (2, 1.6, 2, 0)]
_LONG = [(0, 1.8, 2, 0), (2, .5, 1, -1), (2.5, .5, 1, 0), (3, .9, 0, 0)]
_TIPTOE = [(.5, .3, 2, -1), (1, .3, 2, 0), (2.5, .3, 1, -1), (3, .3, 1, 0)]
_REST = []
TUNE = ([_DROP, _REST, _RUN, _REST, _DROP, _LONG, _TIPTOE, _REST]
        + [_DROP, _REST, _RUN, _TIPTOE, _RUN, _DROP, _LONG, _REST]
        + [_LONG, _REST, _LONG, _TIPTOE, _RUN, _REST, _DROP, _LONG]
        + [_DROP, _REST, _RUN, _REST, _DROP, _LONG, _TIPTOE, _REST])

SONGS = {
    # key is the bass's low note. swing makes the second half of each beat late.
    "menu": dict(key=36, bpm=104, swing=True, bass="walk", lead=s.muted_trumpet, lead_up=24, lead_gain=.42,
                 comp="stabs", comp_with=s.pizzicato, drums="swing", stems=("calm",)),
    "diner": dict(key=36, bpm=112, swing=True, bass="walk", lead=s.vibes, lead_up=36, lead_gain=.42,
                  comp="stabs", comp_with=s.pizzicato, drums="swing"),
    "truck_stop": dict(key=40, bpm=108, swing=False, bass="two", lead=s.twang, lead_up=24, lead_gain=.4,
                       comp="chick", comp_with=s.nylon, drums="train"),
    "night_shift": dict(key=33, bpm=84, swing=True, bass="walk", lead=s.muted_trumpet, lead_up=24, lead_gain=.36,
                        comp="pads", comp_with=s.vibes, drums="swing"),
    "banquet_hall": dict(key=38, bpm=116, swing=False, bass="tango", lead=s.accordion, lead_up=24, lead_gain=.34,
                         comp="march", comp_with=s.pizzicato, drums="tango"),
    "grand_hotel": dict(key=31, bpm=120, swing=False, bass="bossa", lead=s.flute, lead_up=36, lead_gain=.34,
                        comp="bossa", comp_with=s.nylon, drums="bossa"),
    # The offices: lift music, and the same after hours on the top floors.
    "office": dict(key=41, bpm=110, swing=False, bass="bossa", lead=s.vibes, lead_up=24, lead_gain=.4,
                   comp="bossa", comp_with=s.nylon, drums="bossa"),
    "head_office": dict(key=34, bpm=92, swing=True, bass="walk", lead=s.flute, lead_up=36, lead_gain=.32,
                        comp="pads", comp_with=s.vibes, drums="swing"),
    # The building sites: hammers for drums.
    "building_site": dict(key=38, bpm=112, swing=False, bass="two", lead=s.accordion, lead_up=24, lead_gain=.32,
                          comp="chick", comp_with=s.twang, drums="hammers"),
    "high_rise": dict(key=33, bpm=124, swing=False, bass="tango", lead=s.muted_trumpet, lead_up=24, lead_gain=.36,
                      comp="march", comp_with=s.pizzicato, drums="hammers"),
    # The museums at night: a music box and the tick of a long-case clock.
    "museum": dict(key=37, bpm=100, swing=False, bass="two", lead=s.music_box, lead_up=36, lead_gain=.34,
                   comp="chick", comp_with=s.pizzicato, drums="clock"),
    "night_museum": dict(key=32, bpm=96, swing=False, bass="tango", lead=s.flute, lead_up=36, lead_gain=.32,
                         comp="pads", comp_with=s.vibes, drums="clock"),
    # The hospitals: everything is in time with somebody's heart monitor.
    "clinic": dict(key=40, bpm=116, swing=True, bass="walk", lead=s.marimba, lead_up=24, lead_gain=.42,
                   comp="stabs", comp_with=s.nylon, drums="monitor"),
    "hospital": dict(key=35, bpm=122, swing=False, bass="bossa", lead=s.muted_trumpet, lead_up=24, lead_gain=.36,
                     comp="march", comp_with=s.marimba, drums="monitor"),
}


class Stem:
    """A loop being filled with notes. Anything past the end wraps round to the start."""

    def __init__(self, song, name):
        self.song = song
        self.r = s.rng_for(name)
        self.length = s.secs(BARS * BEATS * 60 / song["bpm"])
        self.dry = np.zeros((self.length, 2))
        self.wet = np.zeros((self.length, 2))
        self.notes = {}

    def swung(self, beat):
        if self.song["swing"] and abs(beat % 1 - 0.5) < 0.01:
            return beat + 1 / 6
        return beat

    def hit(self, bar, beat, sound, gain=1.0, pan=0.0, room=0.25):
        beat = self.swung(beat)
        # Nobody plays exactly on the beat, or exactly as hard each time.
        start = (bar * BEATS + beat) * 60 / self.song["bpm"] + self.r.normal(0, 0.003)
        at = (int(start * s.SR) + np.arange(len(sound))) % self.length
        x = s.stereo(sound, pan) * gain * self.r.uniform(0.88, 1.05)
        np.add.at(self.dry, at, x) if len(at) > self.length else self._add(self.dry, at, x)
        self._add(self.wet, at, x * room)

    @staticmethod
    def _add(buffer, at, x):
        buffer[at] += x

    def play(self, bar, beat, beats, midi, instrument, gain=1.0, pan=0.0, room=0.25, **kw):
        key = (instrument.__name__, midi, beats, tuple(kw.items()))
        if key not in self.notes:
            self.notes[key] = instrument(midi, beats * 60 / self.song["bpm"], self.r, **kw)
        self.hit(bar, beat, self.notes[key], gain, pan, room)

    def finish(self, seconds=1.4):
        return self.dry + s.reverb(self.wet, seconds, 1.0, self.r, circular=True) - self.wet


def step(song, bar, i, up=0):
    """The note i steps up through the bar's chord."""
    root, notes = CHORDS[bar % BARS]
    return song["key"] + up + root + notes[i % 4] + 12 * (i // 4)


def folded(midi, low):
    """Moves a note by octaves into the octave above low."""
    return low + (midi - low) % 12


def _voicing(song, bar, low):
    return sorted(folded(step(song, bar, i), low) for i in (1, 2, 3))


def calm(name):
    song = SONGS[name]
    st = Stem(song, name + "calm")
    r = st.r
    key = song["key"]
    for bar in range(BARS):
        root = folded(key + CHORDS[bar][0], key - 3)
        third, fifth = root + CHORDS[bar][1][1], root + CHORDS[bar][1][2]
        after = folded(key + CHORDS[(bar + 1) % BARS][0], key - 3)
        lead_in = after + (1 if after < root else -1)
        line = {
            "walk": [(0, .9, root), (1, .9, third), (2, .9, fifth), (3, .9, lead_in)],
            "two": [(0, 1.2, root), (2, 1.2, fifth - 12 if fifth - 12 >= 28 else fifth), (3.5, .45, lead_in)],
            "tango": [(0, 1.2, root), (1.5, .4, fifth), (2, .9, root), (3, .8, lead_in)],
            "bossa": [(0, 1.3, root), (1.5, .45, fifth), (2, 1.3, fifth), (3.5, .45, lead_in)],
        }[song["bass"]]
        for beat, beats, midi in line:
            st.play(bar, beat, beats, midi, s.upright_bass, 0.6, 0.0, 0.08)

        chord = _voicing(song, bar, 57)
        strikes = {
            "stabs": [(1.5, .3), (3, .3)] if bar % 2 else [(1.5, .3)],
            "chick": [(1, .4), (3, .4)],
            "pads": [(0, 3.0)] if bar % 2 == 0 else [(1.5, 1.5)],
            "march": [(0, .3), (1, .25), (2, .25), (3, .25)],
            "bossa": [(0, .8), (1.5, .6), (3, .6)] if bar % 2 == 0 else [(1, .6), (2.5, .8)],
        }[song["comp"]]
        for beat, beats in strikes:
            for i, midi in enumerate(chord):
                st.play(bar, beat, beats, midi, song["comp_with"], 0.15, -0.35 + 0.15 * i, 0.3)

        for beat, beats, i, lean in TUNE[bar]:
            midi = folded(step(song, bar, i), key + song["lead_up"] - 1) + lean
            st.play(bar, beat, beats, midi, song["lead"], song["lead_gain"], 0.25, 0.5)

        _drums(st, bar, song["drums"], r)
    return st.finish()


def _drums(st, bar, kind, r):
    if kind == "swing":
        for beat in (0, 1, 1.5, 2, 3, 3.5):
            st.hit(bar, beat, s.brush(r), 0.32 if beat % 2 == 1 else 0.2, -0.2)
        st.hit(bar, 1, s.hat(r), 0.18, 0.3)
        st.hit(bar, 3, s.hat(r), 0.18, 0.3)
        if bar % 8 == 7:
            for i, beat in enumerate((2.5, 3, 3.5)):
                st.hit(bar, beat, s.bongo(r, 230 + 60 * i), 0.22, 0.1)
    elif kind == "train":
        for i in range(16):
            st.hit(bar, i / 4, s.brush(r, 0.04), 0.4 if i % 4 == 2 else 0.15, -0.15)
        st.hit(bar, 0, s.kick(r), 0.4)
        st.hit(bar, 2, s.kick(r), 0.35)
    elif kind == "tango":
        for beat, gain in ((0, .3), (1.5, .16), (2, .2), (3, .24), (3.5, .14)):
            st.hit(bar, beat, s.rim(r), gain, -0.2)
        st.hit(bar, 0, s.kick(r), 0.35)
    elif kind == "bossa":
        for i in range(8):
            st.hit(bar, i / 2, s.shaker(r), 0.22 if i % 2 else 0.13, 0.35)
        for beat in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2.5)):
            st.hit(bar, beat, s.rim(r), 0.2, -0.3)
        st.hit(bar, 0, s.kick(r), 0.3)
        st.hit(bar, 2, s.kick(r), 0.26)


    elif kind == "hammers":
        # Two men on one spike, a third sawing, and somebody dropping a plank every eight bars.
        for beat, high in ((1, 0), (1.5, 1), (3, 0), (3.5, 1)):
            st.hit(bar, beat, s.anvil(r, 1.0 + .19 * high), 0.13 - .04 * high, 0.35 - .7 * high, 0.4)
        for i in range(4):
            st.hit(bar, i, s.brush(r, 0.14), 0.24 if i % 2 else 0.14, -0.25)
        st.hit(bar, 0, s.kick(r), 0.4)
        st.hit(bar, 2.5 if bar % 2 else 2, s.kick(r), 0.32)
        if bar % 8 == 7:
            st.hit(bar, 2, s.rim(r), 0.4, 0.1, 0.5)


    elif kind == "clock":
        # Tick, tock, and the half hour struck every eight bars.
        for beat in range(BEATS):
            st.hit(bar, beat, s.modes(.06, [2300, 3400] if beat % 2 == 0 else [1700, 2500], [1, .5], [.012, .008]), 0.24, 0.3 - .6 * (beat % 2), 0.4)
        st.hit(bar, 0, s.kick(r), 0.26)
        st.hit(bar, 2.5, s.shaker(r), 0.12, -0.3)
        if bar % 8 == 7:
            chime = s.hz(st.song["key"] + 36)
            for beat in (0, 2):
                st.hit(bar, beat, s.fade(s.modes(1.6, [chime, chime * 2.4, chime * 4.1], [1, .5, .25], [.7, .35, .15]), .001, .2), 0.16, -0.2, 0.7)
    elif kind == "monitor":
        t = s.times(.09)
        blip = s.fade(np.sin(s.TAU * s.hz(st.song["key"] + 48) * t), .004, .02)
        for beat in (0, 2):
            st.hit(bar, beat, blip, 0.075, 0.45, 0.3)
            st.hit(bar, beat, s.kick(r), 0.34)
        for beat in (1, 3):
            st.hit(bar, beat, s.brush(r), 0.32, -0.2)
        for i in range(8):
            st.hit(bar, i / 2, s.hat(r), 0.14 if i % 2 else 0.08, -0.35)
        if bar % 8 == 7:
            for i, beat in enumerate((2.5, 3, 3.5)):
                st.hit(bar, beat, s.bongo(r, 200 + 50 * i), 0.22, 0.1)


def search(name):
    """A clock, a heartbeat and nervous strings."""
    song = SONGS[name]
    st = Stem(song, name + "search")
    r = st.r
    for bar in range(BARS):
        for i in range(8):
            st.hit(bar, i / 2, s.rim(r), 0.3 if i % 2 == 0 else 0.16, 0.4 if i % 2 else -0.4)
        for beat in (0, .5, 2, 2.5):
            st.hit(bar, beat, s.bongo(r, 95), 0.6 if beat % 1 == 0 else 0.35)
        fifth = folded(step(song, bar, 2), 67)
        for i, midi in enumerate((fifth, folded(step(song, bar, 0), 72))):
            st.play(bar, 0, 3.9, midi, s.strings, 0.2, 0.5 - i, 0.5, tremolo=9.0)
        if bar % 2:
            # The half step above the fifth, falling back onto it.
            st.play(bar, 2, .9, fifth + 13, s.vibes, 0.16, 0.0, 0.6)
            st.play(bar, 3, .9, fifth + 12, s.vibes, 0.16, 0.0, 0.6)
    return st.finish()


def chase(name):
    song = SONGS[name]
    st = Stem(song, name + "chase")
    r = st.r
    key = song["key"]
    parts = (0, 1 / 3, 2 / 3) if song["swing"] else (0, .25, .5, .75)
    # A slow song has to be busier to feel like running.
    for bar in range(BARS):
        root = folded(key + CHORDS[bar][0], key - 3)
        for beat in range(BEATS):
            st.hit(bar, beat, s.kick(r), 0.75, 0, 0.05)
            if beat % 2:
                st.hit(bar, beat, s.snare(r), 0.5, 0, 0.3)
            for i, part in enumerate(parts):
                st.hit(bar, beat + part, s.hat(r), 0.32 if i == 0 else 0.2, 0.3)
                midi = folded(step(song, bar, (0, 1, 2, 1)[(beat * len(parts) + i) % 4]), 60)
                st.play(bar, beat + part, .22, midi, s.pizzicato, 0.34, -0.4)
            st.play(bar, beat, .4, root, s.upright_bass, 0.6, 0, 0.05)
            st.play(bar, beat + parts[-1] if song["swing"] else beat + .5, .3, root + 12, s.upright_bass, 0.5, 0, 0.05)
        for beat, beats in ([(0, .35), (1.5, .35)] if bar % 2 == 0 else [(.5, .3), (1.5, .3), (2.5, .5)]):
            for i, midi in enumerate(_voicing(song, bar, 55)):
                st.play(bar, beat, beats, midi, s.brass, 0.2, 0.15 * (i - 1), 0.35)
        if bar % 8 == 0:
            st.hit(bar, 0, s.crash(r), 0.35, -0.3)
        if bar % 8 == 7:
            for i in range(8):
                st.hit(bar, 2 + i / 4, s.snare(r), 0.2 + 0.05 * i)
    return st.finish(1.0)


STEMS = {"calm": (calm, -20.0, 88), "search": (search, -25.0, 72), "chase": (chase, -18.0, 88)}


def build(name, stem):
    make, level, kbps = STEMS[stem]
    return s.loudness(make(name), level), kbps
