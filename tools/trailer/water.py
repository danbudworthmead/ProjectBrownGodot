"""Water and stomachs, for soundtrack.py: everything here is made of bubbles.

A bubble rings like a little bell. The bigger it is the lower and longer it rings, and it goes up
in pitch as it nears the surface (after van den Doel's "Physically based models for liquid sounds").
"""
import numpy as np
import synth as s

SR = s.SR


def add_bubble(out, at, f, loud, rise=.1, ring=1.0):
    """Adds a bubble that rings at f Hz to out, at a time in seconds."""
    size = 3 / f
    dying = (.13 / size + .0072 * size ** -1.5) / ring
    t = s.times(min(7 / dying, .35))
    x = np.sin(s.TAU * f * (t + rise * dying * t * t / 2)) * np.exp(-dying * t)
    x[:24] *= np.linspace(0, 1, 24)
    i = s.secs(at)
    n = min(len(x), len(out) - i)
    if n > 0:
        out[i:i + n] += x[:n] * loud


def growl(duration, r, rolls, pitch, whine=0.0, wet=.35):
    """A stomach growling: bubbles squeezed through one after another, so close together that
    they run into a creak. rolls is how many a second and pitch what they ring at, both as
    (position, value) points. whine is how much of a squeal there is on top."""
    n = s.secs(duration)
    out = np.zeros(n + s.secs(.3))
    at, lurch = .01, 1.0
    while at < duration - .06:
        where = at / duration
        rate = np.interp(where, *zip(*rolls))
        f = np.interp(where, *zip(*pitch))
        # It goes in lurches, not evenly.
        lurch += (r.uniform(.45, 1.25) - lurch) * .35
        f *= r.normal(1, .075)
        add_bubble(out, at, f, lurch, .08, .42)
        add_bubble(out, at + .001, f * 2.35, lurch * .42, .08, .6)
        add_bubble(out, at + .002, f * 3.9, lurch * .16, .08, .6)
        if r.random() < wet * .5:
            add_bubble(out, at + r.uniform(0, .02), f * r.uniform(1.2, 2.0), lurch * .8, .35, .9)
        at += r.uniform(.72, 1.28) / rate
    if whine:
        t = np.linspace(0, 1, n)
        f = np.interp(t, *zip(*pitch)) * 1.9 * (1 + .02 * np.sin(s.TAU * 9 * t * duration))
        squeal = np.sin(s.TAU * np.cumsum(f) / SR) * np.clip(s.filt(s.noise(duration, r)[:n], 0, 14) * 12, 0, 1)
        out[:n] += whine * squeal * np.sin(np.pi * t) ** 1.5
    # Heard through the front of him.
    out = s.filt(out, 70, 1100)[:n]
    out *= s.curve(n, [(0, 0), (.06, .75), (.3, 1), (.75, .85), (1, 0)])
    return s.peak(np.tanh(1.3 * out / np.abs(out).max()), -3)


GROWLS = {
    # Rises, hangs on and rolls away again.
    "a": dict(rolls=[(0, 24), (.35, 38), (.7, 31), (1, 15)], pitch=[(0, 165), (.35, 330), (.6, 285), (1, 135)]),
    # Slower, lower and wetter, with the bubbles further apart.
    "b": dict(rolls=[(0, 13), (.3, 24), (.55, 17), (.8, 26), (1, 9)],
              pitch=[(0, 150), (.25, 250), (.5, 180), (.75, 300), (1, 140)], wet=1.1),
    # A long squeaky one that goes up like a question.
    "c": dict(rolls=[(0, 30), (.5, 44), (.8, 50), (1, 30)], pitch=[(0, 190), (.45, 300), (.8, 470), (1, 390)], whine=.5),
}


def flush(duration, r, deep=1.0, glugs=7):
    """The lever, the rush, the pan emptying in gulps and a last slurp, all within duration."""
    n = s.secs(duration)
    t = np.linspace(0, 1, n)
    out = np.zeros(n)
    # The rush: thousands of bubbles, and the hiss of the water between them.
    pour = [(0, 0), (.05, .3), (.13, 1), (.42, .9), (.62, .35), (.8, .12), (1, 0)]
    for _ in range(int(4200 * duration)):
        at = r.random()
        much = np.interp(at, *zip(*pour))
        if r.random() < much:
            f = deep * 620 * 2 ** r.normal(0, 1.25)
            if 110 < f < 6500:
                add_bubble(out, at * duration, f, r.uniform(.3, 1) * (f / 620) ** -.1, .12, .7)
    out /= np.abs(out).max()
    hiss = s.noise(duration, r)[:n]
    swirl = 1 + .25 * np.sin(s.TAU * np.cumsum(np.interp(t, [0, 1], [3.5, 7])) / SR)
    hiss = s.filt(hiss, 180, 1400, 1) + .6 * s.filt(hiss, 1400, 6000, 1)
    out += .85 * hiss / np.abs(hiss).max() * s.curve(n, pour) * swirl
    # The gulps: each one deeper than the last, and further apart.
    at = .46 * duration
    for i in range(glugs):
        f = deep * (250 - 13 * i) * r.uniform(.92, 1.08)
        add_bubble(out, at, f, .85, .22, .8)
        add_bubble(out, at + .012, f * 1.7 * r.uniform(.9, 1.15), .5, .3, .8)
        for _ in range(9):
            add_bubble(out, at + r.uniform(0, .06), f * r.uniform(1.5, 7), .3, .2, .8)
        at += duration * (.036 + .0022 * i) * r.uniform(.7, 1.3)
    # The slurp: air and water going down together.
    m = s.secs(.16 * duration)
    i = min(s.secs(at - .04), n - m)
    u = np.linspace(0, 1, m)
    rattle = .5 + .5 * np.sign(np.sin(s.TAU * np.cumsum(38 + 40 * u) / SR))
    air = s.noise(.16 * duration, r)[:m]
    slurp = s.filt(air, 300, 900) * (1 - u) + 1.6 * s.filt(air, 800, 2200) * u
    slurp = s.filt(slurp * (.35 + .65 * rattle), 200, 3000) * np.sin(np.pi * u) ** .8
    out[i:i + m] += .7 * slurp / np.abs(slurp).max()
    lever = s.modes(.14, [310, 720, 1480], [1, .6, .3], [.03, .02, .012])
    out[:len(lever)] += .5 * lever
    # In a plastic box.
    out = s.reverb(s.stereo(s.peak(out, -3)), .35, .22, r)[:n]
    return s.fade(out[:, 0], .001, .06)


FLUSHES = {"a": {}, "b": dict(deep=.75, glugs=5), "c": dict(deep=1.3, glugs=9)}
