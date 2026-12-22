"""Build the exterior props (cars, signs, trees, fences, street furniture) from code.

Run headless from the repo root (Blender isn't on PATH):

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_exterior_props.py                 # every prop
    ... --python tools/blender/build_exterior_props.py -- car_red bench   # just some

Uses the diner prop kit (build_diner_props.py) and its conventions: Blender units = game
units, Z up, the front faces +Y (-Z in Godot), origin at the base, one palette colour per
face, and "-convcolonly" collision boxes. Wall props have their back at y = 0. Writes
assets/props/exterior/<prop>.glb and, if it's missing, scenes/props/exterior/<prop>.tscn.
The levels place them with tools/levels/exterior_dresser.gd. See docs/art/exterior_props.md.

Keep heights under about 3.4: the game camera is 6 up and 3 behind the player.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix  # noqa: E402

import build_diner_props as kit  # noqa: E402
from build_diner_props import Prop, glow  # noqa: E402

FOLDER = "exterior"

# Extra palette names for the outdoors (indexes into the 64x1 atlas).
kit.PAL.update({
    "charcoal": 1,
    "stone_dark": 6,
    "maroon": 10,
    "wine": 19,
    "gold": 23,
    "olive": 25,
    "leaf_pale": 32,
    "iron": 34,
    "iron_light": 35,
    "teal_dark": 40,
    "navy": 44,
    "denim": 45,
    "blue": 46,
    "sky": 47,
    "purple": 51,
    "lilac": 53,
    "pink": 57,
    "tan": 4,
    "bark": 3,
})

LEAVES = {"top": "leaf", "side": "leaf", "bottom": "leaf_dark"}
WHITE = {"top": "white", "side": "chrome_light"}
CHROME = {"top": "chrome_light", "side": "chrome"}


# ---------------------------------------------------------------------------
# Shared shapes
# ---------------------------------------------------------------------------

def blob(p, center, radius, col, scale=(1, 1, 1), rot=None):
    """A faceted ball (or ellipsoid via scale), for foliage and stones."""
    before = set(p.bm.faces)
    m = Matrix.Translation(center) @ Matrix.Diagonal((*scale, 1.0))
    bmesh.ops.create_icosphere(p.bm, subdivisions=2, radius=radius, matrix=m)
    return p._finish(before, col, rot, center)


def bar(p, x0, z0, x1, z1, y0, y1, col, th):
    """A straight bar in front view from (x0, z0) to (x1, z1), from y0 to y1."""
    length = math.hypot(x1 - x0, z1 - z0) + th
    angle = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
    p.box((length, y1 - y0, th), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, rot=(0, angle, 0))


def axle(p, x0, x1, y, z, radius, col, segments=12):
    """A cylinder lying along X from x0 to x1."""
    p.cylinder((x0, y, z), radius, x1 - x0, col, segments=segments, rot=(0, 90, 0))


# Letters as strokes: x from -1 to 1, z from 0 (bottom) to 2 (top).
_O = [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 0, 1, 0), (-1, 2, 1, 2)]
_P = [(-1, 0, -1, 2), (-1, 2, 1, 2), (-1, 1, 1, 1), (1, 1, 1, 2)]
FONT = {
    "A": [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 2, 1, 2), (-1, 1, 1, 1)],
    "B": [(-1, 0, -1, 2), (-1, 2, .6, 2), (.6, 1, .6, 2), (-1, 1, 1, 1), (1, 0, 1, 1), (-1, 0, 1, 0)],
    "C": [(1, 2, -1, 2), (-1, 0, -1, 2), (-1, 0, 1, 0)],
    "D": [(-1, 0, -1, 2), (-1, 2, .4, 2), (-1, 0, .4, 0), (.4, 2, 1, 1.5), (.4, 0, 1, .5), (1, .5, 1, 1.5)],
    "E": [(-1, 0, -1, 2), (-1, 2, 1, 2), (-1, 1, .6, 1), (-1, 0, 1, 0)],
    "G": [(1, 2, -1, 2), (-1, 0, -1, 2), (-1, 0, 1, 0), (1, 0, 1, 1), (.2, 1, 1, 1)],
    "H": [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 1, 1, 1)],
    "I": [(0, 0, 0, 2)],
    "K": [(-1, 0, -1, 2), (-1, 1, 1, 2), (-1, 1, 1, 0)],
    "L": [(-1, 0, -1, 2), (-1, 0, 1, 0)],
    "N": [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 2, 1, 0)],
    "O": _O,
    "P": _P,
    "Q": _O + [(.3, .6, 1.2, -.2)],
    "R": _P + [(-.1, 1, 1, 0)],
    "S": [(1, 2, -1, 2), (-1, 1, -1, 2), (-1, 1, 1, 1), (1, 0, 1, 1), (-1, 0, 1, 0)],
    "T": [(-1, 2, 1, 2), (0, 0, 0, 2)],
    "U": [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 0, 1, 0)],
    "X": [(-1, 0, 1, 2), (-1, 2, 1, 0)],
    "2": [(-1, 2, 1, 2), (1, 1, 1, 2), (-1, 1, 1, 1), (-1, 0, -1, 1), (-1, 0, 1, 0)],
    "4": [(-1, 1, -1, 2), (-1, 1, 1, 1), (1, 0, 1, 2)],
}


def text(p, word, cx, z, height, pitch, y0, y1, col, th):
    """Letters centred on cx with their feet at z. Drawn along +X, so the prop has to be
    flipped with mirror_x() at the end to read from its front."""
    half = pitch * 0.32
    for i, ch in enumerate(word):
        x = cx + (i - (len(word) - 1) / 2) * pitch
        for x0, z0, x1, z1 in FONT.get(ch, []):
            bar(p, x + x0 * half, z + z0 * height / 2, x + x1 * half, z + z1 * height / 2, y0, y1, col, th)


# ---------------------------------------------------------------------------
# Vehicles. Nose at +Y.
# ---------------------------------------------------------------------------

def _wheels(p, half_width, ys, radius=0.33, width=0.24, white=True):
    for y in ys:
        for sx in (-1, 1):
            outer = sx * half_width
            a, b = sorted((outer, outer - sx * width))
            axle(p, a, b, y, radius, radius, "black")
            for r, out, c in ((0.62, 0.008, "white" if white else "chrome_dark"), (0.38, 0.02, "chrome_light")):
                a, b = sorted((outer - sx * 0.05, outer + sx * out))
                axle(p, a, b, y, radius, radius * r, c, segments=10)


def _car(name, paint, shade, roof, length=4.0, stretch=0.0):
    """A finned 1950s saloon, 1.8 wide and 1.35 tall. `stretch` lengthens the cabin."""
    p = Prop(name)
    hl = length / 2
    body = {"top": paint, "side": paint, "front": paint, "back": paint, "bottom": "black"}
    p.box((1.8, length - 0.1, 0.44), (0, 0, 0.5), body, bevel=0.07)
    p.box((1.66, length - 0.24, 0.16), (0, 0, 0.77), body, bevel=0.05)
    # Shaded sills and a chrome strip down each side.
    p.box((1.82, length - 1.9, 0.09), (0, 0, 0.36), shade)
    p.box((1.825, length - 0.6, 0.035), (0, 0, 0.6), "chrome_light")
    _wheels(p, 0.92, (hl - 0.8, -hl + 0.85))
    # Cabin: dark glass with a roof and pillars over it.
    back, front = -hl + 0.85, hl - 1.3
    p.prism([(back, 0.8), (front, 0.8), (front - 0.5, 1.29), (back + 0.35, 1.29)], "yz", -0.72, 0.72, "navy")
    p.box((1.5, front - back - 0.8, 0.08), (0, (front + back) / 2 - 0.08, 1.32),
          {"top": roof, "side": roof, "bottom": "black"}, bevel=0.025)
    mid = (front + back) / 2 - 0.1
    for y in ((mid,) if stretch == 0 else (mid - 0.7, mid, mid + 0.7)):
        p.box((1.47, 0.09, 0.5), (0, y, 1.05), roof)
    # Bonnet strip, grille, lights and bumpers.
    p.box((0.07, 0.75, 0.04), (0, hl - 0.68, 0.86), "chrome_light")
    p.box((0.86, 0.08, 0.17), (0, hl - 0.05, 0.56), "chrome_dark")
    for x in (-0.24, 0, 0.24):
        p.box((0.05, 0.1, 0.13), (x, hl - 0.045, 0.56), "chrome_light")
    for sx in (-1, 1):
        p.cylinder((sx * 0.64, hl - 0.12, 0.6), 0.14, 0.1, "chrome_light", segments=10, rot=(-90, 0, 0))
        p.cylinder((sx * 0.64, hl - 0.1, 0.6), 0.1, 0.1, glow("cream"), segments=10, rot=(-90, 0, 0))
        # Tail fins with red lights.
        x0, x1 = sorted((sx * 0.74, sx * 0.84))
        p.prism([(-hl + 0.07, 0.72), (-hl + 1.2, 0.78), (-hl + 0.07, 1.06)], "yz", x0, x1,
                {"top": paint, "side": shade, "back": shade})
        p.box((0.13, 0.08, 0.2), (sx * 0.79, -hl + 0.06, 0.78), glow("red"))
    for y in (hl, -hl):
        p.box((1.84, 0.15, 0.13), (0, y, 0.36), CHROME, bevel=0.03)
    p.box((0.4, 0.03, 0.12), (0, -hl + 0.035, 0.55), "white")
    p.collider((1.84, length + 0.1, 0.85), (0, 0, 0.425))
    p.collider((1.5, front - back, 0.55), (0, (front + back) / 2, 1.08))
    return p


def car_red():
    return _car("car_red", "red", "red_dark", "white")


def car_mint():
    return _car("car_mint", "mint", "mint_edge", "white")


def car_cream():
    return _car("car_cream", "cream", "crust", "wood")


def car_blue():
    return _car("car_blue", "sky", "blue", "chrome_light")


def limo():
    """Long black limousine with a white roof, 6 long."""
    return _car("limo", "black", "charcoal", "white", length=6.0, stretch=1.0)


def limo_wedding():
    """White wedding car with pink ribbons on the bonnet, 6 long."""
    p = _car("limo_wedding", "white", "chrome", "white", length=6.0, stretch=1.0)
    for sx in (-1, 1):
        # Ribbons from the windscreen corners to the bonnet nose.
        p.box((0.06, 1.18, 0.02), (sx * 0.3, 2.28, 0.862), "neon_pink", rot_z=sx * 25)
    blob(p, (0, 2.84, 0.9), 0.12, "neon_pink")
    return p


def taxi():
    """Yellow cab with a chequered stripe and a lit roof sign."""
    p = _car("taxi", "mustard", "orange", "mustard")
    for sx in (-1, 1):
        for i in range(10):
            p.box((0.03, 0.2, 0.1), (sx * 0.905, -0.9 + i * 0.2, 0.68), "black" if i % 2 else "white")
    p.box((0.56, 0.2, 0.05), (0, -0.2, 1.38), "black")
    p.box((0.5, 0.16, 0.16), (0, -0.2, 1.46), glow("mustard"), bevel=0.02)
    return p


def pickup():
    """Old turquoise pickup with crates of veg in the bed. 1.8 wide, 4.3 long."""
    p = Prop("pickup")
    paint, shade = "mint_edge", "teal_dark"
    body = {"top": paint, "side": paint, "bottom": "black"}
    p.box((1.3, 1.25, 0.5), (0, 1.45, 0.72), body, bevel=0.08)            # bonnet
    for sx in (-1, 1):
        p.box((0.32, 1.1, 0.3), (sx * 0.74, 1.4, 0.62), body, bevel=0.08)  # front wings
        p.box((0.28, 1.0, 0.3), (sx * 0.76, -1.25, 0.62), body, bevel=0.08)
        p.cylinder((sx * 0.72, 1.9, 0.68), 0.12, 0.1, glow("cream"), segments=10, rot=(-90, 0, 0))
        p.box((0.1, 0.06, 0.16), (sx * 0.76, -1.76, 0.65), glow("red"))
    p.box((1.5, 1.2, 0.55), (0, 0.35, 0.68), body, bevel=0.05)            # cab
    p.prism([(-0.22, 0.93), (0.88, 0.93), (0.65, 1.42), (-0.15, 1.42)], "yz", -0.68, 0.68, "navy")
    p.box((1.44, 0.98, 0.08), (0, 0.24, 1.45), {"top": "white", "side": "white", "bottom": "black"}, bevel=0.025)
    p.box((1.42, 0.09, 0.5), (0, -0.16, 1.18), "white")
    # Bed: floor and sides.
    p.box((1.36, 1.8, 0.1), (0, -1.15, 0.6), "wood")
    for sx in (-1, 1):
        p.box((0.08, 1.84, 0.42), (sx * 0.66, -1.15, 0.8), {"top": shade, "side": paint})
    for y in (-0.27, -2.04):
        p.box((1.28, 0.08, 0.42), (0, y, 0.8), {"top": shade, "side": paint})
    for x, y, c in ((-0.33, -0.7, "red"), (0.33, -0.75, "leaf_light"), (-0.3, -1.35, "mustard")):
        p.box((0.52, 0.48, 0.26), (x, y, 0.78), "crust_dark")
        for i in range(4):
            blob(p, (x - 0.12 + 0.24 * (i % 2), y - 0.11 + 0.22 * (i // 2), 0.93), 0.11, c)
    p.box((0.8, 0.06, 0.3), (0, 2.07, 0.72), "chrome_dark")
    for z in (0.64, 0.72, 0.8):
        p.box((0.74, 0.1, 0.03), (0, 2.07, z), "chrome_light")
    for y in (2.14, -2.14):
        p.box((1.75, 0.12, 0.13), (0, y, 0.42), CHROME, bevel=0.03)
    _wheels(p, 0.92, (1.4, -1.25), radius=0.36, white=False)
    p.collider((1.84, 4.4, 1.0), (0, 0, 0.5))
    p.collider((1.44, 1.1, 0.5), (0, 0.3, 1.24))
    return p


def _truck_cab(p, y, paint, shade):
    """A flat-nosed lorry cab, 2.2 wide and 2.3 tall, with its front at y."""
    p.box((2.2, 1.7, 0.9), (0, y - 0.85, 0.95), {"top": paint, "side": paint, "bottom": "black"}, bevel=0.08)
    p.box((2.1, 1.5, 0.95), (0, y - 0.9, 1.8), {"top": paint, "side": paint, "bottom": "black"}, bevel=0.1)
    p.box((1.8, 0.05, 0.5), (0, y - 0.16, 1.85), "navy")
    p.box((2.12, 0.7, 0.45), (0, y - 0.75, 1.85), "navy")
    p.box((2.22, 1.3, 0.12), (0, y - 0.85, 1.0), "white")
    p.box((1.2, 0.08, 0.42), (0, y, 0.92), "chrome_dark")
    for z in (0.78, 0.92, 1.06):
        p.box((1.1, 0.12, 0.05), (0, y, z), "chrome_light")
    for sx in (-1, 1):
        p.cylinder((sx * 0.82, y - 0.06, 0.88), 0.14, 0.12, glow("cream"), segments=10, rot=(-90, 0, 0))
        p.cylinder((sx * 0.98, y - 1.82, 0.6), 0.07, 2.1, CHROME, segments=8)
    for x in (-0.6, 0, 0.6):
        p.box((0.16, 0.1, 0.07), (x, y - 0.35, 2.3), glow("orange"))
    p.box((2.26, 0.18, 0.26), (0, y + 0.02, 0.45), CHROME, bevel=0.04)


def semi_truck():
    """Articulated lorry, 9 long, 2.3 wide, 2.7 tall. Red cab, white trailer with a stripe."""
    p = Prop("semi_truck")
    _truck_cab(p, 4.5, "red", "red_dark")
    p.box((0.9, 8.4, 0.16), (0, 0.1, 0.62), "black")
    p.box((2.3, 6.5, 1.95), (0, -1.25, 1.72),
          {"top": "chrome_light", "side": "white", "front": "chrome", "back": "chrome_light", "bottom": "black"})
    p.box((2.32, 6.3, 0.2), (0, -1.25, 1.25), "red")
    p.box((2.32, 6.3, 0.08), (0, -1.25, 1.04), "mustard")
    for y in (-3.6, -2.4, -1.2, 0.0, 1.2):       # roof ribs, seen from the camera
        p.box((2.2, 0.08, 0.05), (0, y, 2.7), "chrome")
    p.box((0.04, 0.05, 1.8), (0, -4.5, 1.72), "chrome_dark")
    for sx in (-1, 1):
        p.box((0.22, 0.05, 0.12), (sx * 0.95, -4.51, 0.88), glow("red"))
    _wheels(p, 1.12, (3.7, 1.7, -2.9, -3.8), radius=0.42, width=0.32, white=False)
    p.collider((2.3, 9.1, 2.7), (0, 0, 1.35))
    return p


def box_truck():
    """Bakery delivery van, 5 long: pink box body with a pie on the roof line."""
    p = Prop("box_truck")
    _truck_cab(p, 2.5, "white", "chrome_light")
    p.box((0.9, 4.4, 0.16), (0, 0, 0.6), "black")
    p.box((2.24, 3.2, 1.9), (0, -0.9, 1.66),
          {"top": "cream", "side": "pink", "front": "pink", "back": "pink", "bottom": "black"})
    p.box((2.26, 3.1, 0.24), (0, -0.9, 1.0), "white")
    p.box((1.8, 2.7, 0.04), (0, -0.9, 2.62), "pink")
    p.cylinder((0, -0.9, 2.6), 0.8, 0.12, {"top": "crust", "side": "crust_dark"}, segments=14)
    p.cylinder((0, -0.9, 2.6), 0.62, 0.15, "red_deep", segments=14)
    for i in (-1, 0, 1):
        p.box((0.1, 1.2, 0.02), (i * 0.32, -0.9, 2.765), "crust")
        p.box((1.2, 0.1, 0.02), (0, -0.9 + i * 0.32, 2.775), "crust")
    _wheels(p, 1.14, (1.6, -1.6), radius=0.4, width=0.3, white=False)
    p.collider((2.26, 5.1, 2.6), (0, 0, 1.3))
    return p


def motorbike():
    """Parked motorbike leaning on its stand, 2.0 long."""
    p = Prop("motorbike")
    for y in (0.7, -0.7):
        axle(p, -0.07, 0.07, y, 0.32, 0.32, "black")
        axle(p, -0.08, 0.08, y, 0.32, 0.18, "chrome_light", segments=10)
    p.box((0.22, 0.6, 0.3), (0, 0, 0.42), "chrome_dark")
    p.box((0.26, 0.6, 0.22), (0, 0.15, 0.74), {"top": "orange", "side": "red"}, bevel=0.05)
    p.box((0.26, 0.6, 0.12), (0, -0.4, 0.7), "black", bevel=0.03)
    p.box((0.2, 0.5, 0.05), (0, -0.72, 0.68), "red")
    p.box((0.08, 0.1, 0.7), (0, 0.6, 0.62), "chrome", rot=(18, 0, 0))
    p.box((0.7, 0.05, 0.05), (0, 0.46, 0.98), "chrome_light")
    p.cylinder((0, 0.55, 0.88), 0.09, 0.1, glow("cream"), segments=8, rot=(-90, 0, 0))
    for sx in (-1, 1):
        p.box((0.06, 0.8, 0.07), (sx * 0.15, -0.35, 0.3), "chrome_light")
    p.box((0.04, 0.04, 0.32), (0.2, -0.1, 0.15), "black", rot=(0, -20, 0))
    p.collider((0.5, 2.0, 0.95), (0, 0, 0.475))
    return p


# ---------------------------------------------------------------------------
# Trees and planting
# ---------------------------------------------------------------------------

def tree_round():
    """Leafy tree, 3.2 tall. Only the trunk collides."""
    p = Prop("tree_round")
    p.cylinder((0, 0, 0), 0.17, 1.5, "wood", radius_top=0.11, segments=7)
    blob(p, (0, 0, 2.15), 0.95, {"top": "leaf_light", "side": "leaf", "bottom": "leaf_dark"}, scale=(1, 1, 0.9))
    blob(p, (0.6, 0.25, 1.75), 0.6, {"top": "leaf", "side": "leaf", "bottom": "leaf_dark"})
    blob(p, (-0.55, -0.3, 1.8), 0.65, {"top": "leaf", "side": "leaf", "bottom": "leaf_dark"})
    p.collider((0.36, 0.36, 2.0), (0, 0, 1.0))
    return p


def tree_blossom():
    """Pink blossom tree, 2.8 tall."""
    p = Prop("tree_blossom")
    p.cylinder((0, 0, 0), 0.14, 1.3, "wood", radius_top=0.09, segments=7)
    pink = {"top": "lilac", "side": "pink", "bottom": "neon_pink"}
    blob(p, (0, 0, 1.95), 0.85, pink, scale=(1, 1, 0.85))
    blob(p, (0.55, -0.2, 1.6), 0.5, pink)
    blob(p, (-0.5, 0.25, 1.65), 0.55, pink)
    p.collider((0.32, 0.32, 2.0), (0, 0, 1.0))
    return p


def tree_pine():
    """Pine, 3.4 tall."""
    p = Prop("tree_pine")
    p.cylinder((0, 0, 0), 0.15, 0.7, "bark", segments=7)
    for z, r, h in ((0.5, 1.0, 1.3), (1.2, 0.8, 1.2), (1.95, 0.56, 1.45)):
        p.cylinder((0, 0, z), r, h, {"side": "leaf_dark", "top": "leaf", "bottom": "black"},
                   radius_top=0.02, segments=8)
    p.collider((0.5, 0.5, 2.0), (0, 0, 1.0))
    return p


def bush():
    p = Prop("bush")
    col = {"top": "leaf_light", "side": "leaf", "bottom": "leaf_dark"}
    blob(p, (0, 0, 0.3), 0.45, col, scale=(1, 1, 0.85))
    blob(p, (0.38, 0.12, 0.2), 0.32, col)
    blob(p, (-0.34, -0.1, 0.22), 0.34, col)
    p.collider((0.9, 0.7, 0.6), (0, 0, 0.3))
    return p


def grass_tuft():
    """A few blades, no collider. For scattering."""
    p = Prop("grass_tuft")
    rng = random.Random(3)
    for i in range(7):
        a = math.radians(i * 51)
        r = 0.05 + 0.06 * (i % 3)
        p.cylinder((r * math.cos(a), r * math.sin(a), -0.02), 0.028, 0.16 + 0.1 * rng.random(),
                   "leaf" if i % 2 else "leaf_pale", radius_top=0.003, segments=4,
                   rot=(rng.uniform(-24, 24), rng.uniform(-24, 24), 0))
    return p


def _flowers(name, colours, seed):
    p = Prop(name)
    rng = random.Random(seed)
    for i in range(8):
        x, y, h = rng.uniform(-0.34, 0.34), rng.uniform(-0.3, 0.3), rng.uniform(0.12, 0.24)
        p.cylinder((x, y, -0.02), 0.012, h, "leaf", segments=4)
        p.cylinder((x, y, h - 0.03), 0.055, 0.03, colours[i % len(colours)], segments=6)
        p.cylinder((x, y, h - 0.02), 0.022, 0.03, "mustard", segments=5)
    return p


def flowers_white():
    """Wild daisies, no collider."""
    return _flowers("flowers_white", ["white"], 5)


def flowers_pink():
    """Wild pink and purple flowers, no collider."""
    return _flowers("flowers_pink", ["neon_pink", "lilac"], 9)


def rock():
    p = Prop("rock")
    col = {"top": "chrome", "side": "stone_dark", "bottom": "chrome_dark"}
    blob(p, (0, 0, 0.1), 0.3, col, scale=(1.1, 0.8, 0.7), rot=(0, 0, 20))
    blob(p, (0.28, 0.14, 0.04), 0.15, col)
    p.collider((0.6, 0.45, 0.3), (0, 0, 0.15))
    return p


def hedge():
    """Clipped hedge, 4.0 long, 0.6 deep, 0.95 tall. Tiles along X."""
    p = Prop("hedge")
    p.box((4.0, 0.56, 0.86), (0, 0, 0.43), {"top": "leaf", "side": "leaf_dark"})
    rng = random.Random(1)
    for i in range(8):          # uneven clipped blocks, so it isn't a plain slab
        x = -1.75 + i * 0.5
        d, h = rng.uniform(0.0, 0.05), rng.uniform(0.0, 0.06)
        p.box((0.44, 0.6 + d, 0.9 + h), (x, 0, (0.9 + h) / 2), {"top": "leaf", "side": "leaf_dark"}, bevel=0.03)
    p.collider((4.0, 0.6, 1.2), (0, 0, 0.6))
    return p


def _topiary_pot(p):
    p.box((0.56, 0.56, 0.42), (0, 0, 0.21), {"top": "white", "side": "chrome_light"}, bevel=0.03)
    p.box((0.44, 0.44, 0.03), (0, 0, 0.42), "coffee")
    p.collider((0.56, 0.56, 1.2), (0, 0, 0.6))


def topiary_ball():
    """Two clipped balls on a stem in a square white planter, 1.65 tall."""
    p = Prop("topiary_ball")
    _topiary_pot(p)
    p.cylinder((0, 0, 0.4), 0.04, 0.9, "wood", segments=6)
    col = {"top": "leaf_light", "side": "leaf", "bottom": "leaf_dark"}
    blob(p, (0, 0, 0.8), 0.32, col)
    blob(p, (0, 0, 1.4), 0.24, col)
    return p


def topiary_cone():
    """Clipped cone in a square white planter, 1.7 tall."""
    p = Prop("topiary_cone")
    _topiary_pot(p)
    p.cylinder((0, 0, 0.43), 0.32, 1.27, {"side": "leaf", "bottom": "leaf_dark"}, radius_top=0.02, segments=10)
    return p


def flower_bed():
    """Stone-edged bed of flowers, 2.0 x 0.8."""
    p = Prop("flower_bed")
    p.box((2.0, 0.8, 0.2), (0, 0, 0.1), {"top": "chrome_light", "side": "chrome"}, bevel=0.02)
    p.box((1.84, 0.64, 0.04), (0, 0, 0.2), "coffee")
    rng = random.Random(4)
    cols = ("red", "mustard", "neon_pink", "white")
    for i in range(8):
        for j in range(3):
            x, y = -0.8 + i * 0.228 + rng.uniform(-0.03, 0.03), (j - 1) * 0.2 + rng.uniform(-0.03, 0.03)
            blob(p, (x, y, 0.25), 0.1, LEAVES)
            p.cylinder((x, y, 0.3), 0.065, 0.08 + rng.uniform(0, 0.05), cols[(i // 2 + j) % 4],
                       radius_top=0.05, segments=6)
    p.collider((2.0, 0.8, 0.4), (0, 0, 0.2))
    return p


def window_box():
    """Flower box for under a window, 1.1 wide. Its back goes on the wall. No collider."""
    p = Prop("window_box")
    p.box((1.1, 0.2, 0.18), (0, 0.1, 0.09), {"top": "white", "side": "chrome_light"})
    p.box((1.02, 0.12, 0.02), (0, 0.1, 0.18), "coffee")
    cols = ("red", "white", "mustard")
    for i in range(7):
        x = -0.45 + i * 0.15
        blob(p, (x, 0.11, 0.2), 0.08, LEAVES)
        p.cylinder((x, 0.12, 0.25), 0.05, 0.05, cols[i % 3], segments=6)
    return p


# ---------------------------------------------------------------------------
# Fences. All tile along X in 4.0 lengths, with their front at +Y.
# ---------------------------------------------------------------------------

def fence_picket():
    """White picket fence, 0.95 tall."""
    p = Prop("fence_picket")
    for z in (0.3, 0.68):
        p.box((4.0, 0.04, 0.08), (0, -0.03, z), WHITE)
    for i in range(16):
        x = -1.875 + i * 0.25
        w, h = 0.065, 0.82
        p.prism_xz([(x - w, 0.04), (x + w, 0.04), (x + w, h), (x, h + 0.11), (x - w, h)], -0.005, 0.035, WHITE)
    for x in (-2.0, 0.0):
        p.box((0.12, 0.12, 0.98), (x + 0.001, -0.03, 0.49), WHITE)
    p.collider((4.0, 0.14, 1.2), (0, 0, 0.6))
    return p


def fence_wood():
    """Tall board fence, 1.6 tall, in mixed browns."""
    p = Prop("fence_wood")
    rng = random.Random(8)
    for i in range(16):
        x, h = -1.875 + i * 0.25, 1.5 + rng.uniform(0, 0.12)
        c = ("bark", "tan", "chrome_dark")[rng.choice((0, 0, 1, 2))]
        p.box((0.23, 0.05, h), (x, 0, h / 2), c)
    for z in (0.4, 1.2):
        p.box((4.0, 0.05, 0.1), (0, -0.048, z), "coffee")
    p.collider((4.0, 0.16, 1.6), (0, 0, 0.8))
    return p


def fence_chain():
    """Chain-link fence, 1.6 tall."""
    p = Prop("fence_chain")
    for x in (-2.0, 0.0):
        p.cylinder((x, 0, 0), 0.045, 1.66, CHROME, segments=6)
    for z in (0.08, 1.58):
        p.box((4.0, 0.04, 0.04), (0, 0, z), CHROME)
    n, s, lo, hi = 14, 1.46, 0.09, 1.55
    step = 4.0 / n
    for i in range(-5, n):
        for flip in (1, -1):
            # Wires at 45 degrees, clipped to the panel's ends.
            x0, x1, z0, z1 = i * step, i * step + s, lo, hi
            if x0 < 0:
                z0, x0 = z0 - x0, 0.0
            if x1 > 4.0:
                z1, x1 = z1 - (x1 - 4.0), 4.0
            if z1 - z0 < 0.05:
                continue
            y = 0.008 * flip
            bar(p, flip * (x0 - 2.0), z0, flip * (x1 - 2.0), z1, y - 0.006, y + 0.006, "chrome", 0.014)
    p.collider((4.0, 0.12, 1.6), (0, 0, 0.8))
    return p


# ---------------------------------------------------------------------------
# Signs. Their fronts read from +Y.
# ---------------------------------------------------------------------------

def _pylon(name, word, board, letters, trim, topper=None, pitch=0.4):
    """Roadside sign on two posts, 3.2 tall, lit letters on a board."""
    p = Prop(name)
    w = pitch * len(word) + 0.35
    p.box((w + 0.3, 0.7, 0.24), (0, 0, 0.12), {"top": "chrome", "side": "stone_dark"}, bevel=0.03)
    for sx in (-1, 1):
        p.box((0.12, 0.12, 2.0), (sx * (w / 2 - 0.25), -0.02, 1.2), CHROME)
    z = 1.75
    p.box((w, 0.2, 0.95), (0, 0, z + 0.475), {"top": trim, "side": trim}, bevel=0.05)
    p.box((w - 0.14, 0.23, 0.81), (0, 0, z + 0.475), board)
    text(p, word, 0, z + 0.22, 0.52, pitch, 0.1, 0.16, glow(letters), 0.07)
    n = max(4, int(w / 0.28))        # bulbs along the top edge, for the camera above
    for i in range(n):
        x = -w / 2 + 0.12 + (w - 0.24) * i / (n - 1)
        p.cylinder((x, 0, z + 0.94), 0.045, 0.06, glow("gold"), segments=6)
    if topper:
        topper(p, z + 0.95)
    p.mirror_x()
    p.collider((w + 0.3, 0.7, 2.7), (0, 0, 1.35))
    return p


def _star(p, cx, cz, radius, y0, y1, col):
    pts = []
    for i in range(10):
        a, r = math.pi / 2 + math.pi * i / 5, radius if i % 2 == 0 else radius * 0.45
        pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    p.prism_xz(pts, y0, y1, col)


def pylon_diner():
    return _pylon("pylon_diner", "DINER", "mint_edge", "white", "red",
                  lambda p, z: _star(p, 0, z + 0.26, 0.3, -0.05, 0.05, glow("mustard")))


def pylon_gas():
    return _pylon("pylon_gas", "GAS", "red", "white", "chrome_light",
                  lambda p, z: _star(p, 0, z + 0.26, 0.3, -0.05, 0.05, glow("mustard")), pitch=0.5)


def pylon_24h():
    return _pylon("pylon_24h", "24H", "navy", "neon_blue", "purple", pitch=0.5)


def pylon_hotel():
    return _pylon("pylon_hotel", "HOTEL", "maroon", "gold", "gold")


def _facade(name, word, letters, height=0.42, pitch=0.34, under=None):
    """Lit channel letters on a rail, for a 2 m wall piece. Its back goes on the wall."""
    p = Prop(name)
    w = pitch * len(word)
    p.box((w, 0.03, 0.05), (0, 0.015, height * 0.25), "chrome_dark")
    p.box((w, 0.03, 0.05), (0, 0.015, height * 0.75), "chrome_dark")
    text(p, word, 0, 0, height, pitch, 0.02, 0.1, glow(letters), 0.065)
    if under:
        p.box((w + 0.06, 0.05, 0.04), (0, 0.025, -0.12), glow(under))
    p.mirror_x()
    return p


def facade_diner():
    return _facade("facade_diner", "DINER", "neon_pink", under="neon_blue")


def facade_truck():
    return _facade("facade_truck", "TRUCK", "mustard", under="red")


def facade_stop():
    return _facade("facade_stop", "STOP", "mustard", under="red", pitch=0.36)


def facade_24h():
    return _facade("facade_24h", "24H", "neon_blue", under="neon_pink", height=0.5, pitch=0.44)


def facade_banquet():
    return _facade("facade_banquet", "BANQUET", "gold", pitch=0.26, height=0.36)


def facade_hotel():
    return _facade("facade_hotel", "HOTEL", "gold", under="gold")


# ---------------------------------------------------------------------------
# Street furniture
# ---------------------------------------------------------------------------

def street_lamp():
    """Lamp post, 3.2 tall, with the lamp reaching out over +Y."""
    p = Prop("street_lamp")
    p.cylinder((0, 0, 0), 0.16, 0.2, "iron_light", radius_top=0.1, segments=8)
    p.cylinder((0, 0, 0.2), 0.055, 2.9, "iron_light", segments=8)
    p.box((0.07, 0.8, 0.07), (0, 0.34, 3.08), "iron_light")
    p.box((0.3, 0.46, 0.1), (0, 0.66, 3.05), {"top": "iron_light", "side": "iron_light"}, bevel=0.02)
    p.box((0.24, 0.4, 0.06), (0, 0.66, 2.98), glow("gold"))
    p.collider((0.3, 0.3, 2.6), (0, 0, 1.3))
    return p


def lantern():
    """Old-fashioned black lantern post, 2.3 tall."""
    p = Prop("lantern")
    p.cylinder((0, 0, 0), 0.17, 0.16, "iron", radius_top=0.1, segments=8)
    p.cylinder((0, 0, 0.16), 0.045, 1.6, "iron", segments=8)
    p.cylinder((0, 0, 1.75), 0.1, 0.05, "iron", segments=6)
    p.cylinder((0, 0, 1.8), 0.1, 0.32, glow("gold"), radius_top=0.15, segments=6)
    p.cylinder((0, 0, 2.12), 0.2, 0.18, {"side": "iron", "top": "gold"}, radius_top=0.03, segments=6)
    p.collider((0.3, 0.3, 2.2), (0, 0, 1.1))
    return p


def bench():
    """Slatted bench, 1.6 x 0.55. The sitter faces +Y."""
    p = Prop("bench")
    for sx in (-1, 1):
        p.box((0.07, 0.48, 0.4), (sx * 0.65, 0, 0.2), "iron")
        p.box((0.07, 0.07, 0.48), (sx * 0.65, -0.24, 0.62), "iron", rot=(12, 0, 0))
    for y in (-0.14, 0.02, 0.18):
        p.box((1.6, 0.13, 0.05), (0, y, 0.425), {"top": "crust", "side": "crust_dark"})
    for z in (0.62, 0.79):
        p.box((1.6, 0.05, 0.13), (0, -0.2 - (z - 0.6) * 0.2, z), {"top": "crust", "side": "crust_dark"})
    p.collider((1.6, 0.55, 0.85), (0, 0, 0.425))
    return p


def mailbox():
    p = Prop("mailbox")
    for sx in (-1, 1):
        for y in (-0.17, 0.17):
            p.box((0.06, 0.06, 0.2), (sx * 0.19, y, 0.1), "navy")
    p.box((0.5, 0.46, 0.62), (0, 0, 0.5), "blue")
    p.prism([(-0.23, 0.81), (0.23, 0.81), (0.2, 0.96), (0.1, 1.06), (-0.1, 1.06), (-0.2, 0.96)], "yz",
            -0.25, 0.25, {"top": "sky", "side": "blue"})
    p.box((0.36, 0.05, 0.05), (0, 0.22, 0.9), "chrome_light")
    p.box((0.3, 0.02, 0.18), (0, 0.235, 0.6), "white")
    p.collider((0.5, 0.46, 1.06), (0, 0, 0.53))
    return p


def newspaper_box():
    p = Prop("newspaper_box")
    p.box((0.36, 0.34, 0.12), (0, 0, 0.06), "black")
    p.box((0.46, 0.42, 0.78), (0, 0, 0.5), {"top": "orange", "side": "red"}, bevel=0.03)
    p.box((0.34, 0.03, 0.34), (0, 0.205, 0.62), "white")
    for z, w in ((0.73, 0.26), (0.66, 0.2), (0.6, 0.24), (0.54, 0.16)):
        p.box((w, 0.01, 0.025), (0, 0.222, z), "charcoal")
    p.collider((0.46, 0.42, 0.9), (0, 0, 0.45))
    return p


def fire_hydrant():
    p = Prop("fire_hydrant")
    p.cylinder((0, 0, 0), 0.17, 0.07, "red_dark", segments=10)
    p.cylinder((0, 0, 0.07), 0.12, 0.42, {"side": "red", "top": "red"}, segments=10)
    p.cylinder((0, 0, 0.49), 0.15, 0.05, "red_dark", segments=10)
    p.cylinder((0, 0, 0.54), 0.12, 0.12, "red", radius_top=0.04, segments=10)
    axle(p, -0.19, 0.19, 0, 0.36, 0.06, "chrome_light", segments=8)
    p.cylinder((0, 0.08, 0.34), 0.075, 0.1, "chrome_light", segments=8, rot=(-90, 0, 0))
    p.collider((0.36, 0.36, 0.66), (0, 0, 0.33))
    return p


def parking_block():
    """Concrete wheel stop for a parking bay, 1.6 wide."""
    p = Prop("parking_block")
    p.prism([(-0.1, 0.0), (0.1, 0.0), (0.06, 0.13), (-0.06, 0.13)], "yz", -0.8, 0.8,
            {"top": "chrome_light", "side": "chrome"})
    for x in (-0.55, 0.55):
        p.prism([(-0.105, 0.003), (0.105, 0.003), (0.064, 0.136), (-0.064, 0.136)], "yz", x - 0.1, x + 0.1, "mustard")
    p.collider((1.6, 0.2, 0.14), (0, 0, 0.07))
    return p


def bike_rack():
    """Rack with two bicycles, 1.4 x 1.7."""
    p = Prop("bike_rack")
    for x in (-0.6, 0.0, 0.6):
        for y in (-0.25, 0.25):
            p.box((0.05, 0.05, 0.6), (x, y, 0.3), CHROME)
        p.box((0.05, 0.55, 0.05), (x, 0, 0.62), CHROME)
    for x, c in ((-0.35, "red"), (0.3, "mint_edge")):
        for y in (-0.52, 0.52):
            # Thin tyres: eight short bars in a ring.
            for i in range(8):
                a = 2 * math.pi * i / 8
                p.box((0.035, 0.25, 0.04), (x, y + 0.29 * math.sin(a), 0.32 + 0.29 * math.cos(a)), "black",
                      rot=(-math.degrees(a), 0, 0))
        for y0, z0, y1, z1 in ((-0.52, 0.32, -0.15, 0.72), (-0.15, 0.72, 0.4, 0.74), (-0.52, 0.32, 0.0, 0.3),
                               (0.0, 0.3, 0.4, 0.74), (0.0, 0.3, -0.18, 0.84), (0.52, 0.32, 0.38, 0.92)):
            ln, a = math.hypot(y1 - y0, z1 - z0), math.degrees(math.atan2(z1 - z0, y1 - y0))
            p.box((0.04, ln, 0.04), (x, (y0 + y1) / 2, (z0 + z1) / 2), c, rot=(a, 0, 0))
        p.box((0.12, 0.26, 0.06), (x, -0.2, 0.87), "coffee")
        p.box((0.44, 0.04, 0.04), (x, 0.38, 0.93), "chrome_light")
    p.collider((1.3, 1.6, 0.9), (0, 0, 0.45))
    return p


def phone_box():
    """Phone booth, 0.9 x 0.9, 2.3 tall. The door faces +Y."""
    p = Prop("phone_box")
    p.box((0.92, 0.92, 0.1), (0, 0, 0.05), "charcoal")
    p.box((0.74, 0.74, 1.85), (0, 0, 1.0), "sky")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.1, 0.1, 1.9), (sx * 0.38, sy * 0.38, 1.02), "red")
    for z in (0.3, 0.86, 1.42, 1.9):
        p.box((0.8, 0.8, 0.07), (0, 0, z), "red")
    p.box((0.9, 0.9, 0.26), (0, 0, 2.08), {"top": "red", "side": "red_dark"}, bevel=0.04)
    p.box((0.6, 0.94, 0.12), (0, 0, 2.07), glow("cream"))
    p.box((0.66, 0.66, 0.08), (0, 0, 2.24), "red_dark", bevel=0.02)
    p.collider((0.92, 0.92, 2.3), (0, 0, 1.15))
    return p


def vending_machine():
    """Soda machine, 0.9 x 0.7, 1.7 tall."""
    p = Prop("vending_machine")
    p.box((0.9, 0.66, 1.66), (0, 0, 0.87), {"top": "red_dark", "side": "red"}, bevel=0.03)
    p.box((0.8, 0.5, 0.06), (0, 0, 0.03), "black")
    p.box((0.56, 0.04, 0.9), (-0.1, 0.33, 1.15), glow("white"))
    cans = ("red", "mint_edge", "orange", "blue")
    for r in range(4):
        for c in range(4):
            p.box((0.08, 0.03, 0.14), (-0.31 + c * 0.14, 0.355, 0.82 + r * 0.21), cans[(r + c) % 4])
    p.box((0.12, 0.03, 0.4), (0.32, 0.33, 1.2), "chrome")
    p.box((0.56, 0.03, 0.16), (-0.1, 0.33, 0.45), "black")
    p.collider((0.9, 0.7, 1.7), (0, 0, 0.85))
    return p


def bus_stop():
    """Bus stop pole with a timetable, 2.4 tall."""
    p = Prop("bus_stop")
    p.cylinder((0, 0, 0), 0.14, 0.08, "charcoal", segments=8)
    p.cylinder((0, 0, 0.08), 0.035, 2.2, CHROME, segments=6)
    p.box((0.5, 0.05, 0.5), (0, 0.04, 2.05), "blue", bevel=0.01)
    p.box((0.32, 0.03, 0.18), (0, 0.06, 2.1), "white")
    for x in (-0.09, 0.09):
        p.cylinder((x, 0.05, 1.98), 0.045, 0.03, "white", segments=8, rot=(-90, 0, 0))
    p.box((0.3, 0.04, 0.4), (0, 0.04, 1.35), {"side": "chrome_light", "front": "white"})
    for i in range(4):
        p.box((0.22, 0.01, 0.025), (0, 0.064, 1.48 - i * 0.08), "charcoal")
    p.collider((0.28, 0.28, 2.2), (0, 0, 1.1))
    return p


# ---------------------------------------------------------------------------
# Forecourt and back yard
# ---------------------------------------------------------------------------

def fuel_pump():
    """Retro petrol pump with a lit globe, 0.7 x 0.5, 1.95 tall."""
    p = Prop("fuel_pump")
    p.box((0.76, 0.56, 0.12), (0, 0, 0.06), {"top": "chrome", "side": "chrome_dark"})
    p.box((0.62, 0.42, 1.3), (0, 0, 0.75), {"top": "red_dark", "side": "red"}, bevel=0.05)
    p.box((0.46, 0.45, 0.3), (0, 0, 1.15), "white")
    p.box((0.34, 0.47, 0.1), (0, 0, 1.18), "black")
    p.box((0.63, 0.43, 0.06), (0, 0, 0.88), "chrome_light")
    p.cylinder((0, 0, 1.4), 0.1, 0.12, "chrome", segments=8)
    p.cylinder((0, -0.08, 1.72), 0.23, 0.16, glow("white"), segments=12, rot=(-90, 0, 0))
    p.cylinder((0, -0.095, 1.72), 0.15, 0.19, glow("red"), segments=12, rot=(-90, 0, 0))
    # Hose down the +X side.
    p.box((0.06, 0.06, 0.8), (0.4, 0.0, 0.75), "black")
    p.box((0.12, 0.06, 0.06), (0.36, 0.0, 1.15), "black")
    p.box((0.1, 0.22, 0.08), (0.39, 0.09, 1.05), "chrome")
    p.collider((0.76, 0.56, 1.9), (0, 0, 0.95))
    return p


def oil_drums():
    """Three drums, one of them on its side. 1.6 x 1.2."""
    p = Prop("oil_drums")
    for x, y, c, d in ((-0.4, -0.2, "blue", "denim"), (0.25, -0.25, "red", "red_dark")):
        p.cylinder((x, y, 0), 0.29, 0.88, {"side": c, "top": d}, segments=12)
        for z in (0.28, 0.58):
            p.cylinder((x, y, z), 0.305, 0.03, d, segments=12)
        p.cylinder((x, y, 0.86), 0.305, 0.03, d, segments=12)
        p.cylinder((x + 0.12, y, 0.88), 0.05, 0.03, "chrome_light", segments=6)
    axle(p, -0.35, 0.53, 0.4, 0.29, 0.29, "mustard")
    for x in (-0.06, 0.24):
        axle(p, x - 0.015, x + 0.015, 0.4, 0.292, 0.305, "orange")
    p.collider((1.3, 0.6, 0.9), (-0.07, -0.22, 0.45))
    p.collider((0.9, 0.6, 0.58), (0.09, 0.4, 0.29))
    return p


def tyre_stack():
    p = Prop("tyre_stack")
    for i, (x, y) in enumerate(((0, 0), (0.03, 0.02), (-0.02, 0.03), (0.02, -0.02))):
        p.cylinder((x, y, i * 0.2 + 0.005), 0.34, 0.19, {"side": "black", "top": "charcoal"}, segments=12)
    p.cylinder((0.02, -0.02, 0.79), 0.18, 0.012, "black", segments=10)
    axle(p, 0.42, 0.62, 0.12, 0.34, 0.34, "charcoal")
    axle(p, 0.41, 0.63, 0.12, 0.34, 0.17, "chrome_dark", segments=10)
    p.collider((0.7, 0.7, 0.8), (0, 0, 0.4))
    p.collider((0.24, 0.66, 0.66), (0.52, 0.12, 0.33))
    return p


def traffic_cone():
    p = Prop("traffic_cone")
    p.box((0.36, 0.36, 0.04), (0, 0, 0.02), "orange")
    p.cylinder((0, 0, 0.04), 0.13, 0.5, "orange", radius_top=0.03, segments=8)
    p.cylinder((0, 0, 0.2), 0.105, 0.12, "white", radius_top=0.081, segments=8)
    p.collider((0.3, 0.3, 0.54), (0, 0, 0.27))
    return p


def pallet_stack():
    """Four pallets, 1.2 x 1.0."""
    p = Prop("pallet_stack")
    for i in range(4):
        z, a = i * 0.15, (0, 4, -3, 2)[i]
        r = math.radians(a)
        for j in range(3):
            o = (j - 1) * 0.42
            p.box((1.2, 0.1, 0.09), (-o * math.sin(r), o * math.cos(r), z + 0.045), "wood", rot_z=a)
        for j in range(6):
            o = (j - 2.5) * 0.215
            p.box((0.16, 1.0, 0.03), (o * math.cos(r), o * math.sin(r), z + 0.105),
                  {"top": "crust", "side": "crust_dark"}, rot_z=a)
    p.collider((1.2, 1.0, 0.6), (0, 0, 0.3))
    return p


def crate_stack():
    """Wooden crates, 1.4 x 0.8, 1.2 tall."""
    p = Prop("crate_stack")

    def crate(x, y, z, s, a):
        p.box((s - 0.04, s - 0.04, s - 0.04), (x, y, z + s / 2), {"top": "crust", "side": "crust_dark"}, rot_z=a)
        r = math.radians(a)
        for dz in (0.05, s - 0.05):
            p.box((s, s, 0.08), (x, y, z + dz), "wood", rot_z=a)
        p.box((0.09, s - 0.02, 0.02), (x, y, z + s), "crust", rot_z=a)
        for sx in (-1, 1):
            for sy in (-1, 1):
                ox, oy = sx * (s / 2 - 0.035), sy * (s / 2 - 0.035)
                p.box((0.08, 0.08, s - 0.02), (x + ox * math.cos(r) - oy * math.sin(r),
                                              y + ox * math.sin(r) + oy * math.cos(r), z + s / 2), "wood", rot_z=a)

    crate(-0.36, 0, 0, 0.66, 0)
    crate(0.38, 0.03, 0, 0.62, 9)
    crate(-0.2, 0.0, 0.665, 0.52, -12)
    p.collider((1.4, 0.7, 0.66), (0, 0, 0.33))
    p.collider((0.6, 0.6, 0.55), (-0.2, 0, 0.93))
    return p


def dumpster():
    """Green bin on wheels with one lid open, 1.8 x 1.0, 1.25 tall."""
    p = Prop("dumpster")
    p.prism([(-0.45, 0.14), (0.4, 0.14), (0.5, 1.0), (-0.45, 1.12)], "yz", -0.88, 0.88,
            {"top": "black", "side": "leaf_dark", "front": "leaf_dark", "back": "leaf_dark"})
    for x in (-0.6, 0.0, 0.6):
        p.box((0.08, 0.06, 0.74), (x, 0.47, 0.58), "teal_dark", rot=(-6.6, 0, 0))
    p.box((0.86, 1.0, 0.05), (-0.44, 0.04, 1.09), {"top": "iron_light", "side": "iron"}, rot=(-7.2, 0, 0))
    p.box((0.86, 0.05, 0.9), (0.44, -0.56, 1.3), {"front": "iron_light", "side": "iron", "back": "iron_light"},
          rot=(20, 0, 0))
    # Rubbish poking out of the open side.
    blob(p, (0.3, 0.05, 1.1), 0.24, "charcoal")
    blob(p, (0.62, -0.1, 1.08), 0.2, "stone_dark")
    p.box((0.3, 0.3, 0.2), (0.55, 0.22, 1.1), "crust", rot=(10, 20, 15))
    for sx in (-1, 1):
        for y in (-0.32, 0.3):
            axle(p, sx * 0.72 - 0.04, sx * 0.72 + 0.04, y, 0.08, 0.08, "black", segments=8)
        p.box((0.08, 0.3, 0.08), (sx * 0.9, 0, 0.85), "chrome_dark")
    p.collider((1.85, 1.0, 1.15), (0, 0, 0.575))
    return p


def bin_bags():
    """A heap of rubbish bags."""
    p = Prop("bin_bags")
    for x, y, r, c in ((-0.25, 0, 0.3, "charcoal"), (0.28, 0.06, 0.27, "iron"), (0.02, 0.3, 0.22, "charcoal")):
        blob(p, (x, y, r * 0.75), r, {"top": "chrome_dark" if c == "iron" else c, "side": c}, scale=(1, 0.9, 0.85))
        p.cylinder((x, y, r * 1.5), 0.05, 0.12, c, radius_top=0.09, segments=6)
    p.collider((1.0, 0.7, 0.5), (0, 0.08, 0.25))
    return p


def gas_tank():
    """White propane tank on feet, 1.8 x 0.8."""
    p = Prop("gas_tank")
    for x in (-0.5, 0.5):
        p.box((0.14, 0.6, 0.3), (x, 0, 0.15), "stone_dark")
    axle(p, -0.7, 0.7, 0, 0.6, 0.38, {"top": "white", "side": "chrome_light"})
    for sx in (-1, 1):
        blob(p, (sx * 0.68, 0, 0.6), 0.372, {"top": "white", "side": "chrome_light"}, scale=(0.6, 1, 1))
    p.box((0.16, 0.8, 0.5), (0, 0, 0.6), "red")
    p.cylinder((0, 0, 0.95), 0.12, 0.12, "chrome_dark", segments=8)
    p.collider((1.8, 0.76, 1.0), (0, 0, 0.5))
    return p


def ac_unit():
    """Air conditioner on a slab, 0.9 x 0.6. Its back goes against a wall."""
    p = Prop("ac_unit")
    p.box((1.0, 0.7, 0.08), (0, 0.35, 0.04), "stone_dark")
    p.box((0.9, 0.55, 0.75), (0, 0.33, 0.45), {"top": "chrome_light", "side": "chrome"}, bevel=0.02)
    p.cylinder((0, 0.33, 0.82), 0.22, 0.025, "charcoal", segments=12)
    for a in (0, 60, 120):
        p.box((0.4, 0.05, 0.012), (0, 0.33, 0.851), "chrome", rot_z=a)
    for i in range(5):
        p.box((0.7, 0.02, 0.04), (0, 0.605, 0.25 + i * 0.1), "chrome_dark")
    p.collider((1.0, 0.7, 0.85), (0, 0.35, 0.425))
    return p


def picnic_table():
    """Picnic table with benches and a red parasol, 1.6 x 1.6, 2.2 tall."""
    p = Prop("picnic_table")
    for i in range(4):
        p.box((1.5, 0.17, 0.05), (0, -0.285 + i * 0.19, 0.74), {"top": "crust", "side": "crust_dark"})
    for sy in (-1, 1):
        p.box((1.5, 0.26, 0.05), (0, sy * 0.68, 0.43), {"top": "crust", "side": "crust_dark"})
    for x in (-0.55, 0.55):
        p.box((0.07, 1.5, 0.07), (x, 0, 0.36), "wood")
        for sy in (-1, 1):
            p.box((0.08, 0.08, 0.8), (x, sy * 0.4, 0.36), "wood", rot=(sy * 22, 0, 0))
    p.cylinder((0, 0, 0), 0.03, 2.1, "white", segments=6)
    # Parasol: red and white wedges.
    n, r, z0, z1 = 8, 0.95, 1.72, 2.12
    for i in range(n):
        before = set(p.bm.faces)
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        ring = [p.bm.verts.new((r * math.cos(a), r * math.sin(a), z0)) for a in (a0, a1)]
        low = [p.bm.verts.new((r * math.cos(a), r * math.sin(a), z0 - 0.09)) for a in (a0, a1)]
        tip, inner = p.bm.verts.new((0, 0, z1)), p.bm.verts.new((0, 0, z0 - 0.09))
        p.bm.faces.new((tip, ring[0], ring[1]))
        p.bm.faces.new((ring[0], low[0], low[1], ring[1]))
        p.bm.faces.new((inner, low[1], low[0]))
        p.bm.faces.new((tip, inner, low[0], ring[0]))
        p.bm.faces.new((tip, ring[1], low[1], inner))
        p._finish(before, "red" if i % 2 else "white")
    p.collider((1.5, 1.6, 0.8), (0, 0, 0.4))
    return p


# ---------------------------------------------------------------------------
# Banquet hall and hotel
# ---------------------------------------------------------------------------

def rope_barrier():
    """Two gold posts with a red velvet rope between them, 1.6 long along X."""
    p = Prop("rope_barrier")
    for x in (-0.75, 0.75):
        p.cylinder((x, 0, 0), 0.16, 0.05, {"top": "gold", "side": "crust"}, radius_top=0.12, segments=10)
        p.cylinder((x, 0, 0.05), 0.03, 0.85, {"top": "gold", "side": "gold"}, segments=8)
        blob(p, (x, 0, 0.95), 0.07, {"top": "gold", "side": "mustard", "bottom": "crust"})
    pts = [(-0.75 + 1.5 * i / 6, 0.82 - 0.2 * (1 - (i / 3 - 1) ** 2)) for i in range(7)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        bar(p, x0, z0, x1, z1, -0.03, 0.03, {"top": "red", "side": "red_dark"}, 0.06)
    p.collider((1.7, 0.2, 0.9), (0, 0, 0.45))
    return p


def fountain():
    """Two-tier stone fountain, 2.8 across, 1.7 tall."""
    p = Prop("fountain")
    stone = {"top": "chrome_light", "side": "chrome", "bottom": "stone_dark"}
    p.cylinder((0, 0, 0), 1.4, 0.45, stone, segments=16)
    p.cylinder((0, 0, 0.44), 1.24, 0.02, "sky", segments=16)
    p.cylinder((0, 0, 0.45), 0.9, 0.02, "neon_blue", segments=16)
    p.cylinder((0, 0, 0.4), 0.2, 0.7, stone, radius_top=0.14, segments=10)
    p.cylinder((0, 0, 1.0), 0.25, 0.18, stone, radius_top=0.68, segments=12)
    p.cylinder((0, 0, 1.17), 0.58, 0.025, "neon_blue", segments=12)
    p.cylinder((0, 0, 1.15), 0.09, 0.4, stone, segments=8)
    blob(p, (0, 0, 1.62), 0.14, "white")
    for i in range(8):          # spouts falling from the upper bowl
        a = 2 * math.pi * (i + 0.5) / 8
        p.box((0.05, 0.05, 0.62), (0.72 * math.cos(a), 0.72 * math.sin(a), 0.8), "white", rot_z=math.degrees(a))
    p.collider((2.8, 1.2, 0.6), (0, 0, 0.3))
    p.collider((1.2, 2.8, 0.6), (0, 0, 0.3))
    p.collider((2.1, 2.1, 0.6), (0, 0, 0.3))
    return p


def flower_arch():
    """Wedding arch covered in blossom, 1.9 wide, 2.3 tall. Walk through it along Y."""
    p = Prop("flower_arch")
    pts = [(-0.85, 0.0), (-0.85, 1.4)] + \
          [(0.85 * math.cos(math.pi * (1 - i / 6)), 1.4 + 0.75 * math.sin(math.pi * i / 6)) for i in range(1, 7)] + \
          [(0.85, 0.0)]
    for y in (-0.16, 0.16):
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            bar(p, x0, z0, x1, z1, y - 0.025, y + 0.025, "white", 0.05)
    rng = random.Random(6)
    for i, ((x0, z0), (x1, z1)) in enumerate(zip(pts, pts[1:])):
        n = max(2, int(math.hypot(x1 - x0, z1 - z0) / 0.2))
        for j in range(n):
            t = (j + 0.5) / n
            c = ("pink", "white", "leaf", "neon_pink", "leaf_light")[rng.randrange(5)]
            blob(p, (x0 + (x1 - x0) * t, rng.uniform(-0.15, 0.15), z0 + (z1 - z0) * t), rng.uniform(0.1, 0.16), c)
    for sx in (-1, 1):
        p.collider((0.26, 0.5, 2.0), (sx * 0.85, 0, 1.0))
    return p


def festoon():
    """String of party bulbs between two poles, 4.0 long along X, 2.4 tall."""
    p = Prop("festoon")
    for x in (-2.0, 2.0):
        p.cylinder((x, 0, 0), 0.04, 2.4, "wood", segments=6)
    pts = [(-2.0 + 4.0 * i / 10, 2.35 - 0.4 * (1 - (i / 5 - 1) ** 2)) for i in range(11)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        bar(p, x0, z0, x1, z1, -0.01, 0.01, "black", 0.02)
    cols = ("gold", "neon_pink", "neon_blue", "white")
    for i, (x, z) in enumerate(pts[1:-1]):
        blob(p, (x, 0, z - 0.08), 0.07, glow(cols[i % 4]))
    for x in (-2.0, 2.0):
        p.collider((0.16, 0.16, 2.2), (x, 0, 1.1))
    return p


def luggage_trolley():
    """Brass hotel trolley with cases on it, 1.2 x 0.7, 1.6 tall."""
    p = Prop("luggage_trolley")
    p.box((1.2, 0.66, 0.08), (0, 0, 0.2), {"top": "red_dark", "side": "gold"})
    for sx in (-1, 1):
        for y in (-0.26, 0.26):
            axle(p, sx * 0.5 - 0.03, sx * 0.5 + 0.03, y, 0.08, 0.08, "black", segments=8)
            p.cylinder((sx * 0.55, y, 0.24), 0.025, 1.1, "gold", segments=6)
        p.box((0.05, 0.57, 0.05), (sx * 0.55, 0, 1.34), "gold")
    for y in (-0.26, 0.26):
        p.box((1.1, 0.05, 0.05), (0, y, 1.56), "gold")
        for sx in (-1, 1):
            bar(p, sx * 0.55, 1.34, sx * 0.5, 1.56, y - 0.02, y + 0.02, "gold", 0.045)
    for size, c, strap in (((0.8, 0.46, 0.26), (0, 0, 0.37), "wood"), ((0.62, 0.4, 0.22), (-0.05, 0.02, 0.61), "teal_dark"),
                           ((0.4, 0.32, 0.2), (0.08, 0, 0.82), "red")):
        p.box(size, c, strap, bevel=0.02)
        for dx in (-0.28, 0.28):
            p.box((0.05, size[1] + 0.012, size[2] + 0.012), (c[0] + dx * size[0], c[1], c[2]), "gold")
    p.collider((1.2, 0.7, 1.0), (0, 0, 0.5))
    return p


def flagpole():
    """Flagpole with a red and gold flag, 3.4 tall."""
    p = Prop("flagpole")
    p.cylinder((0, 0, 0), 0.22, 0.2, {"top": "chrome_light", "side": "chrome"}, segments=8)
    p.cylinder((0, 0, 0.2), 0.04, 3.1, WHITE, segments=6)
    blob(p, (0, 0, 3.34), 0.08, "gold")
    for i in range(4):          # a rippling flag
        x, y = 0.15 + i * 0.24, 0.05 * (-1) ** i
        a = (-1) ** i * 20
        p.box((0.27, 0.025, 0.62), (x, 0, 2.9), "red", rot_z=-a)
        p.box((0.26, 0.035, 0.14), (x, 0, 2.9), "gold", rot_z=-a)
    p.collider((0.4, 0.4, 2.6), (0, 0, 1.3))
    return p


PROPS = {f.__name__: f for f in (
    car_red, car_mint, car_cream, car_blue, limo, limo_wedding, taxi, pickup, semi_truck, box_truck, motorbike,
    tree_round, tree_blossom, tree_pine, bush, grass_tuft, flowers_white, flowers_pink, rock,
    hedge, topiary_ball, topiary_cone, flower_bed, window_box,
    fence_picket, fence_wood, fence_chain,
    pylon_diner, pylon_gas, pylon_24h, pylon_hotel,
    facade_diner, facade_truck, facade_stop, facade_24h, facade_banquet, facade_hotel,
    street_lamp, lantern, bench, mailbox, newspaper_box, fire_hydrant, parking_block, bike_rack,
    phone_box, vending_machine, bus_stop,
    fuel_pump, oil_drums, tyre_stack, traffic_cone, pallet_stack, crate_stack, dumpster, bin_bags,
    gas_tank, ac_unit, picnic_table,
    rope_barrier, fountain, flower_arch, festoon, luggage_trolley, flagpole,
)}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = argv or list(PROPS)
    unknown = [n for n in names if n not in PROPS]
    if unknown:
        raise SystemExit(f"Unknown props {unknown}. Known: {', '.join(PROPS)}")
    os.makedirs(os.path.join(kit.ROOT, "assets", "props", FOLDER), exist_ok=True)
    for name in names:
        kit.export(PROPS[name](), FOLDER)


if __name__ == "__main__":
    main()
