"""Build the museum and hospital props, with the kit from build_diner_props.py.

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_culture_and_care_props.py                    # everything
    ... --python tools/blender/build_culture_and_care_props.py -- t_rex hospital  # some, or a whole set

Writes assets/props/museum/*.glb and assets/props/hospital/*.glb, their import settings, and
missing scenes in scenes/props/<set>/. The conventions are the diner props' (Z up, front +Y,
origin at the middle of the base, palette colours only). Wall props have their back at y = 0.

A guard's eyes are at 1.5 m and he looks level, so a prop has to be at least that tall, and have
a collider, to hide the player. The fuse box and the clothes rails are used by hand-written
scenes in scenes/interactables: they have no scene of their own and no colliders.
See docs/art/museum_and_hospital_props.md.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_diner_props as kit  # noqa: E402
import build_exterior_props as ext  # noqa: E402
import build_characters as chars  # noqa: E402
import build_theme_props as theme  # noqa: E402

Prop, glow = kit.Prop, kit.glow
bar, axle, blob, limb = ext.bar, ext.axle, ext.blob, chars.limb

ext.FONT.update({
    "M": [(-1, 0, -1, 2), (1, 0, 1, 2), (-1, 2, 0, 1), (1, 2, 0, 1)],
    "Y": [(-1, 2, 0, 1), (1, 2, 0, 1), (0, 0, 0, 1)],
    "+": [(-.8, 1, .8, 1), (0, .2, 0, 1.8)],
})

kit.PAL.update({"bone": 63, "bone_dark": 4, "teal": 41, "scrubs": 42, "scrubs_dark": 40, "rust": 21})

BONE = {"top": "cream", "side": "tan", "front": "tan", "back": "tan", "bottom": "bark"}
PLINTH = {"top": "chrome_light", "side": "chrome", "bottom": "chrome_dark"}
DARK_WOOD = {"top": "crust_dark", "side": "wood", "bottom": "red_deep"}
OAK = {"top": "crust", "side": "crust_dark", "bottom": "wood"}
BRASS = {"top": "gold", "side": "mustard", "bottom": "crust_dark"}
WHITE = {"top": "white", "side": "chrome_light", "bottom": "chrome"}
STEEL = {"top": "chrome_light", "side": "chrome", "bottom": "chrome_dark"}
SHEET = {"top": "white", "side": "chrome_light", "bottom": "chrome"}
HULL = {"top": "red", "side": "red_dark", "front": "red_dark", "back": "red_dark", "bottom": "red_deep"}


def _plinth(p, w, d, h):
    p.box((w, d, h - 0.06), (0, 0, h / 2 - 0.03), {"top": "chrome", "side": "chrome", "bottom": "chrome_dark"})
    p.box((w + 0.08, d + 0.08, 0.06), (0, 0, h - 0.03), PLINTH)
    p.box((min(0.4, w * 0.4), 0.012, 0.1), (0, d / 2 + 0.006, h * 0.55), "gold")


# ---------------------------------------------------------------------------
# Museums
# ---------------------------------------------------------------------------

def _rim(p, x, y, z):
    """The top edge of a glass case, open so the camera can see in."""
    for s in (-1, 1):
        p.box((x * 2, 0.05, 0.05), (0, s * y, z), OAK)
        p.box((0.05, y * 2 - 0.052, 0.046), (s * (x - 0.026), 0, z), OAK)


def vase_case():
    """Glass case with a painted vase in it, 0.9 x 0.9, 1.75 tall."""
    p = Prop("vase_case")
    p.box((0.86, 0.86, 0.8), (0, 0, 0.4), DARK_WOOD)
    p.box((0.92, 0.92, 0.06), (0, 0, 0.83), DARK_WOOD)
    p.cylinder((0, 0, 0.86), 0.1, 0.05, "blue", radius_top=0.08, segments=10)
    p.cylinder((0, 0, 0.91), 0.08, 0.2, {"side": "white", "top": "white"}, radius_top=0.21, segments=10)
    p.cylinder((0, 0, 1.11), 0.21, 0.06, "blue", segments=10)
    p.cylinder((0, 0, 1.17), 0.21, 0.17, {"side": "white", "top": "white"}, radius_top=0.08, segments=10)
    p.cylinder((0, 0, 1.34), 0.08, 0.1, {"side": "blue", "top": "navy"}, radius_top=0.12, segments=10)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.035, 0.035, 0.84), (sx * 0.42, sy * 0.42, 1.28), "gold")
    _rim(p, 0.44, 0.44, 1.72)
    p.collider((0.92, 0.92, 1.75), (0, 0, 0.875))
    return p


def _low_case(name, fill):
    p = Prop(name)
    for sx in (-1, 1):
        p.box((0.1, 0.7, 0.62), (sx * 0.74, 0, 0.31), "wood")
    p.box((1.8, 0.86, 0.16), (0, 0, 0.7), DARK_WOOD)
    p.box((1.68, 0.74, 0.03), (0, 0, 0.785), {"top": "wine", "side": "maroon"})
    fill(p, 0.8)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.03, 0.03, 0.26), (sx * 0.87, sy * 0.4, 0.91), "gold")
    for sy in (-1, 1):
        p.box((1.77, 0.032, 0.03), (0, sy * 0.4, 1.05), "gold")
    for sx in (-1, 1):
        p.box((0.032, 0.77, 0.028), (sx * 0.87, 0, 1.05), "gold")
    p.collider((1.8, 0.86, 1.06), (0, 0, 0.53))
    return p


def coin_case():
    """Flat glass case of coins and medals, 1.8 x 0.86, 1.06 tall."""
    def fill(p, z):
        for i in range(7):
            for j in range(3):
                if (i + j) % 5 != 4:
                    p.cylinder((-0.66 + i * 0.22, -0.22 + j * 0.22, z), 0.07, 0.03,
                               ("gold", "chrome_light", "orange")[(i * 2 + j) % 3], segments=8)
    return _low_case("coin_case", fill)


def fossil_case():
    """Flat glass case of ammonites, 1.8 x 0.86, 1.06 tall."""
    def fill(p, z):
        for i, (x, y, r) in enumerate([(-0.6, 0.05, 0.2), (-0.15, -0.12, 0.15), (0.2, 0.14, 0.17), (0.62, -0.06, 0.22)]):
            p.cylinder((x, y, z), r, 0.04, {"top": "tan", "side": "bark"}, segments=10)
            p.cylinder((x + r * 0.12, y, z + 0.04), r * 0.68, 0.04, {"top": "cream", "side": "tan"}, segments=10)
            p.cylinder((x + r * 0.2, y, z + 0.08), r * 0.32, 0.04, {"top": "tan", "side": "bark"}, segments=8)
    return _low_case("fossil_case", fill)


def teddy():
    """A giant teddy bear, sitting on a plinth, 1.3 x 1.2, 1.9 tall."""
    p = Prop("teddy")
    _plinth(p, 1.2, 1.1, 0.35)
    fur, dark = {"top": "crust", "side": "crust_dark", "front": "crust", "back": "crust_dark", "bottom": "wood"}, "cream"
    blob(p, (0, -0.05, 0.82), 0.42, fur, (1, 0.9, 1.1))
    blob(p, (0, 0.24, 0.82), 0.24, dark, (1, 0.6, 1.1))
    blob(p, (0, 0.02, 1.45), 0.34, fur, (1.05, 0.95, 1))
    blob(p, (0, 0.33, 1.37), 0.13, dark)
    blob(p, (0, 0.45, 1.41), 0.05, "black")
    for sx in (-1, 1):
        blob(p, (sx * 0.27, 0, 1.73), 0.13, fur, (1, 0.6, 1))
        blob(p, (sx * 0.27, 0.06, 1.73), 0.075, dark, (1, 0.6, 1))
        blob(p, (sx * 0.12, 0.31, 1.54), 0.04, "black")
        limb(p, (sx * 0.33, 0.04, 1.08), (sx * 0.52, 0.3, 0.74), (0.2, 0.2), fur, 0.05)
        limb(p, (sx * 0.22, 0.12, 0.5), (sx * 0.38, 0.56, 0.48), (0.24, 0.24), fur, 0.06)
        p.cylinder((sx * 0.4, 0.56, 0.49), 0.11, 0.05, "cream", segments=8, rot=(-90, 0, -sx * 18))
        p.prism_xz([(sx * 0.02, 1.13), (sx * 0.2, 1.22), (sx * 0.2, 1.05)], 0.3, 0.38, "red")
    p.box((0.07, 0.1, 0.08), (0, 0.35, 1.13), "red_dark")
    p.collider((1.3, 1.2, 1.7), (0, 0, 0.85))
    return p


def rocking_horse():
    """A dapple grey rocking horse on a plinth, 1.7 long along X, 0.8 deep, 1.65 tall."""
    p = Prop("rocking_horse")
    _plinth(p, 1.6, 0.76, 0.3)
    for sy in (-1, 1):
        points = [(-0.72, 0.5), (-0.42, 0.37), (0, 0.32), (0.42, 0.37), (0.72, 0.5)]
        for a, b in zip(points, points[1:]):
            bar(p, a[0], a[1], b[0], b[1], sy * 0.22 - 0.03, sy * 0.22 + 0.03, "red", 0.06)
        limb(p, (-0.3, sy * 0.12, 0.9), (-0.46, sy * 0.22, 0.42), (0.1, 0.08), "chrome")
        limb(p, (0.3, sy * 0.12, 0.9), (0.5, sy * 0.22, 0.44), (0.1, 0.08), "chrome")
    p.box((0.86, 0.34, 0.34), (0, 0, 0.98), {"top": "chrome_light", "side": "chrome", "front": "chrome_light"}, bevel=0.08)
    limb(p, (0.32, 0, 1.0), (0.56, 0, 1.42), (0.26, 0.2), {"top": "chrome_light", "side": "chrome", "front": "chrome_light"}, 0.04)
    limb(p, (0.48, 0, 1.45), (0.8, 0, 1.3), (0.2, 0.18), {"top": "chrome_light", "side": "chrome", "front": "chrome_light"}, 0.03)
    for i in range(4):
        p.box((0.12, 0.08, 0.14), (0.24 + i * 0.075, 0, 1.2 + i * 0.12), "coffee", rot=(0, -30, 0))
    limb(p, (-0.42, 0, 1.08), (-0.68, 0, 0.74), (0.1, 0.1), "coffee", 0.02)
    p.box((0.34, 0.37, 0.07), (-0.03, 0, 1.17), {"top": "red", "side": "red_dark", "front": "gold", "back": "gold"}, bevel=0.02)
    for sy in (-1, 1):
        p.box((0.04, 0.02, 0.04), (0.6, sy * 0.105, 1.42), "black")
        p.box((0.05, 0.05, 0.12), (0.5, sy * 0.06, 1.58), "chrome")
    p.collider((1.7, 0.84, 1.3), (0, 0, 0.65))
    return p


def dolls_house():
    """A dolls' house with its front open, 1.4 x 0.8, 1.8 tall, on a table."""
    p = Prop("dolls_house")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.07, 0.07, 0.5), (sx * 0.6, sy * 0.3, 0.25), "wood")
    p.box((1.4, 0.8, 0.06), (0, 0, 0.53), OAK)
    p.box((1.2, 0.04, 0.8), (0, -0.28, 0.96), "pink")
    for x in (-0.58, 0, 0.58):
        p.box((0.05, 0.56, 0.8), (x, 0, 0.962), {"side": "white", "front": "white", "top": "white"})
    p.box((1.108, 0.55, 0.05), (0, 0.002, 0.96), {"top": "crust", "side": "white", "front": "white"})
    for x, z, c in ((-0.3, 0.6, "leaf"), (0.3, 0.6, "sky"), (-0.3, 1.02, "mustard"), (0.3, 1.02, "lilac")):
        p.box((0.3, 0.24, 0.14), (x, 0, z + 0.04), c)
        p.box((0.12, 0.012, 0.12), (x, -0.252, z + 0.2), glow("cream"))
    p.prism_xz([(-0.72, 1.365), (0.72, 1.365), (0.0, 1.8)], -0.34, 0.34, {"side": "red", "top": "red", "front": "maroon", "back": "maroon"})
    p.box((0.14, 0.14, 0.3), (0.36, -0.1, 1.68), {"side": "crust_dark", "top": "black"})
    p.collider((1.4, 0.8, 1.6), (0, 0, 0.8))
    return p


def train_table():
    """A model railway, 3.2 x 1.7, 1.25 tall, with a train, a hill and a station."""
    p = Prop("train_table")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.12, 0.12, 0.7), (sx * 1.4, sy * 0.66, 0.35), "wood")
    p.box((3.2, 1.7, 0.14), (0, 0, 0.76), {"top": "leaf_dark", "side": "wood", "bottom": "wood"})
    p.box((3.1, 1.6, 0.02), (0, 0, 0.84), {"top": "leaf", "side": "leaf_dark"})
    ring = [(1.25, 0.35), (0.95, 0.62), (-0.95, 0.62), (-1.25, 0.35), (-1.25, -0.35), (-0.95, -0.62), (0.95, -0.62), (1.25, -0.35)]
    for i, (a, b) in enumerate(zip(ring, ring[1:] + ring[:1])):
        dx, dy = b[0] - a[0], b[1] - a[1]
        length, turn = math.hypot(dx, dy), math.degrees(math.atan2(dy, dx))
        p.box((length + 0.06, 0.15, 0.016), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.858 + 0.003 * (i % 2)), {"top": "bark", "side": "coffee"}, rot_z=turn)
        for side in (-0.045, 0.045):
            nx, ny = -dy / length * side, dx / length * side
            p.box((length, 0.02, 0.02), ((a[0] + b[0]) / 2 + nx, (a[1] + b[1]) / 2 + ny, 0.878), "chrome_light", rot_z=turn)
    x = 0.62
    for w, c, s in ((0.36, "red", "red_dark"), (0.32, "blue", "navy"), (0.32, "mustard", "gold"), (0.32, "leaf_light", "leaf_dark")):
        p.box((w, 0.16, 0.13), (x, 0.62, 0.97), {"top": s, "side": c, "front": c, "back": c})
        for dx in (-0.09, 0.09):
            p.cylinder((x + dx, 0.53, 0.905), 0.04, 0.18, "black", segments=8, rot=(-90, 0, 0))
        x -= 0.4
    p.cylinder((0.72, 0.62, 1.03), 0.035, 0.12, "black", radius_top=0.05, segments=8)
    p.box((0.14, 0.18, 0.12), (0.5, 0.62, 1.09), {"top": "black", "side": "red"})
    blob(p, (-0.6, -0.08, 0.83), 0.42, {"top": "leaf_light", "side": "leaf", "bottom": "leaf"}, (1.1, 0.75, 0.95))
    p.box((0.62, 0.26, 0.2), (0.5, 0.0, 0.95), {"side": "crust", "front": "white", "top": "crust"})
    p.prism([(-0.19, 1.048), (0.19, 1.048), (0, 1.2)], "yz", 0.14, 0.86, {"side": "red_dark", "top": "red", "front": "red", "back": "red"})
    for tx, ty in ((1.0, -0.2), (0.05, -0.32), (-1.05, 0.22), (0.98, 0.22)):
        p.cylinder((tx, ty, 0.85), 0.11, 0.3, {"side": "leaf_dark", "top": "leaf_dark"}, radius_top=0.01, segments=6)
    p.collider((3.2, 1.7, 0.86), (0, 0, 0.43))
    return p


def robot_toy():
    """A tin robot as tall as a man, 1.0 x 0.8, 2.0 tall, on a plinth."""
    p = Prop("robot_toy")
    _plinth(p, 1.0, 0.8, 0.25)
    tin = {"top": "sky", "side": "blue", "front": "neon_blue", "back": "blue", "bottom": "navy"}
    for sx in (-1, 1):
        p.box((0.22, 0.34, 0.12), (sx * 0.17, 0.04, 0.31), {"side": "red_dark", "top": "red"})
        p.box((0.16, 0.18, 0.4), (sx * 0.17, 0, 0.56), "chrome")
        p.cylinder((sx * 0.36 - 0.05, 0, 1.18), 0.09, 0.1, "red", segments=8, rot=(0, 90, 0))
        limb(p, (sx * 0.45, 0, 1.2), (sx * 0.5, 0.16, 0.86), (0.13, 0.13), "chrome")
        p.box((0.17, 0.17, 0.12), (sx * 0.51, 0.19, 0.8), "red")
    p.box((0.64, 0.42, 0.62), (0, 0, 1.06), tin, bevel=0.03)
    p.box((0.44, 0.03, 0.3), (0, 0.215, 1.12), "charcoal")
    for i, c in enumerate(("red", "mustard", "leaf_light")):
        p.cylinder((-0.13 + i * 0.13, 0.225, 1.18), 0.045, 0.03, glow(c), segments=8, rot=(-90, 0, 0))
    p.box((0.34, 0.02, 0.06), (0, 0.23, 1.03), "white")
    p.box((0.4, 0.36, 0.34), (0, 0, 1.56), tin, bevel=0.03)
    for sx in (-1, 1):
        p.cylinder((sx * 0.1, 0.17, 1.6), 0.055, 0.04, glow("mustard"), segments=8, rot=(-90, 0, 0))
        p.box((0.05, 0.12, 0.12), (sx * 0.22, 0, 1.58), "red")
    p.box((0.22, 0.02, 0.05), (0, 0.185, 1.47), "charcoal")
    p.cylinder((0, 0, 1.73), 0.015, 0.2, "chrome", segments=6)
    blob(p, (0, 0, 1.95), 0.05, glow("red"))
    p.collider((1.08, 0.86, 1.7), (0, 0, 0.85))
    return p


def _frame(name, w, h, paint):
    p = Prop(name)
    p.box((w, 0.05, h), (0, 0.03, h / 2), {"side": "gold", "front": "mustard", "back": "wood", "top": "gold"}, bevel=0.015)
    p.box((w - 0.16, 0.014, h - 0.16), (0, 0.058, h / 2), "cream")
    paint(p, w - 0.16, h - 0.16, h / 2, 0.065)
    return p


def painting_sea():
    """Gold framed seascape for a wall, 1.5 x 1.0. No collider."""
    def paint(p, w, h, z, y):
        p.box((w, 0.004, h * 0.5), (0, y + 0.002, z + h * 0.25), "sky")
        p.box((w, 0.004, h * 0.5), (0, y + 0.002, z - h * 0.25), "blue")
        p.prism_xz([(-0.3, z - 0.02), (0.14, z - 0.02), (0.06, z - 0.12), (-0.22, z - 0.12)], y + 0.004, y + 0.012, "wood")
        p.prism_xz([(-0.1, z), (-0.1, z + 0.32), (0.14, z)], y + 0.004, y + 0.01, "white")
        p.cylinder((0.45, y + 0.004, z + 0.2), 0.09, 0.006, "orange", segments=10, rot=(-90, 0, 0))
        for i in range(3):
            p.box((0.3, 0.005, 0.02), (-0.35 + i * 0.36, y + 0.007, z - 0.2 - 0.07 * (i % 2)), "sky")
    return _frame("painting_sea", 1.5, 1.0, paint)


def painting_portrait():
    """Gold framed portrait of somebody important, 0.9 x 1.1. No collider."""
    def paint(p, w, h, z, y):
        p.box((w, 0.004, h), (0, y + 0.002, z), "teal_dark")
        p.prism_xz([(-0.28, z - 0.47), (0.28, z - 0.47), (0.2, z - 0.08), (-0.2, z - 0.08)], y + 0.004, y + 0.01, "maroon")
        p.prism_xz([(-0.09, z - 0.09), (0.09, z - 0.09), (0.0, z - 0.3)], y + 0.01, y + 0.015, "white")
        p.prism_xz([(-0.13, z - 0.06), (0.13, z - 0.06), (0.14, z + 0.22), (-0.14, z + 0.22)], y + 0.01, y + 0.016, "skin")
        p.box((0.32, 0.01, 0.1), (0, y + 0.016, z + 0.25), "white")
        for sx in (-1, 1):
            p.box((0.08, 0.01, 0.24), (sx * 0.15, y + 0.017, z + 0.1), "white")
            p.box((0.04, 0.01, 0.03), (sx * 0.06, y + 0.019, z + 0.1), "black")
        p.box((0.1, 0.01, 0.02), (0, y + 0.019, z - 0.0), "red_deep")
    return _frame("painting_portrait", 0.9, 1.1, paint)


def painting_modern():
    """A big modern painting for a wall, 1.6 x 1.1: squares and lines. No collider."""
    p = Prop("painting_modern")
    p.box((1.6, 0.05, 1.1), (0, 0.027, 0.55), {"side": "white", "front": "white", "back": "chrome", "top": "white"})
    for x, z, w, h, c in ((-0.5, 0.8, 0.52, 0.52, "red"), (0.44, 0.24, 0.64, 0.4, "blue"), (0.55, 0.88, 0.42, 0.36, "mustard"), (-0.35, 0.17, 0.4, 0.26, "black")):
        p.box((w, 0.006, h), (x, 0.055, z), c)
    for x in (-0.2, 0.3):
        p.box((0.045, 0.012, 1.1), (x, 0.058, 0.55), "black")
    for z in (0.5, 0.72):
        p.box((1.6, 0.015, 0.045), (0, 0.0585, z), "black")
    return p


def statue_bust():
    """Marble bust on a column, 0.6 x 0.6, 1.8 tall."""
    p = Prop("statue_bust")
    p.box((0.58, 0.58, 0.12), (0, 0, 0.06), PLINTH)
    p.cylinder((0, 0, 0.12), 0.2, 0.84, "chrome", segments=10)
    p.box((0.5, 0.5, 0.1), (0, 0, 1.01), PLINTH)
    m = {"top": "white", "side": "chrome_light", "front": "white", "back": "chrome", "bottom": "chrome"}
    p.prism_xz([(-0.1, 1.06), (0.1, 1.06), (0.26, 1.24), (0.2, 1.36), (-0.2, 1.36), (-0.26, 1.24)], -0.11, 0.11, m)
    p.box((0.12, 0.12, 0.1), (0, 0, 1.4), m)
    p.box((0.22, 0.25, 0.28), (0, 0.01, 1.57), m, bevel=0.03)
    p.box((0.05, 0.06, 0.09), (0, 0.15, 1.55), "chrome_light")
    p.box((0.26, 0.27, 0.1), (0, -0.02, 1.73), m, bevel=0.03)
    p.collider((0.6, 0.6, 1.8), (0, 0, 0.9))
    return p


def statue_modern():
    """A twisted bronze sculpture on a plinth, 1.3 x 1.3, 2.0 tall."""
    p = Prop("statue_modern")
    _plinth(p, 1.2, 1.2, 0.35)
    for i in range(8):
        p.box((0.62 - i * 0.03, 0.34, 0.17), (0.1 * math.sin(i * 0.9), 0.06 * math.cos(i * 0.9), 0.44 + i * 0.17),
              {"top": "orange", "side": "rust" if i % 2 else "wood", "bottom": "red_deep"}, rot_z=i * 24)
    blob(p, (0.05, 0, 1.86), 0.16, {"top": "gold", "side": "crust_dark", "bottom": "wood"})
    p.collider((1.28, 1.28, 1.8), (0, 0, 0.9))
    return p


def statue_venus():
    """A marble figure without any arms, on a plinth, 0.9 x 0.9, 2.1 tall."""
    p = Prop("statue_venus")
    _plinth(p, 0.86, 0.86, 0.4)
    m = {"top": "white", "side": "chrome_light", "front": "white", "back": "chrome", "bottom": "chrome"}
    p.cylinder((0, 0, 0.4), 0.27, 0.66, m, radius_top=0.2, segments=8)
    for i in range(3):
        p.box((0.05, 0.05, 0.6), (-0.12 + i * 0.12, 0.215 - 0.03 * abs(i - 1), 0.74), "chrome_light", rot=(5, 0, 0))
    p.cylinder((0, 0, 1.06), 0.19, 0.2, m, radius_top=0.14, segments=8)
    p.cylinder((0, 0, 1.26), 0.14, 0.26, m, radius_top=0.21, segments=8)
    for sx in (-1, 1):
        p.box((0.12, 0.14, 0.16), (sx * 0.22, 0, 1.48), m, bevel=0.03)
    p.cylinder((0, 0, 1.52), 0.1, 0.16, m, radius_top=0.06, segments=8)
    blob(p, (0, 0.01, 1.8), 0.14, m, (0.85, 1, 1.15))
    blob(p, (0, -0.13, 1.87), 0.08, "chrome_light")
    p.collider((0.94, 0.94, 1.9), (0, 0, 0.95))
    return p


def ship_model():
    """A great model of a steamer, 5.4 long along X, 1.5 deep, 2.3 tall, on a cradle."""
    p = Prop("ship_model")
    p.box((4.8, 1.3, 0.12), (0, 0, 0.06), DARK_WOOD)
    for x in (-1.5, 0, 1.5):
        p.box((0.14, 1.0, 0.3), (x, 0, 0.27), "wood")
    side = [(-2.5, 0.95), (-2.2, 0.35), (2.1, 0.35), (2.7, 1.05)]
    p.prism_xz(side, -0.36, 0.36, HULL)
    top = {"top": "crust", "side": "black", "front": "charcoal", "back": "charcoal", "bottom": "black"}
    outline = [(-2.55, -0.3), (-2.3, -0.48), (1.6, -0.48), (2.8, 0), (1.6, 0.48), (-2.3, 0.48), (-2.55, 0.3)]
    p.prism(outline, "xy", 0.8, 1.1, top)
    p.prism([(x * 1.01, y * 1.02) for x, y in outline], "xy", 1.1, 1.14, "white")
    p.prism([(x * 0.96, y * 0.9) for x, y in outline], "xy", 1.14, 1.146, "crust")
    p.box((2.7, 0.7, 0.22), (-0.35, 0, 1.25), WHITE)
    p.box((1.9, 0.56, 0.2), (-0.25, 0, 1.458), WHITE)
    p.box((0.4, 0.6, 0.16), (0.9, 0, 1.44), WHITE)
    for i in range(9):
        for sy in (-1, 1):
            p.box((0.09, 0.012, 0.09), (-1.5 + i * 0.29, sy * 0.354, 1.27), glow("mustard"))
    for x in (-0.95, -0.35, 0.25):
        p.cylinder((x, 0, 1.55), 0.15, 0.5, {"side": "red", "top": "black"}, segments=10, rot=(0, -6, 0))
        p.cylinder((x - 0.045, 0, 1.97), 0.157, 0.13, {"side": "black", "top": "charcoal"}, segments=10, rot=(0, -6, 0))
    for x in (-1.95, 1.75):
        p.cylinder((x, 0, 1.14), 0.03, 1.1, "crust_dark", radius_top=0.015, segments=6)
    for i in range(16):
        for sy in (-1, 1):
            p.cylinder((-2.1 + i * 0.27, sy * 0.352, 0.65), 0.035, 0.02, glow("cream"), segments=6, rot=(-90 * sy, 0, 0))
    p.collider((4.9, 1.34, 1.3), (0, 0, 0.65))
    p.collider((5.3, 0.8, 0.4), (0.1, 0, 1.1))
    return p


def sailing_ship():
    """A sailing ship in a glass case, 2.0 x 0.8, 1.9 tall."""
    p = Prop("sailing_ship")
    p.box((2.0, 0.8, 0.7), (0, 0, 0.35), DARK_WOOD)
    p.box((2.06, 0.86, 0.06), (0, 0, 0.73), DARK_WOOD)
    p.prism_xz([(-0.62, 1.02), (-0.5, 0.82), (0.46, 0.82), (0.66, 1.06)], -0.12, 0.12, {"side": "wood", "front": "crust_dark", "back": "crust_dark", "top": "crust", "bottom": "wood"})
    p.box((1.08, 0.25, 0.03), (0, 0, 0.93), "mustard")
    for x, h in ((-0.35, 0.55), (0.02, 0.7), (0.36, 0.58)):
        p.cylinder((x, 0, 1.0), 0.015, h, "coffee", segments=6)
        for j in range(2):
            z = 1.14 + j * h * 0.42
            p.prism([(-0.19 + j * 0.04, z), (0.19 - j * 0.04, z), (0.15 - j * 0.04, z + h * 0.36), (-0.15 + j * 0.04, z + h * 0.36)], "yz", x + 0.02, x + 0.05, {"side": "white", "top": "white", "bottom": "chrome", "front": "white", "back": "white"})
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.035, 0.035, 1.08), (sx * 0.98, sy * 0.38, 1.3), "gold")
    _rim(p, 1.0, 0.4, 1.86)
    p.collider((2.06, 0.86, 1.88), (0, 0, 0.94))
    return p


def anchor():
    """A ship's anchor leaning on its stand, 1.5 x 0.7, 1.7 tall."""
    p = Prop("anchor")
    _plinth(p, 1.4, 0.66, 0.25)
    iron = {"top": "chrome_dark", "side": "charcoal", "front": "stone_dark", "back": "charcoal", "bottom": "black"}
    p.box((0.14, 0.12, 1.2), (0, 0, 0.92), iron)
    p.box((0.8, 0.1, 0.1), (0, 0, 1.38), iron)
    pts = [(-0.6, 0.72), (-0.42, 0.44), (0, 0.32), (0.42, 0.44), (0.6, 0.72)]
    for a, b in zip(pts, pts[1:]):
        bar(p, a[0], a[1], b[0], b[1], -0.065, 0.065, iron, 0.13)
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.7, 0.66), (sx * 0.46, 0.7), (sx * 0.64, 0.94)], -0.1, 0.1, iron)
    ring = [(0.12 * math.cos(a), 1.62 + 0.12 * math.sin(a)) for a in [math.pi * i / 4 for i in range(8)]]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        bar(p, a[0], a[1], b[0], b[1], -0.02, 0.02, "chrome_dark", 0.04)
    p.collider((1.48, 0.74, 1.5), (0, 0, 0.75))
    return p


def diving_suit():
    """An old diving suit with a brass helmet, 0.9 x 0.8, 2.0 tall."""
    p = Prop("diving_suit")
    _plinth(p, 0.9, 0.76, 0.2)
    canvas = {"top": "tan", "side": "bark", "front": "tan", "back": "bark", "bottom": "coffee"}
    for sx in (-1, 1):
        p.box((0.22, 0.34, 0.14), (sx * 0.16, 0.05, 0.27), "charcoal", bevel=0.02)
        p.box((0.2, 0.24, 0.52), (sx * 0.15, 0, 0.58), canvas, bevel=0.04)
        limb(p, (sx * 0.27, 0, 1.24), (sx * 0.4, 0.06, 0.78), (0.17, 0.18), canvas, 0.04)
        blob(p, (sx * 0.41, 0.07, 0.72), 0.09, "coffee")
    p.box((0.52, 0.34, 0.5), (0, 0, 1.05), canvas, bevel=0.06)
    p.box((0.3, 0.06, 0.14), (0, 0.19, 1.05), "chrome_dark")
    p.box((0.54, 0.36, 0.06), (0, 0, 0.84), "coffee")
    p.cylinder((0, 0, 1.28), 0.25, 0.08, BRASS, segments=12)
    blob(p, (0, 0, 1.56), 0.27, BRASS)
    p.cylinder((0, 0.2, 1.58), 0.14, 0.1, "gold", segments=10, rot=(-90, 0, 0))
    p.cylinder((0, 0.27, 1.58), 0.1, 0.04, "navy", segments=10, rot=(-90, 0, 0))
    for sx in (-1, 1):
        p.cylinder((sx * 0.21, 0.02, 1.58), 0.09, 0.08, "gold", segments=8, rot=(0, 90 * sx, 0))
    p.collider((0.98, 0.84, 1.8), (0, 0, 0.9))
    return p


def cannon():
    """Ship's cannon on its carriage, 1.9 long along X, 0.9 deep, 1.0 tall."""
    p = Prop("cannon")
    iron = {"top": "stone_dark", "side": "charcoal", "bottom": "black"}
    for sy in (-1, 1):
        p.prism_xz([(-0.7, 0.2), (0.5, 0.2), (0.5, 0.62), (0.1, 0.62), (-0.2, 0.46), (-0.7, 0.4)], sy * 0.24 - 0.05, sy * 0.24 + 0.05, {"side": "red_dark", "front": "red", "back": "red", "top": "red", "bottom": "maroon"})
        for x in (-0.5, 0.3):
            p.cylinder((x, sy * 0.3, 0.17), 0.17, 0.12, {"side": "wood", "top": "crust_dark", "bottom": "crust_dark"}, segments=10, rot=(-90 * sy, 0, 0))
    p.box((1.1, 0.4, 0.08), (-0.1, 0, 0.28), "red_dark")
    p.cylinder((-0.72, 0, 0.66), 0.21, 1.6, iron, radius_top=0.14, segments=10, rot=(0, 84, 0))
    p.cylinder((0.72, 0, 0.815), 0.18, 0.14, iron, segments=10, rot=(0, 84, 0))
    p.cylinder((0.855, 0, 0.83), 0.09, 0.012, "black", segments=8, rot=(0, 84, 0))
    blob(p, (-0.8, 0, 0.64), 0.09, "charcoal")
    for i, (x, y) in enumerate(((-0.95, 0.34), (-0.78, 0.36), (-0.865, 0.28))):
        blob(p, (x, y, 0.09 if i < 2 else 0.24), 0.09, "charcoal")
    p.collider((1.95, 0.9, 0.9), (-0.05, 0, 0.45))
    return p


def lighthouse_lamp():
    """The great lens out of a lighthouse, 1.3 across, 2.0 tall, still lit."""
    p = Prop("lighthouse_lamp")
    p.cylinder((0, 0, 0), 0.62, 0.3, {"side": "iron", "top": "iron_light"}, segments=12)
    p.cylinder((0, 0, 0.3), 0.3, 0.3, {"side": "charcoal", "top": "charcoal"}, segments=10)
    p.cylinder((0, 0, 0.6), 0.52, 0.08, BRASS, segments=12)
    for i, (r0, r1) in enumerate(((0.38, 0.46), (0.46, 0.48), (0.48, 0.46), (0.46, 0.36))):
        p.cylinder((0, 0, 0.68 + i * 0.26), r0, 0.24, {"side": glow("cream") if i in (1, 2) else "sky", "top": "neon_blue"}, radius_top=r1, segments=12)
        p.cylinder((0, 0, 0.92 + i * 0.26), max(r0, r1) + 0.02, 0.03, "gold", segments=12)
    p.cylinder((0, 0, 1.75), 0.46, 0.22, {"side": "leaf_dark", "top": "leaf_dark"}, radius_top=0.08, segments=12)
    p.cylinder((0, 0, 1.97), 0.05, 0.1, "gold", segments=6)
    p.collider((1.16, 1.16, 1.9), (0, 0, 0.95))
    return p


def ships_wheel():
    """Ship's wheel for a wall, 1.0 across. No collider."""
    p = Prop("ships_wheel")
    ring = [(0.36 * math.cos(a), 0.5 + 0.36 * math.sin(a)) for a in [math.pi * i / 4 + math.pi / 8 for i in range(8)]]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        bar(p, a[0], a[1], b[0], b[1], 0.03, 0.09, OAK, 0.07)
    for i in range(4):
        a = math.pi * i / 4
        c, s = 0.5 * math.cos(a), 0.5 * math.sin(a)
        bar(p, -c, 0.5 - s, c, 0.5 + s, 0.045 + i * 0.003, 0.07 + i * 0.003, "crust_dark", 0.045)
    p.cylinder((0, 0.02, 0.5), 0.1, 0.09, "gold", segments=10, rot=(-90, 0, 0))
    return p


def _ribs(p, x0, x1, n, y, top, bottom, th=0.07):
    """Pairs of ribs hanging from a spine at height `top` between x0 and x1."""
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1)
        swell = 0.6 + 0.4 * math.sin(math.pi * (i + 0.5) / n)
        for sy in (-1, 1):
            out, low = sy * y * swell, top - (top - bottom) * swell
            limb(p, (x, 0, top), (x - 0.03, out, top - (top - low) * 0.35), (th, th), BONE)
            limb(p, (x - 0.03, out, top - (top - low) * 0.32), (x + 0.05, out * 0.45, low), (th, th), BONE)


def t_rex():
    """The skeleton of a T. rex, 5.0 long along X with its head at +X, 1.4 deep, 2.4 tall."""
    p = Prop("t_rex")
    _plinth(p, 4.4, 1.3, 0.25)
    spine = [(-2.45, 1.0), (-1.9, 1.12), (-1.3, 1.3), (-0.7, 1.46), (0, 1.52), (0.6, 1.62), (1.0, 1.88), (1.35, 2.05)]
    for i, (a, b) in enumerate(zip(spine, spine[1:])):
        th = 0.08 + 0.022 * min(i, 4)
        limb(p, (a[0], 0, a[1]), (b[0], 0, b[1]), (th + 0.04, th + 0.04), BONE)
        n = 3
        for k in range(n):
            x, z = a[0] + (b[0] - a[0]) * (k + .5) / n, a[1] + (b[1] - a[1]) * (k + .5) / n
            p.box((0.05, 0.05, 0.12 + 0.02 * i), (x, 0, z + 0.1 + 0.01 * i), BONE)
    _ribs(p, -0.35, 0.72, 6, 0.36, 1.52, 0.92)
    p.box((0.42, 0.44, 0.26), (-0.62, 0, 1.36), BONE, bevel=0.06)
    for sy in (-1, 1):
        fore = 0.32 if sy > 0 else -0.2
        hip = (-0.6, sy * 0.24, 1.3)
        knee = (-0.42 + fore, sy * 0.34, 0.92)
        ankle = (-0.82 + fore, sy * 0.34, 0.56)
        foot = (-0.66 + fore, sy * 0.36, 0.3)
        limb(p, hip, knee, (0.16, 0.15), BONE, 0.03)
        limb(p, knee, ankle, (0.12, 0.12), BONE, 0.02)
        limb(p, ankle, foot, (0.1, 0.1), BONE)
        for t in (-0.1, 0, 0.1):
            limb(p, foot, (foot[0] + 0.3, foot[1] + t * 1.3, 0.28), (0.07, 0.07), BONE)
        limb(p, (0.72, sy * 0.24, 1.36), (0.92, sy * 0.3, 1.18), (0.06, 0.06), BONE)
        limb(p, (0.92, sy * 0.3, 1.18), (1.08, sy * 0.28, 1.24), (0.05, 0.05), BONE)
    # The head: a big box of a skull with the jaw hanging open.
    for sy in (-1, 1):
        p.prism_xz([(1.3, 2.0), (1.42, 2.34), (1.9, 2.36), (2.42, 2.16), (2.44, 1.98), (1.7, 1.94)], sy * 0.17 - 0.05, sy * 0.17 + 0.05, BONE)
        p.prism_xz([(1.36, 1.9), (1.5, 1.68), (2.3, 1.6), (2.34, 1.7), (1.62, 1.82)], sy * 0.15 - 0.04, sy * 0.15 + 0.04, BONE)
        p.box((0.15, 0.03, 0.12), (1.62, sy * 0.222, 2.2), "black")
        p.box((0.1, 0.03, 0.07), (2.14, sy * 0.222, 2.14), "black")
        for i in range(6):
            p.prism_xz([(1.78 + i * 0.1, 1.97), (1.86 + i * 0.1, 1.97), (1.82 + i * 0.1, 1.86)], sy * 0.19 - 0.02, sy * 0.19 + 0.02, "white")
            if i < 5:
                p.prism_xz([(1.8 + i * 0.1, 1.68), (1.87 + i * 0.1, 1.67), (1.84 + i * 0.1, 1.77)], sy * 0.17 - 0.014, sy * 0.17 + 0.014, "white")
    p.box((0.9, 0.3, 0.05), (1.75, 0, 2.31), BONE, rot=(0, 7, 0))
    for x in (-1.6, 0.35):
        p.cylinder((x, 0, 0.25), 0.03, 1.0 if x < 0 else 1.3, "charcoal", segments=6)
    p.collider((4.5, 1.38, 1.4), (0, 0, 0.7))
    return p


def diplodocus():
    """The skeleton of a diplodocus, 7.4 long along X with its head at +X, 1.5 deep, 2.4 tall."""
    p = Prop("diplodocus")
    _plinth(p, 5.4, 1.4, 0.25)
    spine = [(-3.7, 0.95), (-3.1, 1.02), (-2.4, 1.18), (-1.6, 1.42), (-0.9, 1.6), (0, 1.64), (0.8, 1.56), (1.5, 1.6), (2.2, 1.76), (2.9, 2.0), (3.35, 2.16)]
    for i, (a, b) in enumerate(zip(spine, spine[1:])):
        th = [0.05, 0.07, 0.1, 0.14, 0.18, 0.2, 0.18, 0.14, 0.12, 0.1][i]
        limb(p, (a[0], 0, a[1]), (b[0], 0, b[1]), (th, th), BONE)
        for k in range(3):
            x, z = a[0] + (b[0] - a[0]) * (k + .5) / 3, a[1] + (b[1] - a[1]) * (k + .5) / 3
            p.box((0.05, 0.05, 0.1 + th * 0.6), (x, 0, z + th * 0.75), BONE)
    _ribs(p, -0.75, 0.8, 8, 0.46, 1.6, 0.85, 0.08)
    for x, turn in ((-1.05, 0.16), (1.0, -0.12)):
        p.box((0.4, 0.5, 0.24), (x, 0, 1.46), BONE, bevel=0.05)
        for sy in (-1, 1):
            k = x + turn * sy
            limb(p, (x, sy * 0.28, 1.42), (k, sy * 0.36, 0.86), (0.17, 0.16), BONE, 0.03)
            limb(p, (k, sy * 0.36, 0.86), (x + turn * sy * 0.4, sy * 0.36, 0.36), (0.13, 0.13), BONE, 0.03)
            p.box((0.26, 0.22, 0.1), (x + turn * sy * 0.4 + 0.03, sy * 0.36, 0.31), BONE, bevel=0.02)
    p.prism_xz([(3.26, 2.08), (3.34, 2.32), (3.5, 2.32), (3.74, 2.16), (3.74, 2.06), (3.4, 2.02)], -0.1, 0.1, BONE)
    for sy in (-1, 1):
        p.box((0.06, 0.02, 0.06), (3.46, sy * 0.105, 2.22), "black")
    for x in (-2.2, 0.1, 2.2):
        p.cylinder((x, 0, 0.25), 0.03, {-2.2: 0.95, 0.1: 1.3, 2.2: 1.45}[x], "charcoal", segments=6)
    p.collider((5.5, 1.48, 1.4), (0, 0, 0.7))
    return p


def triceratops_skull():
    """A triceratops's skull on a plinth, 1.5 x 1.1, 1.8 tall, facing +Y."""
    p = Prop("triceratops_skull")
    _plinth(p, 1.4, 1.0, 0.55)
    frill = [(0.62 * math.cos(a), 1.12 + 0.62 * math.sin(a)) for a in [math.pi * i / 8 for i in range(9)]]
    p.prism_xz([(0.5, 0.86)] + frill + [(-0.5, 0.86)], -0.24, -0.14, BONE)
    for i in range(9):
        blob(p, (frill[i][0] * 1.02, -0.19, frill[i][1]), 0.07, BONE)
    p.prism([(-0.16, 0.7), (-0.16, 1.34), (0.1, 1.28), (0.42, 0.98), (0.48, 0.7), (0.3, 0.6)], "yz", -0.22, 0.22, BONE)
    for sx in (-1, 1):
        limb(p, (sx * 0.16, 0.0, 1.26), (sx * 0.24, 0.42, 1.62), (0.09, 0.09), "white", 0.02)
        p.box((0.02, 0.12, 0.1), (sx * 0.225, 0.02, 1.08), "black")
    limb(p, (0, 0.34, 1.04), (0, 0.46, 1.22), (0.08, 0.08), "white", 0.02)
    p.collider((1.48, 1.08, 1.7), (0, 0, 0.85))
    return p


def dino_egg_nest():
    """A nest of dinosaur eggs behind a little rail, 1.4 x 1.4, 0.9 tall."""
    p = Prop("dino_egg_nest")
    p.cylinder((0, 0, 0), 0.7, 0.16, {"side": "wood", "top": "crust_dark"}, segments=12)
    for i in range(14):
        a = math.tau * i / 14
        p.box((0.36, 0.1, 0.12), (0.5 * math.cos(a), 0.5 * math.sin(a), 0.22 + 0.03 * (i % 2)), "bark" if i % 2 else "coffee", rot_z=math.degrees(a) + 70)
    for x, y in ((-0.16, 0.12), (0.18, 0.1), (0.0, -0.18), (0.02, 0.02)):
        blob(p, (x, y, 0.36), 0.17, {"top": "leaf_pale", "side": "olive", "bottom": "olive"}, (0.8, 0.8, 1.2))
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        p.cylinder((0.66 * math.cos(a), 0.66 * math.sin(a), 0.16), 0.02, 0.66, "gold", segments=6)
    p.collider((1.3, 1.3, 0.8), (0, 0, 0.4))
    return p


def sarcophagus():
    """An Egyptian coffin lying on a plinth, 2.3 long along X, 1.0 deep, 1.1 tall."""
    p = Prop("sarcophagus")
    _plinth(p, 2.2, 0.94, 0.45)
    shape = [(-0.95, -0.2), (-0.95, 0.2), (0.35, 0.38), (0.6, 0.36), (0.75, 0.24), (1.0, 0.2), (1.0, -0.2), (0.75, -0.24), (0.6, -0.36), (0.35, -0.38)]
    p.prism(shape, "xy", 0.45, 0.72, {"side": "blue", "top": "mustard", "front": "blue", "back": "blue", "bottom": "navy"})
    p.prism([(x * 0.94, y * 0.9) for x, y in shape], "xy", 0.72, 0.9, {"side": "gold", "top": "mustard", "front": "gold", "back": "gold", "bottom": "gold"})
    for i in range(6):
        p.box((0.07, 0.5 + 0.05 * i, 0.02), (-0.72 + i * 0.17, 0, 0.905), ("blue", "red")[i % 2])
    p.box((0.3, 0.42, 0.1), (0.76, 0, 0.93), {"top": "blue", "side": "navy"}, bevel=0.03)
    p.box((0.24, 0.24, 0.08), (0.76, 0, 1.0), {"top": "gold", "side": "crust"}, bevel=0.03)
    for sy in (-1, 1):
        p.box((0.05, 0.06, 0.02), (0.8, sy * 0.055, 1.045), "black")
    p.collider((2.28, 1.02, 1.0), (0, 0, 0.5))
    return p


def stone_head():
    """An island stone head, 0.9 x 0.9, 2.1 tall."""
    p = Prop("stone_head")
    p.box((0.96, 0.96, 0.14), (0, 0, 0.07), "charcoal")
    s = {"top": "chrome_dark", "side": "stone_dark", "front": "stone_dark", "back": "charcoal", "bottom": "black"}
    p.prism_xz([(-0.34, 0.14), (0.34, 0.14), (0.38, 0.6), (0.33, 1.7), (0.24, 1.95), (-0.24, 1.95), (-0.33, 1.7), (-0.38, 0.6)], -0.3, 0.22, s)
    p.prism([(0.22, 1.62), (0.34, 1.6), (0.46, 1.0), (0.22, 0.92)], "yz", -0.1, 0.1, s)
    p.box((0.62, 0.16, 0.14), (0, 0.27, 1.66), s, bevel=0.02)
    p.box((0.36, 0.1, 0.07), (0, 0.27, 0.76), "charcoal")
    p.box((0.4, 0.14, 0.2), (0, 0.24, 0.5), s, bevel=0.03)
    for sx in (-1, 1):
        p.box((0.15, 0.04, 0.09), (sx * 0.2, 0.225, 1.52), "black")
        p.box((0.08, 0.16, 0.6), (sx * 0.38, -0.02, 1.3), s)
    p.collider((0.96, 0.98, 2.0), (0, 0, 1.0))
    return p


def globe():
    """A great globe in a wooden stand, 1.1 across, 1.5 tall."""
    p = Prop("globe")
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        p.box((0.07, 0.07, 0.78), (0.44 * math.cos(a), 0.44 * math.sin(a), 0.39), "wood")
    p.cylinder((0, 0, 0.74), 0.56, 0.08, {"top": "crust", "side": "crust_dark", "bottom": "wood"}, segments=12)
    p.cylinder((0, 0, 0.14), 0.4, 0.05, "wood", segments=10)
    blob(p, (0, 0, 0.95), 0.46, {"top": "sky", "side": "blue", "bottom": "navy"})
    for x, y, z, r in ((0.12, 0.3, 1.2, 0.17), (-0.24, 0.12, 1.24, 0.15), (0.2, -0.16, 1.28, 0.14), (-0.1, -0.3, 1.12, 0.17), (0.3, 0.2, 0.95, 0.13)):
        blob(p, (x, y, z), r, {"top": "leaf_light", "side": "leaf", "bottom": "leaf_dark"}, (1, 1, 0.9))
    p.collider((1.1, 1.1, 1.3), (0, 0, 0.65))
    return p


def ticket_desk():
    """The museum's ticket desk, 2.4 x 0.8, 1.1 tall. Visitors stand on its +Y side."""
    p = Prop("ticket_desk")
    p.box((2.4, 0.34, 1.02), (0, 0.2, 0.51), {"side": "wood", "front": "wood", "back": "wood", "top": "wood"})
    p.box((2.5, 0.46, 0.06), (0, 0.2, 1.05), {"top": "crust", "side": "crust_dark"})
    for i in range(4):
        p.box((0.46, 0.02, 0.66), (-0.84 + i * 0.56, 0.375, 0.5), "crust_dark")
    p.box((2.3, 0.4, 0.05), (0, -0.16, 0.73), OAK)
    for sx in (-1, 1):
        p.box((0.06, 0.38, 0.71), (sx * 1.14, -0.16, 0.355), "wood")
    p.box((0.34, 0.26, 0.2), (0.6, 0.2, 1.18), {"side": "red", "top": "red_dark", "front": "red"}, bevel=0.02)
    p.box((0.26, 0.04, 0.12), (0.6, 0.2, 1.33), glow("mint"))
    for i, c in enumerate(("mustard", "sky", "pink")):
        p.box((0.13, 0.05, 0.2), (-0.85 + i * 0.17, 0.2, 1.17), c, rot=(-14, 0, 0))
    p.collider((2.4, 0.8, 1.1), (0, 0, 0.55))
    return p


def gift_shelf():
    """The gift shop's shelves, 1.9 x 0.5, 1.6 tall, facing +Y."""
    p = Prop("gift_shelf")
    p.box((1.9, 0.04, 1.6), (0, -0.21, 0.8), "leaf_dark")
    for sx in (-1, 1):
        p.box((0.05, 0.48, 1.6), (sx * 0.93, 0, 0.802), OAK)
    rng = random.Random(12)
    for level in range(4):
        z = 0.08 + level * 0.42
        p.box((1.81, 0.44, 0.04), (0, 0.01, z), OAK)
        if level == 3:
            break
        for i in range(7):
            x, c = -0.75 + i * 0.25, ("red", "mustard", "sky", "pink", "leaf_light", "white", "orange")[rng.randrange(7)]
            if level == 1:
                blob(p, (x, 0.05, z + 0.12), 0.09, c)
                blob(p, (x, 0.05, z + 0.24), 0.06, c)
            elif level == 0:
                p.box((0.17, 0.26, 0.2), (x, 0.04, z + 0.12), {"side": c, "top": "white"})
            else:
                p.cylinder((x, 0.05, z + 0.02), 0.055, 0.12, {"side": c, "top": "coffee"}, segments=8)
    p.collider((1.92, 0.5, 1.6), (0, 0, 0.8))
    return p


def crate():
    """Packing crate with an arrow on it, 1.1 x 1.1, 1.05 tall."""
    p = Prop("crate")
    p.box((1.04, 1.04, 1.0), (0, 0, 0.52), {"side": "crust_dark", "top": "crust", "front": "crust_dark", "back": "crust_dark"})
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.12, 0.12, 1.05), (sx * 0.49, sy * 0.49, 0.525), OAK)
    for z in (0.08, 0.98):
        for s in (-1, 1):
            p.box((0.86, 0.06, 0.12), (0, s * 0.51, z), OAK)
            p.box((0.06, 0.86, 0.12), (s * 0.51, 0, z), OAK)
    for sy in (-1, 1):
        y0, y1 = sorted((sy * 0.52, sy * 0.53))
        p.prism_xz([(-0.12, 0.54), (0.12, 0.54), (0, 0.74)], y0, y1, "black")
        p.box((0.08, 0.01, 0.24), (0, sy * 0.525, 0.43), "black")
    p.collider((1.12, 1.12, 1.05), (0, 0, 0.525))
    return p


def crate_tall():
    """A tall packing crate with somebody's marble hand sticking out, 1.0 x 1.0, 1.7 tall."""
    p = Prop("crate_tall")
    p.box((0.9, 0.9, 1.5), (0, 0, 0.77), {"side": "crust_dark", "top": "coffee", "front": "crust_dark", "back": "crust_dark"})
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.12, 0.12, 1.55), (sx * 0.43, sy * 0.43, 0.775), OAK)
    for z in (0.08, 0.78, 1.47):
        for s in (-1, 1):
            p.box((0.74, 0.06, 0.12), (0, s * 0.45, z), OAK)
            p.box((0.06, 0.74, 0.12), (s * 0.45, 0, z), OAK)
    for i in range(6):
        p.box((0.3, 0.05, 0.05), (-0.2 + 0.13 * (i % 4), -0.2 + 0.08 * i, 1.54), "gold", rot_z=i * 35)
    limb(p, (0.1, 0.05, 1.45), (0.14, 0.08, 1.76), (0.09, 0.08), "white")
    for i in range(4):
        limb(p, (0.105 + i * 0.026, 0.08, 1.74), (0.09 + i * 0.036, 0.09, 1.86), (0.022, 0.03), "white")
    p.collider((1.0, 1.0, 1.6), (0, 0, 0.8))
    return p


def info_stand():
    """A sloping information board on a post, 0.6 x 0.4, 1.05 tall."""
    p = Prop("info_stand")
    p.cylinder((0, 0, 0), 0.2, 0.05, "charcoal", segments=10)
    p.cylinder((0, 0, 0.05), 0.03, 0.85, "chrome_dark", segments=6)
    p.box((0.6, 0.4, 0.04), (0, 0, 0.95), {"top": "white", "side": "charcoal", "bottom": "charcoal"}, rot=(-25, 0, 0))
    p.box((0.2, 0.2, 0.02), (-0.14, 0.02, 0.965), "sky", rot=(-25, 0, 0))
    p.collider((0.6, 0.4, 0.95), (0, 0, 0.475))
    return p


FUSE_PARTS = {"Body": ((0.0, 0.0, 0.0), None), "Lever": ((0.0, 0.33, 0.98), None)}


def draw_fuse_box(p):
    """The light switch: a steel box on the wall with a big red-handled lever, 1.55 up. The
    wall's face is at y = 0.13; the lever turns about its joint, up for on."""
    p.part = "Body"
    p.box((0.72, 0.16, 0.95), (0, 0.2, 1.06), {"top": "chrome_light", "side": "chrome", "front": "chrome_light", "bottom": "chrome_dark"}, bevel=0.02)
    p.box((0.58, 0.02, 0.8), (0, 0.285, 1.06), "chrome")
    p.box((0.14, 0.05, 0.42), (0, 0.305, 1.0), "charcoal")
    p.prism_xz([(-0.17, 1.24), (-0.29, 1.24), (-0.23, 1.38)], 0.292, 0.3, "mustard")
    for i in range(3):
        p.cylinder((0.23, 0.29, 0.82 + i * 0.13), 0.035, 0.02, "stone_dark", segments=8, rot=(-90, 0, 0))
    for x in (-0.22, 0.22):
        p.cylinder((x, 0.2, 0), 0.03, 0.6, "chrome_dark", segments=6)
    p.box((0.34, 0.1, 0.08), (0, 0.2, 1.57), glow("cream"))
    p.part = "Lever"
    p.box((0.06, 0.06, 0.4), (0, 0.36, 1.16), "chrome_dark")
    p.box((0.2, 0.09, 0.09), (0, 0.365, 1.36), {"top": "red", "side": "red_dark", "front": "red"}, bevel=0.02)
    return p


# ---------------------------------------------------------------------------
# Hospitals
# ---------------------------------------------------------------------------

def _bed(name, patient=None, frame="chrome"):
    """Hospital bed, 2.1 long along Y with its head at -Y, 0.95 wide, 1.0 tall."""
    p = Prop(name)
    for sx in (-1, 1):
        for sy in (-0.85, 0.85):
            p.cylinder((sx * 0.4, sy, 0.05), 0.025, 0.34, "chrome_dark", segments=6)
            blob(p, (sx * 0.4, sy, 0.05), 0.05, "black")
        p.box((0.04, 0.9, 0.05), (sx * 0.475, 0.1, 0.66), "chrome_light")
        for y in (-0.3, 0.1, 0.5):
            p.box((0.035, 0.035, 0.2), (sx * 0.475, y, 0.56), "chrome_light")
    p.box((0.92, 1.96, 0.08), (0, 0, 0.42), STEEL)
    p.box((0.88, 1.9, 0.14), (0, 0, 0.53), SHEET, bevel=0.03)
    p.box((0.94, 0.05, 0.62), (0, -1.0, 0.69), {"side": frame, "front": frame, "back": frame, "top": "white"}, bevel=0.015)
    p.box((0.94, 0.05, 0.42), (0, 1.0, 0.59), {"side": frame, "front": frame, "back": frame, "top": "white"}, bevel=0.015)
    p.box((0.62, 0.36, 0.12), (0, -0.72, 0.65), {"top": "white", "side": "chrome_light"}, bevel=0.04)
    p.box((0.22, 0.03, 0.28), (0, 1.03, 0.62), "white")
    p.box((0.16, 0.02, 0.04), (0, 1.045, 0.68), "red")
    if patient:
        blanket, hair = patient
        p.prism([(-0.4, 0.6), (-0.3, 0.76), (0.1, 0.82), (0.6, 0.74), (0.92, 0.72), (0.94, 0.6)], "yz", -0.36, 0.36,
                {"top": blanket[0], "side": blanket[1], "front": blanket[1], "bottom": blanket[1]})
        p.box((0.74, 0.14, 0.05), (0, -0.36, 0.76), "white", rot=(16, 0, 0))
        p.box((0.24, 0.22, 0.2), (0, -0.7, 0.8), "skin", bevel=0.04)
        p.box((0.27, 0.12, 0.23), (0, -0.82, 0.8), hair, bevel=0.03)
        for sx in (-1, 1):
            p.box((0.05, 0.02, 0.01), (sx * 0.055, -0.66, 0.902), "black")
            limb(p, (sx * 0.3, -0.42, 0.78), (sx * 0.2, 0.0, 0.85), (0.09, 0.09), "sky")
            p.box((0.08, 0.08, 0.06), (sx * 0.18, 0.04, 0.86), "skin")
    else:
        p.box((0.9, 1.0, 0.03), (0, 0.4, 0.61), {"top": "mint", "side": "teal"})
    p.collider((0.98, 2.1, 0.9), (0, 0, 0.45))
    return p


def hospital_bed():
    """An empty hospital bed, 2.1 long along Y with its head at -Y."""
    return _bed("hospital_bed")


def hospital_bed_patient():
    """A hospital bed with somebody asleep in it."""
    return _bed("hospital_bed_patient", (("mint", "teal"), "coffee"))


def hospital_bed_granny():
    """A hospital bed with an old lady asleep in it."""
    return _bed("hospital_bed_granny", (("pink", "neon_pink"), "chrome_light"))


def childs_bed():
    """A bright bed on the children's ward, with a child and a teddy asleep in it, 1.7 long."""
    p = Prop("childs_bed")
    for sy, h in ((-1, 0.8), (1, 0.6)):
        p.box((0.9, 0.06, h), (0, sy * 0.82, h / 2), {"side": "mustard", "front": "mustard", "back": "mustard", "top": "gold"}, bevel=0.02)
        blob(p, (0, sy * 0.86, h - 0.14), 0.09, "red")
    p.box((0.84, 1.6, 0.16), (0, 0, 0.38), SHEET, bevel=0.03)
    p.box((0.88, 1.58, 0.1), (0, 0, 0.26), "gold")
    p.box((0.56, 0.3, 0.1), (0, -0.58, 0.49), {"top": "white", "side": "chrome_light"}, bevel=0.03)
    p.prism([(-0.34, 0.44), (-0.26, 0.6), (0.2, 0.62), (0.5, 0.52), (0.78, 0.5), (0.79, 0.44)], "yz", -0.38, 0.38, {"top": "sky", "side": "blue", "front": "blue", "bottom": "blue"})
    for x, y in ((-0.2, 0.0), (0.18, 0.12), (-0.05, 0.34), (0.22, -0.14)):
        p.box((0.09, 0.09, 0.012), (x, y, 0.635 - max(0, y - 0.2) * 0.35), "mustard", rot=(-10 if y > 0.2 else 0, 0, 45))
    p.box((0.21, 0.2, 0.18), (-0.06, -0.55, 0.62), "skin", bevel=0.04)
    p.box((0.24, 0.1, 0.2), (-0.06, -0.65, 0.62), "orange", bevel=0.03)
    blob(p, (0.22, -0.5, 0.6), 0.1, "crust")
    for dx in (-0.07, 0.07):
        blob(p, (0.22 + dx, -0.53, 0.68), 0.04, "crust_dark")
    p.collider((0.94, 1.76, 0.8), (0, 0, 0.4))
    return p


def bedside_cabinet():
    """Bedside cabinet with grapes and a jug, 0.5 x 0.45, 1.0 tall."""
    p = Prop("bedside_cabinet")
    p.box((0.48, 0.42, 0.7), (0, 0, 0.39), {"top": "white", "side": "crust", "front": "crust"}, bevel=0.015)
    for z in (0.24, 0.55):
        p.box((0.4, 0.02, 0.24), (0, 0.215, z), "chrome_light")
        p.box((0.12, 0.03, 0.025), (0, 0.225, z + 0.06), "chrome_dark")
    p.cylinder((-0.1, 0, 0.74), 0.06, 0.18, {"side": "neon_blue", "top": "sky"}, segments=8)
    for i in range(6):
        blob(p, (0.1 + 0.04 * (i % 3 - 1), 0.03 * (i // 3), 0.78 + 0.035 * (i % 2)), 0.03, "purple")
    p.collider((0.5, 0.45, 0.75), (0, 0, 0.375))
    return p


def privacy_screen():
    """A curtain on wheels, 1.9 x 0.4, 1.7 tall. Hides you."""
    p = Prop("privacy_screen")
    for i in range(3):
        x = (i - 1) * 0.62
        for sx in (-0.29, 0.29):
            p.cylinder((x + sx, 0.06 * (1 if i % 2 else -1), 0.05), 0.02, 1.62, "chrome", segments=6)
        p.box((0.62, 0.025, 0.04), (x, 0.06 * (1 if i % 2 else -1), 1.66), "chrome_light")
        for j in range(5):
            p.box((0.112, 0.05 if j % 2 else 0.036, 1.3), (x - 0.232 + j * 0.116, 0.06 * (1 if i % 2 else -1), 0.95),
                  {"side": "mint_edge" if j % 2 else "mint", "top": "mint"})
    for x in (-0.91, -0.31, 0.31, 0.91):
        p.box((0.05, 0.4, 0.04), (x, 0, 0.06), "chrome_dark")
    p.collider((1.92, 0.3, 1.68), (0, 0, 0.84))
    return p


def wheelchair():
    """An empty wheelchair facing +Y, 0.7 x 0.9, 1.0 tall."""
    p = Prop("wheelchair")
    for sx in (-1, 1):
        axle(p, sx * 0.3 - 0.02, sx * 0.3 + 0.02, -0.1, 0.32, 0.31, "charcoal", 14)
        axle(p, sx * 0.3 - 0.025, sx * 0.3 + 0.025, -0.1, 0.32, 0.25, "chrome_light", 12)
        axle(p, sx * 0.3 - 0.03, sx * 0.3 + 0.03, -0.1, 0.32, 0.06, "red", 8)
        axle(p, sx * 0.24 - 0.02, sx * 0.24 + 0.02, 0.36, 0.09, 0.09, "charcoal", 8)
        p.box((0.05, 0.36, 0.05), (sx * 0.27, 0.0, 0.7), "black")
        p.box((0.03, 0.03, 0.62), (sx * 0.24, -0.26, 0.68), "chrome")
        p.box((0.038, 0.14, 0.038), (sx * 0.24, -0.33, 0.964), "black")
        p.box((0.16, 0.2, 0.03), (sx * 0.13, 0.46, 0.14), "chrome_dark", rot=(12, 0, 0))
    p.box((0.46, 0.46, 0.06), (0, -0.02, 0.48), {"top": "red", "side": "red_dark"})
    p.box((0.46, 0.05, 0.42), (0, -0.242, 0.74), {"front": "red", "side": "red_dark", "back": "red_dark", "top": "red"})
    p.collider((0.7, 0.9, 0.9), (0, 0.05, 0.45))
    return p


def drip_stand():
    """A drip on a stand, 0.5 across, 1.8 tall."""
    p = Prop("drip_stand")
    for i in range(5):
        a = math.tau * i / 5
        limb(p, (0, 0, 0.1), (0.24 * math.cos(a), 0.24 * math.sin(a), 0.05), (0.03, 0.03), "chrome_dark")
    p.cylinder((0, 0, 0.1), 0.018, 1.6, "chrome_light", segments=6)
    p.box((0.4, 0.025, 0.025), (0, 0, 1.7), "chrome_light")
    p.box((0.15, 0.06, 0.25), (0.16, 0, 1.52), {"side": "sky", "front": "neon_blue", "back": "neon_blue", "top": "white"}, bevel=0.02)
    p.box((0.13, 0.055, 0.2), (-0.16, 0, 1.55), {"side": "red_dark", "front": "red", "back": "red", "top": "white"}, bevel=0.02)
    p.box((0.18, 0.12, 0.2), (0, 0.06, 1.0), {"side": "chrome_light", "front": "white", "top": "white"})
    p.box((0.11, 0.01, 0.06), (0, 0.125, 1.04), glow("leaf_light"))
    p.collider((0.3, 0.3, 1.7), (0, 0, 0.85))
    return p


def heart_monitor():
    """A heart monitor on a trolley, 0.6 x 0.5, 1.4 tall, its screen on +Y."""
    p = Prop("heart_monitor")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.04, 0.04, 0.85), (sx * 0.25, sy * 0.18, 0.47), "chrome")
            blob(p, (sx * 0.25, sy * 0.18, 0.045), 0.045, "black")
    for z in (0.25, 0.6, 0.9):
        p.box((0.58, 0.44, 0.04), (0, 0, z), STEEL)
    p.box((0.36, 0.3, 0.16), (0.02, 0, 0.35), {"side": "mint", "top": "white", "front": "mint"})
    p.box((0.52, 0.34, 0.4), (0, 0, 1.12), {"side": "chrome_light", "top": "white", "front": "chrome_light", "back": "chrome"}, bevel=0.03)
    p.box((0.42, 0.02, 0.28), (0, 0.17, 1.14), "black")
    pulse = [(0.19, 1.12), (0.08, 1.12), (0.04, 1.23), (-0.01, 1.05), (-0.05, 1.12), (-0.19, 1.12)]
    for a, b in zip(pulse, pulse[1:]):
        bar(p, b[0], b[1], a[0], a[1], 0.181, 0.187, glow("leaf_light"), 0.018)
    p.collider((0.6, 0.48, 1.3), (0, 0, 0.65))
    return p


def waiting_chairs():
    """Three plastic chairs on a rail, 1.7 x 0.6, facing +Y, seats 0.45 up."""
    p = Prop("waiting_chairs")
    p.box((1.6, 0.06, 0.06), (0, 0, 0.36), "chrome_dark")
    for sx in (-1, 1):
        p.box((0.06, 0.06, 0.34), (sx * 0.56, 0, 0.18), "chrome_dark")
        p.box((0.06, 0.5, 0.04), (sx * 0.56, 0, 0.03), "chrome_dark")
    for i in range(3):
        x = (i - 1) * 0.56
        c, d = (("blue", "navy"), ("teal", "scrubs_dark"), ("blue", "navy"))[i]
        p.box((0.5, 0.48, 0.05), (x, 0.03, 0.43), {"top": c, "side": d}, bevel=0.02)
        p.box((0.48, 0.05, 0.42), (x, -0.23, 0.68), {"front": c, "side": d, "back": d, "top": c}, bevel=0.02, rot=(8, 0, 0))
    p.collider((1.68, 0.6, 0.85), (0, 0, 0.425))
    return p


def nurse_station():
    """The nurses' desk, 2.8 x 0.9, 1.15 tall. Visitors stand on its +Y side."""
    p = Prop("nurse_station")
    outline = [(-1.4, -0.1), (-1.2, 0.4), (1.2, 0.4), (1.4, -0.1), (1.4, -0.4), (1.25, -0.4), (1.25, -0.12), (1.08, 0.2), (-1.08, 0.2), (-1.25, -0.12), (-1.25, -0.4), (-1.4, -0.4)]
    p.prism(outline, "xy", 0, 1.05, {"side": "teal", "front": "teal", "back": "chrome_light", "top": "teal"})
    p.box((2.5, 0.34, 0.06), (0, 0.3, 1.08), WHITE)
    p.box((2.1, 0.46, 0.05), (0, -0.04, 0.73), STEEL)
    p.box((0.34, 0.02, 0.1), (0, 0.405, 0.6), "white")
    p.box((0.1, 0.02, 0.34), (0, 0.407, 0.6), "white")
    theme._monitor(p, -0.5, 0.0, 0.755)
    theme._monitor(p, 0.4, 0.0, 0.755, 0.4, screen="mint")
    p.box((0.22, 0.3, 0.05), (0.95, 0.28, 1.135), {"top": "white", "side": "mustard"}, rot_z=12)
    p.cylinder((-1.0, 0.3, 1.11), 0.06, 0.1, "white", segments=8)
    for dx, c in ((-0.05, "red"), (0.04, "mustard"), (0, "pink")):
        blob(p, (-1.0 + dx, 0.3 + dx / 2, 1.3), 0.07, c)
    p.collider((2.8, 0.82, 1.12), (0, 0, 0.56))
    return p


def medicine_cabinet():
    """Glass-fronted medicine cabinet, 1.5 x 0.5, 1.8 tall, facing +Y."""
    p = Prop("medicine_cabinet")
    p.box((1.5, 0.46, 0.7), (0, 0, 0.37), {"top": "white", "side": "chrome_light", "front": "chrome_light"})
    p.box((1.5, 0.04, 1.08), (0, -0.21, 1.26), "chrome_light")
    for x in (-0.73, 0, 0.73):
        p.box((0.04, 0.44, 1.08), (x, 0, 1.262), WHITE)
    rng = random.Random(21)
    for level in range(4):
        z = 0.74 + level * 0.34
        p.box((1.42, 0.38, 0.03), (0, 0, z), "chrome")
        if level < 3:
            x = -0.64
            while x < 0.66:
                c = ("red", "white", "leaf_light", "sky", "orange", "purple")[rng.randrange(6)]
                if abs(x) > 0.07:
                    p.cylinder((x, 0.03, z + 0.015), 0.04, rng.uniform(0.12, 0.2), {"side": c, "top": "white"}, segments=8)
                x += 0.115
    for sx in (-1, 1):
        p.box((0.68, 0.02, 0.56), (sx * 0.36, 0.235, 0.36), "white")
        p.box((0.03, 0.03, 0.16), (sx * 0.08, 0.25, 0.42), "chrome_dark")
    p.box((0.3, 0.03, 0.1), (0, 0.24, 1.82), "red")
    p.box((0.1, 0.034, 0.3), (0, 0.24, 1.82), "red")
    p.collider((1.5, 0.5, 1.8), (0, 0, 0.9))
    return p


def supply_trolley():
    """Steel trolley of instruments, 1.0 x 0.55, 1.0 tall."""
    p = Prop("supply_trolley")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cylinder((sx * 0.44, sy * 0.22, 0.05), 0.02, 0.86, "chrome", segments=6)
            blob(p, (sx * 0.44, sy * 0.22, 0.045), 0.045, "black")
    for z in (0.25, 0.86):
        p.box((0.98, 0.52, 0.04), (0, 0, z), STEEL)
    p.box((0.4, 0.34, 0.24), (-0.2, 0, 0.4), {"side": "white", "top": "chrome_light", "front": "white"})
    p.box((0.18, 0.012, 0.05), (-0.2, 0.175, 0.4), "red")
    p.box((0.05, 0.014, 0.17), (-0.2, 0.175, 0.4), "red")
    p.cylinder((-0.28, 0.02, 0.88), 0.14, 0.06, {"side": "chrome_light", "top": "chrome_dark"}, radius_top=0.17, segments=10)
    for i in range(4):
        p.box((0.02, 0.24, 0.015), (0.05 + i * 0.07, 0, 0.89), "chrome_light", rot_z=4 * i)
    p.cylinder((0.38, 0.05, 0.88), 0.05, 0.16, {"side": "scrubs", "top": "white"}, segments=8)
    p.collider((1.0, 0.55, 0.95), (0, 0, 0.475))
    return p


def exam_couch():
    """Examination couch with a paper sheet, 1.9 long along Y with its head at -Y, 0.7 wide."""
    p = Prop("exam_couch")
    p.box((0.6, 1.6, 0.5), (0, 0, 0.27), {"side": "crust", "top": "crust", "front": "crust", "back": "crust"})
    for sx in (-1, 1):
        for y in (-0.4, 0.4):
            p.box((0.02, 0.68, 0.36), (sx * 0.305, y, 0.28), "crust_dark")
    p.box((0.68, 1.3, 0.12), (0, 0.27, 0.6), {"top": "navy", "side": "charcoal"}, bevel=0.03)
    p.box((0.68, 0.68, 0.12), (0, -0.62, 0.72), {"top": "navy", "side": "charcoal"}, bevel=0.03, rot=(-24, 0, 0))
    p.box((0.42, 1.28, 0.012), (0, 0.27, 0.668), "white")
    p.box((0.42, 0.66, 0.012), (0, -0.592, 0.785), "white", rot=(-24, 0, 0))
    p.collider((0.7, 1.9, 0.85), (0, 0, 0.425))
    return p


def dentist_chair():
    """Dentist's chair with its lamp and drill, 1.3 x 2.0 with the head at -Y, 1.9 tall."""
    p = Prop("dentist_chair")
    p.cylinder((0, 0, 0), 0.36, 0.07, "chrome_dark", segments=12)
    p.cylinder((0, 0, 0.07), 0.13, 0.34, "chrome", segments=10)
    pad = {"top": "scrubs", "side": "teal", "front": "scrubs", "back": "teal", "bottom": "scrubs_dark"}
    p.box((0.56, 0.62, 0.13), (0, 0.05, 0.5), pad, bevel=0.04)
    p.box((0.54, 0.78, 0.12), (0, -0.5, 0.72), pad, bevel=0.04, rot=(-32, 0, 0))
    p.box((0.3, 0.26, 0.11), (0, -0.92, 0.99), pad, bevel=0.03, rot=(-32, 0, 0))
    p.box((0.46, 0.62, 0.11), (0, 0.6, 0.4), pad, bevel=0.04, rot=(-22, 0, 0))
    for sx in (-1, 1):
        p.box((0.08, 0.42, 0.06), (sx * 0.34, -0.12, 0.72), "charcoal")
        p.box((0.05, 0.05, 0.2), (sx * 0.33, 0.02, 0.6), "chrome")
    p.cylinder((-0.62, -0.3, 0), 0.04, 1.65, "chrome_light", segments=6)
    limb(p, (-0.62, -0.3, 1.65), (-0.12, -0.55, 1.78), (0.05, 0.05), "chrome_light")
    p.cylinder((-0.06, -0.58, 1.66), 0.2, 0.1, {"side": "white", "top": "white", "bottom": glow("cream")}, radius_top=0.12, segments=10)
    p.cylinder((0.6, -0.2, 0), 0.05, 0.86, "chrome", segments=6)
    p.box((0.4, 0.3, 0.05), (0.56, -0.16, 0.88), STEEL)
    for i in range(3):
        p.cylinder((0.44 + i * 0.11, -0.14, 0.9), 0.02, 0.14, ("red", "chrome_dark", "blue")[i], segments=6)
    p.collider((1.3, 1.9, 0.95), (0, -0.1, 0.475))
    return p


def giant_tooth():
    """A big model tooth with a toothbrush, 0.9 x 0.7, 1.6 tall."""
    p = Prop("giant_tooth")
    p.box((0.86, 0.66, 0.2), (0, 0, 0.1), {"top": "teal", "side": "scrubs_dark"})
    m = {"top": "white", "side": "chrome_light", "front": "white", "back": "chrome_light", "bottom": "chrome"}
    p.box((0.62, 0.46, 0.5), (0, 0, 0.88), m, bevel=0.1)
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.05, 0.72), (sx * 0.3, 0.74), (sx * 0.26, 0.24), (sx * 0.16, 0.2)], -0.18, 0.18, m)
        blob(p, (sx * 0.17, 0, 1.14), 0.14, m, (1, 1.2, 0.7))
        p.box((0.05, 0.012, 0.07), (sx * 0.12, 0.236, 0.96), "black")
    for a, b in (((-0.1, 0.83), (0, 0.79)), ((0, 0.79), (0.1, 0.83))):
        bar(p, a[0], a[1], b[0], b[1], 0.23, 0.242, "red", 0.025)
    limb(p, (0.44, 0.1, 0.2), (0.38, 0.1, 1.42), (0.07, 0.05), "red", 0.015)
    p.box((0.09, 0.14, 0.22), (0.37, 0.17, 1.4), {"side": "sky", "front": "white", "top": "sky"})
    p.collider((0.94, 0.72, 1.3), (0, 0, 0.65))
    return p


def xray_machine():
    """X-ray machine over a table, 2.3 x 1.2, 2.0 tall."""
    p = Prop("xray_machine")
    p.box((2.0, 0.7, 0.14), (0, 0.1, 0.72), {"top": "charcoal", "side": "chrome_light", "front": "white"}, bevel=0.03)
    p.box((0.5, 0.5, 0.65), (0, 0.1, 0.325), {"side": "chrome", "front": "chrome_light", "top": "chrome"})
    p.box((0.4, 0.24, 1.9), (0.55, -0.44, 0.95), {"side": "chrome_light", "front": "white", "top": "white", "back": "chrome"}, bevel=0.02)
    p.box((0.24, 0.6, 0.2), (0.55, -0.1, 1.72), WHITE, bevel=0.02)
    p.box((0.34, 0.34, 0.34), (0.55, 0.14, 1.58), {"side": "teal", "front": "scrubs", "top": "scrubs"}, bevel=0.04)
    p.cylinder((0.55, 0.14, 1.32), 0.13, 0.1, {"side": "charcoal", "top": "black", "bottom": glow("mint")}, radius_top=0.08, segments=10)
    p.box((0.62, 0.05, 0.5), (-0.6, -0.42, 1.4), "black")
    p.box((0.54, 0.02, 0.42), (-0.6, -0.39, 1.4), glow("teal_dark"))
    for i in range(4):
        p.box((0.36 - 0.05 * abs(i - 1), 0.01, 0.03), (-0.6, -0.375, 1.54 - i * 0.085), glow("mint"))
    p.box((0.035, 0.012, 0.36), (-0.6, -0.37, 1.4), glow("white"))
    p.box((0.05, 0.05, 1.2), (-0.6, -0.46, 0.6), "chrome")
    p.collider((2.05, 1.1, 1.3), (0, -0.05, 0.65))
    return p


def skeleton_model():
    """The anatomy skeleton on its stand, 0.6 x 0.5, 1.9 tall."""
    p = Prop("skeleton_model")
    p.cylinder((0, -0.05, 0), 0.26, 0.05, "charcoal", segments=10)
    p.cylinder((0, -0.12, 0.05), 0.02, 1.75, "chrome_dark", segments=6)
    p.box((0.2, 0.2, 0.22), (0, 0.02, 1.68), BONE, bevel=0.05)
    p.box((0.14, 0.14, 0.08), (0, 0.05, 1.55), BONE)
    for sx in (-1, 1):
        p.box((0.055, 0.02, 0.06), (sx * 0.05, 0.122, 1.68), "black")
        limb(p, (sx * 0.05, 0, 1.42), (sx * 0.22, 0, 1.44), (0.03, 0.03), BONE)
        limb(p, (sx * 0.22, 0, 1.44), (sx * 0.26, 0, 1.12), (0.04, 0.04), BONE)
        limb(p, (sx * 0.26, 0, 1.12), (sx * 0.25, 0.08, 0.82), (0.035, 0.035), BONE)
        p.box((0.05, 0.04, 0.1), (sx * 0.25, 0.09, 0.77), BONE)
        limb(p, (sx * 0.1, 0, 0.92), (sx * 0.11, 0.03, 0.52), (0.05, 0.05), BONE)
        limb(p, (sx * 0.11, 0.03, 0.52), (sx * 0.1, 0, 0.14), (0.04, 0.04), BONE)
        p.box((0.06, 0.17, 0.05), (sx * 0.1, 0.05, 0.1), BONE)
    p.box((0.05, 0.05, 0.62), (0, -0.02, 1.2), BONE)
    for i in range(5):
        p.box((0.3 - 0.02 * i, 0.16, 0.03), (0, 0.02, 1.38 - i * 0.07), BONE)
    p.box((0.26, 0.14, 0.12), (0, 0, 0.94), BONE, bevel=0.03)
    p.collider((0.56, 0.46, 1.8), (0, 0, 0.9))
    return p


def laundry_cart():
    """A canvas laundry cart, 1.3 x 0.8, 1.2 tall, piled high."""
    p = Prop("laundry_cart")
    for sx in (-1, 1):
        for sy in (-1, 1):
            blob(p, (sx * 0.52, sy * 0.28, 0.07), 0.07, "black")
    p.box((1.22, 0.7, 0.06), (0, 0, 0.17), "chrome_dark")
    p.box((1.24, 0.72, 0.66), (0, 0, 0.53), {"side": "blue", "front": "denim", "back": "denim", "top": "navy"}, bevel=0.03)
    p.box((1.3, 0.78, 0.06), (0, 0, 0.88), "chrome_light")
    rng = random.Random(8)
    for i in range(9):
        blob(p, (rng.uniform(-0.42, 0.42), rng.uniform(-0.2, 0.2), 0.92 + 0.05 * (i % 3)), 0.19,
             ("white", "chrome_light", "scrubs", "pink")[i % 4], (1.1, 0.9, 0.7))
    p.collider((1.3, 0.78, 1.1), (0, 0, 0.55))
    return p


def toy_blocks():
    """A stack of alphabet blocks, 1.0 x 0.7, 1.1 tall."""
    p = Prop("toy_blocks")
    for x, y, z, s, c, d, turn in ((-0.26, 0, 0.23, 0.46, "red", "red_dark", 6), (0.27, 0.03, 0.23, 0.46, "blue", "navy", -8),
                                   (0.0, 0.01, 0.69, 0.44, "mustard", "gold", 14)):
        p.box((s, s, s), (x, y, z), {"top": c, "side": d, "front": c, "back": c}, bevel=0.02, rot_z=turn)
        p.box((s * 0.6, s + 0.012, s * 0.6), (x, y, z), "white", rot_z=turn)
    p.collider((1.04, 0.6, 0.9), (0, 0, 0.45))
    return p


def eye_chart():
    """Eye test chart for a wall, 0.7 x 1.1. No collider."""
    p = Prop("eye_chart")
    p.box((0.7, 0.04, 1.1), (0, 0.022, 0.55), "charcoal")
    p.box((0.62, 0.02, 1.02), (0, 0.036, 0.55), glow("white"))
    for i, (word, h) in enumerate((("E", 0.2), ("TO", 0.14), ("LPD", 0.1), ("PEC", 0.07))):
        ext.text(p, word, 0, (0.8, 0.58, 0.4, 0.25)[i], h, h * 1.4, 0.046, 0.052, "black", h * 0.16)
    p.mirror_x()
    return p


def _rail(name, light, shade, dress):
    """A clothes rail against a wall, 1.6 wide, with three uniforms on it. The wall's face is
    at y = 0.13."""
    p = Prop(name)
    for sx in (-1, 1):
        p.box((0.04, 0.04, 1.55), (sx * 0.72, 0.4, 0.8), "chrome")
        p.box((0.06, 0.46, 0.05), (sx * 0.72, 0.4, 0.05), "chrome_dark")
    p.box((1.5, 0.05, 0.05), (0, 0.4, 1.56), "chrome_light")
    for i in range(3):
        dress(p, (i - 1) * 0.44, light, shade)
    return p


def _hanging(p, x, light, shade, hem, sleeve):
    """A garment on a hanger, its front to +Y."""
    c = {"front": light, "back": shade, "side": shade, "top": light, "bottom": shade}
    p.prism_xz([(x - 0.15, hem), (x + 0.15, hem), (x + 0.17, 1.36), (x + 0.05, 1.45), (x - 0.05, 1.45), (x - 0.17, 1.36)], 0.33, 0.47, c)
    for sx in (-1, 1):
        limb(p, (x + sx * 0.15, 0.4, 1.36), (x + sx * 0.2, 0.42, 1.36 - sleeve), (0.08, 0.11), c)
    p.box((0.02, 0.02, 0.12), (x, 0.4, 1.5), "chrome_dark")


def rail_coat():
    """Three white coats on a rail."""
    def dress(p, x, light, shade):
        _hanging(p, x, light, shade, 0.5, 0.5)
        p.prism_xz([(x - 0.06, 1.44), (x + 0.06, 1.44), (x, 1.14)], 0.471, 0.478, "sky")
        p.box((0.012, 0.01, 0.6), (x, 0.474, 0.82), "chrome")
        p.box((0.09, 0.012, 0.09), (x - 0.09, 0.473, 0.8), "chrome")
        p.box((0.02, 0.02, 0.07), (x + 0.09, 0.475, 1.18), "blue")
    return _rail("rail_coat", "white", "chrome_light", dress)


def rail_scrubs():
    """Three sets of mint scrubs on a rail, with caps."""
    def dress(p, x, light, shade):
        _hanging(p, x, light, shade, 0.86, 0.24)
        p.box((0.24, 0.1, 0.36), (x, 0.4, 0.68), {"side": shade, "front": shade, "back": shade, "bottom": shade})
        p.prism_xz([(x - 0.06, 1.44), (x + 0.06, 1.44), (x, 1.28)], 0.471, 0.478, "skin_shadow")
        p.box((0.1, 0.012, 0.09), (x + 0.07, 0.473, 1.16), shade)
        blob(p, (x, 0.4, 1.66), 0.1, light, (1.1, 1.1, 0.6))
    return _rail("rail_scrubs", "scrubs", "teal", dress)


def rail_porter():
    """Three porter's jackets on a rail, with caps."""
    def dress(p, x, light, shade):
        _hanging(p, x, light, shade, 0.72, 0.44)
        p.box((0.31, 0.146, 0.05), (x, 0.4, 0.98), "gold")
        p.box((0.012, 0.01, 0.42), (x, 0.476, 1.18), "gold")
        p.box((0.12, 0.012, 0.05), (x + 0.08, 0.474, 1.24), "white")
        p.cylinder((x, 0.4, 1.6), 0.12, 0.09, {"side": light, "top": light}, segments=10)
    return _rail("rail_porter", "wine", "maroon", dress)


def ambulance():
    """Ambulance with its lights on, 2.1 wide, 4.6 long, nose +Y, 2.2 tall."""
    p = Prop("ambulance")
    p.box((1.94, 4.5, 0.16), (0, 0, 0.42), "charcoal")
    ext._wheels(p, 0.96, (1.4, -1.35), 0.36, 0.24, False)
    body = {"top": "white", "side": "white", "front": "white", "back": "white", "bottom": "chrome"}
    p.box((2.0, 3.0, 1.5), (0, -0.74, 1.22), body, bevel=0.05)
    p.prism([(0.72, 0.5), (2.2, 0.5), (2.22, 1.0), (1.72, 1.12), (1.2, 1.78), (0.72, 1.8)], "yz", -0.95, 0.95, body)
    p.prism([(1.76, 1.13), (1.26, 1.74), (1.21, 1.74), (1.71, 1.13)], "yz", -0.8, 0.8, "navy")
    for sx in (-1, 1):
        p.box((0.02, 2.98, 0.2), (sx * 1.0, -0.74, 1.0), "red")
        p.prism([(0.86, 1.14), (1.6, 1.14), (1.18, 1.66), (0.86, 1.66)], "yz", *sorted((sx * 0.94, sx * 0.962)), "navy")
        p.box((0.02, 0.52, 0.17), (sx * 1.008, -0.74, 1.5), "red")
        p.box((0.022, 0.17, 0.52), (sx * 1.0085, -0.74, 1.5), "red")
        p.cylinder((sx * 0.68, 2.16, 0.76), 0.12, 0.07, glow("cream"), segments=10, rot=(-90, 0, 0))
        p.box((0.42, 0.22, 0.12), (sx * 0.42, 0.98, 1.86), glow("blue"))
        p.box((0.9, 0.02, 1.2), (sx * 0.47, -2.245, 1.2), "chrome_light")
        p.box((0.36, 0.02, 0.36), (sx * 0.47, -2.255, 1.5), "navy")
        p.box((0.2, 0.05, 0.12), (sx * 0.85, -2.24, 0.62), glow("red"))
    p.box((0.9, 0.06, 0.22), (0, 2.2, 0.72), "charcoal")
    p.box((1.98, 0.16, 0.18), (0, 2.26, 0.46), STEEL, bevel=0.03)
    p.box((1.98, 0.16, 0.18), (0, -2.26, 0.46), STEEL, bevel=0.03)
    p.collider((2.06, 4.7, 1.6), (0, 0, 0.8))
    return p


def facade_toys():
    return ext._facade("facade_toys", "TOYS", "pink", pitch=0.42)


def facade_art():
    return ext._facade("facade_art", "ART", "white", pitch=0.46)


def facade_ships():
    return ext._facade("facade_ships", "SHIPS", "neon_blue", pitch=0.37)


def facade_dinos():
    return ext._facade("facade_dinos", "DINOS", "leaf_light", pitch=0.37)


def facade_museum():
    return ext._facade("facade_museum", "MUSEUM", "white", pitch=0.32)


def facade_doctor():
    return ext._facade("facade_doctor", "DOCTOR", "white", pitch=0.32)


def facade_dentist():
    return ext._facade("facade_dentist", "DENTIST", "mint", pitch=0.27, height=0.36)


def facade_kids():
    return ext._facade("facade_kids", "WARD 9", "pink", pitch=0.32)


def facade_ae():
    return ext._facade("facade_ae", "A+E", "red", pitch=0.48, height=0.46)


def facade_hospital():
    return ext._facade("facade_hospital", "HOSPITAL", "white", pitch=0.24, height=0.34)


ext.FONT["9"] = [(-1, 2, 1, 2), (1, 0, 1, 2), (-1, 1, 1, 1), (-1, 1, -1, 2), (-1, 0, 1, 0)]

MUSEUM = {f.__name__: f for f in (
    vase_case, coin_case, fossil_case, teddy, rocking_horse, dolls_house, train_table, robot_toy, painting_sea,
    painting_portrait, painting_modern, statue_bust, statue_modern, statue_venus, ship_model, sailing_ship, anchor,
    diving_suit, cannon, lighthouse_lamp, ships_wheel, t_rex, diplodocus, triceratops_skull, dino_egg_nest, sarcophagus,
    stone_head, globe, ticket_desk, gift_shelf, crate, crate_tall, info_stand, facade_toys, facade_art, facade_ships,
    facade_dinos, facade_museum,
)}
HOSPITAL = {f.__name__: f for f in (
    hospital_bed, hospital_bed_patient, hospital_bed_granny, childs_bed, bedside_cabinet, privacy_screen, wheelchair,
    drip_stand, heart_monitor, waiting_chairs, nurse_station, medicine_cabinet, supply_trolley, exam_couch,
    dentist_chair, giant_tooth, xray_machine, skeleton_model, laundry_cart, toy_blocks, eye_chart, rail_coat,
    rail_scrubs, rail_porter, ambulance, facade_doctor, facade_dentist, facade_kids, facade_ae, facade_hospital,
)}
## Models that hand-written scenes use, so they don't need a scene in scenes/props.
NO_SCENE = {"rail_coat", "rail_scrubs", "rail_porter"}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    sets = {"museum": MUSEUM, "hospital": HOSPITAL}
    known = {*MUSEUM, *HOSPITAL, *sets, "fuse_box"}
    unknown = [n for n in argv if n not in known]
    if unknown:
        raise SystemExit(f"Unknown props {unknown}. Known: {', '.join(sorted(known))}")
    write_scene = kit.write_wrapper_scene
    kit.write_wrapper_scene = lambda name, folder: None if name in NO_SCENE else write_scene(name, folder)
    for folder, props in sets.items():
        os.makedirs(os.path.join(kit.ROOT, "assets", "props", folder), exist_ok=True)
        for name, make in props.items():
            if not argv or name in argv or folder in argv:
                kit.export(make(), folder)
    if not argv or "fuse_box" in argv or "museum" in argv:
        chars.export_rig(os.path.join(kit.ROOT, "assets", "props", "museum", "fuse_box.glb"), draw_fuse_box, FUSE_PARTS)


if __name__ == "__main__":
    main()
