"""Makes every other set of levels' walls from the diner's, by recolouring them.

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\5.3\\python\\bin\\python.exe" tools/levels/build_wall_kits.py

The diner's wall pieces (scenes/structures/*.tscn) take their colours from the palette atlas,
one flat colour a face. For each kit in KITS this writes a copy of the atlas with the walls'
colours swapped (materials/walls_<kit>.png), a material that uses it, and for every piece a
scene in scenes/structures/<kit>/ that inherits the diner's piece and only changes its
material. Run a headless import afterwards. The level builders pick a kit with `wall_kit`.
"""

import os
import struct
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ATLAS = os.path.join(ROOT, "assets_resurrect-64-1x.png")

PIECES = ["wall_corner", "wall_corner_inner", "wall_door", "wall_door_inner", "wall_straight", "wall_straight_inner",
          "wall_straight_inner_half_01", "wall_straight_inner_half_02", "wall_straight_inner_window", "wall_window",
          "wall_window_blinds", "wall_window_curtains"]

# Atlas index: the walls use 19 and 20 for the outside, the tops and the panelling, 62 and 63
# for the wallpaper's stripes, and 9 for the frames of doors and windows.
KITS = {
    # Navy panelling under two shades of off-white.
    "office": {19: "#484a77", 20: "#4d65b4", 62: "#c7dcd0", 63: "#d6e6dd"},
    # Bare blockwork below, boarded with two shades of ply above.
    "site": {19: "#625565", 20: "#7f708a", 62: "#ab947a", 63: "#bda78c", 9: "#f9c22b"},
    # A gallery: deep green over mahogany.
    "museum": {19: "#6e2727", 20: "#7a3045", 62: "#165a4c", 63: "#1b6555", 9: "#c7dcd0"},
    # White tiles with a teal band along the bottom.
    "hospital": {19: "#0b8a8f", 20: "#0eaf9b", 62: "#e4f0ea", 63: "#ffffff"},
}


def read_atlas():
    data = open(ATLAS, "rb").read()
    pos, idat, plte = 8, b"", b""
    while pos < len(data):
        size, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + size]
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", body[:10])
        elif kind == b"IDAT":
            idat += body
        elif kind == b"PLTE":
            plte = body
        pos += 12 + size
    raw = zlib.decompress(idat)
    if (width, height, depth) != (64, 1, 8) or raw[0] not in (0, 1):
        raise SystemExit("the palette atlas isn't a 64 x 1, 8 bit PNG")
    channels = {2: 3, 3: 1, 6: 4}[colour]
    row = bytearray(raw[1:])
    if raw[0] == 1:
        for i in range(channels, len(row)):
            row[i] = (row[i] + row[i - channels]) & 255
    pixels = [row[i * channels:i * channels + channels] for i in range(64)]
    return [plte[p[0] * 3:p[0] * 3 + 3] if colour == 3 else bytes(p[:3]) for p in pixels]


def write_png(path, pixels):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 64, 1, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(b"\0" + b"".join(pixels))) + chunk(b"IEND", b""))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def main():
    atlas = read_atlas()
    for kit, swaps in KITS.items():
        pixels = [bytes.fromhex(swaps[i][1:]) if i in swaps else atlas[i] for i in range(64)]
        write_png(os.path.join(ROOT, "materials", "walls_%s.png" % kit), pixels)
        write(os.path.join(ROOT, "materials", "walls_%s.tres" % kit),
              '[gd_resource type="StandardMaterial3D" format=3]\n\n'
              '[ext_resource type="Texture2D" path="res://materials/walls_%s.png" id="1_pal"]\n\n'
              '[resource]\nresource_name = "Walls"\nalbedo_texture = ExtResource("1_pal")\nroughness = 1.0\n'
              'texture_filter = 0\n' % kit)
        for piece in PIECES:
            name = "".join(part.capitalize() for part in piece.split("_"))
            write(os.path.join(ROOT, "scenes", "structures", kit, piece + ".tscn"),
                  '[gd_scene format=3]\n\n'
                  '[ext_resource type="PackedScene" path="res://scenes/structures/%s.tscn" id="1_base"]\n'
                  '[ext_resource type="Material" path="res://materials/walls_%s.tres" id="2_walls"]\n\n'
                  '[node name="%s" instance=ExtResource("1_base")]\n'
                  'material_override = ExtResource("2_walls")\n' % (piece, kit, name))
        print("built the %s walls" % kit)


if __name__ == "__main__":
    main()
