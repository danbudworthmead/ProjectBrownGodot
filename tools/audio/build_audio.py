"""Makes every sound and song in the game from code. Run it with Blender's Python, which has
numpy and an Ogg writer (Blender itself isn't used):

  & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
      --python tools/audio/build_audio.py [-- name ...]

A name builds one sound ("door_shut"), one song ("diner") or a whole group ("sounds",
"loops", "music"). With no names it builds everything, which takes a minute or two. It writes
assets/audio/. Run a headless import afterwards. What each sound is for, and how loud it
plays, is in scenes/audio/sounds.gd. Design notes are in docs/audio.md.
"""

import os
import sys
import time

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import music  # noqa: E402
import synth as s  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")

# name: (how many variations, function(r, i)). One-shots, saved as <name>_<i>.wav.
SOUNDS = {}
# name: function(r). Ambience that loops, saved as <name>.ogg.
LOOPS = {}


def sound(name, count=1):
    def add(make):
        SOUNDS[name] = (count, make)
        return make
    return add


def loop(name):
    def add(make):
        LOOPS[name] = make
        return make
    return add


# -- footsteps -----------------------------------------------------------------

def _step(r, length, low, high, decay, thump, thump_hz, grains=0):
    scuff = s.filt(s.noise(length, r), low * r.uniform(.9, 1.1), high * r.uniform(.9, 1.1)) * s.env(s.secs(length), 0.002, decay)
    body = s.modes(length, [thump_hz * r.uniform(.93, 1.07)], [1], [0.022])
    out = scuff / np.abs(scuff).max() + body * thump
    for _ in range(grains):
        grain = s.filt(s.noise(0.02, r), 1500, 9000) * s.env(s.secs(0.02), 0.001, 0.004)
        out = s.mix(length, (0, 1, out), (r.uniform(0, length * 0.6), r.uniform(.1, .3), grain))
    return s.fade(out)


@sound("step_tile", 5)
def _(r, i):
    click = s.modes(0.05, [1150 * r.uniform(.94, 1.06), 2300], [.5, .25], [.008, .005])
    return s.mix(0.12, (0, .55, _step(r, 0.1, 900, 5200, 0.009, .8, 170)), (0, .5, click), (0.035, .12, _step(r, .05, 1500, 6000, .008, 0, 100)))


@sound("step_wood", 5)
def _(r, i):
    knock = s.modes(0.15, np.array([165, 310, 540, 890]) * r.uniform(.94, 1.06), [1, .6, .35, .15], [.035, .025, .016, .01])
    return s.mix(0.16, (0, 1, knock), (0, .22, _step(r, 0.08, 600, 3500, 0.01, 0, 100)))


@sound("step_carpet", 5)
def _(r, i):
    return _step(r, 0.14, 90, 620, 0.028, .5, 85)


@sound("step_concrete", 5)
def _(r, i):
    return _step(r, 0.13, 500, 3600, 0.014, .7, 125, grains=5)


@sound("step_grass", 5)
def _(r, i):
    length = 0.2
    out = s.filt(s.noise(length, r), 1800, 7500, 1) * s.env(s.secs(length), 0.018, 0.035) * .5
    out += s.filt(s.noise(length, r), 100, 500) * s.env(s.secs(length), 0.006, 0.03)
    return s.fade(out + _step(r, length, 2500, 8000, 0.01, 0, 100, grains=9) * .25)


@sound("step_metal", 5)
def _(r, i):
    ring = s.modes(.3, np.array([310, 742, 1290, 2130, 3380]) * r.uniform(.94, 1.06), [1, .7, .5, .3, .15], [.05, .06, .045, .03, .02])
    return s.mix(.3, (0, .7, ring), (0, .3, _step(r, .08, 800, 4500, .01, .6, 140)))


# -- doors and keys ------------------------------------------------------------

@sound("door_open", 3)
def _(r, i):
    length = 0.55
    n = s.secs(length)
    # A dry hinge sticks and slips: a stream of clicks that speeds up and slows down.
    rate = s.curve(n, [(0, 45), (.35, 120 + 25 * i), (1, 60)]) * (1 + .1 * np.sin(np.linspace(0, 30, n)))
    ticks = np.diff(np.floor(np.cumsum(rate) / s.SR), prepend=0) * r.uniform(.5, 1, n)
    creak = sum(s.filt(ticks, f * .93, f * 1.07, 3) for f in (620 + 60 * i, 1240, 2150)) * s.curve(n, [(0, 0), (.15, 1), (.6, .5), (1, 0)])
    push = s.filt(s.noise(length, r), 120, 500, 2) * s.curve(n, [(0, 0), (.2, 1), (1, 0)])
    latch = s.modes(.06, [410, 1320, 2700], [.8, .5, .3], [.012, .008, .005])
    return s.mix(length, (0, .6, creak / np.abs(creak).max()), (0, .2, push / np.abs(push).max()), (0, .6, latch))


@sound("door_shut", 3)
def _(r, i):
    thud = s.modes(.35, np.array([82, 141, 236]) * r.uniform(.95, 1.05), [1, .7, .35], [.07, .05, .03])
    slap = s.filt(s.noise(.1, r), 200, 1800) * s.env(s.secs(.1), .001, .018)
    latch = s.modes(.06, [980, 2150, 3400], [.5, .4, .2], [.01, .008, .005])
    return s.mix(.4, (0, .8, thud), (0, .5, slap), (.045, .3, latch))


@sound("door_bell", 2)
def _(r, i):
    # The little brass bell over a shop door, knocked twice.
    def ting(f):
        return s.modes(1.3, np.array([1, 2.41, 3.9, 5.6]) * f, [1, .5, .3, .12], [.5, .3, .14, .06])
    f = 2090 * (1 + .01 * i)
    return s.mix(1.5, (0, .8, ting(f)), (.11 + .02 * i, .6, ting(f * 1.005)), (.27, .25, ting(f)))


@sound("door_locked", 3)
def _(r, i):
    clack = lambda: s.modes(.08, np.array([310, 760, 1830, 3100]) * r.uniform(.93, 1.07), [1, .7, .5, .3], [.02, .014, .009, .006])
    beats = [0, .085 + r.uniform(0, .02), .19 + r.uniform(0, .02), .27]
    return s.mix(.4, *[(b, .9 - .15 * j, clack()) for j, b in enumerate(beats)])


@sound("door_unlock")
def _(r, i):
    turn = s.modes(.05, [2300, 3900, 1450], [.5, .3, .4], [.008, .006, .01])
    clunk = s.modes(.2, [210, 460, 1130, 2100], [1, .7, .4, .2], [.045, .03, .016, .01])
    return s.mix(.5, (0, .5, turn), (.07, .4, turn), (.16, 1, clunk))


@sound("key_pickup")
def _(r, i):
    parts = []
    for _ in range(7):
        f = r.uniform(3200, 7400)
        parts.append((r.uniform(0, .22), r.uniform(.12, .3), s.modes(.25, [f, f * 1.47], [1, .5], [.05, .03])))
    # Two bright notes over the jingle: this is good news.
    for start, midi in ((.05, 84), (.15, 91)):
        parts.append((start, .55, s.modes(.8, [s.hz(midi), s.hz(midi) * 4], [1, .2], [.25, .06])))
    return s.mix(1.0, *parts)


# -- security cameras and building sites ---------------------------------------

@sound("camera_notice", 2)
def _(r, i):
    # Two quick rising blips: it's getting interested.
    t = s.times(.07)
    blip = lambda f: np.tanh(2 * np.sin(s.TAU * f * t)) * np.sin(np.pi * t / .07) ** .5
    return s.mix(.24, (0, .5, blip(1180 + 30 * i)), (.1, .6, blip(1570 + 30 * i)))


@sound("camera_alarm")
def _(r, i):
    # An old-fashioned two-tone, three times round, off a tinny speaker.
    n = 1.5
    t = s.times(n)
    f = np.where((t * 4) % 1 < .5, 880, 660)
    wave = np.tanh(3 * np.sin(np.cumsum(f) * s.TAU / s.SR))
    return s.fade(s.filt(wave, 500, 4200, 1) * s.curve(s.secs(n), [(0, 1), (.7, .9), (1, 0)]), .004, .1)


@sound("cameras_off")
def _(r, i):
    # A plug pulled, and everything winding down.
    n = 1.1
    t = s.times(n)
    clunk = s.modes(.15, [180, 420, 1300], [1, .7, .4], [.03, .02, .01])
    f = 900 * np.exp(-t * 3.2) + 40
    down = sum(np.sin(np.cumsum(f * k) * s.TAU / s.SR) / k for k in (1, 2, 3)) * s.curve(s.secs(n), [(0, 1), (.6, .5), (1, 0)])
    return s.mix(1.2, (0, .9, clunk), (.05, .35, s.fade(down)))


@sound("lights_off")
def _(r, i):
    # A big old lever thrown, and the hum of the lamps dying away.
    clunk = s.modes(.3, [140, 390, 910, 2100], [1, .8, .5, .3], [.07, .04, .02, .01])
    click = s.modes(.08, [1900, 3100], [1, .6], [.012, .008])
    n = .9
    t = s.times(n)
    f = 118 * np.exp(-t * 1.1) + 30
    hum = sum(np.sin(np.cumsum(f * k) * s.TAU / s.SR) / k for k in (1, 2, 3, 5)) * s.curve(s.secs(n), [(0, 1), (.3, .6), (1, 0)])
    return s.mix(1.1, (0, .5, click), (.05, .9, clunk), (.07, .3, s.fade(hum)))


@sound("lights_on")
def _(r, i):
    # The lever again, then the lamps blinking on one after another.
    clunk = s.modes(.3, [170, 460, 1050, 2300], [1, .8, .5, .3], [.06, .04, .02, .01])
    parts = [(0, .8, clunk)]
    for k, at in enumerate((.14, .24, .31, .5)):
        n = .5 - .05 * k
        t = s.times(n)
        buzz = sum(np.sin(s.TAU * 120 * h * t) / h for h in (1, 2, 4, 7)) * s.curve(s.secs(n), [(0, 1), (.15, .35), (1, 0)])
        parts += [(at, .4, s.modes(.05, [2600 + 300 * k, 4100], [1, .5], [.01, .006])), (at, .16, s.fade(buzz))]
    return s.mix(1.1, *parts)


@sound("change_clothes", 2)
def _(r, i):
    # Cloth over a head, a shake, and a popper done up.
    parts = []
    for at, length, lo, gain in ((0, .22, 500, .6), (.2, .16, 900, .8), (.38, .12, 700, .5)):
        n = s.secs(length)
        parts.append((at, gain, s.filt(s.noise(length, r), lo, 5200) * np.sin(np.pi * np.arange(n) / n) ** 1.5))
    parts.append((.52, .5, s.modes(.05, [1500 + 200 * i, 3300], [1, .5], [.012, .006])))
    return s.mix(.62, *parts)


@sound("splash", 2)
def _(r, i):
    # Into wet cement: a slap, a gulp and some glooping.
    n = 1.1
    slap = s.filt(s.noise(.3, r), 120, 1500, 1) * s.env(s.secs(.3), .004, .06)
    gulp_t = s.times(.3)
    gulp = np.sin(s.TAU * (95 * gulp_t + 180 * gulp_t ** 2)) * np.sin(np.pi * gulp_t / .3) ** 2
    parts = [(0, 1.0, slap / np.abs(slap).max()), (.07, .8, gulp)]
    for _ in range(7):
        t = s.times(r.uniform(.07, .14))
        f = r.uniform(110, 260)
        gloop = np.sin(s.TAU * (f * t + f * 2.5 * t * t)) * np.sin(np.pi * t / t[-1]) ** 2
        parts.append((r.uniform(.3, .85), r.uniform(.15, .45), gloop))
    return s.fade(s.mix(n, *parts), .001, .08)


@sound("typing", 4)
def _(r, i):
    # A burst of keys, and the space bar.
    parts, at = [], 0
    for _ in range(r.integers(6, 12)):
        f = r.uniform(1700, 2900)
        key = s.modes(.03, [f, f * 1.7, 420], [.5, .3, .5], [.004, .003, .006])
        parts.append((at, r.uniform(.4, 1), key))
        at += r.uniform(.06, .15)
    parts.append((at + .05, 1, s.modes(.05, [900, 300], [.6, .7], [.008, .012])))
    return s.mix(at + .15, *parts)


# -- the player ----------------------------------------------------------------

@sound("peek_in")
def _(r, i):
    n = s.secs(.35)
    return s.fade(s.filt(s.noise(.35, r), 300, 1500, 1) * np.sin(np.linspace(0, np.pi, n)) ** 2 * np.linspace(.5, 1, n), .01, .05)


@sound("peek_out")
def _(r, i):
    n = s.secs(.22)
    return s.fade(s.filt(s.noise(.22, r), 300, 1200, 1) * np.sin(np.linspace(0, np.pi, n)) ** 2 * np.linspace(1, .4, n), .01, .05)


@sound("flush")
def _(r, i):
    # He made it. A lever, a rush of water and the last of it gurgling away.
    n = s.secs(2.6)
    lever = s.modes(.12, [540, 1250, 2300], [1, .5, .3], [.025, .015, .01])
    rush = s.filt(s.noise(2.6, r), 250, 3200, 1) * s.curve(n, [(0, 0), (.06, 1), (.4, .8), (.65, .25), (1, 0)])
    rush *= 1 + .4 * s.filt(s.noise(2.6, r), 0, 9, 1) / .02
    rush = np.tanh(rush)
    gurgle = np.zeros(n)
    for _ in range(26):
        f0, at = r.uniform(170, 420), r.uniform(1.0, 2.35)
        t = s.times(.09)
        blip = np.sin(s.TAU * (f0 * t + f0 * 4 * t * t)) * np.sin(np.pi * t / .09) ** 2
        i0 = s.secs(at)
        gurgle[i0:i0 + len(blip)] += blip[:n - i0] * r.uniform(.2, .6)
    return s.fade(s.mix(2.6, (0, .6, lever), (.12, .55, rush), (0, .5, gurgle)), .001, .1)


# -- guards --------------------------------------------------------------------

def _waiter(r, length, pitch, mouth, loud, **kw):
    return s.voice(length, [(p, f * r.uniform(.97, 1.03)) for p, f in pitch], mouth, loud, r, size=1.06, breath=.03, **kw)


def _cook(r, length, pitch, mouth, loud, **kw):
    return s.voice(length, [(p, f * r.uniform(.96, 1.04)) for p, f in pitch], mouth, loud, r, size=.9, breath=.05, growl=.5, **kw)


def _breath(r, length=.07):
    return s.filt(s.noise(length, r), 700, 4500, 1) * s.env(s.secs(length), .02, .04) * .3


# He's seen you.
@sound("waiter_hey", 3)
def _(r, i):
    up = 1 + .06 * i
    call = _waiter(r, .42, [(0, 210 * up), (.25, 330 * up), (1, 215)], [(0, "e"), (.45, "e"), (1, "i")], [(0, 0), (.08, 1), (.6, .8), (1, 0)])
    return s.mix(.5, (0, .5, _breath(r)), (.045, .3, call))


@sound("cook_hey", 3)
def _(r, i):
    up = 1 + .07 * i
    call = _cook(r, .46, [(0, 120 * up), (.3, 195 * up), (1, 105)], [(0, "o"), (.35, "o"), (.75, "i"), (1, "i")], [(0, 0), (.07, 1), (.65, .85), (1, 0)])
    return s.mix(.5, (0, .3, call))


# He's lost you, or heard himself wonder: hm?
@sound("waiter_huh", 3)
def _(r, i):
    return _waiter(r, .36 + .04 * i, [(0, 165), (.4, 160), (1, 270 + 15 * i)], [(0, "m"), (.35, "m"), (.6, "uh"), (1, "uh")], [(0, 0), (.12, .7), (.7, 1), (1, 0)])


@sound("cook_huh", 3)
def _(r, i):
    return _cook(r, .4 + .04 * i, [(0, 95), (.4, 90), (1, 155 + 10 * i)], [(0, "m"), (.3, "m"), (.55, "uh"), (1, "uh")], [(0, 0), (.12, .7), (.7, 1), (1, 0)])


# Must have been nothing: hmph.
@sound("waiter_hmph", 2)
def _(r, i):
    hum = _waiter(r, .3, [(0, 200), (1, 140)], [(0, "m"), (1, "m")], [(0, 0), (.1, 1), (.5, .5), (1, 0)])
    return s.mix(.45, (0, .3, hum), (.2, .8, _breath(r, .2)))


@sound("cook_hmph", 2)
def _(r, i):
    hum = _cook(r, .36, [(0, 115), (1, 78)], [(0, "uh"), (.4, "m"), (1, "m")], [(0, 0), (.1, 1), (.5, .6), (1, 0)])
    return s.mix(.5, (0, .3, hum), (.24, .8, _breath(r, .2)))


# Got you.
@sound("waiter_caught")
def _(r, i):
    a = _waiter(r, .13, [(0, 230), (1, 215)], [(0, "a"), (1, "a")], [(0, 0), (.15, 1), (1, 0)])
    ha = _waiter(r, .5, [(0, 280), (.25, 350), (1, 200)], [(0, "a"), (1, "a")], [(0, 0), (.08, 1), (.6, .7), (1, 0)])
    return s.mix(.8, (0, .25, a), (.17, .4, _breath(r)), (.21, .3, ha))


@sound("cook_caught")
def _(r, i):
    parts = []
    for j, f in enumerate((175, 160, 145, 120)):
        ha = _cook(r, .15 + .06 * (j == 3), [(0, f * 1.1), (1, f * .85)], [(0, "a"), (1, "uh")], [(0, 0), (.15, 1), (1, 0)])
        parts += [(j * .18, .35, _breath(r, .05)), (j * .18 + .03, .32 - .03 * j, ha)]
    return s.mix(.9, *parts)


# The offices' and building sites' guards say the same things, each in his own way:
# the voice's pitch in Hz, its size (smaller is a bigger man), and how much it growls.
MEN = {
    "security": dict(base=128, size=.95, growl=.15),
    "boss": dict(base=150, size=.92, growl=.3),
    "foreman": dict(base=178, size=1.02, growl=.35),
    "builder": dict(base=98, size=.86, growl=.6),
    "watchman": dict(base=116, size=.9, growl=.75),
    "curator": dict(base=205, size=1.08, growl=.05),
    "doctor": dict(base=142, size=1.0, growl=.08),
    "nurse": dict(base=236, size=1.16, growl=.03),
    "porter": dict(base=92, size=.84, growl=.3),
}


def _man(r, who, length, pitch, mouth, loud):
    man = MEN[who]
    points = [(p, man["base"] * f * r.uniform(.97, 1.03)) for p, f in pitch]
    return s.voice(length, points, mouth, loud, r, size=man["size"], breath=.04, growl=man["growl"])


def _voices(who):
    @sound(who + "_hey", 3)
    def _(r, i):
        up = 1 + .06 * i
        # "Oi!" on a building site, "Hey!" in an office.
        mouth = [(0, "o"), (.4, "o"), (.8, "i"), (1, "i")] if who in ("foreman", "builder") else [(0, "e"), (.45, "e"), (1, "i")]
        call = _man(r, who, .42, [(0, 1.05 * up), (.28, 1.7 * up), (1, .95)], mouth, [(0, 0), (.07, 1), (.62, .85), (1, 0)])
        return s.mix(.5, (0, .3, _breath(r)), (.03, .3, call))

    @sound(who + "_huh", 3)
    def _(r, i):
        return _man(r, who, .36 + .04 * i, [(0, .85), (.4, .8), (1, 1.4 + .08 * i)], [(0, "m"), (.35, "m"), (.6, "uh"), (1, "uh")],
                    [(0, 0), (.12, .7), (.7, 1), (1, 0)])

    @sound(who + "_hmph", 2)
    def _(r, i):
        hum = _man(r, who, .33, [(0, 1.0), (1, .7)], [(0, "uh"), (.3, "m"), (1, "m")], [(0, 0), (.1, 1), (.5, .55), (1, 0)])
        return s.mix(.48, (0, .3, hum), (.22, .8, _breath(r, .2)))

    @sound(who + "_caught")
    def _(r, i):
        # "Got-cha!"
        got = _man(r, who, .16, [(0, 1.2), (1, 1.1)], [(0, "o"), (1, "o")], [(0, 0), (.15, 1), (1, 0)])
        cha = _man(r, who, .48, [(0, 1.45), (.25, 1.8), (1, .95)], [(0, "a"), (1, "a")], [(0, 0), (.08, 1), (.6, .75), (1, 0)])
        return s.mix(.8, (0, .28, got), (.17, .5, _breath(r)), (.22, .3, cha))


def _greeting(who):
    @sound(who + "_hello", 2)
    def _(r, i):
        # "Mm-hm", to somebody they take for one of their own.
        mm = _man(r, who, .15, [(0, .95), (1, .9)], [(0, "m"), (1, "m")], [(0, 0), (.2, .8), (1, 0)])
        hm = _man(r, who, .28, [(0, 1.05), (.4, 1.35 + .1 * i), (1, 1.15)], [(0, "m"), (.4, "e" if i else "m"), (1, "m")], [(0, 0), (.15, 1), (.6, .7), (1, 0)])
        return s.mix(.5, (0, .3, mm), (.17, .3, hm))


for _who in MEN:
    _voices(_who)
for _who in ("doctor", "nurse", "porter"):
    _greeting(_who)


# -- customers -----------------------------------------------------------------

@sound("customer_call", 3)
def _(r, i):
    # A polite "hm-hmm!" for a waiter.
    a = s.voice(.13, [(0, 200), (1, 190)], [(0, "m"), (1, "m")], [(0, 0), (.2, 1), (1, 0)], r)
    b = s.voice(.34, [(0, 235), (.3, 290 + 20 * i), (1, 215)], [(0, "m"), (.3, "e"), (1, "e")], [(0, 0), (.15, 1), (1, 0)], r)
    return s.mix(.55, (0, .3, a), (.17, .3, b))


@sound("customer_mm", 3)
def _(r, i):
    return s.voice(.5 + .08 * i, [(0, 180), (.35, 245 + 15 * i), (1, 165)], [(0, "m"), (1, "m")], [(0, 0), (.15, 1), (.6, .7), (1, 0)], r)


@sound("customer_gasp", 3)
def _(r, i):
    n = s.secs(.32)
    air = s.filt(s.noise(.32, r), 900, 5200, 1) * s.curve(n, [(0, 0), (.5, 1), (.75, .3), (1, 0)])
    oh = s.voice(.22, [(0, 300 + 30 * i), (1, 240)], [(0, "o"), (1, "u")], [(0, 0), (.15, 1), (1, 0)], r)
    return s.mix(.5, (0, .5, air), (.22, .15, oh))


@sound("cutlery", 6)
def _(r, i):
    f = r.uniform(2600, 4300)
    tick = s.modes(.18, np.array([1, 1.83, 2.71]) * f, [1, .5, .3], [.035, .02, .012])
    plate = s.modes(.12, [r.uniform(1500, 1900)], [.4], [.025])
    return s.mix(.35, (0, .8, tick), (0, .6, plate), (r.uniform(.07, .13), .35, tick))


@sound("munch", 4)
def _(r, i):
    parts = []
    for j in range(3):
        bite = 1.6 * s.filt(s.noise(.07, r), 400, 3200, 1) * s.env(s.secs(.07), .008, .016)
        crunch = s.filt(s.noise(.07, r) * (r.random(s.secs(.07)) > .97), 900, 6000, 1) * 1.6
        parts.append((j * .16 + r.uniform(0, .02), .8 - .15 * j, bite + crunch * s.env(s.secs(.07), .001, .03)))
    return s.mix(.55, *parts)


@sound("slurp", 3)
def _(r, i):
    n = s.secs(.42)
    wobble = .6 + .4 * np.sign(np.sin(s.TAU * np.cumsum(s.curve(n, [(0, 22), (1, 36)])) / s.SR))
    air = s.filt(s.noise(.42, r), 1300 + 200 * i, 4200) * s.curve(n, [(0, 0), (.3, .6), (.9, 1), (1, 0)])
    return s.fade(air * s.filt(wobble, 0, 90), .01, .02)


@sound("plate_down", 3)
def _(r, i):
    f = r.uniform(1050, 1350)
    ring = s.modes(.4, np.array([1, 2.3, 3.7, 5.1]) * f, [1, .6, .35, .2], [.06, .045, .03, .02])
    knock = s.modes(.1, [240, 420], [1, .5], [.02, .015])
    return s.mix(.45, (0, .7, ring), (0, .7, knock), (.06, .3, ring))


# -- menus ---------------------------------------------------------------------

@sound("ui_move")
def _(r, i):
    return s.modes(.07, [s.hz(84), 2900], [1, .15], [.014, .005])


@sound("ui_select")
def _(r, i):
    a, b = (s.modes(.3, [s.hz(m), s.hz(m) * 4], [1, .2], [.08, .02]) for m in (79, 84))
    return s.mix(.4, (0, .7, a), (.06, .8, b))


@sound("ui_back")
def _(r, i):
    a, b = (s.modes(.3, [s.hz(m), s.hz(m) * 4], [1, .2], [.07, .02]) for m in (79, 72))
    return s.mix(.4, (0, .7, a), (.06, .8, b))


# -- stings --------------------------------------------------------------------

def _band(length, notes, r, room=.4):
    """Notes are (start, seconds, midi, instrument, gain)."""
    dry = s.mix(length, *[(at, gain, play(midi, seconds, r)) for at, seconds, midi, play, gain in notes])
    return s.fade(s.reverb(s.stereo(dry), .9, room, r)[:s.secs(length)].mean(1), .001, .2)


@sound("sting_spotted")
def _(r, i):
    notes = [(0, .12, m, s.brass, .35) for m in (55, 61, 66, 70)]
    notes += [(.16, .55, m, s.brass, .4) for m in (56, 62, 67, 71)]
    out = _band(1.4, notes, r)
    return s.mix(1.4, (0, 1, out), (.16, .3, s.crash(r)), (.16, .8, s.kick(r)))


@sound("sting_caught")
def _(r, i):
    # Wah, wah, wah, waaah.
    notes = [(j * .36, .3, m, s.muted_trumpet, .7) for j, m in enumerate((67, 66, 65))]
    notes += [(j * .36, .3, m - 4, s.brass, .25) for j, m in enumerate((67, 66, 65))]
    out = _band(3.2, notes, r)
    n = s.secs(1.3)
    t = np.arange(n) / s.SR
    f = s.hz(64) * (1 + .025 * np.sin(s.TAU * 5.5 * t)) * s.curve(n, [(0, 1), (.6, .97), (1, .86)])
    phase = np.cumsum(f) * s.TAU / s.SR
    wah = 700 + 900 * (.5 - .5 * np.cos(s.TAU * 2.4 * t))
    last = sum(np.sin(k * phase) * (.25 + 1 / (1 + ((k * f - wah) / 420) ** 2)) / k ** .4 for k in range(1, 14))
    last *= s.curve(n, [(0, 0), (.03, 1), (.7, .8), (1, 0)]) * .35
    low = s.pluck(40, 1.2, .72, 1.0, .28, 2500)
    return s.fade(s.mix(3.2, (0, 1, out), (1.08, 1, last), (1.08, .5, low), (1.08, .5, s.kick(r))), .001, .3)


@sound("sting_win")
def _(r, i):
    beat = .15
    notes = []
    for at, long, chord in ((0, .8, (60, 64, 67)), (1, .8, (60, 64, 67)), (2, .8, (60, 64, 67)), (3, 2.5, (65, 69, 72)), (6, 1.6, (67, 71, 74)), (8, 9, (67, 72, 76))):
        notes += [(at * beat, long * beat, m, s.brass, .28) for m in chord]
        notes.append((at * beat, long * beat, chord[-1] + 12, s.vibes, .3))
        notes.append((at * beat, long * beat, {65: 41, 67: 43}.get(chord[0], 36) if at < 8 else 36, s.nylon, .5))
    # Up and away at the end.
    for j, m in enumerate((79, 84, 88, 91, 96)):
        notes.append(((8.6 + j * .5) * beat, .5, m, s.vibes, .3))
    out = _band(3.6, notes, r)
    return s.mix(3.6, (0, 1, out), (8 * beat, .5, s.crash(r)), (0, .6, s.kick(r)), (8 * beat, .8, s.kick(r)))


@sound("sting_goal")
def _(r, i):
    notes = [(j * .11, .9 - j * .1, m, s.vibes, .5) for j, m in enumerate((72, 76, 79, 84))]
    return _band(1.9, notes, r)


# -- loops ---------------------------------------------------------------------

def _loop_noise(length, r, lo, hi, order=1):
    x = s.filt(s.noise(length, r), lo, hi, order, circular=True)
    return x / x.std()


def _slow(length, r, rate):
    """A slow random wander between about 0 and 1 that meets itself at the ends."""
    x = s.filt(s.noise(length, r), 0, rate, 2, circular=True)
    x = (x - x.min()) / (x.max() - x.min())
    return x


def _whole(f, length):
    """The nearest frequency that fits a loop a whole number of times."""
    return round(f * length) / length


def _hum(length, partials):
    t = s.times(length)
    return sum(a * np.sin(s.TAU * _whole(f, length) * t + f) for f, a in partials)


@loop("fridge")
def _(r):
    n = 4.0
    hum = _hum(n, [(50, .5), (100, 1), (150, .4), (200, .5), (300, .22), (400, .12), (101.5, .4)])
    return hum + _loop_noise(n, r, 200, 1100) * .22


@loop("ac_unit")
def _(r):
    n = 4.0
    fan = _loop_noise(n, r, 120, 1600)
    t = s.times(n)
    return fan * (1 + .18 * np.sin(s.TAU * 11 * t)) + _hum(n, [(58, 1.2), (116, .9), (174, .4), (232, .3)])


@loop("neon")
def _(r):
    n = 4.0
    buzz = _hum(n, [(100 * k, 1 / k ** .6) for k in range(1, 30)])
    flicker = np.where(_slow(n, r, 6) > .78, .35, 1)
    return s.filt(buzz, 300, 4500, 1, circular=True) * s.filt(flicker, 0, 200, 1, circular=True)


@loop("motor")
def _(r):
    """A winch: a low electric whine with a tick in it."""
    n = 4.0
    t = s.times(n)
    whine = _hum(n, [(75, 1), (150, .8), (225, .5), (450, .35), (675, .2), (76, .5)]) * (1 + .15 * np.sin(s.TAU * 6 * t))
    ticks = np.diff(np.floor(t * 9), prepend=0)
    return whine + _loop_noise(n, r, 300, 1500) * .25 + 14 * s.filt(ticks, 900, 3000, 1, circular=True)


@loop("servers")
def _(r):
    """A rack of fans, and the odd disk chattering."""
    n = 6.0
    fans = _loop_noise(n, r, 350, 2600) + _hum(n, [(120, .5), (240, .5), (487, .4), (974, .25)])
    chatter = (r.random(s.secs(n)) > .9992) * r.uniform(1, 6, s.secs(n)) * (_slow(n, r, 2) > .6)
    return fans + 2.5 * s.filt(chatter, 1500, 5000, 1, circular=True)


@loop("sizzle")
def _(r):
    n = 6.0
    hiss = _loop_noise(n, r, 2500, 9000) * (.5 + .5 * _slow(n, r, 3))
    spits = (r.random(s.secs(n)) > .9994) * r.uniform(2, 14, s.secs(n))
    spits = s.filt(spits, 1800, 8000, 1, circular=True)
    bubble = _loop_noise(n, r, 150, 500) * _slow(n, r, 8) * .5
    return hiss * .7 + 3 * np.tanh(spits * 1.2) + bubble


@loop("fountain")
def _(r):
    n = 8.0
    size = s.secs(n)
    out = _loop_noise(n, r, 500, 6500) * (.75 + .25 * _slow(n, r, 2))
    for _ in range(420):
        f = r.uniform(500, 2200)
        t = s.times(r.uniform(.02, .06))
        drop = np.sin(s.TAU * (f * t + f * 5 * t * t)) * np.exp(-t / .012)
        at = (r.integers(size) + np.arange(len(t))) % size
        out[at] += drop * r.uniform(.5, 2.2)
    return out


@loop("outdoors")
def _(r):
    """A breeze, distant traffic and a few birds. Stereo."""
    n = 24.0
    size = s.secs(n)
    out = np.zeros((size, 2))
    for ch in range(2):
        out[:, ch] += _loop_noise(n, r, 60, 320) * (.5 + .7 * _slow(n, r, .25))
        out[:, ch] += _loop_noise(n, r, 700, 3200) * .22 * _slow(n, r, .4)
    for bird in range(9):
        pan, base = r.uniform(-.8, .8), r.uniform(2700, 4600)
        start, gain = r.uniform(0, n), r.uniform(.15, .45)
        kind = r.integers(3)
        for j in range(r.integers(2, 6)):
            length = r.uniform(.05, .13)
            t = s.times(length)
            sweep = {0: 1 + .35 * t / length, 1: 1.25 - .3 * t / length, 2: 1 + .08 * np.sin(s.TAU * 32 * t)}[int(kind)]
            chirp = np.sin(np.cumsum(base * sweep) * s.TAU / s.SR) * np.sin(np.pi * t / length) ** 2
            at = (s.secs(start + j * r.uniform(.13, .2)) + np.arange(len(t))) % size
            out[at] += s.stereo(chirp * gain, pan)
    return s.reverb(out, 1.2, .15, r, circular=True)


@loop("room")
def _(r):
    """The hush of being indoors: air vents, mostly."""
    n = 10.0
    return _loop_noise(n, r, 50, 260) + .12 * _loop_noise(n, r, 600, 2000) + _hum(n, [(100, .25), (200, .1)])


@loop("crowd")
def _(r):
    """A busy dining room. Two dozen people talking at once, none of them saying anything."""
    n, sr = 18.0, 14700
    size = int(n * sr)
    out = np.zeros((size, 2))
    vowels = ["a", "e", "i", "o", "u", "uh", "m"]
    for person in range(24):
        high = person % 2
        base, scale = (r.uniform(175, 235), 1.12) if high else (r.uniform(95, 135), .97)
        pan, gain = r.uniform(-.9, .9), r.uniform(.4, 1)
        at = r.uniform(0, 2)
        while at < n:
            syllables = r.integers(4, 13)
            length = syllables * r.uniform(.15, .2)
            m = syllables * 2
            loud = [(0, 0)]
            for k in range(syllables):
                loud += [((k + .35) / syllables, r.uniform(.5, 1)), ((k + .95) / syllables, r.uniform(0, .2))]
            pitch = [(k / m, base * r.uniform(.85, 1.25) * (1.08 - .16 * k / m)) for k in range(m + 1)]
            mouth = [(k / m, vowels[r.integers(7)]) for k in range(m + 1)]
            talk = s.voice(length, pitch, mouth, loud + [(1, 0)], r, size=scale, breath=.04, sr=sr)
            where = (int(at * sr) + np.arange(len(talk))) % size
            out[where] += s.stereo(talk * gain, pan)
            at += length + r.uniform(.4, 2.8)
    # Back up to full rate, and into the room.
    full = np.stack([np.fft.irfft(np.fft.rfft(out[:, ch]), s.secs(n)) * s.secs(n) / size for ch in range(2)], 1)
    full = np.stack([s.filt(full[:, ch], 160, 2600, 1, circular=True) for ch in range(2)], 1)
    return s.reverb(full, .8, .5, r, circular=True, bright=2500)


# -- building ------------------------------------------------------------------

def build_sound(name):
    count, make = SOUNDS[name]
    for i in range(count):
        x = make(s.rng_for("%s%d" % (name, i)), i)
        s.save_wav(os.path.join(OUT, "sounds", "%s_%d.wav" % (name, i + 1)), s.peak(x))


def build_loop(name):
    s.save_ogg(os.path.join(OUT, "loops", name + ".ogg"), s.loudness(LOOPS[name](s.rng_for(name))), 64)


def build_song(name, stems):
    for stem in stems:
        x, kbps = music.build(name, stem)
        s.save_ogg(os.path.join(OUT, "music", "%s_%s.ogg" % (name, stem)), x, kbps)


def main(names):
    jobs = [(name, "sounds", lambda n=name: build_sound(n)) for name in SOUNDS]
    jobs += [(name, "loops", lambda n=name: build_loop(n)) for name in LOOPS]
    jobs += [(name, "music", lambda n=name, song=song: build_song(n, song.get("stems", ("calm", "search", "chase"))))
             for name, song in music.SONGS.items()]
    known = {name for name, _, _ in jobs} | {group for _, group, _ in jobs}
    for name in names:
        if name not in known:
            raise SystemExit("build_audio: no sound called '%s'" % name)
    for name, group, build in jobs:
        if not names or name in names or group in names:
            began = time.time()
            build()
            print("built %s %.1fs" % (name, time.time() - began), flush=True)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
