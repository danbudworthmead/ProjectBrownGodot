"""Build the office and building site props, with the kit from build_diner_props.py.

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_theme_props.py                 # everything
    ... --python tools/blender/build_theme_props.py -- desk site    # some, or a whole set

Writes assets/props/office/*.glb and assets/props/site/*.glb, their import settings, and
missing scenes in scenes/props/<set>/. The conventions are the diner props' (Z up, front +Y,
origin at the middle of the base, palette colours only). Wall props have their back at y = 0.

Heights matter to the security cameras, which look at 1.2 m (SecurityCamera.SIGHT_HEIGHT):
anything meant as cover from them is 1.4 m or more, and desks are 0.75 m.

A few models are used by hand-written scenes in scenes/interactables and scenes/structures
instead of getting a scene of their own: see NO_SCENE.
See docs/art/office_and_site_props.md.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_diner_props as kit  # noqa: E402
import build_exterior_props as ext  # noqa: E402  (adds its colours to the palette names)
import build_characters as chars  # noqa: E402

Prop, glow = kit.Prop, kit.glow
bar, axle, blob = ext.bar, ext.axle, ext.blob

ext.FONT.update({
    "F": [(-1, 0, -1, 2), (-1, 2, 1, 2), (-1, 1, .6, 1)],
    "V": [(-1, 2, 0, 0), (1, 2, 0, 0)],
    "W": [(-1, 2, -.5, 0), (-.5, 0, 0, 1.4), (0, 1.4, .5, 0), (.5, 0, 1, 2)],
})

STEEL = {"top": "chrome_light", "side": "chrome", "bottom": "chrome_dark"}
DARK = {"top": "charcoal", "side": "black", "bottom": "black"}
DESKTOP = {"top": "chrome_light", "side": "chrome", "bottom": "chrome_dark"}
FABRIC = {"top": "denim", "side": "navy", "front": "denim", "back": "denim", "bottom": "navy"}
YELLOW = {"top": "mustard", "side": "gold", "front": "mustard", "back": "mustard", "bottom": "crust_dark"}
WOODEN = {"top": "crust", "side": "crust_dark", "bottom": "wood"}
CONCRETE = {"top": "chrome", "side": "stone_dark", "bottom": "charcoal"}
RUST = {"top": "orange", "side": "red", "bottom": "red_deep"}


# ---------------------------------------------------------------------------
# Offices
# ---------------------------------------------------------------------------

def _monitor(p, x, y, z, w=0.5, facing=-1, screen="sky"):
    """A screen on a stand, showing `screen`. facing -1 is towards whoever sits at the desk."""
    p.box((0.2, 0.14, 0.02), (x, y, z + 0.01), "charcoal")
    p.box((0.05, 0.04, 0.14), (x, y, z + 0.09), "charcoal")
    p.box((w, 0.05, 0.34), (x, y, z + 0.31), DARK)
    p.box((w - 0.05, 0.01, 0.28), (x, y + facing * 0.028, z + 0.315), glow(screen))
    for i, line in enumerate((0.3, 0.2, 0.26)):
        p.box((w * line, 0.01, 0.02), (x - w * 0.1, y + facing * 0.031, z + 0.38 - i * 0.055), glow("white"))


def desk():
    """Office desk, 1.6 x 0.75, 0.75 tall, for someone sitting on its -Y side."""
    p = Prop("desk")
    p.box((1.6, 0.75, 0.04), (0, 0, 0.73), DESKTOP)
    p.box((0.42, 0.6, 0.69), (0.56, 0, 0.355), {"top": "chrome", "side": "chrome", "back": "chrome_light"})
    for i in range(3):
        p.box((0.36, 0.02, 0.19), (0.56, -0.305, 0.14 + i * 0.215), "white")
        p.box((0.12, 0.03, 0.02), (0.56, -0.315, 0.19 + i * 0.215), "chrome_dark")
    p.box((0.05, 0.6, 0.71), (-0.76, 0, 0.355), "chrome")
    p.box((1.06, 0.03, 0.4), (-0.2, 0.28, 0.5), "chrome")
    _monitor(p, 0, 0.2, 0.75)
    p.box((0.44, 0.15, 0.02), (0, -0.16, 0.76), DARK)
    p.box((0.4, 0.11, 0.008), (0, -0.16, 0.774), "chrome_dark")
    p.box((0.06, 0.1, 0.02), (0.32, -0.16, 0.76), "charcoal")
    p.box((0.24, 0.32, 0.03), (0.6, 0.12, 0.765), {"top": "white", "side": "chrome_light"}, rot_z=8)
    p.box((0.22, 0.3, 0.03), (0.6, 0.12, 0.795), {"top": "mustard", "side": "gold"}, rot_z=-5)
    p.cylinder((-0.55, 0.1, 0.75), 0.045, 0.1, {"side": "red", "top": "coffee"}, segments=8)
    p.box((0.16, 0.16, 0.04), (-0.55, -0.14, 0.77), {"top": "pink", "side": "neon_pink"}, rot_z=12)
    p.collider((1.6, 0.75, 0.75), (0, 0, 0.375))
    return p


def desk_boss():
    """Executive desk in dark wood, 2.1 x 0.95, with a green lamp. The boss sits on its -Y side."""
    p = Prop("desk_boss")
    wood = {"top": "crust_dark", "side": "wood", "bottom": "red_deep"}
    p.box((2.1, 0.95, 0.06), (0, 0, 0.75), wood, bevel=0.015)
    for sx in (-1, 1):
        p.box((0.5, 0.8, 0.72), (sx * 0.75, 0, 0.36), "wood")
        for i in range(3):
            p.box((0.42, 0.02, 0.19), (sx * 0.75, -0.405, 0.15 + i * 0.22), "crust_dark")
            p.box((0.1, 0.03, 0.025), (sx * 0.75, -0.415, 0.15 + i * 0.22), "gold")
    p.box((1.0, 0.04, 0.6), (0, 0.33, 0.4), "wood")
    p.box((1.7, 0.02, 0.36), (0, 0.41, 0.4), "crust_dark")
    p.box((0.8, 0.5, 0.012), (0, -0.12, 0.786), {"top": "leaf_dark", "side": "leaf_dark"})
    _monitor(p, -0.55, 0.12, 0.78, 0.46)
    p.cylinder((0.7, 0.18, 0.78), 0.09, 0.02, "gold", segments=8)
    p.cylinder((0.7, 0.18, 0.8), 0.015, 0.26, "gold", segments=6)
    p.box((0.36, 0.16, 0.1), (0.7, 0.14, 1.09), {"top": "leaf", "side": "leaf", "bottom": glow("cream")}, bevel=0.03)
    p.box((0.4, 0.1, 0.08), (0.1, 0.36, 0.82), {"side": "gold", "top": "gold", "front": "mustard"})
    p.collider((2.1, 0.95, 0.78), (0, 0, 0.39))
    return p


def office_chair():
    """Swivel chair facing +Y, its seat 0.5 up."""
    p = Prop("office_chair")
    for i in range(5):
        a = math.radians(72 * i + 18)
        p.box((0.28, 0.05, 0.04), (0.14 * math.cos(a), 0.14 * math.sin(a), 0.07), "charcoal", rot_z=72 * i + 18)
        blob(p, (0.27 * math.cos(a), 0.27 * math.sin(a), 0.035), 0.035, "black")
    p.cylinder((0, 0, 0.08), 0.03, 0.34, "chrome_dark", segments=6)
    p.box((0.48, 0.46, 0.08), (0, 0, 0.45), FABRIC, bevel=0.025)
    p.box((0.05, 0.05, 0.3), (0, -0.25, 0.58), "charcoal")
    p.box((0.44, 0.07, 0.42), (0, -0.25, 0.83), FABRIC, bevel=0.025)
    p.collider((0.5, 0.5, 0.95), (0, -0.02, 0.475))
    return p


def _partition(name, w):
    p = Prop(name)
    p.box((w, 0.07, 1.26), (0, 0, 0.75), FABRIC)
    p.box((w + 0.004, 0.084, 0.05), (0, 0, 1.4), {"top": "chrome_light", "side": "chrome"})
    p.box((w + 0.004, 0.084, 0.1), (0, 0, 0.07), "chrome_dark")
    for sx in (-1, 1):
        p.box((0.05, 0.094, 1.4), (sx * (w / 2 - 0.012), 0, 0.72), {"top": "white", "side": "chrome"})
        p.cylinder((sx * (w / 2 - 0.05), 0, 0), 0.055, 0.03, "black", segments=6)
    rng = random.Random(name)
    for i in range(int(w * 2)):          # notes and photos pinned to both sides
        for sy in (-1, 1):
            c = ("mustard", "white", "pink", "leaf_pale")[rng.randrange(4)]
            p.box((0.13, 0.006, 0.13), (rng.uniform(-w / 2 + 0.2, w / 2 - 0.2), sy * 0.039, rng.uniform(0.95, 1.2)),
                  c, rot=(0, rng.uniform(-9, 9), 0))
    p.collider((w, 0.1, 1.42), (0, 0, 0.71))
    return p


def partition():
    """Cubicle wall, 2.0 long and 1.42 tall. Hides you from cameras and guards."""
    return _partition("partition", 2.0)


def partition_short():
    """Cubicle wall, 1.0 long."""
    return _partition("partition_short", 1.0)


def filing_cabinet():
    """Three filing cabinets side by side, 1.5 x 0.6, 1.45 tall. Drawers face +Y."""
    p = Prop("filing_cabinet")
    for i in range(3):
        x = (i - 1) * 0.5
        c = ("chrome", "leaf_dark", "chrome")[i]
        p.box((0.49, 0.58, 1.43), (x, 0, 0.725), {"top": "chrome_light", "side": c, "front": c, "back": c})
        for j in range(4):
            p.box((0.43, 0.02, 0.31), (x, 0.295, 0.19 + j * 0.345), "chrome_light" if i != 1 else "leaf")
            p.box((0.14, 0.03, 0.025), (x, 0.31, 0.25 + j * 0.345), "chrome_dark")
    p.box((0.36, 0.4, 0.2), (-0.5, 0, 1.54), {"top": "crust", "side": "crust_dark"}, rot_z=6)
    p.collider((1.5, 0.6, 1.45), (0, 0, 0.725))
    return p


def bookshelf():
    """Full bookshelf, 2.0 x 0.42, 1.9 tall, books on both sides so it can stand in a room."""
    p = Prop("bookshelf")
    p.box((1.92, 0.02, 1.86), (0, 0, 0.95), "wood")
    for sx in (-1, 1):
        p.box((0.05, 0.42, 1.9), (sx * 0.975, 0, 0.95), WOODEN)
    p.box((1.904, 0.414, 0.05), (0, 0, 1.87), WOODEN)
    rng = random.Random(4)
    for level in range(4):
        z = 0.06 + level * 0.45
        p.box((1.896, 0.41, 0.05), (0, 0, z), WOODEN)
        for sy in (-1, 1):
            x = -0.92
            while x < 0.84:
                w, h = rng.uniform(0.05, 0.1), rng.uniform(0.26, 0.36)
                c = ("red_dark", "navy", "leaf_dark", "crust", "maroon", "teal_dark", "cream")[rng.randrange(7)]
                if rng.random() < 0.9:
                    p.box((w - 0.008, 0.15, h), (x + w / 2, sy * 0.1, z + 0.026 + h / 2), c)
                x += w
    p.collider((2.0, 0.42, 1.9), (0, 0, 0.95))
    return p


def server_rack():
    """Server cabinet, 0.8 x 0.9, 1.9 tall, its lights on +Y."""
    p = Prop("server_rack")
    p.box((0.8, 0.88, 1.9), (0, 0, 0.95), {"top": "iron_light", "side": "iron", "front": "black", "back": "iron"})
    rng = random.Random(9)
    for i in range(9):
        z = 0.18 + i * 0.19
        p.box((0.68, 0.02, 0.15), (0, 0.445, z), "charcoal")
        for j in range(6):
            c = ("neon_blue", "leaf_light", "leaf_light", "mint", "orange")[rng.randrange(5)]
            p.box((0.035, 0.012, 0.035), (-0.26 + j * 0.075, 0.458, z + 0.02), glow(c))
        p.box((0.16, 0.012, 0.05), (0.23, 0.458, z), "chrome_dark")
    for i in range(3):          # vents on top
        p.box((0.5, 0.08, 0.02), (0, -0.2 + i * 0.2, 1.91), "black")
    p.collider((0.8, 0.9, 1.9), (0, 0, 0.95))
    return p


def photocopier():
    """Photocopier, 1.1 x 0.7, 1.05 tall, front +Y, with a tray of paper out of one side."""
    p = Prop("photocopier")
    p.box((0.9, 0.66, 0.8), (0, 0, 0.42), {"top": "chrome_light", "side": "chrome", "front": "chrome_light"}, bevel=0.02)
    for i in range(3):
        p.box((0.78, 0.02, 0.17), (0, 0.335, 0.17 + i * 0.2), "chrome")
        p.box((0.2, 0.03, 0.025), (0, 0.345, 0.22 + i * 0.2), "chrome_dark")
    p.box((0.86, 0.58, 0.1), (0, -0.03, 0.9), {"top": "chrome_dark", "side": "charcoal"}, bevel=0.02)
    p.box((0.62, 0.42, 0.06), (0.08, -0.04, 0.975), {"top": "white", "side": "chrome_light"})
    p.box((0.24, 0.1, 0.05), (-0.28, 0.29, 0.87), glow("mint"), rot=(-20, 0, 0))
    p.box((0.26, 0.4, 0.02), (0.56, 0, 0.62), "chrome_dark", rot=(0, -14, 0))
    p.box((0.2, 0.28, 0.02), (0.56, 0, 0.65), "white", rot=(0, -14, 0))
    p.collider((1.1, 0.7, 1.0), (0.05, 0, 0.5))
    return p


def water_cooler():
    """Water cooler, 0.4 x 0.4, 1.45 tall."""
    p = Prop("water_cooler")
    p.box((0.38, 0.38, 0.95), (0, 0, 0.475), {"top": "chrome", "side": "chrome_light", "front": "white"}, bevel=0.02)
    p.box((0.26, 0.02, 0.24), (0, 0.19, 0.7), "chrome_dark")
    for sx, c in ((-1, "red"), (1, "blue")):
        p.box((0.05, 0.06, 0.06), (sx * 0.06, 0.21, 0.76), c)
    p.cylinder((0, 0, 0.95), 0.07, 0.06, "sky", radius_top=0.16, segments=10)
    p.cylinder((0, 0, 1.01), 0.16, 0.36, {"side": "neon_blue", "top": "sky"}, segments=10)
    p.cylinder((0, 0, 1.37), 0.16, 0.06, "sky", radius_top=0.1, segments=10)
    p.collider((0.42, 0.42, 1.4), (0, 0, 0.7))
    return p


def meeting_table():
    """Boardroom table, 3.0 x 1.3 along X, 0.75 tall, set out for a meeting."""
    p = Prop("meeting_table")
    outline = [(-1.5, -0.4), (-1.25, -0.65), (1.25, -0.65), (1.5, -0.4), (1.5, 0.4), (1.25, 0.65), (-1.25, 0.65),
               (-1.5, 0.4)]
    p.prism(outline, "xy", 0.69, 0.75, {"top": "crust_dark", "side": "wood", "front": "wood", "back": "wood",
                                       "bottom": "wood"})
    for sx in (-1, 1):
        p.box((0.12, 0.7, 0.69), (sx * 0.9, 0, 0.345), "charcoal")
    rng = random.Random(2)
    for sx in (-0.95, 0, 0.95):
        for sy in (-1, 1):
            p.box((0.22, 0.3, 0.012), (sx, sy * 0.42, 0.757), "white", rot_z=rng.uniform(-10, 10))
            p.cylinder((sx + 0.2, sy * 0.36, 0.75), 0.03, 0.09, {"side": "neon_blue", "top": "white"}, segments=6)
    p.box((0.34, 0.24, 0.02), (0.3, 0, 0.76), "charcoal", rot_z=15)
    p.box((0.2, 0.2, 0.06), (-0.4, 0, 0.78), DARK, bevel=0.02)
    p.collider((3.0, 1.3, 0.75), (0, 0, 0.375))
    return p


def reception_desk():
    """Reception counter, 2.6 x 0.8, 1.1 tall. Visitors stand on its +Y side."""
    p = Prop("reception_desk")
    p.box((2.6, 0.3, 1.02), (0, 0.24, 0.51), {"side": "navy", "front": "navy", "back": "chrome", "top": "navy"})
    p.box((2.7, 0.42, 0.06), (0, 0.24, 1.05), {"top": "white", "side": "chrome_light"})
    p.box((2.5, 0.5, 0.05), (0, -0.14, 0.73), DESKTOP)
    for sx in (-1, 1):
        p.box((0.06, 0.5, 0.71), (sx * 1.24, -0.14, 0.355), "chrome")
    for i in range(6):
        p.box((0.05, 0.02, 0.9), (-1.1 + i * 0.44, 0.395, 0.5), "denim")
    p.box((0.7, 0.02, 0.24), (0, 0.41, 0.6), glow("sky"))
    _monitor(p, -0.5, -0.08, 0.755)
    p.box((0.2, 0.2, 0.07), (0.4, -0.14, 0.79), DARK, bevel=0.02)
    p.cylinder((1.0, 0.24, 1.08), 0.07, 0.12, "white", segments=8)
    for dx, c in ((-0.04, "pink"), (0.04, "neon_pink"), (0, "white")):
        blob(p, (1.0 + dx, 0.24 + dx / 2, 1.3), 0.075, c)
    p.collider((2.6, 0.8, 1.1), (0, 0, 0.55))
    return p


def sofa():
    """Two-seat sofa, 1.8 x 0.8, facing +Y."""
    p = Prop("sofa")
    p.box((1.8, 0.74, 0.26), (0, 0, 0.25), {"top": "teal_dark", "side": "teal_dark"})
    for sx in (-1, 1):
        p.box((0.2, 0.76, 0.5), (sx * 0.81, 0, 0.35), {"top": "mint_edge", "side": "teal_dark"}, bevel=0.04)
        p.box((0.68, 0.56, 0.14), (sx * 0.35, 0.07, 0.43), {"top": "mint_edge", "side": "teal_dark"}, bevel=0.04)
        for y in (-0.28, 0.28):
            p.box((0.06, 0.06, 0.12), (sx * 0.75, y, 0.06), "wood")
    p.box((1.42, 0.2, 0.46), (0, -0.28, 0.6), {"top": "mint_edge", "side": "teal_dark", "front": "mint_edge"}, bevel=0.04)
    p.box((0.32, 0.12, 0.3), (-0.45, -0.1, 0.65), {"top": "gold", "side": "mustard", "front": "mustard"}, bevel=0.04,
          rot=(12, 0, 6))
    p.collider((1.8, 0.8, 0.8), (0, 0, 0.4))
    return p


def whiteboard():
    """Whiteboard for a wall, 1.6 x 1.0, with a chart going the wrong way. No collider."""
    p = Prop("whiteboard")
    p.box((1.6, 0.03, 0.95), (0, 0.02, 0.5), "chrome")
    p.box((1.52, 0.02, 0.87), (0, 0.03, 0.5), "white")
    for (x0, z0), (x1, z1) in zip([(-0.6, 0.75), (-0.3, 0.6), (-0.1, 0.66), (0.2, 0.3)],
                                  [(-0.3, 0.6), (-0.1, 0.66), (0.2, 0.3), (0.3, 0.2)]):
        bar(p, x0, z0, x1, z1, 0.038, 0.046, "red", 0.03)
    bar(p, -0.66, 0.14, -0.66, 0.84, 0.038, 0.046, "navy", 0.02)
    bar(p, -0.66, 0.14, 0.34, 0.14, 0.038, 0.046, "navy", 0.02)
    for i in range(4):
        p.box((0.24 - 0.04 * (i % 2), 0.01, 0.025), (0.56, 0.044, 0.78 - i * 0.1), "blue")
    p.box((0.5, 0.08, 0.03), (0, 0.06, 0.02), "chrome_dark")
    p.mirror_x()
    return p


def poster():
    """Framed motivational poster for a wall, 0.7 x 0.9. No collider."""
    p = Prop("poster")
    p.box((0.7, 0.03, 0.9), (0, 0.015, 0.45), "black")
    p.box((0.58, 0.02, 0.42), (0, 0.027, 0.58), "sky")
    p.prism_xz([(-0.29, 0.38), (0.29, 0.38), (0.12, 0.62), (0.02, 0.52), (-0.12, 0.7)], 0.03, 0.042, "purple")
    p.prism_xz([(-0.165, 0.64), (-0.075, 0.64), (-0.12, 0.7)], 0.03, 0.045, "white")
    p.box((0.4, 0.01, 0.05), (0, 0.034, 0.27), "white")
    p.box((0.3, 0.01, 0.025), (0, 0.034, 0.18), "chrome")
    return p


# -- jointed office models -----------------------------------------------------

CAMERA_PARTS = {"Mount": ((0.0, 0.0, 0.0), None), "Head": ((0.0, 0.3, 1.78), None)}
DESK_PARTS = {"Body": ((0.0, 0.0, 0.0), None), "Screens": ((0.0, 0.0, 0.0), None)}


def draw_security_camera(p):
    """A white camera on a bracket, 1.8 up. Head turns about its joint and points along +Y."""
    p.part = "Mount"
    p.box((0.2, 0.05, 0.2), (0, 0.13, 1.84), "chrome")
    p.box((0.06, 0.2, 0.06), (0, 0.22, 1.87), "chrome_dark")
    p.cylinder((0, 0.3, 1.8), 0.05, 0.085, "charcoal", segments=8)
    p.part = "Head"
    p.box((0.2, 0.42, 0.18), (0, 0.42, 1.7), {"top": "white", "side": "chrome_light", "front": "charcoal", "back": "chrome"},
          bevel=0.02, rot=(-18, 0, 0))
    p.box((0.24, 0.36, 0.03), (0, 0.44, 1.8), {"top": "white", "side": "chrome"}, rot=(-18, 0, 0))
    p.cylinder((0, 0.6, 1.63), 0.065, 0.06, {"side": "black", "top": glow("sky")}, segments=10, rot=(-108, 0, 0))
    p.box((0.03, 0.03, 0.03), (0.07, 0.24, 1.86), glow("red"))
    return p


def draw_security_desk(p):
    """The security guard's console: a wall of little screens over a panel of buttons."""
    p.part = "Body"
    p.box((1.8, 0.66, 0.72), (0, 0, 0.36), {"top": "iron_light", "side": "iron"})
    p.prism([(-0.32, 0.72), (0.02, 0.72), (0.02, 0.86)], "yz", -0.88, 0.88, "iron_light")
    p.box((1.76, 0.2, 0.86), (0, 0.18, 1.14), {"top": "iron_light", "side": "iron", "back": "black"})
    rng = random.Random(3)
    for i in range(12):
        c = ("red", "mustard", "leaf_light", "white")[rng.randrange(4)]
        p.box((0.06, 0.06, 0.03), (-0.72 + i * 0.13, -0.18, 0.79), c, rot=(22, 0, 0))
    p.box((0.16, 0.12, 0.1), (0.76, -0.1, 0.85), "red")
    for i in range(3):
        for j in range(2):
            p.box((0.5, 0.02, 0.34), (-0.56 + i * 0.56, 0.075, 0.96 + j * 0.39), "charcoal")
    p.part = "Screens"
    for i in range(3):
        for j in range(2):
            x, z = -0.56 + i * 0.56, 0.96 + j * 0.39
            p.box((0.46, 0.02, 0.3), (x, 0.066, z), glow("sky"))
            p.box((0.46, 0.01, 0.1), (x, 0.052, z - 0.1), glow("blue"))
            p.box((0.05, 0.01, 0.12), (x + 0.12 * ((i + j) % 3 - 1), 0.046, z - 0.04), glow("white"))
    return p


# -- glass partitions (their glass is added in the scenes) ----------------------

def glass_frame():
    """The frame of a 2 m glass wall, 1.95 tall."""
    p = Prop("glass_frame")
    for sx in (-1, 1):
        p.box((0.06, 0.1, 1.94), (sx * 0.97, 0, 0.97), STEEL)
    p.box((1.88, 0.096, 0.08), (0, 0, 1.9), STEEL)
    p.box((1.88, 0.096, 0.11), (0, 0, 0.055), STEEL)
    p.box((1.88, 0.05, 0.06), (0, 0, 1.05), {"top": "white", "side": "chrome_light"})
    return p


def glass_frame_door():
    """The frame of a 2 m glass wall with a 1 m doorway in the middle."""
    p = Prop("glass_frame_door")
    for sx in (-1, 1):
        p.box((0.06, 0.1, 1.94), (sx * 0.97, 0, 0.97), STEEL)
        p.box((0.06, 0.1, 1.86), (sx * 0.53, 0, 0.93), STEEL)
        p.box((0.38, 0.096, 0.11), (sx * 0.75, 0, 0.055), STEEL)
        p.box((0.38, 0.05, 0.06), (sx * 0.75, 0, 1.05), {"top": "white", "side": "chrome_light"})
    p.box((1.88, 0.096, 0.08), (0, 0, 1.9), STEEL)
    return p


def facade_office():
    return ext._facade("facade_office", "OFFICE", "neon_blue", pitch=0.3)


def facade_tower():
    return ext._facade("facade_tower", "TOWER", "white", pitch=0.34)


# ---------------------------------------------------------------------------
# Building sites
# ---------------------------------------------------------------------------

def _hazard(p, x0, x1, y, z0, z1, th, step=0.25):
    """A band of yellow and black blocks across the front, from x0 to x1."""
    n = max(2, round((x1 - x0) / step))
    w = (x1 - x0) / n
    for i in range(n):
        p.box((w, th, z1 - z0), (x0 + w * (i + 0.5), y, (z0 + z1) / 2), "mustard" if i % 2 else "black")


def _hazard_ring(p, half, z0, z1):
    for sy in (-1, 1):
        _hazard(p, -half, half, sy * (half - 0.02), z0, z1, 0.04)
    n = max(2, round(half * 2 / 0.25))
    w = (half * 2 - 0.08) / n
    for sx in (-1, 1):
        for i in range(n):
            p.box((0.04, w, z1 - z0), (sx * (half - 0.02), -half + 0.04 + w * (i + 0.5), (z0 + z1) / 2),
                  "mustard" if i % 2 else "black")


def _boards(p, half, z, th=0.05, n=8):
    w = half * 2 / n
    for i in range(n):
        p.box((half * 2, w - 0.02, th), (0, -half + w * (i + 0.5), z - th / 2),
              {"top": ("crust", "tan")[i % 2], "side": "crust_dark", "bottom": "wood"})


def site_platform():
    """A 2 x 2 deck hanging from a crane's hook, its top 0.02 above its origin."""
    p = Prop("site_platform")
    _boards(p, 0.95, 0.02)
    p.box((1.88, 1.88, 0.14), (0, 0, -0.11), "charcoal")
    _hazard_ring(p, 1.0, -0.2, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cylinder((sx * 0.92, sy * 0.92, 0.0), 0.05, 0.1, "chrome", segments=6)
            chars.limb(p, (sx * 0.92, sy * 0.92, 0.08), (0, 0, 2.5), (0.025, 0.025), "chrome_dark")
    p.cylinder((0, 0, 2.44), 0.1, 0.22, {"side": "mustard", "top": "gold"}, segments=8)
    p.cylinder((0, 0, 2.66), 0.03, 0.6, "chrome_dark", segments=6)
    return p


def site_lift():
    """A lift deck, 1.9 x 1.9, on a column that rises out of the ground under it."""
    p = Prop("site_lift")
    _boards(p, 0.88, 0.02)
    _hazard_ring(p, 0.95, -0.12, 0.03)
    for i in range(14):          # a rubber bellows
        half = 0.84 if i % 2 else 0.9
        p.box((half * 2, half * 2, 0.2), (0, 0, -0.22 - i * 0.2), "charcoal" if i % 2 else "orange")
    return p


def crane_panel():
    """A concrete wall panel hanging from a crane, 4.0 wide, from 0.2 to 2.0 up."""
    p = Prop("crane_panel")
    p.box((4.0, 0.2, 1.8), (0, 0, 1.1), {"top": "chrome_light", "side": "chrome", "front": "chrome", "back": "chrome"})
    for sy in (-1, 1):
        for i in range(3):
            p.box((1.16, 0.02, 1.4), (-1.3 + i * 1.3, sy * 0.105, 1.1), "stone_dark")
    for sx in (-1, 1):
        p.cylinder((sx * 1.5, 0, 1.98), 0.06, 0.12, "orange", segments=6)
        chars.limb(p, (sx * 1.5, 0, 2.05), (0, 0, 2.75), (0.03, 0.03), "chrome_dark")
        p.box((0.3, 0.22, 0.2), (sx * 1.8, 0, 0.42), "mustard")
    p.cylinder((0, 0, 2.7), 0.1, 0.2, {"side": "mustard", "top": "gold"}, segments=8)
    return p


def scaffold_deck():
    """One 2 x 2 bay of scaffolding, its boards 2.3 up. Guards walk underneath."""
    p = Prop("scaffold_deck")
    w = 2.0 / 7
    for i in range(7):
        p.box((2.0, w - 0.02, 0.05), (0, -1.0 + w * (i + 0.5), 2.275), {"top": ("crust", "tan")[i % 2], "side": "crust_dark",
                                                                      "bottom": "wood"})
    for sx in (-1, 1):
        p.box((0.05, 1.96, 0.06), (sx * 0.9, 0, 2.21), "chrome_dark")
        for sy in (-1, 1):
            p.cylinder((sx * 0.9, sy * 0.9, 0), 0.035, 2.24, "chrome", segments=6)
            p.box((0.16, 0.16, 0.03), (sx * 0.9, sy * 0.9, 0.015), "chrome_dark")
    return p


def scaffold_rail():
    """Guard rail for one side of a scaffold bay, 2.0 long, standing on the boards."""
    p = Prop("scaffold_rail")
    for sx in (-1, 1):
        p.cylinder((sx * 0.96, 0, 0), 0.03, 0.95, "chrome", segments=6)
    for z, c in ((0.5, "chrome"), (0.92, "orange")):
        axle(p, -1.0, 1.0, 0, z, 0.028, c, segments=6)
    p.box((1.9, 0.03, 0.14), (0, 0, 0.09), "mustard")
    return p


def cement_mixer():
    """Orange cement mixer on wheels, 1.2 x 0.9, 1.5 tall."""
    p = Prop("cement_mixer")
    for sx in (-1, 1):
        axle(p, sx * 0.42 - 0.05, sx * 0.42 + 0.05, -0.25, 0.2, 0.2, "black", segments=10)
        p.box((0.06, 0.7, 0.06), (sx * 0.36, 0, 0.28), "iron")
        p.box((0.06, 0.08, 0.6), (sx * 0.36, 0, 0.6), "iron")
    p.box((0.3, 0.3, 0.3), (0.5, 0, 0.72), {"top": "mustard", "side": "gold"}, bevel=0.03)
    p.cylinder((0, 0, 0.55), 0.2, 0.25, RUST, radius_top=0.42, segments=10, rot=(-28, 0, 0))
    p.cylinder((0, 0.12, 0.77), 0.42, 0.25, RUST, segments=10, rot=(-28, 0, 0))
    p.cylinder((0, 0.24, 0.99), 0.42, 0.4, {"side": "orange", "top": "stone_dark"}, radius_top=0.24, segments=10, rot=(-28, 0, 0))
    p.collider((1.1, 0.95, 1.3), (0.05, 0.08, 0.65))
    return p


def _pallet(p, w, d):
    for y in (-d / 2 + 0.06, 0, d / 2 - 0.06):
        p.box((w - 0.02, 0.09, 0.08), (0, y, 0.04), "wood")
    p.box((w, d, 0.04), (0, 0, 0.1), {"top": "crust", "side": "crust_dark"})


def _stack(name, layers, tones):
    """A pallet of bricks or blocks, 1.3 x 0.9, laid in bond."""
    p = Prop(name)
    _pallet(p, 1.3, 0.9)
    p.box((1.18, 0.78, 0.16 * layers - 0.02), (0, 0, 0.12 + 0.08 * layers), "charcoal")
    rng = random.Random(name)
    for k in range(layers):
        z = 0.2 + k * 0.16
        for i in range(4):
            off = 0.0 if k % 2 else 0.03
            for sy in (-1, 1):
                p.box((0.28, 0.4, 0.145), (-0.46 + i * 0.307 + off - 0.015, sy * 0.21, z), tones[rng.randrange(len(tones))])
    p.collider((1.3, 0.9, 0.14 + 0.16 * layers), (0, 0, (0.14 + 0.16 * layers) / 2))
    return p


def brick_stack():
    """Pallet of red bricks, 1.1 tall."""
    return _stack("brick_stack", 6, ({"top": "crust_dark", "side": "red_deep"}, {"top": "red_deep", "side": "wood"},
                                     {"top": "crust_dark", "side": "wood"}))


def block_stack():
    """Tall pallet of concrete blocks, 1.6 tall. Hides you from guards and cameras."""
    return _stack("block_stack", 9, ({"top": "chrome_light", "side": "chrome"}, {"top": "chrome", "side": "stone_dark"},
                                     {"top": "chrome_light", "side": "stone_dark"}))


def pipe_stack():
    """Concrete drain pipes in a pyramid, 2.4 long along X, 1.3 deep, 1.1 tall."""
    p = Prop("pipe_stack")
    r = 0.3
    for y, z in ((-0.34, r), (0.34, r), (0, r + 0.53)):
        axle(p, -1.2, 1.2, y, z, r, {"top": "chrome_light", "side": "chrome", "bottom": "stone_dark"}, segments=12)
        for sx in (-1, 1):
            a, b = sorted((sx * 1.19, sx * 1.206))
            axle(p, a, b, y, z, r * 0.72, "black", segments=12)
            a, b = sorted((sx * 1.06, sx * 1.14))
            axle(p, a, b, y, z, r * 1.06, "stone_dark", segments=12)
    for sy in (-1, 1):
        p.box((2.0, 0.12, 0.12), (0, sy * 0.72, 0.06), "wood")
    p.collider((2.4, 1.36, 0.6), (0, 0, 0.3))
    p.collider((2.4, 0.66, 1.14), (0, 0, 0.57))
    return p


def beam_stack():
    """Red steel I-beams on timbers, 3.2 long along X, 0.9 deep, 0.75 tall."""
    p = Prop("beam_stack")
    for sx in (-1, 1):
        p.box((0.14, 0.95, 0.12), (sx * 1.1, 0, 0.06), "wood")
    for k, ys in enumerate(((-0.3, 0, 0.3), (-0.15, 0.15))):
        for i, y in enumerate(ys):
            z = 0.13 + k * 0.3
            shift = 0.06 * ((i + k) % 3 - 1)
            for dz in (0.02, 0.25):
                p.box((3.1, 0.24, 0.035), (shift, y, z + dz), {"top": "orange", "side": "red"})
            p.box((3.09, 0.04, 0.2), (shift, y, z + 0.135), "red_dark")
    p.collider((3.2, 0.9, 0.72), (0, 0, 0.36))
    return p


def plank_stack():
    """A pile of planks, 2.4 long along X, 0.7 deep, 0.55 tall."""
    p = Prop("plank_stack")
    rng = random.Random(8)
    for sx in (-1, 1):
        p.box((0.1, 0.7, 0.08), (sx * 0.8, 0, 0.04), "wood")
    for k in range(6):
        for i in range(3):
            p.box((2.3 + rng.uniform(-0.1, 0.1), 0.2, 0.06), (rng.uniform(-0.05, 0.05), -0.225 + i * 0.225, 0.115 + k * 0.075),
                  {"top": ("crust", "tan", "gold")[rng.randrange(3)], "side": "crust_dark"})
    p.collider((2.4, 0.7, 0.55), (0, 0, 0.275))
    return p


def cable_drum():
    """A big wooden cable drum on its side, 1.3 across, 0.9 tall."""
    p = Prop("cable_drum")
    for z in (0.0, 0.8):
        p.cylinder((0, 0, z), 0.65, 0.09, {"top": "crust", "side": "crust_dark"}, segments=14)
    p.cylinder((0, 0, 0.09), 0.42, 0.71, {"side": "orange"}, segments=12)
    for i in range(4):
        p.cylinder((0, 0, 0.16 + i * 0.16), 0.44, 0.06, "red_dark", segments=12)
    p.cylinder((0, 0, 0.89), 0.12, 0.022, "black", segments=8)
    for a in (0, 60, 120):
        p.box((1.1, 0.07, 0.014), (0, 0, 0.895), "wood", rot_z=a)
    p.collider((1.1, 1.1, 0.9), (0, 0, 0.45))
    return p


def sandbags():
    """A low wall of sandbags, 1.8 x 0.6, 0.6 tall."""
    p = Prop("sandbags")
    for k, n in enumerate((4, 3, 2)):
        for i in range(n):
            p.box((0.46, 0.5 - k * 0.05, 0.2), ((i - (n - 1) / 2) * 0.45, 0, 0.1 + k * 0.18),
                  {"top": "tan", "side": "crust_dark" if (i + k) % 2 else "bark"}, bevel=0.06)
    p.collider((1.8, 0.5, 0.55), (0, 0, 0.275))
    return p


def portaloo():
    """A portable toilet, 1.1 x 1.1, 2.1 tall, its door on +Y. What all this has been about."""
    p = Prop("portaloo")
    p.box((1.14, 1.14, 0.12), (0, 0, 0.06), "charcoal")
    p.box((1.04, 1.04, 1.84), (0, 0, 1.03), {"side": "blue", "front": "blue", "back": "blue", "top": "white"})
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.1, 0.1, 1.84), (sx * 0.5, sy * 0.5, 1.031), {"side": "sky", "top": "white"})
    p.box((0.74, 0.04, 1.6), (0, 0.53, 0.94), "sky")
    p.box((0.05, 0.05, 0.12), (0.27, 0.56, 0.95), "white")
    p.box((0.2, 0.02, 0.2), (0, 0.555, 1.45), "white")
    p.box((0.05, 0.02, 0.09), (0, 0.565, 1.43), "navy")
    blob(p, (0, 0.565, 1.51), 0.028, "navy")
    p.box((1.12, 1.12, 0.06), (0, 0, 1.97), {"top": "white", "side": "chrome_light"})
    p.box((0.8, 0.8, 0.12), (0, 0, 2.05), {"top": "white", "side": "chrome_light"}, bevel=0.05)
    p.cylinder((0.3, -0.36, 2.0), 0.05, 0.3, "chrome", segments=6)
    p.collider((1.1, 1.1, 2.1), (0, 0, 1.05))
    return p


def site_barrier():
    """Red and white barrier, 2.0 long, 1.0 tall, with a warning lamp."""
    p = Prop("site_barrier")
    for sx in (-1, 1):
        p.box((0.08, 0.5, 0.06), (sx * 0.8, 0, 0.03), "charcoal")
        p.box((0.07, 0.07, 0.95), (sx * 0.8, 0, 0.5), "chrome")
    for z in (0.45, 0.8):
        for i in range(8):
            p.box((0.25, 0.05, 0.2), (-0.875 + i * 0.25, 0.05, z), "white" if i % 2 else "red")
    p.cylinder((0.8, 0, 0.97), 0.07, 0.12, glow("orange"), segments=8)
    p.collider((2.0, 0.3, 1.0), (0, 0, 0.5))
    return p


def work_lamp():
    """Floodlights on a tripod, 0.8 across, 1.8 tall, shining along +Y."""
    p = Prop("work_lamp")
    for a in (90, 210, 330):
        x, y = 0.38 * math.cos(math.radians(a)), 0.38 * math.sin(math.radians(a))
        chars.limb(p, (x, y, 0.0), (0, 0, 0.75), (0.04, 0.04), "charcoal")
    p.cylinder((0, 0, 0.7), 0.03, 0.85, "mustard", segments=6)
    p.box((0.8, 0.05, 0.05), (0, 0, 1.55), "charcoal")
    for sx in (-1, 1):
        p.box((0.32, 0.12, 0.24), (sx * 0.23, 0.05, 1.66), YELLOW, rot=(-15, 0, 0))
        p.box((0.27, 0.03, 0.19), (sx * 0.23, 0.12, 1.645), glow("cream"), rot=(-15, 0, 0))
    p.collider((0.4, 0.4, 1.7), (0, 0, 0.85))
    return p


def tool_chest():
    """Red tool chest on castors, 1.0 x 0.5, 1.0 tall, drawers on +Y."""
    p = Prop("tool_chest")
    p.box((1.0, 0.5, 0.82), (0, 0, 0.5), {"top": "red", "side": "red_dark"})
    for i in range(4):
        p.box((0.9, 0.02, 0.15), (0, 0.255, 0.2 + i * 0.19), "red")
        p.box((0.8, 0.03, 0.02), (0, 0.265, 0.25 + i * 0.19), "chrome_light")
    for sx in (-1, 1):
        for sy in (-1, 1):
            axle(p, sx * 0.4 - 0.03, sx * 0.4 + 0.03, sy * 0.18, 0.06, 0.06, "black", segments=8)
    p.box((0.4, 0.06, 0.04), (-0.2, 0, 0.93), "chrome", rot_z=25)
    p.box((0.16, 0.12, 0.08), (0.28, 0.02, 0.95), YELLOW, rot_z=-12)
    p.collider((1.0, 0.52, 0.95), (0, 0, 0.475))
    return p


def workbench():
    """Workbench with plans, a vice and a flask, 1.9 x 0.8, 0.9 tall."""
    p = Prop("workbench")
    for i in range(4):
        p.box((1.9, 0.19, 0.07), (0, -0.3 + i * 0.2, 0.865), WOODEN)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.1, 0.1, 0.83), (sx * 0.85, sy * 0.3, 0.415), "crust_dark")
    p.box((1.7, 0.6, 0.05), (0, 0, 0.25), WOODEN)
    p.box((0.7, 0.45, 0.01), (-0.15, 0, 0.907), {"top": "sky", "side": "blue"}, rot_z=6)
    p.box((0.5, 0.02, 0.012), (-0.15, 0.06, 0.913), "white", rot_z=6)
    p.box((0.3, 0.02, 0.012), (-0.2, -0.06, 0.913), "white", rot_z=6)
    p.box((0.16, 0.2, 0.14), (0.75, 0.2, 0.97), "iron")
    p.cylinder((0.5, 0.18, 0.9), 0.05, 0.2, {"side": "leaf_dark", "top": "chrome"}, segments=8)
    p.box((0.5, 0.35, 0.2), (0.3, 0, 0.375), YELLOW)
    p.collider((1.9, 0.8, 0.9), (0, 0, 0.45))
    return p


def skip():
    """Yellow skip full of rubble, 3.0 x 1.7, 1.2 tall."""
    p = Prop("skip")
    side = [(-1.1, 0.06), (1.1, 0.06), (1.5, 1.05), (-1.5, 1.05)]
    p.prism_xz(side, -0.8, 0.8, YELLOW)
    for sy in (-1, 1):
        p.box((3.06, 0.08, 0.09), (0, sy * 0.81, 1.05), {"top": "gold", "side": "crust"})
        for x in (-0.8, 0, 0.8):
            p.box((0.08, 0.06, 0.9), (x, sy * 0.82, 0.55), "gold")
    for sx in (-1, 1):
        p.box((0.08, 1.6, 0.09), (sx * 1.5, 0, 1.052), {"top": "gold", "side": "crust"})
    rng = random.Random(5)
    for i in range(22):
        c = (CONCRETE, "crust_dark", "red_deep", "tan", "bark")[rng.randrange(5)]
        s = rng.uniform(0.2, 0.42)
        p.box((s, s * 0.8, s * 0.7), (rng.uniform(-1.2, 1.2), rng.uniform(-0.55, 0.55), rng.uniform(1.0, 1.12)), c,
              rot=(rng.uniform(0, 40), rng.uniform(0, 40), rng.uniform(0, 90)))
    p.collider((3.0, 1.7, 1.15), (0, 0, 0.575))
    return p


def _tracks(p, length, y0=0.0):
    for sx in (-1, 1):
        pts = [(-length / 2 + 0.2, 0.0), (length / 2 - 0.2, 0.0), (length / 2, 0.25), (length / 2 - 0.2, 0.52),
               (-length / 2 + 0.2, 0.52), (-length / 2, 0.25)]
        a, b = sorted((sx * 0.55, sx * 0.98))
        p.prism([(y + y0, z) for y, z in pts], "yz", a, b, DARK)
        for i in range(5):
            y = y0 - length / 2 + 0.35 + i * (length - 0.7) / 4
            a, b = sorted((sx * 0.96, sx * 0.995))
            axle(p, a, b, y, 0.26, 0.17, "stone_dark", segments=8)


def digger():
    """Yellow excavator, 2.0 wide and 4.6 long with its arm out over +Y, 2.3 tall."""
    p = Prop("digger")
    _tracks(p, 2.4, -0.8)
    p.cylinder((0, -0.8, 0.5), 0.5, 0.16, "charcoal", segments=10)
    p.box((1.7, 1.9, 0.6), (0, -1.0, 0.95), YELLOW, bevel=0.05)
    p.box((1.6, 0.6, 0.35), (0, -1.75, 1.35), YELLOW, bevel=0.05)
    p.box((0.72, 1.0, 1.05), (-0.44, -0.5, 1.72), {"side": "sky", "front": "sky", "back": "sky", "top": "gold"})
    p.box((0.8, 1.08, 0.08), (-0.44, -0.5, 2.27), YELLOW)
    for x in (-0.8, -0.08):
        for y in (-0.98, -0.02):
            p.box((0.07, 0.07, 1.05), (x, y, 1.72), "mustard")
    chars.limb(p, (0.35, -0.1, 1.2), (0.35, 1.0, 2.1), (0.26, 0.34), YELLOW)
    chars.limb(p, (0.35, 0.95, 2.15), (0.35, 1.95, 0.95), (0.22, 0.28), YELLOW)
    chars.limb(p, (0.35, 0.1, 1.1), (0.35, 0.85, 1.75), (0.1, 0.1), "chrome_light")
    p.prism([(1.6, 0.9), (2.1, 0.95), (2.25, 0.35), (1.75, 0.1), (1.6, 0.4)], "yz", 0.0, 0.7, {"side": "iron", "top": "iron_light"})
    for i in range(4):
        p.box((0.08, 0.2, 0.06), (0.08 + i * 0.18, 1.72, 0.08), "chrome", rot=(20, 0, 0))
    p.collider((2.0, 2.6, 2.0), (0, -0.8, 1.0))
    p.collider((0.7, 1.9, 1.3), (0.35, 1.3, 0.65))
    return p


def dump_truck():
    """Orange tipper lorry loaded with earth, 2.2 wide, 5.0 long, nose +Y."""
    p = Prop("dump_truck")
    ext._wheels(p, 1.12, (1.7, -0.6, -1.6), radius=0.42, width=0.32, white=False)
    p.box((1.5, 4.8, 0.2), (0, 0, 0.6), "charcoal")
    p.box((2.1, 1.3, 1.5), (0, 1.75, 1.4), {"top": "orange", "side": "red", "front": "orange", "back": "red_dark"}, bevel=0.06)
    p.box((1.8, 0.04, 0.55), (0, 2.4, 1.72), "sky")
    for sx in (-1, 1):
        p.box((0.04, 0.7, 0.5), (sx * 1.05, 1.85, 1.72), "sky")
        p.box((0.24, 0.04, 0.16), (sx * 0.75, 2.41, 0.95), glow("cream"))
    p.box((1.0, 0.04, 0.3), (0, 2.41, 1.0), "charcoal")
    p.box((2.1, 0.1, 0.2), (0, 2.42, 0.58), "chrome")
    side = [(-2.4, 0.75), (0.95, 0.75), (1.05, 1.75), (-2.5, 1.6)]
    p.prism(side, "yz", -1.08, 1.08, YELLOW)
    for sx in (-1, 1):
        for y in (-1.9, -1.0, -0.1, 0.7):
            p.box((0.06, 0.1, 0.8), (sx * 1.09, y, 1.15), "gold")
    blob(p, (0, -0.75, 1.55), 0.95, {"top": "bark", "side": "coffee"}, scale=(1, 1.55, 0.5))
    p.collider((2.2, 5.0, 1.8), (0, 0, 0.9))
    return p


def crane_mast():
    """The foot of a tower crane, 1.6 x 1.6, cut off at 3.2 so it stays out of the camera's way."""
    p = Prop("crane_mast")
    p.box((2.2, 2.2, 0.3), (0, 0, 0.15), CONCRETE)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((0.14, 0.14, 2.9), (sx * 0.6, sy * 0.6, 1.75), YELLOW)
    for k in range(3):
        z = 0.35 + k * 0.95
        for s in (-1, 1):
            p.box((1.06, 0.08, 0.08), (0, s * 0.6, z), "gold")
            p.box((0.08, 1.06, 0.08), (s * 0.6, 0, z), "gold")
            chars.limb(p, (-0.55, s * 0.6, z), (0.55, s * 0.6, z + 0.95), (0.06, 0.06), "mustard")
            chars.limb(p, (s * 0.6, -0.55, z + 0.95), (s * 0.6, 0.55, z), (0.06, 0.06), "mustard")
    p.box((0.7, 0.5, 0.9), (0, 0.95, 0.75), {"top": "chrome_light", "side": "chrome", "front": "chrome_light"})
    p.collider((1.8, 2.2, 2.6), (0, 0, 1.3))
    return p


def dirt_pile():
    """A heap of earth, 2.6 x 1.8, 0.9 tall."""
    p = Prop("dirt_pile")
    blob(p, (0, 0, 0.0), 0.9, {"top": "bark", "side": "coffee"}, scale=(1.4, 1.0, 1.0))
    blob(p, (0.55, 0.25, 0.0), 0.62, {"top": "crust_dark", "side": "wood"}, scale=(1.2, 1.0, 0.95))
    blob(p, (-0.9, -0.2, 0.0), 0.4, "coffee")
    p.collider((2.0, 1.2, 0.7), (0, 0, 0.35))
    return p


def fence_site():
    """Orange and white site hoarding, 4.0 long, 1.7 tall. Tiles along X."""
    p = Prop("fence_site")
    for i in range(4):
        p.box((0.98, 0.06, 1.48), (-1.5 + i, 0, 0.84), {"front": "orange" if i % 2 else "white", "back": "orange" if i % 2 else "white",
                                                      "top": "crust", "side": "crust_dark"})
    for z in (0.35, 1.35):
        p.box((4.0, 0.05, 0.09), (0, -0.06, z), "crust_dark")
    for x in (-1.0, 1.0):
        p.box((0.1, 0.1, 1.7), (x, -0.1, 0.85), "wood")
    p.box((0.6, 0.02, 0.42), (0.5, 0.045, 1.15), "mustard")
    p.box((0.5, 0.02, 0.08), (0.5, 0.055, 1.24), "black")
    p.box((0.36, 0.02, 0.06), (0.5, 0.055, 1.08), "black")
    p.collider((4.0, 0.2, 1.7), (0, 0, 0.85))
    return p


def site_sign():
    """Hard hat sign on a post, 0.9 wide, 1.9 tall."""
    p = Prop("site_sign")
    for sx in (-1, 1):
        p.box((0.07, 0.07, 1.9), (sx * 0.34, -0.05, 0.95), "wood")
    p.box((0.95, 0.05, 1.0), (0, 0, 1.35), {"front": "white", "back": "chrome", "side": "chrome", "top": "chrome"})
    p.box((0.93, 0.02, 0.22), (0, 0.032, 1.73), "mustard")
    p.arch_xz((0, 1.32), 0.22, 0.03, 0.045, "blue", segments=8)
    p.box((0.6, 0.02, 0.05), (0, 0.036, 1.3), "blue")
    for z, w in ((1.14, 0.6), (1.04, 0.44)):
        p.box((w, 0.02, 0.05), (0, 0.032, z), "black")
    p.box((0.28, 0.02, 0.05), (0, 0.044, 1.73), "black")
    p.collider((0.95, 0.2, 1.85), (0, 0, 0.925))
    return p


def facade_site():
    return ext._facade("facade_site", "SITE", "mustard", pitch=0.4)


OFFICE = {f.__name__: f for f in (
    desk, desk_boss, office_chair, partition, partition_short, filing_cabinet, bookshelf, server_rack, photocopier,
    water_cooler, meeting_table, reception_desk, sofa, whiteboard, poster, glass_frame, glass_frame_door,
    facade_office, facade_tower,
)}
SITE = {f.__name__: f for f in (
    site_platform, site_lift, crane_panel, scaffold_deck, scaffold_rail, cement_mixer, brick_stack, block_stack,
    pipe_stack, beam_stack, plank_stack, cable_drum, sandbags, portaloo, site_barrier, work_lamp, tool_chest,
    workbench, skip, digger, dump_truck, crane_mast, dirt_pile, fence_site, site_sign, facade_site,
)}
RIGS = {
    "security_camera": (draw_security_camera, CAMERA_PARTS),
    "security_desk": (draw_security_desk, DESK_PARTS),
}
## Models that hand-written scenes use, so they don't need a scene in scenes/props.
NO_SCENE = {"glass_frame", "glass_frame_door", "site_platform", "site_lift", "crane_panel", "scaffold_deck",
            "scaffold_rail"}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    sets = {"office": OFFICE, "site": SITE}
    known = {*OFFICE, *SITE, *RIGS, *sets}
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
    for name, (draw, parts) in RIGS.items():
        if not argv or name in argv or "office" in argv:
            chars.export_rig(os.path.join(kit.ROOT, "assets", "props", "office", name + ".glb"), draw, parts)


if __name__ == "__main__":
    main()
