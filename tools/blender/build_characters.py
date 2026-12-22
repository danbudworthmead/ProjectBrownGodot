"""Build the player model and the character design concepts in Blender from code.

Run headless from the repo root (Blender isn't on PATH):

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_characters.py                 # everything
    ... --python tools/blender/build_characters.py -- player       # just the player model
    ... --python tools/blender/build_characters.py -- waiter cook  # just the guards

"player" writes assets/characters/player/commuter.glb: the angular commuter split into
jointed parts (see PLAYER_PARTS) that scenes/characters/player/player_model.gd animates.
"waiter" and "cook" write the guards to assets/characters/guards/, jointed the same way
plus their alert marks (see guard_parts), for scenes/characters/guard/guard_model.gd.
The rest are static design concepts, one .glb each, from choosing the player's look.
They reuse the diner prop kit (build_diner_props.py): one flat Resurrect 64 colour per
face, chunky chamfered boxes, chrome faked with palette colours. Conventions:
- Blender units = game units. Z up, the character faces +Y (-Z in Godot).
- Origin between the feet. About 1.6 tall and 0.6 wide, the size of the player capsule.
- Seen from the front (+Y), +X is on the viewer's left.
- No colliders: the player keeps its CharacterBody3D capsule.

Concepts go to assets/characters/concepts/<name>.glb (+ .import), and
scenes/characters/concepts/<name>.tscn is created if it's missing.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import build_diner_props as kit  # noqa: E402
from build_diner_props import Prop, glow  # noqa: E402

OUT_DIR = os.path.join(kit.ROOT, "assets", "characters", "concepts")
SCENE_DIR = os.path.join(kit.ROOT, "scenes", "characters", "concepts")

# Extra palette names for characters (indexes into the 64x1 atlas).
kit.PAL.update({
    "maroon": 10,
    "skin_shadow": 62,
    "skin": 63,
    "blush": 61,
    "denim": 45,
    "blue": 46,
    "sky": 47,
    "teal_dark": 40,
    "alien": 31,
    "alien_dark": 30,
    "pink_dark": 59,
    "charcoal": 1,
    "navy": 44,
    "tan": 4,
    "bark": 3,
    "gold": 23,
    "olive": 25,
    "leaf_pale": 32,
    "purple": 51,
    "plum": 49,
    "pink": 57,
    "wine": 19,
    "teal": 41,
    "scrubs": 42,
    "lime_dark": 26,
    "lime": 27,
    "iron": 34,
    "iron_light": 35,
    "stone_dark": 6,
})


# ---------------------------------------------------------------------------
# Shared body parts
# ---------------------------------------------------------------------------

HEAD = (0.38, 0.34, 0.40)


def sphere(p, center, radius, col, segments=10, rings=6, scale=(1, 1, 1), rot=None):
    """Low-poly UV sphere (or ellipsoid via scale), optionally rotated about its centre."""
    before = set(p.bm.faces)
    m = Matrix.Translation(center) @ Matrix.Diagonal((*scale, 1.0))
    bmesh.ops.create_uvsphere(p.bm, u_segments=segments, v_segments=rings, radius=radius, matrix=m)
    return p._finish(before, col, rot, center)


def squash(p, faces, scale, origin):
    """Scale already-built faces about origin, e.g. to make a round cylinder oval."""
    verts = list({v for f in faces for v in f.verts})
    bmesh.ops.scale(p.bm, vec=scale, space=Matrix.Translation(-Vector(origin)), verts=verts)
    return faces


def head(p, z, size=HEAD, col="skin", ears=True):
    """Chamfered head box centred at height z. Returns the y of its front face."""
    w, d, h = size
    p.box(size, (0, 0, z), {"side": col, "front": col, "top": col, "back": col, "bottom": "skin_shadow"},
          bevel=0.05)
    if ears:
        for sx in (-1, 1):
            p.box((0.04, 0.08, 0.1), (sx * (w / 2 + 0.01), 0, z - 0.01), "skin_shadow", bevel=0.01)
    return d / 2


def eyes(p, z, y, dx=0.08, size=(0.05, 0.07), col="black", shine=False, tilt=0.0):
    """Two eye boxes on the front face. tilt slants them (degrees, outer corners up)."""
    w, h = size
    for sx in (-1, 1):
        p.box((w, 0.02, h), (sx * dx, y + 0.005, z), col, rot=(0, sx * tilt, 0))
        if shine:
            # Highlight towards the viewer's upper left (+X).
            p.box((w * 0.35, 0.02, h * 0.3), (sx * dx + w * 0.2, y + 0.012, z + h * 0.22), "white")


def mouth(p, z, y, width=0.08, col="red_deep", smile=0.0):
    """Flat mouth, or a smile/frown when smile is set (degrees for the corners)."""
    p.box((width, 0.02, 0.022), (0, y + 0.005, z), col)
    if smile:
        for sx in (-1, 1):
            p.box((0.03, 0.02, 0.022), (sx * (width / 2 + 0.01), y + 0.005, z + 0.008 * math.copysign(1, smile)),
                  col, rot=(0, -sx * smile, 0))


def nose(p, z, y):
    p.box((0.045, 0.04, 0.055), (0, y + 0.015, z), "skin_shadow", bevel=0.01)


def letter_b(p, cx, cz, y, scale, col, front=True):
    """A chunky 'B' facing +Y (front) or -Y (back). cx is in the viewer's left-to-right."""
    s = scale
    strokes = [  # (u, v, width, height), u to the viewer's right
        (-0.05, 0.0, 0.035, 0.18),
        (-0.005, 0.075, 0.09, 0.03), (-0.005, 0.0, 0.08, 0.03), (-0.005, -0.075, 0.09, 0.03),
        (0.045, 0.04, 0.03, 0.07), (0.05, -0.04, 0.03, 0.08),
    ]
    for u, v, w, h in strokes:
        x = cx + u * s
        p.box((w * s, 0.015, h * s), (-x if front else x, y, cz + v * s), col)


# ---------------------------------------------------------------------------
# Concepts. Each returns a Prop. Units: game units, Z up, front = +Y.
# ---------------------------------------------------------------------------

def commuter():
    """Everyman customer in a mustard mac and flat cap, newspaper under his arm, sweating."""
    p = Prop("commuter")
    for sx in (-1, 1):
        p.box((0.14, 0.22, 0.08), (sx * 0.09, 0.03, 0.04), "black", bevel=0.02)
        p.box((0.13, 0.15, 0.36), (sx * 0.09, 0, 0.26), "coffee")
    # Mac: flared trapezoid with the opening, belt and collar.
    coat = {"front": "mustard", "back": "mustard", "top": "mustard", "side": "crust", "bottom": "crust_dark"}
    p.prism_xz([(-0.27, 0.32), (0.27, 0.32), (0.23, 1.1), (-0.23, 1.1)], -0.15, 0.15, coat)
    p.box((0.015, 0.01, 0.62), (0, 0.153, 0.63), "crust")
    p.box((0.51, 0.31, 0.06), (0, 0, 0.74), "crust_dark")
    p.box((0.07, 0.02, 0.05), (0, 0.16, 0.74), "coffee")
    for sx in (-1, 1):
        p.box((0.15, 0.06, 0.12), (sx * 0.1, 0.11, 1.1), "crust", rot=(-20, 0, sx * 15))
        p.box((0.11, 0.13, 0.46), (sx * 0.29, 0, 0.84), coat, bevel=0.02, rot=(0, -sx * 6, 0))
        p.box((0.09, 0.1, 0.09), (sx * 0.31, 0.01, 0.57), "skin", bevel=0.02)
    # Newspaper tucked under his right arm (viewer's left).
    p.box((0.04, 0.28, 0.2), (0.37, 0.02, 0.84), {"side": "white", "top": "chrome_light"})
    for dz in (-0.05, 0.0, 0.05):
        p.box((0.005, 0.22, 0.014), (0.392, 0.02, 0.84 + dz), "chrome")
    # Head: worried brows, wobbly mouth.
    p.box((0.14, 0.12, 0.06), (0, 0, 1.12), "skin")
    y = head(p, 1.33)
    eyes(p, 1.34, y)
    for sx in (-1, 1):
        p.box((0.08, 0.02, 0.022), (sx * 0.085, y + 0.005, 1.41), "coffee", rot=(0, sx * 15, 0))
    nose(p, 1.29, y)
    mouth(p, 1.22, y, width=0.07, smile=-15)
    # Flat cap with a peak.
    p.box((0.42, 0.38, 0.12), (0, -0.01, 1.56), {"side": "wood", "top": "wood", "front": "wood",
                                                 "bottom": "maroon"}, bevel=0.04)
    p.box((0.36, 0.14, 0.03), (0, 0.22, 1.51), "maroon", bevel=0.01)
    # Sweat drop.
    p.box((0.04, 0.03, 0.06), (-0.21, 0.12, 1.45), glow("neon_blue"), rot=(0, 45, 0))
    return p


def letterman():
    """50s teen in a blue varsity jacket with white sleeves, a 'B' patch and a quiff."""
    p = Prop("letterman")
    for sx in (-1, 1):
        p.box((0.14, 0.24, 0.08), (sx * 0.09, 0.03, 0.04), {"side": "white", "top": "white", "bottom": "chrome"},
              bevel=0.02)
        p.box((0.145, 0.245, 0.02), (sx * 0.09, 0.03, 0.02), "red")
        p.box((0.13, 0.15, 0.48), (sx * 0.09, 0, 0.32), "denim")
    jacket = {"front": "blue", "back": "blue", "top": "blue", "side": "denim", "bottom": "denim"}
    p.box((0.46, 0.28, 0.5), (0, 0, 0.86), jacket, bevel=0.03)
    p.box((0.47, 0.29, 0.06), (0, 0, 0.62), "white")
    p.box((0.475, 0.295, 0.015), (0, 0, 0.62), "blue")
    p.box((0.26, 0.2, 0.04), (0, 0, 1.11), "white")
    # Snap buttons down the front.
    for z in (0.72, 0.84, 0.96):
        p.box((0.025, 0.01, 0.025), (0, 0.145, z), "chrome_light")
    for sx in (-1, 1):
        p.box((0.12, 0.14, 0.46), (sx * 0.29, 0, 0.86), {"side": "white", "top": "white", "front": "white",
                                                         "back": "white", "bottom": "chrome_light"}, bevel=0.02)
        p.box((0.125, 0.145, 0.05), (sx * 0.29, 0, 0.65), "blue")
        p.box((0.09, 0.1, 0.09), (sx * 0.29, 0.01, 0.58), "skin", bevel=0.02)
    # Letter patches: small on the chest, big across the back (the camera sees the back a lot).
    letter_b(p, 0.11, 0.95, 0.148, 0.75, "mustard", front=True)
    letter_b(p, 0.0, 0.88, -0.148, 1.6, "mustard", front=False)
    # Head: confident grin.
    p.box((0.14, 0.12, 0.06), (0, 0, 1.12), "skin")
    y = head(p, 1.33)
    eyes(p, 1.34, y, size=(0.05, 0.06))
    for sx in (-1, 1):
        p.box((0.08, 0.02, 0.022), (sx * 0.085, y + 0.005, 1.4), "black")
    nose(p, 1.29, y)
    mouth(p, 1.215, y, width=0.09, col="maroon", smile=20)
    # Slicked hair and a quiff pushed out over the brow.
    p.box((0.4, 0.36, 0.1), (0, -0.01, 1.53), "black", bevel=0.03)
    p.box((0.4, 0.07, 0.3), (0, -0.155, 1.4), "black", bevel=0.02)
    for sx in (-1, 1):
        p.box((0.03, 0.12, 0.14), (sx * 0.195, -0.04, 1.42), "black")
    p.prism([(-0.1, 1.52), (0.25, 1.55), (0.21, 1.66), (0.0, 1.69)], "yz", -0.15, 0.15, "black")
    return p


def propeller_kid():
    """A kid in a striped tee and propeller beanie. Shorter than the guards: about 1.35."""
    p = Prop("propeller_kid")
    for sx in (-1, 1):
        p.box((0.12, 0.2, 0.07), (sx * 0.08, 0.02, 0.035), "black", bevel=0.02)
        p.box((0.09, 0.1, 0.08), (sx * 0.08, 0, 0.11), "white")
        p.box((0.085, 0.095, 0.14), (sx * 0.08, 0, 0.22), "skin")
    p.box((0.36, 0.24, 0.16), (0, 0, 0.36), {"side": "denim", "front": "blue", "back": "blue", "top": "blue"},
          bevel=0.02)
    p.box((0.38, 0.26, 0.36), (0, 0, 0.6), "white", bevel=0.03)
    for z in (0.5, 0.6, 0.7):
        p.box((0.385, 0.265, 0.05), (0, 0, z), "mint_edge")
    for sx in (-1, 1):
        p.box((0.1, 0.14, 0.12), (sx * 0.24, 0, 0.71), "white", bevel=0.02)
        p.box((0.08, 0.1, 0.26), (sx * 0.245, 0, 0.53), "skin", bevel=0.02)
    # Big head, big eyes, freckles.
    y = head(p, 0.99, size=(0.44, 0.38, 0.42))
    eyes(p, 1.0, y, dx=0.09, size=(0.065, 0.09), shine=True)
    for sx in (-1, 1):
        for dx, dz in ((0.12, -0.05), (0.15, -0.035), (0.14, -0.07)):
            p.box((0.018, 0.01, 0.018), (sx * dx, y + 0.003, 0.99 + dz), "crust_dark")
    nose(p, 0.95, y)
    mouth(p, 0.885, y, width=0.1, col="maroon", smile=25)
    # Beanie: red band, mustard crown with a blue stripe, propeller on top.
    p.box((0.47, 0.41, 0.08), (0, 0, 1.17), {"side": "red", "top": "red", "front": "red", "back": "red",
                                             "bottom": "red_dark"}, bevel=0.02)
    p.cylinder((0, 0, 1.2), 0.23, 0.12, {"side": "mustard", "top": "mustard"}, radius_top=0.1, segments=8)
    p.box((0.05, 0.42, 0.11), (0, 0, 1.25), "sky")
    p.cylinder((0, 0, 1.32), 0.016, 0.08, "chrome", segments=6)
    for col, sign in (("red", 1), ("sky", -1)):
        a = math.radians(20)
        p.box((0.17, 0.05, 0.015), (sign * 0.085 * math.cos(a), sign * 0.085 * math.sin(a), 1.405), col,
              rot=(sign * 8, 0, 20))
    p.box((0.04, 0.04, 0.025), (0, 0, 1.41), "mustard")
    return p


def alien():
    """A little green alien trying to pass as a customer: trench coat, fedora, antenna."""
    p = Prop("alien")
    for sx in (-1, 1):
        p.box((0.16, 0.26, 0.09), (sx * 0.09, 0.04, 0.045), "coffee", bevel=0.03)
        p.box((0.07, 0.07, 0.26), (sx * 0.08, 0, 0.2), "alien")
    coat = {"front": "crust", "back": "crust", "top": "crust", "side": "crust_dark", "bottom": "wood"}
    p.prism_xz([(-0.29, 0.26), (0.29, 0.26), (0.24, 1.08), (-0.24, 1.08)], -0.16, 0.16, coat)
    p.box((0.015, 0.01, 0.62), (-0.03, 0.163, 0.6), "crust_dark")
    p.box((0.54, 0.33, 0.06), (0, 0, 0.72), "wood")
    p.box((0.07, 0.02, 0.06), (0, 0.17, 0.72), "mustard")
    for sx in (-1, 1):
        for z in (0.88, 0.98, 0.56):
            p.box((0.03, 0.01, 0.03), (sx * 0.09 - 0.03, 0.165, z), "wood")
        # Collar turned up around the face.
        p.box((0.13, 0.07, 0.24), (sx * 0.15, 0.08, 1.16), "crust_dark", rot=(0, 0, sx * 20))
        p.box((0.12, 0.14, 0.46), (sx * 0.3, 0, 0.84), coat, bevel=0.02, rot=(0, -sx * 6, 0))
        p.box((0.085, 0.085, 0.08), (sx * 0.32, 0.01, 0.57), "alien", bevel=0.02)
    p.box((0.42, 0.08, 0.22), (0, -0.12, 1.16), "crust_dark")
    # Face peeking out between the collar and the hat brim.
    p.box((0.28, 0.26, 0.3), (0, 0.02, 1.23), {"side": "alien", "front": "alien", "top": "alien",
                                               "back": "alien", "bottom": "alien_dark"}, bevel=0.05)
    y = 0.15
    eyes(p, 1.25, y, dx=0.07, size=(0.09, 0.12), shine=True, tilt=18)
    p.box((0.04, 0.02, 0.015), (0, y + 0.005, 1.15), "alien_dark")
    # Fedora, with the antenna poking through the crown.
    p.cylinder((0, 0, 1.37), 0.3, 0.03, {"side": "coffee", "top": "coffee", "bottom": "black"}, segments=10)
    p.cylinder((0, 0, 1.4), 0.19, 0.17, {"side": "coffee", "top": "coffee"}, radius_top=0.16, segments=8)
    p.cylinder((0, 0, 1.4), 0.195, 0.045, "black", segments=8)
    p.box((0.025, 0.025, 0.22), (0.06, 0, 1.64), "alien", rot=(0, 15, 0))
    p.box((0.07, 0.07, 0.07), (0.09, 0, 1.77), glow("neon_pink"), bevel=0.02)
    return p


def carhop():
    """A carhop from the drive-in next door: mint uniform, roller skates, shake held high."""
    p = Prop("carhop")
    for sx in (-1, 1):
        x = sx * 0.09
        p.box((0.12, 0.2, 0.14), (x, 0.02, 0.12), "white", bevel=0.02)
        p.box((0.1, 0.24, 0.02), (x, 0.02, 0.05), "chrome")
        for dy in (-0.07, 0.09):
            p.cylinder((x - 0.065, dy, 0.035), 0.035, 0.13, "red", segments=8, rot=(0, 90, 0))
        p.box((0.085, 0.095, 0.24), (x, 0, 0.31), "skin")
    # Skirt, apron and bodice.
    p.cylinder((0, 0, 0.42), 0.3, 0.3, {"side": "mint", "top": "mint", "bottom": "mint_edge"},
               radius_top=0.2, segments=8)
    p.cylinder((0, 0, 0.42), 0.305, 0.03, "white", radius_top=0.3, segments=8)
    p.box((0.22, 0.02, 0.27), (0, 0.245, 0.575), "white", rot=(17.6, 0, 0))
    p.box((0.38, 0.26, 0.32), (0, 0, 0.86), {"front": "mint", "back": "mint", "top": "mint", "side": "mint_edge"},
          bevel=0.03)
    p.box((0.39, 0.27, 0.05), (0, 0, 0.72), "white")
    p.box((0.16, 0.02, 0.07), (0, 0.135, 0.99), "white", rot=(0, 0, 0))
    p.box((0.05, 0.02, 0.05), (-0.09, 0.135, 0.92), "neon_pink")  # name badge
    # Puffed sleeves; one arm down, the other holding a tray up with a milkshake on it.
    for sx in (-1, 1):
        p.box((0.13, 0.15, 0.11), (sx * 0.25, 0, 0.97), "mint", bevel=0.03)
    p.box((0.085, 0.095, 0.36), (0.25, 0, 0.74), "skin", bevel=0.02)
    p.box((0.085, 0.095, 0.38), (-0.27, 0, 1.18), "skin", bevel=0.02)
    tray_z = 1.39
    p.cylinder((-0.3, 0, tray_z), 0.18, 0.025, {"side": "chrome", "top": "chrome_light", "bottom": "chrome_dark"},
               segments=10)
    p.cylinder((-0.3, 0, tray_z + 0.025), 0.04, 0.16, {"side": "chrome_light", "top": "neon_pink"},
               radius_top=0.06, segments=8)
    p.cylinder((-0.3, 0, tray_z + 0.185), 0.062, 0.04, "white", radius_top=0.04, segments=8)
    p.box((0.04, 0.04, 0.04), (-0.3, 0, tray_z + 0.24), "red", bevel=0.01)
    p.box((0.015, 0.015, 0.14), (-0.27, 0.02, tray_z + 0.25), "red", rot=(0, 15, 0))
    # Head with ponytail, bangs and a paper cap.
    p.box((0.13, 0.11, 0.06), (0, 0, 1.05), "skin")
    y = head(p, 1.26)
    eyes(p, 1.27, y, size=(0.05, 0.07), shine=True)
    for sx in (-1, 1):
        p.box((0.06, 0.02, 0.015), (sx * 0.085, y + 0.005, 1.33), "black")
        p.box((0.05, 0.01, 0.03), (sx * 0.12, y + 0.002, 1.2), "blush")
    nose(p, 1.23, y)
    mouth(p, 1.16, y, width=0.08, col="red_dark", smile=20)
    p.box((0.41, 0.37, 0.12), (0, -0.01, 1.43), "wood", bevel=0.04)
    p.box((0.41, 0.08, 0.3), (0, -0.15, 1.29), "wood", bevel=0.02)
    p.box((0.4, 0.06, 0.07), (0, 0.155, 1.4), "wood", bevel=0.015)
    p.box((0.13, 0.12, 0.3), (0, -0.25, 1.28), "wood", bevel=0.04, rot=(-25, 0, 0))
    p.box((0.15, 0.08, 0.05), (0, -0.2, 1.41), "neon_pink")
    p.prism_xz([(-0.17, 1.48), (0.17, 1.48), (0.12, 1.61), (-0.12, 1.61)], -0.07, 0.07,
               {"side": "pink_dark", "front": "neon_pink", "back": "neon_pink", "top": "neon_pink"})
    return p


# ---------------------------------------------------------------------------
# The commuter in five styles, from square to round. Same character every time:
# mustard mac, brown flat cap, newspaper under the arm, worried face, sweat drop.
# ---------------------------------------------------------------------------

MAC = {"front": "mustard", "back": "mustard", "top": "mustard", "side": "crust", "bottom": "crust_dark"}
MAC_ROUND = {"top": "mustard", "side": "mustard", "front": "mustard", "back": "mustard", "bottom": "crust"}


def commuter_voxel():
    """Pure cubes on a 0.1 grid, no chamfers: a pixel-art figure in 3D."""
    p = Prop("commuter_voxel")
    for sx in (-1, 1):
        p.box((0.15, 0.25, 0.1), (sx * 0.1, 0.025, 0.05), "black")
        p.box((0.15, 0.15, 0.2), (sx * 0.1, 0, 0.2), "coffee")
    # Mac flares in steps: a wide hem slab under the body.
    p.box((0.6, 0.35, 0.2), (0, 0, 0.4), MAC)
    p.box((0.5, 0.3, 0.6), (0, 0, 0.8), MAC)
    p.box((0.5, 0.31, 0.05), (0, 0, 0.725), "crust_dark")
    p.box((0.05, 0.01, 0.05), (0, 0.16, 0.725), "coffee")
    for z in (0.85, 0.95):
        p.box((0.05, 0.01, 0.05), (0, 0.155, z), "crust_dark")
    p.box((0.3, 0.25, 0.05), (0, 0.03, 1.125), "crust")
    for sx in (-1, 1):
        p.box((0.1, 0.15, 0.5), (sx * 0.3, 0, 0.85), MAC)
        p.box((0.1, 0.1, 0.1), (sx * 0.3, 0.0, 0.55), "skin")
    p.box((0.05, 0.3, 0.2), (0.375, 0.0, 0.85), {"side": "white", "top": "chrome_light"})
    p.box((0.01, 0.2, 0.02), (0.4, 0.0, 0.88), "chrome")
    p.box((0.01, 0.2, 0.02), (0.4, 0.0, 0.82), "chrome")
    # Head: a 0.4 cube with a pixel face.
    p.box((0.4, 0.4, 0.4), (0, 0, 1.35), {"side": "skin", "top": "skin", "front": "skin", "back": "skin",
                                          "bottom": "skin_shadow"})
    for sx in (-1, 1):
        p.box((0.05, 0.1, 0.1), (sx * 0.225, 0, 1.33), "skin_shadow")
    y = 0.2
    for sx in (-1, 1):
        p.box((0.05, 0.02, 0.1), (sx * 0.075, y + 0.005, 1.36), "black")
        # Worried brows: the inner pixel sits one step higher.
        p.box((0.05, 0.02, 0.025), (sx * 0.05, y + 0.005, 1.4875), "coffee")
        p.box((0.05, 0.02, 0.025), (sx * 0.1, y + 0.005, 1.4625), "coffee")
    p.box((0.05, 0.05, 0.05), (0, y + 0.02, 1.3), "skin_shadow")
    for i, dz in enumerate((0.0, 0.025, 0.0, 0.025)):
        p.box((0.025, 0.02, 0.025), (-0.0375 + i * 0.025, y + 0.005, 1.2 + dz), "red_deep")
    # Cap: crown slab, top slab, brim.
    p.box((0.45, 0.45, 0.1), (0, -0.01, 1.6), {"side": "wood", "top": "wood", "front": "wood",
                                               "bottom": "maroon"})
    p.box((0.35, 0.35, 0.05), (0, -0.03, 1.675), "wood")
    p.box((0.4, 0.15, 0.05), (0, 0.27, 1.575), "maroon")
    # Sweat drop: two voxels.
    p.box((0.05, 0.05, 0.05), (-0.25, 0.1, 1.5), glow("neon_blue"))
    p.box((0.05, 0.05, 0.05), (-0.25, 0.1, 1.45), glow("neon_blue"))
    return p


def commuter_angular():
    """Sharp facets and points: broad shoulders, thin legs, a long pointed cap peak."""
    return draw_commuter_angular(Prop("commuter_angular"))


# The player in the hospitals' uniforms, by the name to build them with.
DISGUISES = {"player_coat": "coat", "player_scrubs": "scrubs", "player_porter": "porter"}
WHITE_CLOTH = {"top": "white", "side": "chrome_light", "front": "white", "back": "white", "bottom": "chrome"}


def draw_commuter_angular(p, uniform=None):
    """Draws the angular commuter into p: a Prop for one static mesh, or a PartRouter for the
    jointed player model. Setting p.part picks the body part the next pieces belong to; a
    plain Prop just ignores it. His right side is +X (he faces +Y).
    `uniform` dresses him as hospital staff: "coat", "scrubs" or "porter"."""
    if uniform:
        return _draw_disguised(p, uniform)
    for sx in (-1, 1):
        p.part = "LegR" if sx > 0 else "LegL"
        x = sx * 0.08
        p.prism([(-0.08, 0.0), (0.2, 0.0), (0.04, 0.08), (-0.08, 0.08)], "yz", x - 0.05, x + 0.05, "black")
        p.box((0.08, 0.09, 0.42), (x, 0, 0.29), "coffee", rot=(0, sx * 4, 0))
    # Mac: narrow at the hem, sharp shoulders, a V of lapels.
    p.part = "Body"
    p.prism_xz([(-0.2, 0.42), (0.2, 0.42), (0.26, 0.78), (0.34, 1.1), (0.2, 1.16), (-0.2, 1.16),
                (-0.34, 1.1), (-0.26, 0.78)], -0.14, 0.14, MAC)
    p.box((0.52, 0.29, 0.05), (0, 0, 0.76), "crust_dark")
    p.prism_xz([(-0.03, 0.79), (0.03, 0.79), (0.0, 0.73)], 0.142, 0.15, "coffee")
    for sx in (-1, 1):
        p.part = "Body"
        p.prism_xz([(0.0, 0.84), (sx * 0.14, 1.16), (sx * 0.04, 1.16)], 0.142, 0.155, "crust")
        # Tapered arms ending in diamond hands.
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.3, 1.1), (sx * 0.39, 1.08), (sx * 0.37, 0.62), (sx * 0.32, 0.62)], -0.06, 0.06, MAC)
        p.box((0.07, 0.07, 0.07), (sx * 0.345, 0, 0.57), "skin", rot=(0, 45, 0))
    # The newspaper is tucked under his right arm, so it moves with it.
    p.part = "ArmR"
    p.box((0.03, 0.26, 0.2), (0.43, 0.0, 0.86), {"side": "white", "top": "chrome_light"}, rot=(0, -12, 0))
    # Head: a tall hexagon with a pointed chin and a wedge nose.
    p.part = "Head"
    head = {"front": "skin", "back": "skin", "top": "skin", "side": "skin_shadow", "bottom": "skin_shadow"}
    p.prism_xz([(-0.05, 1.17), (0.05, 1.17), (0.17, 1.28), (0.16, 1.5), (-0.16, 1.5), (-0.17, 1.28)],
               -0.15, 0.15, head)
    y = 0.15
    p.prism([(y, 1.37), (y + 0.1, 1.29), (y, 1.27)], "yz", -0.025, 0.025, "skin_shadow")
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.03, 1.39), (sx * 0.12, 1.355), (sx * 0.1, 1.32), (sx * 0.04, 1.34)], y, y + 0.01,
                   "black")
        p.box((0.09, 0.01, 0.018), (sx * 0.085, y + 0.005, 1.44), "coffee", rot=(0, sx * 20, 0))
    p.prism_xz([(-0.05, 1.22), (0.05, 1.22), (0.0, 1.25)], y, y + 0.01, "red_deep")
    # Cap with a long sharp peak, sloping down at the front.
    p.prism([(-0.18, 1.49), (0.17, 1.49), (0.13, 1.62), (-0.16, 1.64)], "yz", -0.18, 0.18,
            {"side": "wood", "top": "wood", "front": "wood", "back": "wood", "bottom": "maroon"})
    p.prism([(0.1, 1.5), (0.31, 1.49), (0.12, 1.55)], "yz", -0.15, 0.15, "maroon")
    p.box((0.05, 0.05, 0.05), (-0.22, 0.1, 1.42), glow("neon_blue"), rot=(0, 45, 0))
    return p


def _draw_disguised(p, uniform):
    """The commuter in a hospital uniform that doesn't fit: the same man, joints and newspaper,
    in the colours of the staff it fools (draw_doctor(), draw_nurse(), draw_porter())."""
    cloth, shade, trouser = {"coat": ("white", "chrome_light", "coffee"), "scrubs": ("scrubs", "teal", "teal"),
                             "porter": ("wine", "maroon", "charcoal")}[uniform]
    c = {"front": cloth, "back": cloth, "top": cloth, "side": shade, "bottom": shade}
    for sx in (-1, 1):
        p.part = "LegR" if sx > 0 else "LegL"
        x = sx * 0.08
        p.prism([(-0.08, 0.0), (0.2, 0.0), (0.04, 0.08), (-0.08, 0.08)], "yz", x - 0.05, x + 0.05, "black")
        p.box((0.08 if uniform == "coat" else 0.1, 0.09, 0.42), (x, 0, 0.29), trouser, rot=(0, sx * 4, 0))
    p.part = "Body"
    hem = {"coat": 0.3, "scrubs": 0.5, "porter": 0.48}[uniform]
    p.prism_xz([(-0.24, hem), (0.24, hem), (0.26, 0.78), (0.34, 1.1), (0.2, 1.16), (-0.2, 1.16),
                (-0.34, 1.1), (-0.26, 0.78)], -0.14, 0.14, c)
    if uniform == "coat":
        p.prism_xz([(-0.035, 0.31), (0.035, 0.31), (0.09, 1.16), (-0.09, 1.16)], 0.141, 0.147, "sky")
        p.prism_xz([(-0.02, 1.14), (0.02, 1.14), (0.0, 0.8)], 0.147, 0.155, "red_dark")
        for sx in (-1, 1):
            stroke(p, sx * 0.13, 1.15, sx * 0.1, 0.94, 0.15, 0.165, "charcoal", 0.022)
            p.box((0.1, 0.012, 0.1), (sx * 0.15, 0.146, 0.6), "chrome_light")
        p.box((0.055, 0.03, 0.055), (0.1, 0.16, 0.9), "chrome", rot=(0, 45, 0))
    elif uniform == "scrubs":
        p.box((0.2, 0.18, 0.1), (0, 0, 0.5), "teal")
        p.prism_xz([(-0.09, 1.16), (0.09, 1.16), (0.0, 0.98)], 0.141, 0.148, "skin")
        p.box((0.12, 0.012, 0.1), (-0.13, 0.146, 0.92), "teal")
    else:
        p.box((0.2, 0.18, 0.1), (0, 0, 0.48), "charcoal")
        p.box((0.54, 0.3, 0.05), (0, 0, 0.74), "gold")
        p.box((0.014, 0.012, 0.34), (0, 0.145, 0.95), "gold")
        p.box((0.12, 0.012, 0.05), (-0.16, 0.146, 1.0), "white")
    short = uniform == "scrubs"
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        if short:
            p.prism_xz([(sx * 0.3, 1.1), (sx * 0.4, 1.08), (sx * 0.39, 0.88), (sx * 0.31, 0.88)], -0.065, 0.065, c)
            p.box((0.055, 0.08, 0.3), (sx * 0.347, 0, 0.75), SKIN)
        else:
            p.prism_xz([(sx * 0.3, 1.1), (sx * 0.39, 1.08), (sx * 0.38, 0.6), (sx * 0.31, 0.6)], -0.06, 0.06, c)
        if uniform == "porter":
            p.box((0.09, 0.14, 0.035), (sx * 0.345, 0, 0.64), "gold")
        p.box((0.07, 0.07, 0.07), (sx * 0.345, 0, 0.57), "skin", rot=(0, 45, 0))
    p.part = "ArmR"
    p.box((0.03, 0.26, 0.2), (0.43, 0.0, 0.86), {"side": "white", "top": "chrome_light"}, rot=(0, -12, 0))
    p.part = "Head"
    p.prism_xz([(-0.05, 1.17), (0.05, 1.17), (0.17, 1.28), (0.16, 1.5), (-0.16, 1.5), (-0.17, 1.28)], -0.15, 0.15, SKIN)
    y = 0.15
    p.prism([(y, 1.37), (y + 0.1, 1.29), (y, 1.27)], "yz", -0.025, 0.025, "skin_shadow")
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.03, 1.39), (sx * 0.12, 1.355), (sx * 0.1, 1.32), (sx * 0.04, 1.34)], y, y + 0.01, "black")
        p.box((0.09, 0.01, 0.018), (sx * 0.085, y + 0.005, 1.44), "coffee", rot=(0, sx * 20, 0))
    if uniform == "coat":
        # His own hair for once, and the mirror.
        p.prism([(-0.18, 1.34), (-0.13, 1.34), (-0.1, 1.49), (0.17, 1.49), (0.14, 1.58), (-0.1, 1.61), (-0.18, 1.52)], "yz", -0.175, 0.175,
                {"top": "coffee", "side": "wood", "front": "coffee", "back": "wood", "bottom": "wood"})
        p.box((0.36, 0.36, 0.03), (0, -0.005, 1.505), "charcoal")
        p.cylinder((0, 0.17, 1.53), 0.065, 0.02, {"top": "chrome_light", "side": "chrome_dark"}, segments=10, rot=(-90, 0, 0))
        p.prism_xz([(-0.05, 1.22), (0.05, 1.22), (0.0, 1.25)], y, y + 0.01, "red_deep")
    elif uniform == "scrubs":
        p.box((0.35, 0.33, 0.09), (0, -0.005, 1.53), "teal")
        p.prism_xz([(-0.17, 1.575), (0.17, 1.575), (0.12, 1.66), (-0.12, 1.66)], -0.15, 0.14, c)
        # The mask hides most of him.
        p.prism([(y - 0.01, 1.32), (y + 0.115, 1.3), (y + 0.06, 1.19), (y - 0.01, 1.18)], "yz", -0.14, 0.14, WHITE_CLOTH)
    else:
        p.cylinder((0, 0, 1.49), 0.19, 0.12, {"side": "wine", "top": "wine"}, radius_top=0.18, segments=10)
        p.cylinder((0, 0, 1.505), 0.196, 0.035, "gold", segments=10)
        p.prism_xz([(-0.05, 1.22), (0.05, 1.22), (0.0, 1.25)], y, y + 0.01, "red_deep")
    return p


def commuter_chibi():
    """Huge head, tiny body: the head is about 40% of his height."""
    p = Prop("commuter_chibi")
    for sx in (-1, 1):
        p.box((0.13, 0.19, 0.07), (sx * 0.08, 0.02, 0.035), "black", bevel=0.025)
        p.box((0.1, 0.11, 0.16), (sx * 0.08, 0, 0.14), "coffee")
    p.prism_xz([(-0.21, 0.2), (0.21, 0.2), (0.17, 0.74), (-0.17, 0.74)], -0.13, 0.13, MAC)
    p.box((0.38, 0.27, 0.05), (0, 0, 0.46), "crust_dark")
    p.box((0.05, 0.02, 0.04), (0, 0.135, 0.46), "coffee")
    for sx in (-1, 1):
        p.box((0.09, 0.11, 0.3), (sx * 0.22, 0, 0.56), MAC, bevel=0.025)
        p.box((0.08, 0.09, 0.08), (sx * 0.23, 0.01, 0.39), "skin", bevel=0.025)
    p.box((0.035, 0.22, 0.16), (0.29, 0.02, 0.56), {"side": "white", "top": "chrome_light"})
    y = head(p, 1.06, size=(0.6, 0.52, 0.6), ears=False)
    for sx in (-1, 1):
        p.box((0.05, 0.1, 0.14), (sx * 0.31, 0, 1.04), "skin_shadow", bevel=0.015)
    eyes(p, 1.08, y, dx=0.12, size=(0.08, 0.12), shine=True)
    for sx in (-1, 1):
        p.box((0.12, 0.02, 0.03), (sx * 0.125, y + 0.005, 1.2), "coffee", rot=(0, sx * 15, 0))
        p.box((0.06, 0.01, 0.035), (sx * 0.19, y + 0.002, 0.98), "blush")
    nose(p, 1.0, y)
    mouth(p, 0.9, y, width=0.09, smile=-15)
    p.box((0.64, 0.56, 0.14), (0, -0.01, 1.4), {"side": "wood", "top": "wood", "front": "wood",
                                                "bottom": "maroon"}, bevel=0.06)
    p.box((0.5, 0.2, 0.04), (0, 0.33, 1.345), "maroon", bevel=0.015)
    p.box((0.06, 0.04, 0.09), (-0.33, 0.16, 1.2), glow("neon_blue"), rot=(0, 45, 0), bevel=0.015)
    return p


def commuter_peg():
    """A wooden peg-doll toy: one tapered cylinder for the body, a ball for the head."""
    p = Prop("commuter_peg")
    for sx in (-1, 1):
        sphere(p, (sx * 0.1, 0.06, 0.05), 0.09, "black", segments=10, rings=5, scale=(1, 1.3, 0.6))
    p.cylinder((0, 0, 0.0), 0.23, 0.3, {"side": "coffee", "top": "coffee", "bottom": "black"}, segments=14)
    p.cylinder((0, 0, 0.3), 0.25, 0.78, MAC_ROUND, radius_top=0.2, segments=14)
    p.cylinder((0, 0, 0.3), 0.255, 0.04, "crust", radius_top=0.253, segments=14)
    p.cylinder((0, 0, 0.62), 0.235, 0.06, "crust_dark", radius_top=0.232, segments=14)
    p.box((0.05, 0.03, 0.045), (0, 0.235, 0.65), "coffee")
    for z in (0.8, 0.92):
        sphere(p, (0, 0.215, z), 0.018, "crust_dark", segments=6, rings=4)
    p.cylinder((0, 0, 1.06), 0.21, 0.07, "crust", radius_top=0.15, segments=14)
    # Painted-on arms: rounded sleeves flat to the body, ball hands.
    for sx in (-1, 1):
        sphere(p, (sx * 0.25, 0, 0.82), 0.065, MAC_ROUND, segments=8, rings=6, scale=(1, 1, 3.3))
        sphere(p, (sx * 0.26, 0.02, 0.6), 0.055, "skin", segments=8, rings=5)
    p.box((0.035, 0.24, 0.18), (0.33, 0.03, 0.8), {"side": "white", "top": "chrome_light"}, bevel=0.01)
    # Ball head with a painted face.
    hz = 1.33
    sphere(p, (0, 0, hz), 0.2, {"side": "skin", "top": "skin", "front": "skin", "back": "skin",
                                 "bottom": "skin_shadow"}, segments=14, rings=8)
    y = 0.19
    for sx in (-1, 1):
        sphere(p, (sx * 0.07, y - 0.01, hz + 0.02), 0.025, "black", segments=8, rings=5, scale=(1, 0.5, 1.3))
        p.box((0.07, 0.02, 0.018), (sx * 0.075, y - 0.015, hz + 0.09), "coffee", rot=(0, sx * 15, 0))
        sphere(p, (sx * 0.2, 0, hz), 0.04, "skin_shadow", segments=8, rings=4, scale=(0.6, 1, 1.2))
    sphere(p, (0, y + 0.01, hz - 0.03), 0.03, "skin_shadow", segments=8, rings=4)
    p.box((0.06, 0.02, 0.018), (0, y - 0.02, hz - 0.1), "red_deep")
    # Cap: a short cylinder crown with a domed top and a round peak.
    p.cylinder((0, 0, hz + 0.1), 0.215, 0.07, {"side": "wood", "top": "wood", "bottom": "maroon"},
               radius_top=0.21, segments=14)
    sphere(p, (0, -0.01, hz + 0.17), 0.21, "wood", segments=14, rings=6, scale=(1, 1, 0.4))
    peak = p.cylinder((0, 0.17, hz + 0.1), 0.13, 0.03, "maroon", segments=12)
    squash(p, peak, (1.3, 0.8, 1), (0, 0.17, hz + 0.1))
    sphere(p, (-0.2, 0.12, hz + 0.1), 0.03, glow("neon_blue"), segments=8, rings=5, scale=(1, 0.7, 1.5))
    return p


def commuter_round():
    """Soft and round: a bean of a body, ball head, sausage arms, no straight edges."""
    p = Prop("commuter_round")
    for sx in (-1, 1):
        sphere(p, (sx * 0.1, 0.04, 0.05), 0.08, "black", segments=10, rings=5, scale=(1, 1.4, 0.65))
        p.cylinder((sx * 0.1, 0, 0.06), 0.06, 0.3, "coffee", segments=8)
    # Bean body: an ellipsoid mac, with an oval belt round its middle.
    bz = 0.72
    sphere(p, (0, 0, bz), 0.3, MAC_ROUND, segments=14, rings=10, scale=(0.95, 0.76, 1.45))
    belt = p.cylinder((0, 0, 0.67), 0.29, 0.06, "crust_dark", segments=14)
    squash(p, belt, (1.0, 0.8, 1), (0, 0, 0.7))
    sphere(p, (0, 0.225, 0.7), 0.03, "coffee", segments=8, rings=4, scale=(1.2, 0.6, 1))
    for z in (0.84, 0.97):
        sphere(p, (0, 0.212, z), 0.018, "crust_dark", segments=6, rings=4)
    for sx in (-1, 1):
        sphere(p, (sx * 0.31, 0, 0.82), 0.07, MAC_ROUND, segments=8, rings=6, scale=(1, 1, 3.2),
               rot=(0, -sx * 8, 0))
        sphere(p, (sx * 0.34, 0.01, 0.58), 0.058, "skin", segments=8, rings=5)
    p.box((0.04, 0.26, 0.19), (0.39, 0.02, 0.82), {"side": "white", "top": "chrome_light"}, bevel=0.015)
    # Round head and face.
    hz = 1.34
    sphere(p, (0, 0, hz), 0.21, {"side": "skin", "top": "skin", "front": "skin", "back": "skin",
                                 "bottom": "skin_shadow"}, segments=14, rings=9, scale=(1, 0.95, 1))
    for sx in (-1, 1):
        sphere(p, (sx * 0.075, 0.17, hz + 0.02), 0.03, "black", segments=8, rings=5, scale=(1, 0.6, 1.3))
        p.box((0.075, 0.03, 0.02), (sx * 0.08, 0.17, hz + 0.1), "coffee", rot=(0, sx * 15, 0))
        sphere(p, (sx * 0.21, 0, hz), 0.045, "skin_shadow", segments=8, rings=5, scale=(0.6, 1, 1.2))
        sphere(p, (sx * 0.13, 0.15, hz - 0.06), 0.03, "blush", segments=8, rings=4, scale=(1.3, 0.5, 0.8))
    sphere(p, (0, 0.2, hz - 0.03), 0.035, "skin_shadow", segments=8, rings=5)
    sphere(p, (0, 0.18, hz - 0.11), 0.03, "red_deep", segments=8, rings=4, scale=(1.4, 0.5, 0.5))
    # Squashy round cap with a soft peak.
    sphere(p, (0, -0.01, hz + 0.12), 0.225, {"top": "wood", "side": "wood", "front": "wood", "back": "wood",
                                              "bottom": "maroon"}, segments=14, rings=8, scale=(1.05, 1.05, 0.5))
    peak = p.cylinder((0, 0.15, hz + 0.1), 0.13, 0.035, "maroon", segments=12)
    squash(p, peak, (1.35, 0.85, 1), (0, 0.15, hz + 0.1))
    sphere(p, (-0.21, 0.12, hz + 0.1), 0.032, glow("neon_blue"), segments=8, rings=5, scale=(1, 0.7, 1.5))
    return p


CONCEPTS = {f.__name__: f for f in (
    commuter, letterman, propeller_kid, alien, carhop,
    commuter_voxel, commuter_angular, commuter_chibi, commuter_peg, commuter_round,
)}


# ---------------------------------------------------------------------------
# The player model: the angular commuter split into jointed parts
# ---------------------------------------------------------------------------

PLAYER_GLB = os.path.join(kit.ROOT, "assets", "characters", "player", "commuter.glb")

# Part -> (pivot in model space, parent part). Each part's mesh is built around its pivot,
# so rotating the node in Godot swings it from the hip, shoulder or neck.
PLAYER_PARTS = {
    "Body": ((0.0, 0.0, 0.5), None),
    "Head": ((0.0, 0.0, 1.17), "Body"),
    "ArmL": ((-0.345, 0.0, 1.08), "Body"),
    "ArmR": ((0.345, 0.0, 1.08), "Body"),
    "LegL": ((-0.08, 0.0, 0.5), None),
    "LegR": ((0.08, 0.0, 0.5), None),
}


class PartRouter:
    """Sends each primitive to the Prop of the current part (set p.part), so one drawing
    function produces a model split into separately movable meshes."""

    def __init__(self, parts):
        self.parts = {name: Prop(name) for name in parts}
        self.part = next(iter(parts))

    def __getattr__(self, attr):
        return getattr(self.parts[self.part], attr)


def export_rig(path, draw, parts):
    """Draws a jointed model with draw(PartRouter(parts)) and writes it to path: one mesh
    node per part, origins at the joints, each parented to its parent part."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = [kit.palette_material("Palette"), kit.palette_material("PaletteGlow", emissive=True)]
    router = draw(PartRouter(parts))
    objs, used, tris = {}, set(), 0
    for name, (pivot, _parent) in parts.items():
        prop = router.parts[name]
        bmesh.ops.translate(prop.bm, vec=-Vector(pivot), verts=prop.bm.verts)
        obj = prop.build_objects(materials)[0]
        used.update(prop.material_names)
        tris += sum(len(poly.vertices) - 2 for poly in obj.data.polygons)
        objs[name] = obj
    for name, (pivot, parent) in parts.items():
        obj = objs[name]
        if parent:
            obj.parent = objs[parent]
            obj.location = Vector(pivot) - Vector(parts[parent][0])
        else:
            obj.location = pivot
    for obj in objs.values():
        obj.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE")
    kit.write_import_settings(path, [m for m in kit.MATERIALS if m in used])
    print(f"BUILT {os.path.basename(path)}: {tris} tris, parts {list(parts)} -> {path}")


def export_player():
    """Writes assets/characters/player/commuter.glb. Body parents Head and both arms; the
    legs hang off the scene root."""
    export_rig(PLAYER_GLB, draw_commuter_angular, PLAYER_PARTS)


def export_disguise(uniform):
    """Writes the player in one of the hospitals' uniforms, commuter_<uniform>.glb. Same joints,
    so the game can swap the parts' meshes (player_model.gd)."""
    export_rig(PLAYER_GLB.replace(".glb", "_%s.glb" % uniform), lambda p: draw_commuter_angular(p, uniform), PLAYER_PARTS)


# ---------------------------------------------------------------------------
# The guards: the staff of every kind of level, in the commuter's angular style and jointed the same
# way, so scenes/characters/guard/guard_model.gd can animate them from code. Each also
# carries two alert marks, "!" and "?", that float over his head.
# ---------------------------------------------------------------------------

GUARD_DIR = os.path.join(kit.ROOT, "assets", "characters", "guards")
SKIN = {"front": "skin", "back": "skin", "top": "skin", "side": "skin_shadow", "bottom": "skin_shadow"}


def guard_parts(hip_x, hip_z, neck_z, shoulder_x, shoulder_z, mark_z):
    """Part -> (pivot, parent) for a guard. The marks are their own root parts, pivoting at
    their base, so the game can pop them in and turn them to face the camera."""
    return {
        "Body": ((0.0, 0.0, hip_z), None),
        "Head": ((0.0, 0.0, neck_z), "Body"),
        "ArmL": ((-shoulder_x, 0.0, shoulder_z), "Body"),
        "ArmR": ((shoulder_x, 0.0, shoulder_z), "Body"),
        "LegL": ((-hip_x, 0.0, hip_z), None),
        "LegR": ((hip_x, 0.0, hip_z), None),
        "Exclaim": ((0.0, 0.0, mark_z), None),
        "Question": ((0.0, 0.0, mark_z), None),
    }


WAITER_PARTS = guard_parts(0.085, 0.52, 1.2, 0.3, 1.12, 1.84)
COOK_PARTS = guard_parts(0.11, 0.5, 1.18, 0.35, 1.08, 2.0)
SECURITY_PARTS = guard_parts(0.095, 0.52, 1.2, 0.33, 1.1, 1.88)
BOSS_PARTS = guard_parts(0.1, 0.52, 1.18, 0.34, 1.08, 1.76)
FOREMAN_PARTS = guard_parts(0.09, 0.52, 1.19, 0.3, 1.1, 1.86)
BUILDER_PARTS = guard_parts(0.12, 0.5, 1.17, 0.37, 1.08, 1.84)
WATCHMAN_PARTS = guard_parts(0.09, 0.52, 1.18, 0.31, 1.08, 1.8)
CURATOR_PARTS = guard_parts(0.075, 0.54, 1.21, 0.25, 1.12, 1.84)
DOCTOR_PARTS = guard_parts(0.085, 0.54, 1.2, 0.3, 1.11, 1.84)
NURSE_PARTS = guard_parts(0.085, 0.5, 1.16, 0.28, 1.08, 1.84)
PORTER_PARTS = guard_parts(0.115, 0.5, 1.17, 0.36, 1.08, 1.82)


def stroke(p, x0, z0, x1, z1, y0, y1, col, th, overlap=None):
    """A bar of thickness th from (x0, z0) to (x1, z1) in front view, from y0 to y1. Its ends
    run on by overlap (half the thickness each end by default) so joined strokes meet."""
    length = math.hypot(x1 - x0, z1 - z0) + (th if overlap is None else overlap)
    angle = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
    p.box((length, y1 - y0, th), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, rot=(0, angle, 0))


def limb(p, a, b, size, col, bevel=0.0):
    """A box of cross-section size (x, y) running from point a to point b."""
    a, b = Vector(a), Vector(b)
    rot = Vector((0, 0, 1)).rotation_difference((b - a).normalized()).to_euler("XYZ")
    p.box((size[0], size[1], (b - a).length), (a + b) / 2, col, bevel=bevel,
          rot=[math.degrees(r) for r in rot])


def pleat(p, faces, a, b, segments):
    """Paint the upright faces of a cylinder alternately a and b, like folds of cloth."""
    for f in faces:
        n = f.normal
        if abs(n.z) < 0.5:
            i = round(math.atan2(n.y, n.x) / (2 * math.pi / segments))
            f[p.col] = kit.colour_index(a if i % 2 else b)


def diamond_hand(p, center, size=0.07):
    p.box((size, size, size), center, "skin", rot=(0, 45, 0))


def draw_marks(p, z):
    """The alert marks, based at height z: a red "!" for a chase and a mustard "?" for a
    search. They glow, with a dark backing behind so they read on the white checks."""
    p.part = "Exclaim"
    red = glow("red")
    p.prism_xz([(-0.03, z + 0.15), (0.03, z + 0.15), (0.055, z + 0.44), (-0.055, z + 0.44)], -0.025, 0.025, red)
    p.box((0.07, 0.05, 0.07), (0, 0, z + 0.06), red, rot=(0, 45, 0))
    p.prism_xz([(-0.055, z + 0.12), (0.055, z + 0.12), (0.085, z + 0.47), (-0.085, z + 0.47)], -0.045, -0.02,
               "black")
    p.box((0.11, 0.025, 0.11), (0, -0.032, z + 0.06), "black", rot=(0, 45, 0))

    p.part = "Question"
    gold = glow("mustard")
    # u runs to the viewer's right. Seen from the front, +X is the viewer's left, so x = -u.
    hook = [(-0.08, 0.35), (-0.045, 0.42), (0.035, 0.44), (0.085, 0.38), (0.075, 0.3), (0.0, 0.245), (0.0, 0.16)]
    for (u0, v0), (u1, v1) in zip(hook, hook[1:]):
        stroke(p, -u0, z + v0, -u1, z + v1, -0.025, 0.025, gold, 0.05)
        stroke(p, -u0, z + v0, -u1, z + v1, -0.045, -0.02, "black", 0.09, overlap=0.03)
    p.box((0.07, 0.05, 0.07), (0, 0, z + 0.06), gold, rot=(0, 45, 0))
    p.box((0.11, 0.025, 0.11), (0, -0.032, z + 0.06), "black", rot=(0, 45, 0))


def draw_waiter(p):
    """The waiter: tall and prim, nose in the air. Black waistcoat over white shirtsleeves,
    red bow tie and soda-fountain cap, a long white bistro apron, a pencil moustache, and a
    silver tray with a cloche held high on his left hand. His right side is +X."""
    for sx in (-1, 1):
        p.part = "LegR" if sx > 0 else "LegL"
        x = sx * 0.085
        # Long pointed shoes with a shine on top.
        p.prism([(-0.08, 0.0), (0.22, 0.0), (0.05, 0.085), (-0.08, 0.085)], "yz", x - 0.05, x + 0.05,
                {"side": "black", "top": "chrome_dark", "front": "black", "back": "black", "bottom": "black"})
        p.box((0.085, 0.09, 0.46), (x, 0, 0.31), {"side": "charcoal", "front": "black", "back": "black",
                                                  "top": "black"}, rot=(0, sx * 3, 0))

    p.part = "Body"
    p.box((0.3, 0.2, 0.14), (0, 0, 0.53), "black")
    vest = {"front": "black", "back": "black", "top": "black", "side": "charcoal", "bottom": "charcoal"}
    p.prism_xz([(-0.16, 0.56), (0.16, 0.56), (0.19, 0.82), (0.28, 1.1), (0.16, 1.17), (-0.16, 1.17),
                (-0.28, 1.1), (-0.19, 0.82)], -0.12, 0.12, vest)
    # Shirt front, wing collar and bow tie in the V of the waistcoat.
    p.prism_xz([(-0.085, 1.17), (0.085, 1.17), (0.0, 0.9)], 0.121, 0.13, "white")
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.02, 1.17), (sx * 0.09, 1.17), (sx * 0.06, 1.12)], 0.13, 0.14, "white")
        p.prism_xz([(sx * 0.015, 1.11), (sx * 0.075, 1.14), (sx * 0.075, 1.07)], 0.13, 0.15, "red")
        p.box((0.012, 0.1, 0.012), (sx * 0.15, 0.06, 1.17), "white")  # shirt shoulders under the vest
    p.box((0.035, 0.025, 0.04), (0, 0.145, 1.11), "red_dark")
    for z in (0.86, 0.78, 0.7):
        p.box((0.022, 0.01, 0.022), (0, 0.125, z), "chrome_light", rot=(0, 45, 0))
    # Bistro apron: tied at the waist, hanging to the knee, kicked out a little at the hem.
    apron = {"front": "white", "side": "chrome_light", "top": "white", "back": "chrome_light",
             "bottom": "chrome_light"}
    p.box((0.4, 0.265, 0.05), (0, 0, 0.64), apron)
    p.prism([(0.115, 0.66), (0.14, 0.66), (0.2, 0.27), (0.165, 0.27)], "yz", -0.18, 0.18, apron)

    # Right arm: a tapered white shirtsleeve.
    sleeve = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome_light"}
    p.part = "ArmR"
    p.prism_xz([(0.26, 1.13), (0.35, 1.1), (0.34, 0.68), (0.29, 0.68)], -0.055, 0.055, sleeve)
    p.box((0.065, 0.1, 0.04), (0.315, 0, 0.67), "chrome_light")
    diamond_hand(p, (0.315, 0, 0.61))
    # Left arm: elbow out, hand up by his ear, flat silver tray on top with a cloche.
    p.part = "ArmL"
    shoulder, elbow, wrist = (-0.3, 0.0, 1.12), (-0.4, 0.04, 0.86), (-0.42, 0.06, 1.22)
    limb(p, shoulder, elbow, (0.09, 0.1), sleeve)
    limb(p, elbow, wrist, (0.08, 0.09), sleeve)
    diamond_hand(p, (-0.42, 0.06, 1.27))
    tz = 1.3
    p.cylinder((-0.42, 0.04, tz), 0.19, 0.025, {"side": "chrome", "top": "chrome_light", "bottom": "chrome_dark"},
               segments=8)
    dome = p.cylinder((-0.42, 0.04, tz + 0.025), 0.13, 0.11, {"side": "chrome_light", "top": "white"},
                      radius_top=0.05, segments=8)
    pleat(p, dome, "chrome_light", "chrome", 8)
    p.box((0.04, 0.04, 0.04), (-0.42, 0.04, tz + 0.15), "chrome", rot=(0, 45, 0))

    p.part = "Head"
    skin = {"front": "skin", "back": "skin", "top": "skin", "side": "skin_shadow", "bottom": "skin_shadow"}
    p.box((0.09, 0.09, 0.06), (0, 0, 1.2), "skin")
    p.prism_xz([(-0.045, 1.21), (0.045, 1.21), (0.145, 1.3), (0.15, 1.54), (-0.15, 1.54), (-0.145, 1.3)],
               -0.14, 0.14, skin)
    y = 0.14
    for sx in (-1, 1):
        # Half-shut eyes under heavy lids, and high arched brows, his left one higher.
        p.prism_xz([(sx * 0.03, 1.395), (sx * 0.11, 1.395), (sx * 0.1, 1.372), (sx * 0.035, 1.375)],
                   y, y + 0.01, "black")
        p.box((0.085, 0.01, 0.014), (sx * 0.07, y + 0.006, 1.402), "skin_shadow")
        lift = 0.02 if sx < 0 else 0.0
        stroke(p, sx * 0.03, 1.44 + lift, sx * 0.075, 1.47 + lift, y, y + 0.012, "black", 0.016)
        stroke(p, sx * 0.075, 1.47 + lift, sx * 0.125, 1.445 + lift, y, y + 0.012, "black", 0.016)
    # Long nose, tip in the air.
    p.prism([(y, 1.42), (y + 0.11, 1.355), (y, 1.31)], "yz", -0.022, 0.022, "skin_shadow")
    # Pencil moustache and a small pursed mouth.
    p.prism_xz([(-0.075, 1.29), (0.075, 1.29), (0.06, 1.302), (-0.06, 1.302)], y, y + 0.012, "black")
    p.box((0.045, 0.012, 0.012), (0, y + 0.005, 1.255), "red_deep")
    # Slicked-back black hair under the cap, its front just proud of the forehead.
    p.box((0.31, 0.293, 0.04), (0, -0.0035, 1.55), "black")
    p.box((0.3, 0.05, 0.22), (0, -0.13, 1.44), "black")
    for sx in (-1, 1):
        p.box((0.02, 0.07, 0.11), (sx * 0.152, -0.03, 1.42), "black")
    # Soda-fountain cap: long, narrow and folded, with white piping round it.
    p.prism([(-0.17, 1.56), (0.17, 1.56), (0.14, 1.65), (-0.13, 1.67)], "yz", -0.1, 0.1,
            {"side": "red", "top": "red", "front": "red_dark", "back": "red_dark", "bottom": "red_deep"})
    p.box((0.205, 0.345, 0.018), (0, 0, 1.57), "white")
    draw_marks(p, WAITER_PARTS["Exclaim"][0][2])
    return p


def draw_cook(p):
    """The cook: big and red-faced. White double-breasted jacket with the sleeves rolled up,
    a blue-and-white striped butcher's apron over his belly, red neckerchief, a handlebar
    moustache, a tall pleated toque, and a cleaver in his right hand. His right side is +X."""
    for sx in (-1, 1):
        p.part = "LegR" if sx > 0 else "LegL"
        x = sx * 0.11
        p.box((0.15, 0.24, 0.1), (x, 0.03, 0.05), {"side": "black", "top": "charcoal", "front": "black",
                                                   "back": "black"}, bevel=0.03)
        # Checked trousers.
        p.box((0.12, 0.13, 0.42), (x, 0, 0.3), "chrome")
        for row in range(5):
            for col in range(2):
                if (row + col) % 2:
                    for face_y in (0.066, -0.066):
                        p.box((0.05, 0.01, 0.07), (x + (col - 0.5) * 0.06, face_y, 0.14 + row * 0.08), "charcoal")

    p.part = "Body"
    jacket = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome_light"}
    p.box((0.38, 0.26, 0.14), (0, 0, 0.5), "chrome")
    p.prism_xz([(-0.24, 0.54), (0.24, 0.54), (0.3, 0.78), (0.37, 1.03), (0.22, 1.15), (-0.22, 1.15),
                (-0.37, 1.03), (-0.3, 0.78)], -0.17, 0.17, jacket)
    for sx in (-1, 1):
        for z in (0.88, 0.98):
            p.box((0.03, 0.01, 0.03), (sx * 0.085, 0.172, z), "chrome", rot=(0, 45, 0))
    # Red neckerchief, knotted at the front.
    p.box((0.22, 0.2, 0.05), (0, 0, 1.15), "red")
    p.prism_xz([(-0.09, 1.15), (0.09, 1.15), (0.0, 1.04)], 0.168, 0.185, "red")
    p.box((0.05, 0.03, 0.045), (0, 0.19, 1.13), "red_dark", rot=(0, 45, 0))
    # Butcher's apron: broad blue stripes and thin white ones, bulging over the belly.
    belly = [(0.165, 0.8), (0.235, 0.7), (0.255, 0.52), (0.215, 0.3), (0.16, 0.3)]
    x = -0.226
    for i in range(13):
        w = 0.05 if i % 2 == 0 else 0.017
        p.prism(belly, "yz", x, x + w, {"side": "navy", "front": "denim", "top": "denim", "back": "navy",
                                         "bottom": "navy"} if i % 2 == 0 else "white")
        x += w
    p.box((0.62, 0.36, 0.045), (0, 0, 0.8), "navy")
    # Red kitchen rag tucked into the apron strings.
    p.box((0.08, 0.025, 0.2), (0.25, 0.15, 0.7), "red", rot=(0, 10, 0))

    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        # Short white sleeve rolled to the elbow, then a thick bare forearm and a fist.
        p.prism_xz([(sx * 0.29, 1.13), (sx * 0.43, 1.08), (sx * 0.42, 0.84), (sx * 0.33, 0.84)], -0.075, 0.075,
                   jacket)
        p.box((0.105, 0.16, 0.045), (sx * 0.375, 0, 0.845), "chrome_light")
        p.box((0.09, 0.1, 0.24), (sx * 0.375, 0, 0.71), SKIN)
        p.box((0.1, 0.11, 0.1), (sx * 0.375, 0.0, 0.56), "skin", bevel=0.02)
    # The cleaver, held out in front with the blade down.
    p.part = "ArmR"
    p.box((0.035, 0.13, 0.035), (0.375, 0.1, 0.56), "wood")
    p.box((0.02, 0.2, 0.15), (0.375, 0.26, 0.52), {"side": "chrome_light", "top": "chrome", "front": "chrome",
                                                   "back": "chrome", "bottom": "white"})
    p.box((0.024, 0.03, 0.03), (0.375, 0.32, 0.565), "chrome_dark")

    p.part = "Head"
    skin = {"front": "skin", "back": "skin", "top": "skin", "side": "skin_shadow", "bottom": "skin_shadow"}
    p.box((0.13, 0.13, 0.06), (0, 0, 1.19), "skin")
    p.prism_xz([(-0.12, 1.19), (0.12, 1.19), (0.175, 1.27), (0.16, 1.5), (-0.16, 1.5), (-0.175, 1.27)],
               -0.15, 0.15, skin)
    y = 0.15
    for sx in (-1, 1):
        # Small glaring eyes under thick brows that slope down to the middle.
        p.prism_xz([(sx * 0.035, 1.365), (sx * 0.1, 1.385), (sx * 0.1, 1.355), (sx * 0.04, 1.345)],
                   y, y + 0.01, "black")
        p.box((0.11, 0.015, 0.035), (sx * 0.075, y + 0.006, 1.415), "black", rot=(0, -sx * 22, 0))
        # Handlebar moustache, tips curled up.
        p.prism_xz([(0.0, 1.295), (sx * 0.06, 1.29), (sx * 0.135, 1.32), (sx * 0.115, 1.265), (sx * 0.05, 1.255),
                    (0.0, 1.265)], y, y + 0.02, "black")
        p.box((0.02, 0.08, 0.1), (sx * 0.17, -0.03, 1.33), "skin_shadow")  # ears
    p.prism([(y, 1.39), (y + 0.09, 1.31), (y, 1.28)], "yz", -0.04, 0.04, "blush")
    p.box((0.07, 0.01, 0.015), (0, y + 0.004, 1.235), "red_deep")
    # Toque: a band, then a puffed and pleated crown.
    white = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome_light"}
    p.box((0.35, 0.33, 0.08), (0, 0, 1.53), white)
    crown = p.cylinder((0, 0, 1.57), 0.17, 0.22, "white", radius_top=0.23, segments=8)
    pleat(p, crown, "white", "chrome_light", 8)
    p.cylinder((0, 0, 1.79), 0.23, 0.06, "white", radius_top=0.15, segments=8)
    draw_marks(p, COOK_PARTS["Exclaim"][0][2])
    return p


def _legs(p, x, trouser, shade, boot, width=0.1, hip=0.52):
    """Plain trousers and boots."""
    for sx in (-1, 1):
        p.part = "LegR" if sx > 0 else "LegL"
        p.box((width + 0.02, 0.24, 0.1), (sx * x, 0.04, 0.05), {"side": boot, "top": "chrome_dark", "front": boot,
                                                               "back": boot}, bevel=0.025)
        p.box((width, width + 0.01, hip - 0.1), (sx * x, 0, 0.1 + (hip - 0.1) / 2),
              {"side": shade, "front": trouser, "back": trouser, "top": trouser})


def _face(p, y, z, brow="black", brow_tilt=18, eye_z=0.0):
    """Eyes and brows on a flat face at depth y. brow_tilt over 0 frowns."""
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.035, z + eye_z), (sx * 0.1, z + 0.012 + eye_z), (sx * 0.1, z - 0.02 + eye_z),
                    (sx * 0.04, z - 0.025 + eye_z)], y, y + 0.01, "black")
        p.box((0.1, 0.014, 0.026), (sx * 0.072, y + 0.006, z + 0.045 + eye_z), brow, rot=(0, -sx * brow_tilt, 0))


def draw_security(p):
    """The security guard: square and stern. Navy uniform with gold buttons and a badge, a
    peaked cap pulled low, a clip-on tie, and a torch in his right hand."""
    _legs(p, 0.095, "navy", "black", "black", 0.115)
    p.part = "Body"
    p.box((0.34, 0.22, 0.12), (0, 0, 0.53), "navy")
    coat = {"front": "denim", "back": "denim", "top": "denim", "side": "navy", "bottom": "navy"}
    p.prism_xz([(-0.18, 0.55), (0.18, 0.55), (0.22, 0.8), (0.32, 1.08), (0.19, 1.17), (-0.19, 1.17), (-0.32, 1.08),
                (-0.22, 0.8)], -0.14, 0.14, coat)
    p.box((0.44, 0.31, 0.06), (0, 0, 0.62), "black")
    p.box((0.09, 0.02, 0.07), (0, 0.16, 0.62), "gold")
    for x, c in ((-0.155, "charcoal"), (0.165, "charcoal")):
        p.box((0.08, 0.05, 0.12), (x, 0.165, 0.56), c)
    p.prism_xz([(-0.09, 1.17), (0.09, 1.17), (0.0, 0.98)], 0.141, 0.15, "white")
    p.prism_xz([(-0.022, 1.15), (0.022, 1.15), (0.035, 0.86), (0.0, 0.8), (-0.035, 0.86)], 0.15, 0.162, "black")
    p.prism_xz([(-0.18, 1.06), (-0.1, 1.06), (-0.1, 0.99), (-0.14, 0.94), (-0.18, 0.99)], 0.141, 0.156, "gold")
    p.box((0.1, 0.012, 0.035), (0.14, 0.146, 1.02), "white")
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.27, 1.14), (sx * 0.39, 1.09), (sx * 0.38, 0.68), (sx * 0.31, 0.68)], -0.065, 0.065, coat)
        p.box((0.13, 0.15, 0.03), (sx * 0.33, 0, 1.125), "gold", rot=(0, sx * 22, 0))
        p.box((0.09, 0.14, 0.04), (sx * 0.345, 0, 0.7), "gold")
        diamond_hand(p, (sx * 0.345, 0, 0.61), 0.08)
    p.part = "ArmR"
    p.cylinder((0.345, 0.02, 0.6), 0.03, 0.2, "charcoal", segments=8, rot=(-90, 0, 0))
    p.cylinder((0.345, 0.2, 0.6), 0.035, 0.09, {"side": "black", "top": glow("cream")}, radius_top=0.055, segments=8,
               rot=(-90, 0, 0))
    p.part = "Head"
    p.box((0.11, 0.11, 0.06), (0, 0, 1.2), "skin")
    p.prism_xz([(-0.1, 1.21), (0.1, 1.21), (0.155, 1.28), (0.155, 1.52), (-0.155, 1.52), (-0.155, 1.28)], -0.145, 0.145, SKIN)
    y = 0.145
    _face(p, y, 1.4)
    p.prism([(y, 1.4), (y + 0.07, 1.33), (y, 1.31)], "yz", -0.028, 0.028, "skin_shadow")
    p.box((0.13, 0.016, 0.035), (0, y + 0.006, 1.285), "coffee")
    p.box((0.08, 0.01, 0.014), (0, y + 0.004, 1.245), "red_deep")
    for sx in (-1, 1):
        p.box((0.02, 0.07, 0.09), (sx * 0.162, -0.01, 1.38), "skin_shadow")
    p.box((0.32, 0.06, 0.16), (0, -0.13, 1.42), "coffee")
    # Peaked cap: band, badge, wide top and a shiny peak.
    p.box((0.33, 0.31, 0.07), (0, 0, 1.535), "black")
    p.prism_xz([(-0.165, 1.57), (0.165, 1.57), (0.23, 1.66), (0.2, 1.7), (-0.2, 1.7), (-0.23, 1.66)], -0.2, 0.19,
               {"front": "denim", "back": "denim", "top": "navy", "side": "navy", "bottom": "black"})
    p.box((0.29, 0.13, 0.02), (0, 0.2, 1.5), {"top": "chrome_dark", "side": "black"}, rot=(-16, 0, 0))
    p.box((0.07, 0.02, 0.07), (0, 0.198, 1.62), "gold", rot=(0, 45, 0))
    draw_marks(p, SECURITY_PARTS["Exclaim"][0][2])
    return p


def draw_boss(p):
    """The boss: pinstripes over a paunch, a long red tie, a comb-over, a cigar, and a mug of
    coffee that never leaves his left hand."""
    _legs(p, 0.1, "charcoal", "black", "coffee", 0.115)
    p.part = "Body"
    p.box((0.36, 0.24, 0.12), (0, 0, 0.53), "charcoal")
    suit = {"front": "charcoal", "back": "charcoal", "top": "charcoal", "side": "black", "bottom": "black"}
    p.prism_xz([(-0.2, 0.5), (0.2, 0.5), (0.27, 0.74), (0.33, 1.05), (0.2, 1.16), (-0.2, 1.16), (-0.33, 1.05),
                (-0.27, 0.74)], -0.15, 0.15, suit)
    p.prism([(0.15, 1.0), (0.22, 0.8), (0.225, 0.66), (0.15, 0.5)], "yz", -0.17, 0.17, suit)
    for sx in (-1, 1):
        for x in (0.09, 0.15, 0.22):
            p.box((0.008, 0.01, 0.3), (sx * x, -0.151, 0.85), "stone_dark")
        p.box((0.008, 0.01, 0.2), (sx * 0.225, 0.152, 0.92), "stone_dark")
    p.prism_xz([(-0.11, 1.16), (0.11, 1.16), (0.0, 0.93)], 0.151, 0.175, "white")
    tie = [(0.176, 1.13), (0.2, 1.05), (0.248, 0.8), (0.25, 0.64), (0.235, 0.62), (0.23, 0.8), (0.176, 1.02)]
    p.prism(tie, "yz", -0.04, 0.04, {"side": "red_dark", "front": "red", "top": "red", "back": "red_dark", "bottom": "red_dark"})
    p.box((0.07, 0.03, 0.05), (0, 0.185, 1.13), "red_dark")
    p.box((0.08, 0.01, 0.05), (-0.2, 0.156, 1.02), "white")
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        if sx > 0:
            p.prism_xz([(0.28, 1.12), (0.4, 1.06), (0.4, 0.68), (0.32, 0.68)], -0.07, 0.07, suit)
            p.box((0.085, 0.13, 0.03), (0.36, 0, 0.67), "white")
            diamond_hand(p, (0.36, 0, 0.61), 0.085)
        else:
            shoulder, elbow, wrist = (-0.33, 0.0, 1.08), (-0.39, -0.02, 0.8), (-0.3, 0.27, 0.86)
            limb(p, shoulder, elbow, (0.12, 0.13), suit)
            limb(p, elbow, wrist, (0.1, 0.11), suit)
            p.box((0.085, 0.085, 0.085), (-0.29, 0.3, 0.87), "skin", rot=(0, 45, 0))
            p.cylinder((-0.28, 0.36, 0.83), 0.055, 0.12, {"side": "white", "top": "coffee"}, segments=8)
    p.part = "Head"
    p.box((0.13, 0.13, 0.05), (0, 0, 1.19), "skin")
    p.prism_xz([(-0.13, 1.19), (0.13, 1.19), (0.175, 1.27), (0.15, 1.5), (0.1, 1.55), (-0.1, 1.55), (-0.15, 1.5),
                (-0.175, 1.27)], -0.145, 0.145, SKIN)
    y = 0.145
    _face(p, y, 1.4, "chrome_dark", 24)
    p.prism([(y, 1.4), (y + 0.08, 1.33), (y, 1.3)], "yz", -0.035, 0.035, "blush")
    p.box((0.12, 0.01, 0.018), (0, y + 0.004, 1.25), "red_deep")
    p.cylinder((-0.05, y, 1.25), 0.02, 0.13, {"side": "wood", "top": glow("orange")}, segments=6, rot=(-90, 0, 12))
    for sx in (-1, 1):
        p.box((0.02, 0.07, 0.1), (sx * 0.168, 0, 1.37), "skin_shadow")
        p.box((0.03, 0.2, 0.12), (sx * 0.155, -0.05, 1.47), "chrome_dark")
    p.box((0.3, 0.05, 0.2), (0, -0.14, 1.42), "chrome_dark")
    for i in range(5):          # five hairs, doing their best
        p.box((0.2, 0.018, 0.012), (0.01, -0.09 + i * 0.045, 1.556), "charcoal", rot_z=-12)
    draw_marks(p, BOSS_PARTS["Exclaim"][0][2])
    return p


def _hi_vis(p, outline, depth, z0, z1, col, shade):
    """A waistcoat over a body outline, with two silver bands."""
    vest = {"front": col, "back": col, "top": col, "side": shade, "bottom": shade}
    p.prism_xz(outline, -depth, depth, vest)
    for z, w in ((z0, 0.5), (z1, 0.58)):
        p.box((w, depth * 2 + 0.02, 0.05), (0, 0, z), {"front": "white", "back": "white", "side": "chrome_light"})


def _hard_hat(p, z, col, shade, w=0.35):
    p.box((w + 0.05, 0.42, 0.025), (0, 0.02, z), {"top": col, "side": shade, "bottom": shade}, bevel=0.01)
    dome = p.cylinder((0, 0, z + 0.01), w / 2 + 0.005, 0.1, col, radius_top=w / 2 - 0.035, segments=10)
    pleat(p, dome, col, shade, 10)
    p.cylinder((0, 0, z + 0.11), w / 2 - 0.035, 0.05, col, radius_top=0.06, segments=10)
    p.box((0.06, 0.3, 0.05), (0, 0, z + 0.135), {"top": col, "side": shade}, bevel=0.01)


def draw_foreman(p):
    """The foreman: lean and shouty. Shirt and tie under a yellow hi-vis waistcoat, a white hard
    hat, a big moustache, and a clipboard hugged in his left arm."""
    _legs(p, 0.09, "tan", "bark", "wood", 0.105)
    p.part = "Body"
    p.box((0.31, 0.2, 0.12), (0, 0, 0.53), "bark")
    _hi_vis(p, [(-0.17, 0.56), (0.17, 0.56), (0.2, 0.82), (0.29, 1.08), (0.17, 1.16), (-0.17, 1.16), (-0.29, 1.08),
                (-0.2, 0.82)], 0.13, 0.68, 0.88, "lime", "lime_dark")
    p.prism_xz([(-0.09, 1.16), (0.09, 1.16), (0.0, 0.94)], 0.131, 0.142, "white")
    p.prism_xz([(-0.02, 1.14), (0.02, 1.14), (0.03, 0.96), (0.0, 0.92), (-0.03, 0.96)], 0.142, 0.152, "blue")
    p.box((0.02, 0.012, 0.09), (0.16, 0.136, 1.02), "blue")
    sleeve = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome_light"}
    p.part = "ArmR"
    p.prism_xz([(0.25, 1.13), (0.35, 1.09), (0.35, 0.86), (0.29, 0.86)], -0.06, 0.06, sleeve)
    p.box((0.07, 0.08, 0.2), (0.32, 0, 0.77), SKIN)
    diamond_hand(p, (0.32, 0, 0.62), 0.08)
    p.part = "ArmL"
    shoulder, elbow, wrist = (-0.29, 0.0, 1.09), (-0.38, 0.0, 0.84), (-0.26, 0.2, 0.86)
    limb(p, shoulder, elbow, (0.1, 0.11), sleeve)
    limb(p, elbow, wrist, (0.075, 0.08), "skin")
    p.box((0.24, 0.03, 0.32), (-0.24, 0.24, 0.96), {"front": "wood", "side": "wood", "top": "chrome", "back": "wood"},
          rot=(-12, 0, 0))
    p.box((0.2, 0.01, 0.26), (-0.24, 0.219, 0.955), "white", rot=(-12, 0, 0))
    p.part = "Head"
    p.box((0.1, 0.1, 0.06), (0, 0, 1.19), "skin")
    p.prism_xz([(-0.07, 1.2), (0.07, 1.2), (0.145, 1.29), (0.15, 1.52), (-0.15, 1.52), (-0.145, 1.29)], -0.14, 0.14, SKIN)
    y = 0.14
    _face(p, y, 1.41, "crust_dark", 24)
    p.prism([(y, 1.41), (y + 0.09, 1.34), (y, 1.32)], "yz", -0.025, 0.025, "skin_shadow")
    # A moustache like a yard brush.
    p.prism_xz([(-0.1, 1.31), (0.1, 1.31), (0.12, 1.245), (-0.12, 1.245)], y, y + 0.035, "crust_dark")
    p.box((0.06, 0.01, 0.015), (0, y + 0.004, 1.228), "red_deep")
    for sx in (-1, 1):
        p.box((0.02, 0.06, 0.09), (sx * 0.156, -0.01, 1.38), "skin_shadow")
    p.box((0.31, 0.05, 0.14), (0, -0.125, 1.43), "crust_dark")
    _hard_hat(p, 1.53, "white", "chrome_light")
    draw_marks(p, FOREMAN_PARTS["Exclaim"][0][2])
    return p


def draw_builder(p):
    """The builder: built like a shed. Orange hi-vis over a checked shirt, jeans, stubble, a
    yellow hard hat, and a lump hammer in his right fist."""
    _legs(p, 0.12, "blue", "denim", "crust_dark", 0.14, 0.5)
    p.part = "Body"
    p.box((0.42, 0.28, 0.13), (0, 0, 0.5), "denim")
    p.box((0.44, 0.3, 0.05), (0, 0, 0.57), "wood")
    for x in (-0.18, 0.05):
        p.box((0.12, 0.05, 0.15), (x, 0.165, 0.52), "crust_dark")
    p.box((0.03, 0.03, 0.16), (0.05, 0.18, 0.6), "mustard")
    _hi_vis(p, [(-0.24, 0.58), (0.24, 0.58), (0.3, 0.8), (0.37, 1.04), (0.22, 1.16), (-0.22, 1.16), (-0.37, 1.04),
                (-0.3, 0.8)], 0.18, 0.7, 0.92, "orange", "red")
    p.prism_xz([(-0.1, 1.16), (0.1, 1.16), (0.0, 1.0)], 0.181, 0.19, "leaf")
    shirt = {"front": "leaf", "back": "leaf", "top": "leaf", "side": "leaf_dark", "bottom": "leaf_dark"}
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.3, 1.13), (sx * 0.45, 1.07), (sx * 0.44, 0.84), (sx * 0.34, 0.84)], -0.08, 0.08, shirt)
        for z in (0.92, 1.02):
            p.box((0.13, 0.172, 0.018), (sx * 0.385, 0, z), "leaf_dark")
        p.box((0.1, 0.11, 0.24), (sx * 0.39, 0, 0.72), SKIN)
        p.box((0.115, 0.125, 0.11), (sx * 0.39, 0, 0.56), "tan", bevel=0.02)
    p.part = "ArmR"
    p.box((0.035, 0.34, 0.035), (0.39, 0.14, 0.56), "crust")
    p.box((0.09, 0.1, 0.2), (0.39, 0.32, 0.56), {"side": "iron_light", "top": "chrome", "front": "iron", "back": "iron",
                                                "bottom": "chrome"})
    p.part = "Head"
    p.box((0.16, 0.15, 0.06), (0, 0, 1.18), "skin")
    p.prism_xz([(-0.13, 1.18), (0.13, 1.18), (0.175, 1.25), (0.165, 1.49), (-0.165, 1.49), (-0.175, 1.25)], -0.15, 0.15, SKIN)
    y = 0.15
    _face(p, y, 1.38, "coffee", 20)
    p.prism([(y, 1.38), (y + 0.075, 1.31), (y, 1.28)], "yz", -0.045, 0.045, "blush")
    p.prism_xz([(-0.165, 1.29), (0.165, 1.29), (0.172, 1.25), (0.128, 1.185), (-0.128, 1.185), (-0.172, 1.25)], y, y + 0.008,
               "tan")
    p.box((0.1, 0.012, 0.018), (0, y + 0.008, 1.245), "red_deep")
    for sx in (-1, 1):
        p.box((0.025, 0.08, 0.1), (sx * 0.175, -0.02, 1.34), "skin_shadow")
    p.box((0.33, 0.05, 0.16), (0, -0.135, 1.41), "coffee")
    _hard_hat(p, 1.5, "mustard", "gold", 0.38)
    draw_marks(p, BUILDER_PARTS["Exclaim"][0][2])
    return p


def draw_watchman(p):
    """The night watchman: old, stooped and wrapped up. A long brown greatcoat, a muffler, a
    flat cap, a walrus moustache, a ring of keys, and a lantern in his right hand."""
    _legs(p, 0.09, "charcoal", "black", "black", 0.11)
    p.part = "Body"
    coat = {"front": "bark", "back": "bark", "top": "bark", "side": "coffee", "bottom": "coffee"}
    p.prism_xz([(-0.25, 0.3), (0.25, 0.3), (0.21, 0.78), (0.3, 1.05), (0.18, 1.16), (-0.18, 1.16), (-0.3, 1.05),
                (-0.21, 0.78)], -0.15, 0.15, coat)
    p.box((0.46, 0.32, 0.05), (0, 0, 0.75), "coffee")
    p.box((0.08, 0.02, 0.07), (0, 0.165, 0.75), "gold")
    for z in (0.42, 0.56, 0.88, 1.0):
        for sx in (-1, 1):
            p.box((0.035, 0.014, 0.035), (sx * 0.07, 0.155, z), "gold")
    p.box((0.32, 0.33, 0.1), (0, 0.0, 1.14), {"side": "leaf_dark", "front": "leaf", "back": "leaf", "top": "leaf"}, bevel=0.03)
    p.box((0.1, 0.03, 0.3), (-0.09, 0.17, 1.0), "leaf", rot=(0, 6, 0))
    p.box((0.1, 0.034, 0.05), (-0.105, 0.17, 0.87), "leaf_pale", rot=(0, 6, 0))
    for i in range(3):
        p.box((0.022, 0.02, 0.13), (-0.21 + i * 0.03, 0.17, 0.65), "gold", rot=(0, 14 * (i - 1), 0))
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.25, 1.12), (sx * 0.38, 1.05), (sx * 0.38, 0.66), (sx * 0.29, 0.66)], -0.07, 0.07, coat)
        p.box((0.11, 0.15, 0.05), (sx * 0.335, 0, 0.69), "coffee")
        diamond_hand(p, (sx * 0.335, 0, 0.6), 0.08)
    p.part = "ArmR"
    stroke(p, 0.29, 0.52, 0.335, 0.58, 0.03, 0.05, "black", 0.014)
    stroke(p, 0.38, 0.52, 0.335, 0.58, 0.03, 0.05, "black", 0.014)
    p.cylinder((0.335, 0.04, 0.48), 0.07, 0.04, "charcoal", radius_top=0.03, segments=8)
    p.cylinder((0.335, 0.04, 0.34), 0.055, 0.14, {"side": glow("mustard"), "top": glow("mustard")}, segments=8)
    p.cylinder((0.335, 0.04, 0.3), 0.075, 0.04, "charcoal", segments=8)
    p.part = "Head"
    p.prism_xz([(-0.1, 1.2), (0.1, 1.2), (0.15, 1.27), (0.15, 1.5), (-0.15, 1.5), (-0.15, 1.27)], -0.14, 0.14, SKIN)
    y = 0.14
    _face(p, y, 1.4, "chrome_light", -8)
    p.prism([(y, 1.39), (y + 0.09, 1.32), (y, 1.3)], "yz", -0.035, 0.035, "blush")
    for sx in (-1, 1):
        p.prism_xz([(0, 1.315), (sx * 0.12, 1.29), (sx * 0.135, 1.21), (sx * 0.02, 1.25)], y, y + 0.03, "chrome_light")
        p.box((0.02, 0.08, 0.1), (sx * 0.157, 0, 1.38), "skin_shadow")
        p.box((0.035, 0.12, 0.13), (sx * 0.145, -0.04, 1.43), "chrome_light")
    p.box((0.306, 0.05, 0.16), (0, -0.135, 1.42), "chrome_light")
    # Flat cap, with its peak pulled down.
    p.prism([(-0.2, 1.48), (0.2, 1.48), (0.17, 1.56), (-0.12, 1.62), (-0.2, 1.58)], "yz", -0.185, 0.185,
            {"side": "olive", "top": "coffee", "front": "olive", "back": "olive", "bottom": "black"})
    p.box((0.27, 0.13, 0.025), (0, 0.24, 1.485), {"top": "olive", "side": "coffee"}, rot=(-12, 0, 0))
    draw_marks(p, WATCHMAN_PARTS["Exclaim"][0][2])
    return p


def draw_curator(p):
    """The curator: thin, prim and horrified. A plum velvet jacket and a spotted bow tie, tufts
    of white hair, half-moon glasses, white gloves, and a feather duster in his right hand."""
    _legs(p, 0.075, "charcoal", "black", "black", 0.085, 0.54)
    p.part = "Body"
    p.box((0.26, 0.2, 0.12), (0, 0, 0.55), "charcoal")
    velvet = {"front": "purple", "back": "purple", "top": "purple", "side": "plum", "bottom": "plum"}
    p.prism_xz([(-0.2, 0.52), (0.2, 0.52), (0.16, 0.8), (0.25, 1.1), (0.15, 1.18), (-0.15, 1.18), (-0.25, 1.1),
                (-0.16, 0.8)], -0.12, 0.12, velvet)
    p.prism_xz([(-0.08, 1.18), (0.08, 1.18), (0.0, 0.86)], 0.121, 0.13, "white")
    p.prism_xz([(-0.045, 0.98), (0.045, 0.98), (0.0, 0.8)], 0.13, 0.137, "gold")
    for sx in (-1, 1):
        p.prism_xz([(0, 1.13), (sx * 0.1, 1.18), (sx * 0.1, 1.07)], 0.126, 0.155, "mint")
        p.prism_xz([(sx * 0.02, 0.84), (sx * 0.12, 1.18), (sx * 0.08, 1.18)], 0.13, 0.139, "plum")
    p.box((0.05, 0.03, 0.05), (0, 0.15, 1.125), "leaf")
    p.box((0.08, 0.012, 0.05), (-0.13, 0.126, 1.0), "mint")
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.21, 1.14), (sx * 0.31, 1.09), (sx * 0.31, 0.7), (sx * 0.24, 0.7)], -0.055, 0.055, velvet)
        p.box((0.08, 0.12, 0.03), (sx * 0.275, 0, 0.69), "white")
        p.box((0.075, 0.075, 0.075), (sx * 0.275, 0, 0.63), "white", rot=(0, 45, 0))
    p.part = "ArmR"
    limb(p, (0.275, -0.06, 0.63), (0.275, 0.24, 0.63), (0.025, 0.025), "wood")
    for i, c in enumerate(("pink", "white", "neon_pink", "white", "pink", "white", "neon_pink")):
        a = 2 * math.pi * i / 7
        limb(p, (0.275, 0.22, 0.63), (0.275 + 0.09 * math.cos(a), 0.48, 0.63 + 0.09 * math.sin(a)), (0.08, 0.05), c)
    limb(p, (0.275, 0.24, 0.63), (0.275, 0.53, 0.63), (0.09, 0.09), "white")
    p.part = "Head"
    p.box((0.09, 0.09, 0.08), (0, 0, 1.21), "skin")
    p.prism_xz([(-0.05, 1.22), (0.05, 1.22), (0.13, 1.33), (0.15, 1.54), (0.09, 1.64), (-0.09, 1.64), (-0.15, 1.54),
                (-0.13, 1.33)], -0.14, 0.14, SKIN)
    y = 0.14
    _face(p, y, 1.45, "white", -20)
    p.prism([(y, 1.46), (y + 0.1, 1.37), (y, 1.35)], "yz", -0.022, 0.022, "skin_shadow")
    p.box((0.07, 0.01, 0.016), (0, y + 0.004, 1.285), "red_deep")
    for sx in (-1, 1):
        p.box((0.095, 0.02, 0.016), (sx * 0.07, y + 0.03, 1.4), "gold")
        p.box((0.09, 0.012, 0.035), (sx * 0.07, y + 0.03, 1.38), glow("neon_blue"))
        p.box((0.012, 0.16, 0.014), (sx * 0.148, y - 0.05, 1.41), "gold")
        p.box((0.02, 0.07, 0.1), (sx * 0.15, 0, 1.42), "skin_shadow")
        for dz, dy in ((0.0, -0.02), (0.08, -0.07), (0.03, -0.12)):
            p.box((0.12, 0.12, 0.12), (sx * 0.185, dy, 1.48 + dz), {"top": "white", "side": "chrome_light"}, rot=(20, 45, 20))
    draw_marks(p, CURATOR_PARTS["Exclaim"][0][2])
    return p


def draw_doctor(p):
    """The doctor: a long white coat worn open over a shirt and tie, a stethoscope, a mirror on
    the forehead, silver hair, and a clipboard under the left arm."""
    _legs(p, 0.085, "navy", "black", "coffee", 0.1, 0.54)
    p.part = "Body"
    p.box((0.3, 0.2, 0.14), (0, 0, 0.56), "navy")
    coat = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome"}
    p.prism_xz([(-0.25, 0.4), (0.25, 0.4), (0.21, 0.8), (0.3, 1.1), (0.18, 1.18), (-0.18, 1.18), (-0.3, 1.1),
                (-0.21, 0.8)], -0.14, 0.14, coat)
    p.prism_xz([(-0.06, 0.41), (0.06, 0.41), (0.1, 1.18), (-0.1, 1.18)], 0.141, 0.147, "sky")
    p.prism_xz([(-0.07, 0.41), (0.07, 0.41), (0.065, 0.62), (-0.065, 0.62)], 0.147, 0.152, "navy")
    p.prism_xz([(-0.022, 1.16), (0.022, 1.16), (0.036, 0.82), (0.0, 0.76), (-0.036, 0.82)], 0.147, 0.158, "red_dark")
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.07, 0.8), (sx * 0.17, 1.18), (sx * 0.1, 1.18)], 0.147, 0.156, "chrome_light")
        stroke(p, sx * 0.13, 1.17, sx * 0.1, 0.96, 0.157, 0.172, "charcoal", 0.022)
        p.box((0.1, 0.012, 0.1), (sx * 0.15, 0.146, 0.66), "chrome_light")
    stroke(p, 0.1, 0.96, 0.13, 0.86, 0.157, 0.172, "charcoal", 0.022)
    p.box((0.055, 0.03, 0.055), (0.135, 0.165, 0.84), "chrome", rot=(0, 45, 0))
    p.box((0.012, 0.02, 0.09), (-0.17, 0.15, 1.0), "blue")
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        if sx > 0:
            p.prism_xz([(0.25, 1.14), (0.37, 1.08), (0.36, 0.68), (0.29, 0.68)], -0.06, 0.06, coat)
            diamond_hand(p, (0.325, 0, 0.61), 0.08)
        else:
            limb(p, (-0.31, 0.0, 1.09), (-0.35, -0.03, 0.82), (0.11, 0.12), coat)
            limb(p, (-0.35, -0.03, 0.82), (-0.26, 0.2, 0.8), (0.09, 0.1), coat)
            p.box((0.08, 0.08, 0.08), (-0.25, 0.23, 0.8), "skin", rot=(0, 45, 0))
            p.box((0.03, 0.3, 0.38), (-0.42, 0.13, 0.88), {"side": "crust_dark", "front": "crust_dark", "top": "crust_dark"}, rot=(0, 8, 0))
            p.box((0.012, 0.25, 0.31), (-0.442, 0.13, 0.875), "white", rot=(0, 8, 0))
            p.box((0.03, 0.1, 0.04), (-0.446, 0.13, 1.05), "chrome", rot=(0, 8, 0))
    p.part = "Head"
    p.box((0.1, 0.1, 0.07), (0, 0, 1.21), "skin")
    p.prism_xz([(-0.07, 1.21), (0.07, 1.21), (0.15, 1.31), (0.145, 1.55), (-0.145, 1.55), (-0.15, 1.31)], -0.145, 0.145, SKIN)
    y = 0.145
    _face(p, y, 1.42, "chrome_dark", 10)
    p.prism([(y, 1.42), (y + 0.085, 1.34), (y, 1.32)], "yz", -0.025, 0.025, "skin_shadow")
    p.box((0.08, 0.01, 0.016), (0, y + 0.004, 1.265), "red_deep")
    hair = {"top": "chrome_light", "side": "chrome", "front": "chrome_light", "back": "chrome", "bottom": "chrome_dark"}
    p.prism([(-0.19, 1.36), (-0.14, 1.36), (-0.1, 1.53), (0.17, 1.53), (0.15, 1.63), (-0.1, 1.66), (-0.19, 1.56)], "yz", -0.165, 0.165, hair)
    for sx in (-1, 1):
        p.box((0.02, 0.07, 0.09), (sx * 0.159, -0.01, 1.4), "skin_shadow")
        p.box((0.03, 0.1, 0.12), (sx * 0.15, -0.06, 1.48), "chrome")
    p.box((0.345, 0.35, 0.03), (0, -0.01, 1.545), "charcoal")
    p.cylinder((0.0, 0.165, 1.57), 0.07, 0.02, {"top": "chrome_light", "side": "chrome_dark"}, segments=10, rot=(-90, 0, 0))
    p.cylinder((0.0, 0.18, 1.57), 0.02, 0.01, "black", segments=6, rot=(-90, 0, 0))
    draw_marks(p, DOCTOR_PARTS["Exclaim"][0][2])
    return p


def draw_nurse(p):
    """The nurse: brisk, in mint scrubs, with a bun under a paper cap, a fob watch, sensible
    white shoes, and an enormous syringe in her right hand."""
    _legs(p, 0.085, "teal", "teal_dark", "white", 0.105, 0.5)
    p.part = "Body"
    p.box((0.32, 0.22, 0.12), (0, 0, 0.52), "teal")
    tunic = {"front": "scrubs", "back": "scrubs", "top": "scrubs", "side": "teal", "bottom": "teal"}
    p.prism_xz([(-0.23, 0.52), (0.23, 0.52), (0.17, 0.8), (0.27, 1.06), (0.16, 1.14), (-0.16, 1.14), (-0.27, 1.06),
                (-0.17, 0.8)], -0.13, 0.13, tunic)
    p.box((0.37, 0.28, 0.05), (0, 0, 0.8), "white")
    p.prism_xz([(-0.08, 1.14), (0.08, 1.14), (0.0, 1.0)], 0.131, 0.138, "skin")
    p.box((0.05, 0.015, 0.06), (-0.12, 0.138, 0.98), "gold")
    p.box((0.04, 0.02, 0.04), (-0.12, 0.139, 0.93), "white")
    for sx in (-1, 1):
        p.box((0.1, 0.012, 0.09), (sx * 0.12, 0.136, 0.64), "teal")
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.22, 1.11), (sx * 0.34, 1.05), (sx * 0.33, 0.9), (sx * 0.25, 0.9)], -0.065, 0.065, tunic)
        p.box((0.075, 0.085, 0.27), (sx * 0.295, 0, 0.78), SKIN)
        diamond_hand(p, (sx * 0.295, 0, 0.6), 0.08)
        p.part = "Body"
    p.part = "ArmR"
    p.cylinder((0.295, 0.0, 0.6), 0.045, 0.26, {"side": glow("leaf_light"), "top": "white"}, segments=8, rot=(-90, 0, 0))
    p.cylinder((0.295, 0.26, 0.6), 0.05, 0.03, "white", segments=8, rot=(-90, 0, 0))
    p.cylinder((0.295, 0.29, 0.6), 0.014, 0.16, "chrome_light", radius_top=0.004, segments=6, rot=(-90, 0, 0))
    p.cylinder((0.295, -0.12, 0.6), 0.02, 0.12, "chrome", segments=6, rot=(-90, 0, 0))
    p.cylinder((0.295, -0.14, 0.6), 0.05, 0.02, "white", segments=8, rot=(-90, 0, 0))
    p.part = "Head"
    p.box((0.1, 0.1, 0.07), (0, 0, 1.17), "skin")
    p.prism_xz([(-0.06, 1.17), (0.06, 1.17), (0.145, 1.27), (0.15, 1.48), (-0.15, 1.48), (-0.145, 1.27)], -0.14, 0.14, SKIN)
    y = 0.14
    _face(p, y, 1.37, "wood", 14)
    p.prism([(y, 1.37), (y + 0.06, 1.31), (y, 1.29)], "yz", -0.022, 0.022, "skin_shadow")
    p.prism_xz([(-0.04, 1.235), (0.04, 1.235), (0.0, 1.215)], y, y + 0.01, "red")
    hair = {"top": "crust_dark", "side": "wood", "front": "crust_dark", "back": "wood", "bottom": "wood"}
    p.prism([(-0.18, 1.24), (-0.12, 1.24), (-0.06, 1.46), (0.165, 1.46), (0.14, 1.55), (-0.1, 1.57), (-0.18, 1.48)], "yz", -0.165, 0.165, hair)
    p.box((0.18, 0.18, 0.18), (0, -0.21, 1.5), hair, bevel=0.05)
    for sx in (-1, 1):
        p.box((0.03, 0.1, 0.18), (sx * 0.152, 0.03, 1.4), "wood")
    cap = {"front": "white", "back": "white", "top": "white", "side": "chrome_light", "bottom": "chrome"}
    p.prism_xz([(-0.15, 1.55), (0.15, 1.55), (0.19, 1.68), (-0.19, 1.68)], -0.02, 0.14, cap)
    p.box((0.09, 0.012, 0.03), (0, 0.146, 1.615), "red")
    p.box((0.03, 0.0125, 0.09), (0, 0.1465, 1.615), "red")
    draw_marks(p, NURSE_PARTS["Exclaim"][0][2])
    return p


def draw_porter(p):
    """The porter: big and slow, in a burgundy jacket with a gold belt, a pillbox cap and a
    lantern jaw, pushing a mop along with his right hand."""
    _legs(p, 0.115, "charcoal", "black", "black", 0.13, 0.5)
    p.part = "Body"
    p.box((0.4, 0.27, 0.12), (0, 0, 0.51), "charcoal")
    jacket = {"front": "wine", "back": "wine", "top": "wine", "side": "maroon", "bottom": "maroon"}
    p.prism_xz([(-0.24, 0.54), (0.24, 0.54), (0.29, 0.82), (0.36, 1.05), (0.21, 1.16), (-0.21, 1.16), (-0.36, 1.05),
                (-0.29, 0.82)], -0.17, 0.17, jacket)
    p.box((0.54, 0.36, 0.05), (0, 0, 0.68), "gold")
    p.box((0.014, 0.014, 0.44), (0, 0.174, 0.92), "gold")
    p.prism_xz([(-0.1, 1.16), (0.1, 1.16), (0.0, 1.04)], 0.171, 0.177, "white")
    p.box((0.13, 0.014, 0.05), (-0.17, 0.175, 0.98), "white")
    for i in range(3):
        p.box((0.022, 0.022, 0.12), (0.2 + i * 0.03, 0.185, 0.6), "gold", rot=(0, 12 * (i - 1), 0))
    for sx in (-1, 1):
        p.part = "ArmR" if sx > 0 else "ArmL"
        p.prism_xz([(sx * 0.29, 1.13), (sx * 0.44, 1.06), (sx * 0.42, 0.68), (sx * 0.33, 0.68)], -0.075, 0.075, jacket)
        p.box((0.11, 0.17, 0.04), (sx * 0.378, 0, 0.7), "gold")
        diamond_hand(p, (sx * 0.38, 0, 0.61), 0.1)
    p.part = "ArmR"
    limb(p, (0.38, -0.12, 1.12), (0.38, 0.22, 0.16), (0.035, 0.035), "crust")
    p.box((0.16, 0.09, 0.05), (0.38, 0.235, 0.14), "blue", rot=(20, 0, 0))
    for i in range(6):
        a = 2 * math.pi * i / 6
        limb(p, (0.38 + 0.04 * math.cos(a), 0.24, 0.14), (0.38 + 0.12 * math.cos(a), 0.27 + 0.11 * math.sin(a), 0.03),
             (0.07, 0.05), "chrome_light" if i % 2 else "white")
    p.part = "Head"
    p.box((0.15, 0.14, 0.06), (0, 0, 1.18), "skin")
    p.prism_xz([(-0.12, 1.17), (0.12, 1.17), (0.165, 1.25), (0.15, 1.48), (-0.15, 1.48), (-0.165, 1.25)], -0.145, 0.145, SKIN)
    y = 0.145
    _face(p, y, 1.38, "black", 4)
    p.prism([(y, 1.38), (y + 0.08, 1.31), (y, 1.28)], "yz", -0.04, 0.04, "skin_shadow")
    p.box((0.1, 0.012, 0.018), (0, y + 0.005, 1.23), "red_deep")
    for sx in (-1, 1):
        p.box((0.025, 0.08, 0.1), (sx * 0.165, -0.01, 1.36), "skin_shadow")
        p.box((0.02, 0.09, 0.14), (sx * 0.155, 0.03, 1.38), "black")
    p.box((0.3, 0.05, 0.18), (0, -0.14, 1.4), "black")
    p.cylinder((0, 0, 1.48), 0.19, 0.13, {"side": "wine", "top": "wine"}, radius_top=0.18, segments=10)
    p.cylinder((0, 0, 1.5), 0.196, 0.035, "gold", segments=10)
    p.box((0.05, 0.02, 0.06), (0, 0.19, 1.57), "gold")
    draw_marks(p, PORTER_PARTS["Exclaim"][0][2])
    return p


GUARDS = {
    "waiter": (draw_waiter, WAITER_PARTS),
    "cook": (draw_cook, COOK_PARTS),
    "security": (draw_security, SECURITY_PARTS),
    "boss": (draw_boss, BOSS_PARTS),
    "foreman": (draw_foreman, FOREMAN_PARTS),
    "builder": (draw_builder, BUILDER_PARTS),
    "watchman": (draw_watchman, WATCHMAN_PARTS),
    "curator": (draw_curator, CURATOR_PARTS),
    "doctor": (draw_doctor, DOCTOR_PARTS),
    "nurse": (draw_nurse, NURSE_PARTS),
    "porter": (draw_porter, PORTER_PARTS),
}


def export_guard(name):
    draw, parts = GUARDS[name]
    export_rig(os.path.join(GUARD_DIR, name + ".glb"), draw, parts)


def write_wrapper_scene(name):
    path = os.path.join(SCENE_DIR, name + ".tscn")
    if os.path.exists(path):
        return
    os.makedirs(SCENE_DIR, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write('[gd_scene format=3]\n\n'
                f'[ext_resource type="PackedScene" path="res://assets/characters/concepts/{name}.glb" '
                'id="1_model"]\n\n'
                f'[node name="{kit.camel(name)}" instance=ExtResource("1_model")]\n')


def export(prop):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = [kit.palette_material("Palette"), kit.palette_material("PaletteGlow", emissive=True)]
    objs = prop.build_objects(materials)
    for o in objs:
        o.select_set(True)
    path = os.path.join(OUT_DIR, prop.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE")
    kit.write_import_settings(path, prop.material_names)
    write_wrapper_scene(prop.name)
    tris = sum(len(p.vertices) - 2 for p in objs[0].data.polygons)
    print(f"BUILT {prop.name}: {tris} tris, materials {prop.material_names} -> {path}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = argv or ["player", *DISGUISES, *GUARDS, *CONCEPTS]
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in names:
        if name == "player":
            export_player()
        elif name in DISGUISES:
            export_disguise(DISGUISES[name])
        elif name in GUARDS:
            export_guard(name)
        elif name in CONCEPTS:
            export(CONCEPTS[name]())
        else:
            raise SystemExit(f"Unknown model {name!r}. Known: player, {', '.join([*DISGUISES, *GUARDS, *CONCEPTS])}")


if __name__ == "__main__":
    main()
