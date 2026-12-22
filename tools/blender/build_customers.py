"""Build the seated customers and the things they eat, drink and read, in Blender from code.

Run headless from the repo root (Blender isn't on PATH):

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_customers.py                       # everything
    ... --python tools/blender/build_customers.py -- trucker burger     # just some

Customers go to assets/characters/customers/<name>.glb, jointed for
scenes/characters/customer/customer.gd to animate. Food, drinks and the menu go to
assets/props/food/<name>.glb. A dish has two parts, Plate and Food, so the food can be
eaten off the plate; a drink or the menu is one mesh.

Same style and kit as the guards and the player (build_characters.py): one flat Resurrect
64 colour per face, sharp shoulders, six-sided heads. Conventions for the customers:
- Blender units = game units. Z up, they face +Y (-Z in Godot).
- The origin is on the seat, under the hips. Knees are bent, thighs along +Y.
- Arms hang straight down in the model and have an elbow (ArmL > ForeL), so the game can
  put a hand anywhere with inverse kinematics. The end of each forearm is the hand.
- No red caps, black waistcoats or mustard coats: those are the guards and the player.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_characters as chars  # noqa: E402
import build_diner_props as kit  # noqa: E402
from build_characters import limb, stroke  # noqa: E402

CUSTOMER_DIR = os.path.join(kit.ROOT, "assets", "characters", "customers")
FOOD_DIR = os.path.join(kit.ROOT, "assets", "props", "food")

kit.PAL.update({
    "plum": 49,
    "purple": 51,
    "lilac": 53,
    "pink": 57,
    "blond": 23,
    "hair_brown": 20,
    "grass": 32,
    "steak": 10,
    "gold": 23,
})

# Joint positions, shared by every customer. customer.gd reads them off the rig.
HIP_Z = 0.06
SHOULDER = (0.27, 0.54)
NECK_Z = 0.61
UPPER = 0.27
FORE = 0.27
KNEE = (0.1, 0.36, 0.06)
FOOT_Z = -0.41

CUSTOMER_PARTS = {
    "Legs": ((0.0, 0.0, HIP_Z), None),
    "ShinL": ((-KNEE[0], KNEE[1], KNEE[2]), None),
    "ShinR": ((KNEE[0], KNEE[1], KNEE[2]), None),
    "Body": ((0.0, 0.0, HIP_Z), None),
    "Head": ((0.0, 0.0, NECK_Z), "Body"),
    "ArmL": ((-SHOULDER[0], 0.0, SHOULDER[1]), "Body"),
    "ArmR": ((SHOULDER[0], 0.0, SHOULDER[1]), "Body"),
    "ForeL": ((-SHOULDER[0], 0.0, SHOULDER[1] - UPPER), "ArmL"),
    "ForeR": ((SHOULDER[0], 0.0, SHOULDER[1] - UPPER), "ArmR"),
}

# Skin tones: lit side, shaded side.
FAIR = ("skin", "skin_shadow")
TAN = ("crust", "crust_dark")
DEEP = ("crust_dark", "hair_brown")


def two_tone(light, dark):
    return {"front": light, "back": light, "top": light, "side": dark, "bottom": dark}


# ---------------------------------------------------------------------------
# Shared body
# ---------------------------------------------------------------------------

def seated_body(p, top, legs, shoes, skin, width=1.0, sleeve=None, bare_forearms=False, skirt=None):
    """Hips to shoulders, bent legs and jointed arms. top, legs and skirt are (light, dark)
    colour pairs. width widens the torso only, so the joints stay where they are."""
    cloth, trousers = two_tone(*top), two_tone(*legs)
    p.part = "Legs"
    p.box((0.32, 0.2, 0.13), (0, 0.0, 0.066), trousers if skirt is None else two_tone(*skirt))
    for sx in (-1, 1):
        x = sx * KNEE[0]
        if skirt is None:
            limb(p, (x, 0.05, 0.062), (x, KNEE[1] + 0.04, 0.062), (0.125, 0.115), trousers)
    if skirt is not None:
        p.prism([(-0.17, 0.0), (0.17, 0.0), (0.2, 0.4), (-0.2, 0.4)], "xy", 0.004, 0.126, two_tone(*skirt))
    for sx in (-1, 1):
        p.part = "ShinR" if sx > 0 else "ShinL"
        x, y = sx * KNEE[0], KNEE[1]
        shin = trousers if skirt is None else two_tone(*skin)
        p.box((0.09, 0.095, 0.39), (x, y, -0.155), shin)
        p.prism([(y - 0.07, FOOT_Z), (y + 0.17, FOOT_Z), (y + 0.05, FOOT_Z + 0.09), (y - 0.07, FOOT_Z + 0.09)],
                "yz", x - 0.055, x + 0.055, shoes)

    p.part = "Body"
    w = width
    p.prism_xz([(-0.16 * w, 0.03), (0.16 * w, 0.03), (0.19 * w, 0.28), (0.27, 0.52), (0.15, 0.6),
                (-0.15, 0.6), (-0.27, 0.52), (-0.19 * w, 0.28)], -0.115 * w, 0.115 * w, cloth)
    arm = two_tone(*(sleeve or top))
    lower = two_tone(*skin) if bare_forearms else arm
    for side, sx in (("L", -1), ("R", 1)):
        x, z = sx * SHOULDER[0], SHOULDER[1]
        p.part = "Arm" + side
        p.prism_xz([(x - 0.045, z + 0.03), (x + 0.045, z + 0.01), (x + 0.042, z - UPPER - 0.02),
                    (x - 0.042, z - UPPER - 0.02)], -0.052, 0.052, arm)
        p.part = "Fore" + side
        elbow = z - UPPER
        p.prism_xz([(x - 0.038, elbow + 0.02), (x + 0.038, elbow + 0.02), (x + 0.032, elbow - FORE + 0.05),
                    (x - 0.032, elbow - FORE + 0.05)], -0.046, 0.046, lower)
        p.box((0.075, 0.075, 0.075), (x, 0, elbow - FORE + 0.025), skin[0], rot=(0, 45, 0))


def seated_head(p, skin, brow="coffee", mouth="red_deep", nose=0.08, eyes="black", brow_tilt=8):
    """Neck, six-sided head, wedge nose, eyes, brows and mouth. Returns the face's y."""
    p.part = "Head"
    p.box((0.1, 0.1, 0.08), (0, 0, 0.62), skin[1])
    p.prism_xz([(-0.06, 0.64), (0.06, 0.64), (0.16, 0.74), (0.155, 0.95), (-0.155, 0.95), (-0.16, 0.74)],
               -0.145, 0.145, two_tone(*skin))
    y = 0.145
    p.prism([(y, 0.835), (y + nose, 0.765), (y, 0.745)], "yz", -0.024, 0.024, skin[1])
    for sx in (-1, 1):
        p.prism_xz([(sx * 0.035, 0.855), (sx * 0.105, 0.85), (sx * 0.095, 0.805), (sx * 0.04, 0.805)],
                   y, y + 0.01, eyes)
        p.box((0.085, 0.012, 0.018), (sx * 0.075, y + 0.006, 0.89), brow, rot=(0, sx * brow_tilt, 0))
    p.prism_xz([(-0.045, 0.705), (0.045, 0.705), (0.03, 0.688), (-0.03, 0.688)], y, y + 0.01, mouth)
    return y


def hair_cap(p, col, dark, back=0.8, fringe=0.03):
    """Hair over the top, sides and back of the head, down to height back."""
    c = two_tone(col, dark)
    p.box((0.335, 0.31, 0.075), (0, -0.004, 0.965), c, bevel=0.025)
    p.box((0.325, 0.06, 0.97 - back), (0, -0.14, (0.96 + back) / 2), c)
    for sx in (-1, 1):
        p.box((0.026, 0.17, 0.13), (sx * 0.162, -0.055, 0.89), c)
    if fringe:
        p.box((0.29, 0.03, fringe), (0, 0.15, 0.94), c)


# ---------------------------------------------------------------------------
# The customers. Each draws into p and is told apart from above by hat or hair and top.
# ---------------------------------------------------------------------------

def trucker(p):
    """Big fellow: denim jacket, blue mesh cap with a white front, bushy beard."""
    seated_body(p, ("denim", "navy"), ("coffee", "black"), "wood", FAIR, width=1.22)
    p.part = "Body"
    p.prism_xz([(-0.07, 0.605), (0.07, 0.605), (0.05, 0.2), (-0.05, 0.2)], 0.142, 0.15, "white")
    y = seated_head(p, FAIR, brow="hair_brown", nose=0.09)
    p.prism_xz([(-0.155, 0.76), (0.155, 0.76), (0.1, 0.62), (0.0, 0.57), (-0.1, 0.62)], 0.02, y + 0.03,
               two_tone("hair_brown", "coffee"))
    p.box((0.09, 0.02, 0.02), (0, y + 0.035, 0.71), "red_deep")
    p.box((0.325, 0.05, 0.12), (0, -0.14, 0.87), "hair_brown")
    p.prism([(-0.17, 0.93), (0.165, 0.93), (0.13, 1.06), (-0.13, 1.07)], "yz", -0.168, 0.168, two_tone("blue", "denim"))
    p.box((0.2, 0.03, 0.09), (0, 0.163, 0.985), "white", rot=(12, 0, 0))
    p.prism([(0.12, 0.932), (0.32, 0.915), (0.12, 0.96)], "yz", -0.13, 0.13, two_tone("blue", "denim"))


def granny(p):
    """Lilac cardigan, pearls, round glasses and a high silver bun."""
    seated_body(p, ("lilac", "purple"), ("purple", "plum"), "black", FAIR, skirt=("purple", "plum"))
    p.part = "Body"
    p.prism_xz([(-0.06, 0.605), (0.06, 0.605), (0.0, 0.42)], 0.116, 0.124, "white")
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        p.box((0.028, 0.02, 0.028), (0.1 * math.sin(a), 0.126, 0.6 - 0.085 * math.cos(a)), "white", rot=(0, 45, 0))
    y = seated_head(p, FAIR, brow="chrome", mouth="pink_dark", brow_tilt=-6)
    for sx in (-1, 1):
        p.box((0.1, 0.012, 0.085), (sx * 0.07, y + 0.018, 0.83), "gold")
        p.box((0.076, 0.012, 0.061), (sx * 0.07, y + 0.022, 0.83), "white")
        p.box((0.03, 0.012, 0.034), (sx * 0.065, y + 0.026, 0.825), "black")
    p.box((0.05, 0.012, 0.014), (0, y + 0.016, 0.845), "gold")
    hair_cap(p, "chrome_light", "chrome", back=0.76)
    chars.sphere(p, (0, -0.05, 1.07), 0.105, two_tone("chrome_light", "chrome"), segments=8, rings=5)


def salesman(p):
    """Travelling salesman: grey-green suit, sky tie, and a hat pushed back."""
    seated_body(p, ("mint_edge", "teal_dark"), ("mint_edge", "teal_dark"), "black", TAN)
    p.part = "Body"
    p.prism_xz([(-0.08, 0.605), (0.08, 0.605), (0.0, 0.3)], 0.116, 0.124, "white")
    p.prism_xz([(-0.025, 0.59), (0.025, 0.59), (0.03, 0.36), (0.0, 0.32), (-0.03, 0.36)], 0.124, 0.134, "orange")
    y = seated_head(p, TAN, brow="black", nose=0.1)
    p.prism_xz([(-0.07, 0.732), (0.07, 0.732), (0.05, 0.75), (-0.05, 0.75)], y, y + 0.014, "black")
    p.box((0.325, 0.05, 0.13), (0, -0.14, 0.86), "black")
    p.cylinder((0, -0.02, 0.945), 0.27, 0.022, two_tone("mint_edge", "teal_dark"), segments=10)
    p.cylinder((0, -0.02, 0.967), 0.17, 0.035, "black", segments=10)
    p.cylinder((0, -0.02, 1.002), 0.17, 0.09, two_tone("mint_edge", "teal_dark"), radius_top=0.13, segments=10)


def teen(p):
    """Pink sweater, white collar and a swinging blond ponytail with a ribbon."""
    seated_body(p, ("pink", "pink_dark"), ("chrome_light", "chrome"), "white", FAIR, skirt=("sky", "blue"))
    p.part = "Body"
    for sx in (-1, 1):
        p.prism_xz([(0.0, 0.6), (sx * 0.11, 0.6), (sx * 0.08, 0.53)], 0.116, 0.124, "white")
    seated_head(p, FAIR, brow="crust_dark", mouth="red", nose=0.06, brow_tilt=-4)
    hair_cap(p, "blond", "crust", back=0.82, fringe=0.05)
    p.box((0.1, 0.07, 0.07), (0, -0.19, 0.95), "neon_pink", bevel=0.015)
    limb(p, (0, -0.2, 0.96), (0, -0.33, 0.9), (0.11, 0.1), two_tone("blond", "crust"))
    limb(p, (0, -0.32, 0.92), (0, -0.35, 0.68), (0.09, 0.08), two_tone("blond", "crust"))


def kid(p):
    """Green and white stripes and a tuft of ginger hair. The game scales him down."""
    seated_body(p, ("leaf_light", "leaf"), ("blue", "denim"), "white", FAIR, bare_forearms=True)
    p.part = "Body"
    for z in (0.16, 0.3, 0.44):
        half = 0.175 + (z - 0.16) * 0.22
        p.box((half * 2 + 0.012, 0.242, 0.05), (0, 0, z), two_tone("white", "chrome_light"))
    y = seated_head(p, FAIR, brow="orange", mouth="red", nose=0.05, brow_tilt=-10)
    for sx in (-1, 1):
        p.box((0.025, 0.01, 0.025), (sx * 0.11, y + 0.005, 0.76), "crust", rot=(0, 45, 0))
    hair_cap(p, "orange", "crust_dark", back=0.84, fringe=0.045)
    for dx, tilt in ((-0.05, -25), (0.0, 5), (0.05, 30)):
        p.box((0.035, 0.05, 0.11), (dx, -0.06, 1.03), "orange", rot=(-15, tilt, 0))


def socialite(p):
    """Evening out: emerald dress, long white gloves, a tower of dark hair and gold earrings."""
    seated_body(p, ("leaf", "leaf_dark"), ("leaf", "leaf_dark"), "gold", DEEP,
                skirt=("leaf", "leaf_dark"), sleeve=("crust_dark", "hair_brown"))
    p.part = "Body"
    p.prism_xz([(-0.15, 0.606), (0.15, 0.606), (0.1, 0.47), (-0.1, 0.47)], 0.116, 0.123, "crust_dark")
    p.box((0.14, 0.02, 0.025), (0, 0.128, 0.565), "gold")
    for side, sx in (("L", -1), ("R", 1)):
        p.part = "Fore" + side
        x, elbow = sx * SHOULDER[0], SHOULDER[1] - UPPER
        p.box((0.092, 0.106, 0.2), (x, 0, elbow - 0.1), two_tone("white", "chrome_light"))
        p.box((0.082, 0.082, 0.082), (x, 0, elbow - FORE + 0.025), "white", rot=(0, 45, 0))
    seated_head(p, DEEP, brow="black", mouth="red", nose=0.06, brow_tilt=-14)
    hair_cap(p, "black", "charcoal", back=0.72, fringe=0)
    # A beehive: round and swept back, with a jewelled comb.
    c = two_tone("black", "charcoal")
    chars.sphere(p, (0, -0.06, 1.0), 0.175, c, segments=9, rings=6, scale=(1, 1, 0.8))
    chars.sphere(p, (0, -0.09, 1.12), 0.13, c, segments=9, rings=6)
    p.box((0.12, 0.03, 0.045), (0, 0.075, 1.09), "gold", rot=(-35, 0, 0))
    p.box((0.035, 0.035, 0.035), (0, 0.088, 1.115), "neon_pink", rot=(-35, 45, 0))
    for sx in (-1, 1):
        p.box((0.03, 0.03, 0.06), (sx * 0.185, 0.02, 0.73), "gold", rot=(0, 45, 0))


def gent(p):
    """White dinner jacket, plum cummerbund and bow tie, silver hair and a walrus moustache."""
    seated_body(p, ("white", "chrome_light"), ("plum", "black"), "black", FAIR, width=1.12)
    p.part = "Body"
    p.prism_xz([(-0.08, 0.605), (0.08, 0.605), (0.03, 0.2), (-0.03, 0.2)], 0.13, 0.137, "chrome")
    p.box((0.37, 0.27, 0.07), (0, 0, 0.12), "plum")
    for sx in (-1, 1):
        p.prism_xz([(0.0, 0.57), (sx * 0.07, 0.605), (sx * 0.07, 0.535)], 0.137, 0.155, "plum")
    p.box((0.06, 0.02, 0.05), (-0.14, 0.137, 0.45), "pink_dark", rot=(0, 45, 0))
    y = seated_head(p, FAIR, brow="chrome", nose=0.1, brow_tilt=14)
    p.prism_xz([(-0.1, 0.7), (0.0, 0.725), (0.1, 0.7), (0.075, 0.755), (-0.075, 0.755)], y, y + 0.035,
               two_tone("chrome_light", "chrome"))
    p.box((0.325, 0.06, 0.15), (0, -0.14, 0.85), two_tone("chrome_light", "chrome"))
    for sx in (-1, 1):
        p.box((0.04, 0.2, 0.11), (sx * 0.162, -0.04, 0.87), two_tone("chrome_light", "chrome"))


def nighthawk(p):
    """Can't sleep: big purple jumper, dark curls, headphones round the neck, tired eyes."""
    seated_body(p, ("purple", "plum"), ("denim", "navy"), "white", DEEP, width=1.1)
    p.part = "Body"
    p.box((0.3, 0.27, 0.05), (0, 0, 0.6), two_tone("lilac", "purple"), bevel=0.015)
    y = seated_head(p, DEEP, brow="black", brow_tilt=-14)
    for sx in (-1, 1):
        p.box((0.085, 0.014, 0.022), (sx * 0.07, y + 0.012, 0.85), "hair_brown")
    c = two_tone("black", "charcoal")
    for x, yy, z, r in ((0, -0.02, 1.0, 0.13), (-0.13, -0.03, 0.96, 0.1), (0.13, -0.03, 0.96, 0.1),
                        (0, -0.15, 0.93, 0.12), (0, 0.1, 0.98, 0.09), (-0.1, -0.14, 0.85, 0.08),
                        (0.1, -0.14, 0.85, 0.08)):
        chars.sphere(p, (x, yy, z), r, c, segments=7, rings=4)


CUSTOMERS = {f.__name__: f for f in (
    trucker, granny, salesman, teen, kid, socialite, gent, nighthawk,
)}


# ---------------------------------------------------------------------------
# Food and drink. Origin at the base centre, on the tabletop.
# ---------------------------------------------------------------------------

def plate(p, radius=0.14):
    p.part = "Plate"
    p.cylinder((0, 0, 0.001), radius * 0.6, 0.02, two_tone("white", "chrome"), radius_top=radius, segments=10)
    p.cylinder((0, 0, 0.021), radius * 0.72, 0.004, "chrome_light", segments=10)
    p.part = "Food"


def burger(p):
    plate(p)
    p.cylinder((-0.02, 0, 0.026), 0.066, 0.025, "crust", segments=8)
    p.cylinder((-0.02, 0, 0.051), 0.074, 0.012, "grass", segments=6)
    p.cylinder((-0.02, 0, 0.063), 0.07, 0.024, "coffee", segments=8)
    p.box((0.118, 0.118, 0.01), (-0.02, 0, 0.092), "mustard", rot_z=20)
    p.cylinder((-0.02, 0, 0.097), 0.072, 0.045, two_tone("crust", "crust_dark"), radius_top=0.036, segments=8)
    p.part = "Plate"  # the fries stay behind when he picks the burger up
    for i in range(6):
        p.box((0.014, 0.075, 0.014), (0.072 + 0.012 * (i % 3), -0.045 + i * 0.018, 0.036 + 0.012 * (i % 2)),
              "mustard", rot_z=-30 + 23 * i)


def pancakes(p):
    plate(p)
    for i in range(4):
        dx, dy = 0.008 * math.cos(i * 2.2), 0.008 * math.sin(i * 2.2)
        p.cylinder((dx, dy, 0.026 + i * 0.022), 0.084, 0.02, {"top": "crust", "side": "gold", "bottom": "gold"},
                   segments=9)
    p.cylinder((0, 0, 0.113), 0.055, 0.006, "wood", segments=7)
    p.box((0.04, 0.04, 0.022), (0, 0, 0.13), "white", rot_z=25)


def pie(p):
    plate(p, 0.125)
    p.prism([(-0.075, -0.06), (0.075, -0.06), (0.0, 0.095)], "xy", 0.026, 0.07, two_tone("red_deep", "red_deep"))
    p.prism([(-0.08, -0.075), (0.08, -0.075), (0.074, -0.055), (-0.074, -0.055)], "xy", 0.026, 0.09, "crust")
    p.prism([(-0.074, -0.054), (0.074, -0.054), (0.0, 0.096)], "xy", 0.071, 0.083, two_tone("crust", "crust_dark"))
    p.cylinder((0, -0.01, 0.083), 0.035, 0.035, "white", radius_top=0.015, segments=7)


def steak(p):
    plate(p, 0.15)
    p.prism([(-0.095, -0.02), (-0.05, -0.07), (0.035, -0.06), (0.05, 0.0), (0.0, 0.05), (-0.07, 0.045)], "xy",
            0.026, 0.058, {"top": "coffee", "side": "steak", "bottom": "steak"})
    for i in range(3):
        p.box((0.012, 0.1, 0.006), (-0.06 + i * 0.035, -0.008, 0.06), "black", rot_z=20)
    for dx, dy in ((0.085, 0.02), (0.07, 0.065), (0.03, 0.085)):
        p.cylinder((dx, dy, 0.026), 0.012, 0.03, "leaf_light", segments=5)
        chars.sphere(p, (dx, dy, 0.066), 0.022, "leaf_light", segments=6, rings=4)
    p.box((0.05, 0.04, 0.03), (0.085, -0.045, 0.041), "gold", rot_z=35)


def sundae(p):
    p.part = "Plate"
    p.cylinder((0, 0, 0.001), 0.05, 0.014, "sky", segments=8)
    p.cylinder((0, 0, 0.015), 0.014, 0.035, "sky", segments=6)
    p.cylinder((0, 0, 0.05), 0.03, 0.07, two_tone("neon_blue", "sky"), radius_top=0.078, segments=8)
    p.part = "Food"
    for x, y, c in ((-0.032, -0.02, "neon_pink"), (0.032, -0.02, "white"), (0.0, 0.034, "coffee")):
        chars.sphere(p, (x, y, 0.135), 0.042, c, segments=7, rings=5)
    chars.sphere(p, (0, 0, 0.19), 0.018, "red", segments=6, rings=4)


def coffee(p):
    p.cylinder((0, 0, 0.001), 0.038, 0.085, two_tone("white", "chrome_light"), radius_top=0.044, segments=8)
    p.cylinder((0, 0, 0.086), 0.034, 0.003, "coffee", segments=8)
    stroke(p, 0.05, 0.065, 0.075, 0.045, -0.008, 0.008, "white", 0.014)
    stroke(p, 0.075, 0.045, 0.05, 0.025, -0.008, 0.008, "white", 0.014)


def milkshake(p):
    p.cylinder((0, 0, 0.001), 0.04, 0.012, "chrome_light", segments=8)
    p.cylinder((0, 0, 0.013), 0.028, 0.13, two_tone("pink", "pink"), radius_top=0.05, segments=8)
    chars.sphere(p, (0, 0, 0.15), 0.046, "white", segments=8, rings=4, scale=(1, 1, 0.7))
    limb(p, (0.012, 0, 0.13), (0.045, 0, 0.25), (0.013, 0.013), "red")


def soda(p):
    p.cylinder((0, 0, 0.001), 0.034, 0.13, two_tone("wood", "coffee"), radius_top=0.043, segments=8)
    p.cylinder((0, 0, 0.131), 0.043, 0.018, "white", radius_top=0.046, segments=8)
    limb(p, (0.01, 0, 0.12), (0.035, 0, 0.23), (0.012, 0.012), "white")


def wine(p):
    p.cylinder((0, 0, 0.001), 0.036, 0.008, "chrome_light", segments=8)
    p.cylinder((0, 0, 0.009), 0.007, 0.075, "chrome_light", segments=5)
    p.cylinder((0, 0, 0.084), 0.018, 0.045, "red_dark", radius_top=0.042, segments=8)
    p.cylinder((0, 0, 0.129), 0.043, 0.035, two_tone("chrome_light", "chrome_light"), radius_top=0.036, segments=8)


def menu(p):
    """An open menu, spine along Z through the origin. The cover is on the +Y side, away
    from the reader."""
    for sx in (-1, 1):
        rot = (0, 0, sx * -14)
        p.box((0.145, 0.008, 0.21), (sx * 0.072, 0.018, 0.0),
              {"front": "mint_edge", "back": "white", "side": "teal_dark", "top": "teal_dark"}, rot=rot)
        p.box((0.09, 0.004, 0.02), (sx * 0.072, 0.0115, 0.065), "neon_pink", rot=rot)
        for z in (0.025, -0.005, -0.035, -0.065):
            p.box((0.1, 0.004, 0.009), (sx * 0.072, 0.0115, z), "charcoal", rot=rot)
        p.box((0.08, 0.004, 0.035), (sx * 0.072, 0.0245, 0.03), "white", rot=rot)


def fork(p):
    """Lies along +Y, tines at the far end; the origin is where the hand holds it."""
    p.box((0.014, 0.1, 0.008), (0, 0.03, 0), "chrome_dark")
    p.box((0.04, 0.012, 0.009), (0, 0.082, 0), "chrome_dark")
    for dx in (-0.015, 0.0, 0.015):
        p.box((0.007, 0.045, 0.007), (dx, 0.108, 0), "chrome_dark")


DISHES = {f.__name__: f for f in (burger, pancakes, pie, steak, sundae)}
THINGS = {f.__name__: f for f in (coffee, milkshake, soda, wine, menu, fork)}


def export(name):
    zero = (0.0, 0.0, 0.0)

    def drawn(draw):
        def run(p):
            draw(p)
            return p
        return run

    if name in CUSTOMERS:
        chars.export_rig(os.path.join(CUSTOMER_DIR, name + ".glb"), drawn(CUSTOMERS[name]), CUSTOMER_PARTS)
    elif name in DISHES:
        chars.export_rig(os.path.join(FOOD_DIR, name + ".glb"), drawn(DISHES[name]),
                         {"Plate": (zero, None), "Food": (zero, None)})
    elif name in THINGS:
        chars.export_rig(os.path.join(FOOD_DIR, name + ".glb"), drawn(THINGS[name]), {kit.camel(name): (zero, None)})
    else:
        raise SystemExit(f"Unknown model {name!r}. Known: {', '.join([*CUSTOMERS, *DISHES, *THINGS])}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in argv or [*CUSTOMERS, *DISHES, *THINGS]:
        export(name)


if __name__ == "__main__":
    main()
