"""The cut: which shots, from when, for how long. trailer.ps1 reads the shots' names from here,
so keep one ("name", ...) to a line.

The cold open runs to the diner's song, two bars (4.29 s) to a shot. After the title everything
is at 120 bpm, so a bar is 2 s and every cut on a whole second is on the beat.
"""

FPS = 60
DINER_BAR = 4 * 60 / 112

# (shot, seconds into it, seconds long)
CUT = [
    ("street", 0.0, DINER_BAR * 2),
    ("quiet_diner", 0.6, DINER_BAR * 2),
    ("doors_burst", 0.0, 2.2),
    ("close_up", 0.0, 4.2),
    ("stare", 0.0, 2.8),

    ("card_title", 0.0, 3.0),
    ("sneak_diner", 0.4, 3.0),
    ("sneak_office", 0.5, 2.0),
    ("card_sneak", 0.0, 2.0),
    ("chef_chase", 0.0, 3.0),
    ("sneak_crane", 0.3, 2.0),
    ("sneak_museum", 0.6, 3.0),
    ("card_keys", 0.0, 2.0),
    ("key_kitchen", 0.0, 3.0),
    ("key_office", 0.6, 3.0),
    ("card_bathroom", 0.0, 2.0),
    ("restroom_door", 0.0, 2.0),
    ("portaloos", 0.1, 2.0),
    ("cubicle", 0.0, 7.0),

    ("card_disguises", 0.0, 2.0),
    ("disguise_change", 0.05, 2.0),
    ("disguise_pass", 0.3, 4.0),
    ("card_lights", 0.0, 2.0),
    ("lever", 0.0, 2.0),
    ("dark", 0.0, 4.0),
    ("chase_title", 0.0, 4.0),
    ("chase_boss", 0.1, 1.0),
    ("chase_builder", 0.1, 1.0),
    ("chase_curator", 0.1, 1.0),
    ("chase_nurse", 0.1, 1.0),
    ("tackle", 0.75, 2.4),
    ("fly_restaurant", 0.4, 1.6),
    ("fly_office", 0.4, 1.6),
    ("fly_site", 0.4, 1.6),
    ("fly_museum", 0.4, 1.6),
    ("fly_hospital", 0.4, 1.6),
    ("badge", 0.0, 5.9),
]
# Black after the last shot.
TAIL = 0.8


def timeline():
    """[(shot, its first frame in the trailer, frames into the shot, frames long)]"""
    out, at = [], 0.0
    for shot, start, length in CUT:
        first, last = round(at * FPS), round((at + length) * FPS)
        out.append((shot, first, round(start * FPS), last - first))
        at += length
    return out


def total_frames():
    shot, first, start, length = timeline()[-1]
    return first + length + round(TAIL * FPS)
