"""Build the diner props in Blender from code and export one .glb per prop.

Run headless from the repo root (Blender isn't on PATH):

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_diner_props.py                # every prop
    ... --python tools/blender/build_diner_props.py -- jukebox     # just some

Conventions (see docs/art/diner_props.md):
- Blender units = game units. Z is up; the prop's front faces +Y, which is -Z in Godot.
- Origin at the base, centred on the footprint. Floor props stand on the floor, counter-top
  props on the surface they sit on (the diner counter top is at 0.97). Wall props have
  their origin at the bottom-centre of their back, which goes flat against the wall.
- Every face is one palette colour: its UVs all sit on the centre of one pixel of
  the 64x1 Resurrect 64 atlas. Colours are given as palette indexes (see PAL below).
  glow(colour) puts a face on the emissive "PaletteGlow" material instead, for neon.
- Collision boxes are exported as separate "<prop>_colN-convcolonly" meshes, which
  Godot's importer turns into StaticBody3D convex shapes on layer 1 (Environment).

For each prop it also keeps the Godot side in step:
- assets/props/diner/<prop>.glb.import maps the Palette/PaletteGlow materials to
  materials/palette.tres and palette_glow.tres (written before Godot first imports it).
- scenes/props/diner/<prop>.tscn, a scene instancing the .glb, is created if missing.
"""

import math
import os
import re
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PALETTE_PNG = os.path.join(ROOT, "assets_resurrect-64-1x.png")
OUT_DIR = os.path.join(ROOT, "assets", "props", "diner")

# Blender material name -> Godot material it is replaced with on import.
MATERIALS = {
    "Palette": "res://materials/palette.tres",
    "PaletteGlow": "res://materials/palette_glow.tres",
}

# Named palette indexes used by the diner. Keep in step with docs/art/diner_props.md.
PAL = {
    "black": 0,
    "chrome_dark": 2,
    "chrome": 7,
    "chrome_light": 8,
    "white": 9,
    "red_deep": 11,
    "red_dark": 14,
    "red": 15,
    "orange": 16,
    "mustard": 18,
    "wood": 20,
    "crust_dark": 21,
    "crust": 22,
    "coffee": 24,
    "leaf_dark": 29,
    "leaf": 30,
    "leaf_light": 31,
    "mint_edge": 41,
    "mint": 43,
    "neon_blue": 48,
    "neon_pink": 60,
    "cream": 63,
}

GLOW = 64  # added to a palette index to put the face on the PaletteGlow material


def colour_index(c):
    return PAL[c] if isinstance(c, str) else c


def glow(c):
    return GLOW + colour_index(c)


class Prop:
    """One prop: a single mesh with a palette index per face, plus collision boxes."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.faces.layers.int.new("palette")
        self.colliders = []

    # -- colouring ---------------------------------------------------------

    def _paint(self, faces, col):
        """col is an index/name, or a dict keyed by top/bottom/front/back/side.

        Faces pick a key from their normal: |z| > 0.5 is top/bottom, then +Y front,
        -Y back, anything else side. Missing keys fall back to "side".
        """
        for f in faces:
            f.normal_update()
            if not isinstance(col, dict):
                f[self.col] = colour_index(col)
                continue
            n = f.normal
            if n.z > 0.5:
                key = "top"
            elif n.z < -0.5:
                key = "bottom"
            elif n.y > 0.7:
                key = "front"
            elif n.y < -0.7:
                key = "back"
            else:
                key = "side"
            f[self.col] = colour_index(col.get(key, col.get("side")))

    def _new_faces(self, before):
        return [f for f in self.bm.faces if f not in before]

    def _finish(self, before, col, rot=None, origin=(0, 0, 0)):
        """rot is (x, y, z) Euler degrees, applied about origin before painting."""
        faces = self._new_faces(before)
        if rot and any(rot):
            verts = list({v for f in faces for v in f.verts})
            m = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
            bmesh.ops.rotate(self.bm, verts=verts, cent=Vector(origin), matrix=m)
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        self._paint(faces, col)
        return faces

    # -- primitives --------------------------------------------------------

    def box(self, size, center, col, bevel=0.0, vertical_bevel_only=False, rot_z=0.0, rot=None):
        """Box rotated about its centre by rot (x, y, z degrees) or just rot_z, optional chamfer."""
        before = set(self.bm.faces)
        m = Matrix.Translation(center) @ Matrix.Diagonal((*size, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        if bevel > 0:
            verts = res["verts"]
            edges = list({e for v in verts for e in v.link_edges})
            if vertical_bevel_only:
                edges = [e for e in edges
                         if abs((e.verts[0].co - e.verts[1].co).normalized().z) > 0.99]
            bmesh.ops.bevel(self.bm, geom=edges, offset=bevel, segments=1,
                            affect="EDGES", profile=0.5, clamp_overlap=True)
        return self._finish(before, col, rot or (0, 0, rot_z), center)

    def cylinder(self, base_center, radius, height, col, radius_top=None, segments=10, rot=None):
        """Cylinder or cone frustum standing on base_center (upright unless rotated about it)."""
        before = set(self.bm.faces)
        x, y, z = base_center
        m = Matrix.Translation((x, y, z + height / 2))
        bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=segments,
                              radius1=radius, radius2=radius if radius_top is None else radius_top,
                              depth=height, matrix=m)
        return self._finish(before, col, rot, base_center)

    def prism(self, points, plane, a0, a1, col):
        """Extrude a 2D polygon drawn in one plane between two depths along the third axis.

        plane "xz": front view, extruded along Y.  "yz": side view, extruded along X.
        "xy": top view, extruded along Z.
        """
        before = set(self.bm.faces)

        def place(u, v, w):
            return {"xz": (u, w, v), "yz": (w, u, v), "xy": (u, v, w)}[plane]

        axis = {"xz": 1, "yz": 0, "xy": 2}[plane]
        verts = [self.bm.verts.new(place(u, v, a0)) for u, v in points]
        face = self.bm.faces.new(verts)
        ext = bmesh.ops.extrude_face_region(self.bm, geom=[face])
        moved = [g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)]
        vec = [0.0, 0.0, 0.0]
        vec[axis] = a1 - a0
        bmesh.ops.translate(self.bm, verts=moved, vec=vec)
        return self._finish(before, col)

    def prism_xz(self, points, y0, y1, col):
        """Extrude a polygon drawn in the XZ plane (front view) from y0 to y1."""
        return self.prism(points, "xz", y0, y1, col)

    def arch_xz(self, center_xz, radius, y0, y1, col, segments=12, base_drop=0.0):
        """Half-disc arch (flat side down) in front view, extruded along Y."""
        cx, cz = center_xz
        pts = [(cx + radius, cz - base_drop)]
        for i in range(segments + 1):
            a = math.pi * i / segments
            pts.append((cx + radius * math.cos(a), cz + radius * math.sin(a)))
        pts.append((cx - radius, cz - base_drop))
        # drop duplicated end points when base_drop is 0
        cleaned = []
        for p in pts:
            if not cleaned or (Vector(p) - Vector(cleaned[-1])).length > 1e-6:
                cleaned.append(p)
        if (Vector(cleaned[0]) - Vector(cleaned[-1])).length < 1e-6:
            cleaned.pop()
        return self.prism_xz(cleaned, y0, y1, col)

    def collider(self, size, center):
        self.colliders.append((size, center))

    def mirror_x(self):
        """Flip the mesh left-right. Seen from the front (+Y), +X is on the viewer's left,
        so text and anything drawn left-to-right along +X must be mirrored to read properly."""
        bmesh.ops.scale(self.bm, vec=(-1, 1, 1), verts=self.bm.verts)
        bmesh.ops.reverse_faces(self.bm, faces=self.bm.faces)
        self.colliders = [(s, (-c[0], c[1], c[2])) for s, c in self.colliders]

    # -- output ------------------------------------------------------------

    def build_objects(self, materials):
        """materials: [Palette, PaletteGlow]. Returns the visual object first, then colliders."""
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        uv = mesh.uv_layers.new(name="UVMap")
        pal = mesh.attributes["palette"].data
        used = sorted({pal[p.index].value // GLOW for p in mesh.polygons})
        for m in used:
            mesh.materials.append(materials[m])
        for poly in mesh.polygons:
            value = pal[poly.index].value
            u = (value % GLOW + 0.5) / 64.0
            for li in poly.loop_indices:
                uv.data[li].uv = (u, 0.5)
            poly.use_smooth = False
            poly.material_index = used.index(value // GLOW)
        mesh.attributes.remove(mesh.attributes["palette"])
        self.material_names = [materials[m].name for m in used]
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        objs = [obj]

        for i, (size, center) in enumerate(self.colliders):
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=1.0,
                                  matrix=Matrix.Translation(center) @ Matrix.Diagonal((*size, 1.0)))
            cmesh = bpy.data.meshes.new(f"{self.name}_col{i}")
            bm.to_mesh(cmesh)
            bm.free()
            cobj = bpy.data.objects.new(f"{self.name}_col{i}-convcolonly", cmesh)
            bpy.context.scene.collection.objects.link(cobj)
            objs.append(cobj)
        return objs


def palette_material(name, emissive=False):
    """Stand-in for Blender previews; Godot swaps it for the matching .tres on import."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 1.0
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(PALETTE_PNG, check_existing=True)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emissive:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 1.0
    return mat


def camel(name):
    return "".join(part.capitalize() for part in name.split("_"))


def write_import_settings(glb_path, material_names):
    """Point the .glb's materials at the shared Godot materials.

    If Godot hasn't imported the file yet, a minimal .import is written and Godot fills
    in the remaining defaults on import. Otherwise only _subresources is replaced.
    """
    entries = ",\n".join(
        f'"{n}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "{MATERIALS[n]}",\n"use_external/path": "{MATERIALS[n]}"\n}}'
        for n in material_names)
    block = '_subresources={\n"materials": {\n' + entries + "\n}\n}"
    path = glb_path + ".import"
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            text = f.read()
        text = re.sub(r"_subresources=\{.*?(?=\n[A-Za-z_][\w/]*=|\Z)", lambda _: block, text,
                      count=1, flags=re.S)
    else:
        text = '[remap]\n\nimporter="scene"\nimporter_version=1\n\n[params]\n\n' + block + "\n"
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def write_wrapper_scene(name, folder="diner"):
    path = os.path.join(ROOT, "scenes", "props", folder, name + ".tscn")
    if os.path.exists(path):
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write('[gd_scene format=3]\n\n'
                f'[ext_resource type="PackedScene" path="res://assets/props/{folder}/{name}.glb" id="1_model"]\n\n'
                f'[node name="{camel(name)}" instance=ExtResource("1_model")]\n')


# ---------------------------------------------------------------------------
# Props. Each returns a Prop. Units: game units, Z up, front = +Y.
# ---------------------------------------------------------------------------

def booth_seat():
    """Single-sided booth bench, 1.5 x 0.6, 1.1 tall. Seat faces +Y."""
    p = Prop("booth_seat")
    w = 1.5
    # Kick plinth and seat box.
    p.box((w - 0.04, 0.5, 0.1), (0, 0.02, 0.05), "black")
    p.box((w, 0.5, 0.32), (0, 0.05, 0.26), {"top": "red", "side": "red_dark"})
    # Chrome piping along the seat front, a little proud of the seat box on every side so
    # the two do not z-fight.
    p.box((w + 0.01, 0.03, 0.044), (0, 0.3, 0.402), "chrome_light")
    # Cushion.
    p.box((w - 0.06, 0.46, 0.08), (0, 0.05, 0.46), {"top": "red", "side": "red_dark"}, bevel=0.03)
    # Backrest: dark core with tufted pleats standing proud of it.
    p.box((w, 0.18, 0.62), (0, -0.21, 0.77), {"front": "red_dark", "side": "red_dark", "back": "red_dark",
                                              "top": "red_dark"})
    pleats = 5
    pw = (w - 0.12) / pleats
    for i in range(pleats):
        x = -w / 2 + 0.06 + pw * (i + 0.5)
        p.box((pw - 0.04, 0.05, 0.52), (x, -0.105, 0.78), {"front": "red", "top": "red", "side": "red_dark"},
              bevel=0.02)
    # Back of the booth (seen a lot from the game camera): chrome rail and a red panel.
    p.box((w, 0.02, 0.025), (0, -0.305, 0.62), "chrome_light")
    p.box((w - 0.1, 0.02, 0.36), (0, -0.305, 0.84), {"back": "red", "side": "red_dark", "top": "red_dark"},
          bevel=0.008)
    # Chrome cap and end strips.
    p.box((w + 0.02, 0.2, 0.04), (0, -0.21, 1.08), {"top": "chrome_light", "side": "chrome"})
    for sx in (-1, 1):
        p.box((0.03, 0.2, 0.62), (sx * (w / 2 + 0.005), -0.21, 0.77), {"side": "chrome", "top": "chrome_light"})
    p.collider((w, 0.6, 1.1), (0, 0, 0.55))
    return p


def booth_table():
    """Booth table, 1.5 x 0.8, 0.75 tall, with condiments (no collider on those)."""
    p = Prop("booth_table")
    w, d, h = 1.5, 0.8, 0.75
    # Chrome edge band and inset mint formica top.
    p.box((w, d, 0.05), (0, 0, h - 0.045), {"top": "chrome_light", "side": "chrome_light", "bottom": "chrome_dark"})
    p.box((w - 0.04, d - 0.04, 0.02), (0, 0, h - 0.01), {"top": "mint", "side": "mint_edge"})
    # Under-top bracket, pedestal and foot.
    p.box((0.6, 0.3, 0.03), (0, 0, h - 0.085), "chrome_dark")
    p.cylinder((0, 0, 0.04), 0.05, h - 0.14, "chrome")
    p.cylinder((0, 0, 0), 0.3, 0.05, {"top": "chrome", "side": "chrome_dark", "bottom": "black"},
               radius_top=0.14, segments=12)

    # Tabletop clutter at the +X end.
    top = h
    cx = 0.55
    # Napkin dispenser.
    p.box((0.1, 0.07, 0.11), (cx, 0.0, top + 0.055), {"side": "chrome", "top": "chrome_light"})
    p.box((0.08, 0.075, 0.02), (cx, 0.0, top + 0.115), "white")
    # Ketchup and mustard squeeze bottles.
    for dy, c in ((-0.13, "red"), (0.13, "mustard")):
        p.cylinder((cx, dy, top), 0.035, 0.12, c, segments=8)
        p.cylinder((cx, dy, top + 0.12), 0.035, 0.04, c, radius_top=0.008, segments=8)
    # Salt and pepper.
    p.cylinder((cx - 0.12, -0.05, top), 0.022, 0.07, {"side": "white", "top": "chrome_light"}, segments=6)
    p.cylinder((cx - 0.12, 0.05, top), 0.022, 0.07, {"side": "black", "top": "chrome_light"}, segments=6)

    p.collider((w, d, h), (0, 0, h / 2))
    return p


def counter_stool():
    """Chrome counter stool with a round red seat, 0.75 tall."""
    p = Prop("counter_stool")
    p.cylinder((0, 0, 0), 0.22, 0.05, {"top": "chrome", "side": "chrome_dark", "bottom": "black"},
               radius_top=0.15, segments=10)
    p.cylinder((0, 0, 0.05), 0.035, 0.6, "chrome", segments=8)
    # Foot ring made of eight short bars.
    ring_r, n = 0.17, 8
    seg_len = 2 * ring_r * math.tan(math.pi / n) + 0.01
    for i in range(n):
        a = 2 * math.pi * i / n
        c = (ring_r * math.cos(a), ring_r * math.sin(a), 0.3)
        p.box((0.025, seg_len, 0.025), c, "chrome_light", rot_z=math.degrees(a))
    for i in range(4):
        a = math.pi / 2 * i + math.pi / 4
        c = (ring_r / 2 * math.cos(a), ring_r / 2 * math.sin(a), 0.3)
        p.box((ring_r, 0.02, 0.02), c, "chrome", rot_z=math.degrees(a))
    # Seat: chrome rim and red cushion.
    p.cylinder((0, 0, 0.64), 0.21, 0.05, {"side": "chrome_light", "top": "chrome", "bottom": "chrome_dark"},
               segments=12)
    p.cylinder((0, 0, 0.69), 0.205, 0.07, {"side": "red_dark", "top": "red"}, radius_top=0.18, segments=12)
    p.collider((0.4, 0.4, 0.76), (0, 0, 0.38))
    return p


def diner_counter():
    """1.0-long tiling counter module, 0.8 deep, ~1.0 tall. Customer side is +Y."""
    p = Prop("diner_counter")
    w = 1.0
    # Body: front face at y = +0.3, top overhangs to +0.4 for knees.
    p.box((w, 0.7, 0.9), (0, -0.05, 0.45), {"front": "cream", "side": "cream", "back": "chrome_dark",
                                           "top": "cream"})
    # Black kick plate, chrome stripes and a red band on the front. They sit on the face of
    # the body (y = 0.3), not sunk into it, or their ends would z-fight with its ends.
    p.box((w, 0.025, 0.12), (0, 0.3125, 0.06), "black")
    p.box((w, 0.0225, 0.025), (0, 0.31125, 0.62), "chrome_light")
    p.box((w, 0.02, 0.09), (0, 0.31, 0.68), {"front": "red", "side": "red_dark", "top": "red_dark"})
    p.box((w, 0.0225, 0.025), (0, 0.31125, 0.74), "chrome_light")
    # Top: chrome edge band with an inset mint formica surface.
    p.box((w, 0.8, 0.05), (0, 0, 0.925), {"side": "chrome_light", "top": "chrome_light", "bottom": "chrome_dark"})
    p.box((w, 0.76, 0.02), (0, 0, 0.96), {"top": "mint", "side": "mint_edge"})
    # Staff side: a dark shelf recess.
    p.box((w, 0.02, 0.02), (0, -0.41, 0.45), "chrome")
    p.collider((w, 0.8, 0.97), (0, 0, 0.485))
    return p


def jukebox():
    """Arched jukebox, 0.8 x 0.5, 1.5 tall. Front faces +Y."""
    p = Prop("jukebox")
    w, d = 0.8, 0.5
    body_h = 0.95
    p.box((w, d, 0.1), (0, 0, 0.05), "black")
    p.box((w - 0.04, d - 0.04, body_h - 0.1), (0, 0, 0.1 + (body_h - 0.1) / 2),
          {"side": "wood", "front": "wood", "top": "wood", "back": "chrome_dark"}, bevel=0.02,
          vertical_bevel_only=True)
    # Arched top: wood shell, pink neon arch, cream dome window.
    r = (w - 0.04) / 2
    p.arch_xz((0, body_h), r, -(d - 0.04) / 2, (d - 0.04) / 2,
              {"side": "wood", "top": "wood", "front": "wood", "back": "chrome_dark"}, segments=12)
    front = (d - 0.04) / 2
    p.arch_xz((0, body_h - 0.05), r - 0.05, front, front + 0.03, glow("neon_pink"), segments=12, base_drop=0.0)
    p.arch_xz((0, body_h - 0.05), r - 0.11, front + 0.03, front + 0.05, "cream", segments=12)
    # Record window band under the dome.
    p.box((w - 0.18, 0.05, 0.08), (0, front + 0.025, body_h - 0.1), glow("neon_blue"))
    # Selection panel with mustard buttons.
    p.box((0.5, 0.04, 0.16), (0, front + 0.02, 0.72), {"front": "white", "side": "chrome", "top": "chrome_light"})
    for i in range(5):
        p.box((0.06, 0.03, 0.04), (-0.2 + i * 0.1, front + 0.05, 0.69), "mustard")
    # Speaker grille with slats.
    p.box((0.5, 0.03, 0.36), (0, front + 0.015, 0.38), {"front": "chrome", "side": "chrome_dark",
                                                       "top": "chrome_light"})
    for i in range(4):
        p.box((0.46, 0.02, 0.025), (0, front + 0.035, 0.26 + i * 0.08), "chrome_dark")
    # Blue neon tubes up both front edges.
    for sx in (-1, 1):
        p.box((0.05, 0.04, body_h - 0.15), (sx * (r - 0.02), front + 0.02, 0.1 + (body_h - 0.15) / 2 + 0.02),
              glow("neon_blue"))
    p.collider((w, d, body_h + r), (0, 0, (body_h + r) / 2))
    return p


# -- Batch 2: counter-top dressing (no colliders, origin on the surface) ------

def cash_register():
    """Chrome cash register, 0.36 x 0.32, ~0.38 tall. Operator side is +Y."""
    p = Prop("cash_register")
    # Cash drawer.
    p.box((0.36, 0.32, 0.1), (0, 0, 0.05), {"front": "chrome", "side": "chrome_dark", "top": "chrome"})
    p.box((0.3, 0.01, 0.015), (0, 0.16, 0.05), "black")
    # Sloped key deck, rising towards the back.
    front_y, back_y, low, high = 0.16, -0.02, 0.14, 0.24
    p.prism([(front_y, 0.1), (back_y, 0.1), (back_y, high), (front_y, low)], "yz", -0.17, 0.17,
            {"top": "cream", "side": "chrome", "front": "chrome"})
    slope = math.degrees(math.atan2(high - low, front_y - back_y))
    key_cols = ["white", "white", "mustard", "red"]
    for row in range(3):
        y = front_y - 0.035 - row * 0.05
        z = low + (front_y - y) * (high - low) / (front_y - back_y) + 0.008
        for c in range(4):
            p.box((0.05, 0.035, 0.02), (-0.105 + c * 0.07, y, z), key_cols[c if row else 3 - c],
                  rot=(-slope, 0, 0))
    # Back tower with the total display.
    p.box((0.36, 0.14, 0.22), (0, -0.09, 0.21), {"side": "chrome", "top": "chrome_light", "front": "chrome"})
    p.box((0.22, 0.08, 0.07), (0, -0.09, 0.355), {"side": "chrome_dark", "top": "chrome", "front": "black",
                                                  "back": "black"})
    for y in (-0.049, -0.131):
        p.box((0.15, 0.004, 0.03), (0, y, 0.355), glow("leaf_light"))
    return p


def pie_stand():
    """Chrome cake stand with a lattice cherry pie, one slice gone. ~0.2 tall."""
    p = Prop("pie_stand")
    p.cylinder((0, 0, 0), 0.08, 0.02, {"side": "chrome", "top": "chrome_light"}, segments=10)
    p.cylinder((0, 0, 0.02), 0.022, 0.1, "chrome", segments=8)
    p.cylinder((0, 0, 0.12), 0.17, 0.015, {"side": "chrome", "top": "chrome_light", "bottom": "chrome_dark"},
               segments=14)

    def pie_slice_outline(radius, gap_deg=60, segs=14):
        # Pac-man outline in top view with the missing slice facing +Y.
        start = 90 + gap_deg / 2
        pts = [(0.0, 0.0)]
        for i in range(segs + 1):
            a = math.radians(start + (360 - gap_deg) * i / segs)
            pts.append((radius * math.cos(a), radius * math.sin(a)))
        return pts

    base = 0.135
    p.prism(pie_slice_outline(0.15), "xy", base, base + 0.02, "crust")
    p.prism(pie_slice_outline(0.14), "xy", base + 0.02, base + 0.045, {"top": "red_deep", "side": "red_dark"})
    # Lattice strips, kept clear of the missing slice.
    for x, y0, y1 in ((-0.07, -0.12, 0.1), (0.0, -0.14, 0.0), (0.07, -0.12, 0.1)):
        p.box((0.022, y1 - y0, 0.008), (x, (y0 + y1) / 2, base + 0.048), "crust")
    for y, half_len in ((-0.07, 0.12), (0.0, 0.13)):
        p.box((half_len * 2, 0.022, 0.008), (0, y, base + 0.052), "crust")
    return p


def milkshake_mixer():
    """Mint spindle milkshake mixer with a steel cup, ~0.47 tall. Front is +Y."""
    p = Prop("milkshake_mixer")
    p.box((0.18, 0.26, 0.05), (0, 0, 0.025), {"top": "mint", "side": "mint_edge"}, bevel=0.01)
    p.box((0.08, 0.07, 0.36), (0, -0.08, 0.23), {"side": "mint", "top": "mint"}, bevel=0.015,
          vertical_bevel_only=True)
    p.box((0.12, 0.22, 0.09), (0, 0.0, 0.43), {"top": "mint", "side": "mint_edge", "front": "mint"}, bevel=0.02)
    p.box((0.05, 0.01, 0.03), (0, 0.111, 0.44), "chrome_light")
    p.cylinder((0, 0.06, 0.2), 0.008, 0.19, "chrome_light", segments=6)
    # Steel cup with a pink strawberry shake in it.
    p.cylinder((0, 0.06, 0.05), 0.045, 0.17, {"side": "chrome_light", "top": "neon_pink", "bottom": "chrome"},
               radius_top=0.055, segments=10)
    return p


def coffee_machine():
    """Twin-warmer drip coffee brewer with two pots (black lid regular, orange decaf). ~0.5 tall."""
    p = Prop("coffee_machine")
    p.box((0.38, 0.3, 0.04), (0, 0, 0.02), {"side": "chrome_dark", "top": "chrome"})
    p.box((0.38, 0.12, 0.42), (0, -0.09, 0.25), {"front": "black", "side": "chrome", "top": "chrome_light"})
    p.box((0.38, 0.3, 0.08), (0, 0, 0.5), {"top": "chrome_light", "side": "chrome", "front": "chrome",
                                           "bottom": "chrome_dark"}, bevel=0.01)
    p.box((0.12, 0.12, 0.05), (-0.09, 0.05, 0.435), "black")
    for x, c in ((-0.13, "red"), (0.13, "orange")):
        p.box((0.025, 0.01, 0.02), (x, -0.028, 0.38), glow(c))
    for x, lid in ((-0.09, "black"), (0.09, "orange")):
        p.cylinder((x, 0.05, 0.04), 0.07, 0.01, "black", segments=10)
        p.cylinder((x, 0.05, 0.05), 0.065, 0.1, {"side": "coffee", "bottom": "coffee", "top": "coffee"},
                   radius_top=0.055, segments=10)
        p.cylinder((x, 0.05, 0.15), 0.055, 0.06, "chrome_light", radius_top=0.06, segments=10)
        p.cylinder((x, 0.05, 0.21), 0.062, 0.02, lid, segments=10)
        p.box((0.02, 0.025, 0.1), (x + 0.075, 0.05, 0.15), "black")
    return p


def plate_stack():
    """A slightly messy stack of plates with two coffee mugs beside it."""
    p = Prop("plate_stack")
    for i in range(6):
        dx = 0.006 * ((i * 7) % 3 - 1)
        dy = 0.006 * ((i * 5) % 3 - 1)
        p.cylinder((-0.06 + dx, dy, i * 0.016), 0.11, 0.015, {"side": "chrome_light", "top": "white",
                                                              "bottom": "chrome_light"},
                   radius_top=0.12, segments=12)
    for (x, y), top in (((0.11, 0.06), "coffee"), ((0.12, -0.06), "white")):
        p.cylinder((x, y, 0), 0.035, 0.08, {"side": "white", "top": top, "bottom": "white"}, segments=8)
        p.box((0.015, 0.03, 0.045), (x + 0.042, y, 0.04), "white")
    return p


# -- Batch 2: floor dressing (with colliders) --------------------------------

def coat_stand():
    """Chrome coat stand with a red jacket and a hat, 1.55 tall."""
    p = Prop("coat_stand")
    p.cylinder((0, 0, 0), 0.2, 0.05, {"top": "chrome", "side": "chrome_dark", "bottom": "black"},
               radius_top=0.14, segments=10)
    p.cylinder((0, 0, 0.05), 0.025, 1.42, "chrome", segments=8)
    p.cylinder((0, 0, 1.47), 0.04, 0.04, "chrome_light", segments=8)
    for i in range(4):
        a = 45 + 90 * i
        rad = math.radians(a)
        p.box((0.02, 0.14, 0.02), (0.06 * math.cos(rad), 0.06 * math.sin(rad), 1.42), "chrome_light",
              rot=(30, 0, a - 90))
    # Red jacket hung on the front hooks, cream collar.
    p.box((0.32, 0.12, 0.55), (0, 0.11, 1.08), {"side": "red_dark", "front": "red", "top": "red"}, bevel=0.03)
    p.box((0.22, 0.1, 0.05), (0, 0.1, 1.36), "cream")
    p.box((0.32, 0.03, 0.06), (0, 0.17, 0.84), "cream")
    # Hat on the top.
    p.cylinder((0, 0, 1.5), 0.14, 0.015, "coffee", segments=12)
    p.cylinder((0, 0, 1.515), 0.085, 0.08, {"side": "coffee", "top": "black"}, radius_top=0.075, segments=10)
    p.cylinder((0, 0, 1.52), 0.087, 0.02, "black", segments=10)
    p.collider((0.4, 0.4, 1.55), (0, 0, 0.775))
    return p


def potted_plant():
    """Palm in a cream pot with a red rim, ~1.1 tall. Only the pot collides."""
    p = Prop("potted_plant")
    p.cylinder((0, 0, 0), 0.16, 0.33, {"side": "cream", "bottom": "chrome_dark"}, radius_top=0.2, segments=10)
    p.cylinder((0, 0, 0.31), 0.22, 0.06, {"side": "red", "top": "red_dark"}, segments=10)
    p.cylinder((0, 0, 0.36), 0.19, 0.012, "coffee", segments=10)
    p.cylinder((0, 0, 0.37), 0.025, 0.32, "wood", radius_top=0.018, segments=6)

    def leaf(base, angle_z, tilt, length, col):
        d = Euler((math.radians(tilt), 0, math.radians(angle_z - 90)), "XYZ").to_matrix() @ Vector((0, length / 2, 0))
        p.box((0.09, length, 0.015), Vector(base) + d, col, rot=(tilt, 0, angle_z - 90))

    for i in range(6):
        leaf((0, 0, 0.66), i * 60, -12, 0.42, "leaf" if i % 2 else "leaf_dark")
    for i in range(5):
        leaf((0, 0, 0.7), i * 72 + 30, 22, 0.38, "leaf_light" if i % 2 else "leaf")
    for i in range(3):
        leaf((0, 0, 0.72), i * 120 + 10, 62, 0.34, "leaf_light")
    p.collider((0.4, 0.4, 0.37), (0, 0, 0.185))
    return p


def trash_can():
    """Chrome pedal bin, 0.65 tall."""
    p = Prop("trash_can")
    p.cylinder((0, 0, 0), 0.17, 0.55, {"side": "chrome", "bottom": "black"}, radius_top=0.18, segments=12)
    p.cylinder((0, 0, 0.08), 0.185, 0.03, "chrome_dark", segments=12)
    p.cylinder((0, 0, 0.55), 0.19, 0.05, {"side": "chrome_light", "top": "chrome_light",
                                          "bottom": "chrome_dark"}, segments=12)
    p.cylinder((0, 0, 0.6), 0.17, 0.04, {"side": "chrome", "top": "chrome_light"}, radius_top=0.11, segments=12)
    p.box((0.1, 0.09, 0.02), (0, 0.2, 0.03), "black")
    p.collider((0.38, 0.38, 0.65), (0, 0, 0.325))
    return p


def wet_floor_sign():
    """Yellow A-frame wet floor sign, 0.3 x 0.26, 0.62 tall."""
    p = Prop("wet_floor_sign")
    half, h = 0.13, 0.62
    p.prism([(half, 0), (-half, 0), (0, h)], "yz", -0.15, 0.15,
            {"front": "mustard", "back": "mustard", "side": "black", "top": "mustard", "bottom": "black"})
    tilt = math.degrees(math.atan2(half, h))
    for sign in (1, -1):
        def on_face(z):
            return sign * (half * (1 - z / h) + 0.004)
        rot = (sign * tilt, 0, 0)
        p.box((0.24, 0.006, 0.05), (0, on_face(0.46), 0.46), "black", rot=rot)
        p.box((0.18, 0.006, 0.025), (0, on_face(0.37), 0.37), "black", rot=rot)
        # Slipping figure: body and a leg kicked up.
        p.box((0.035, 0.006, 0.1), (0, on_face(0.2), 0.2), "black", rot=(sign * tilt, 30, 0))
        p.box((0.025, 0.006, 0.08), (0.05, on_face(0.16), 0.16), "black", rot=(sign * tilt, -60, 0))
    p.collider((0.3, 0.26, h), (0, 0, h / 2))
    return p


# -- Batch 2: wall dressing (no colliders, back on the wall at y = 0) ---------

def neon_open_sign():
    """Neon OPEN sign for a window, 0.7 x 0.3. Chains run up from the top corners."""
    p = Prop("neon_open_sign")
    w, h = 0.7, 0.3
    p.box((w, 0.03, h), (0, 0.015, h / 2), {"front": "black", "back": "black", "side": "chrome_dark",
                                            "top": "chrome_dark"}, bevel=0.008)
    tube, y = 0.02, 0.04

    def seg(x0, z0, x1, z1, col, t=tube):
        length = math.hypot(x1 - x0, z1 - z0) + t
        angle = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
        p.box((length, t, t), ((x0 + x1) / 2, y, (z0 + z1) / 2), col, rot=(0, angle, 0))

    blue = glow("neon_blue")
    seg(-w / 2 + 0.03, 0.03, w / 2 - 0.03, 0.03, blue)
    seg(-w / 2 + 0.03, h - 0.03, w / 2 - 0.03, h - 0.03, blue)
    seg(-w / 2 + 0.03, 0.03, -w / 2 + 0.03, h - 0.03, blue)
    seg(w / 2 - 0.03, 0.03, w / 2 - 0.03, h - 0.03, blue)

    pink = glow("neon_pink")
    lo, hi, mid, lw = 0.075, 0.225, 0.15, 0.05  # letter bottom, top, middle, half-width
    letters = {
        "O": [(-1, lo, -1, hi), (1, lo, 1, hi), (-1, lo, 1, lo), (-1, hi, 1, hi)],
        "P": [(-1, lo, -1, hi), (-1, hi, 1, hi), (-1, mid, 1, mid), (1, mid, 1, hi)],
        "E": [(-1, lo, -1, hi), (-1, hi, 1, hi), (-1, mid, 0.6, mid), (-1, lo, 1, lo)],
        "N": [(-1, lo, -1, hi), (1, lo, 1, hi), (-1, hi, 1, lo)],
    }
    for i, ch in enumerate("OPEN"):
        cx = -0.225 + i * 0.15
        for x0, z0, x1, z1 in letters[ch]:
            seg(cx + x0 * lw, z0, cx + x1 * lw, z1, pink)
    for sx in (-1, 1):
        p.box((0.008, 0.008, 0.2), (sx * (w / 2 - 0.05), 0.015, h + 0.1), "chrome_dark")
    p.mirror_x()  # drawn left-to-right along +X; mirror so it reads from the front
    return p


def menu_board():
    """Chrome-framed black menu board, 1.0 x 0.6, for hanging on a wall."""
    p = Prop("menu_board")
    w, h = 1.0, 0.6
    p.box((w, 0.03, h), (0, 0.015, h / 2), {"front": "chrome", "back": "chrome_dark", "side": "chrome_dark",
                                            "top": "chrome_light"})
    p.box((w - 0.08, 0.02, h - 0.08), (0, 0.035, h / 2), {"front": "black", "side": "black", "top": "black"})
    p.box((0.5, 0.01, 0.07), (0, 0.05, h - 0.1), "red")
    p.box((0.3, 0.006, 0.02), (0, 0.057, h - 0.1), "white")
    lengths = [0.22, 0.17, 0.25, 0.19, 0.21, 0.15]
    for col_x in (-0.42, 0.05):
        for row in range(5):
            z = h - 0.2 - row * 0.065
            ln = lengths[(row + (2 if col_x > 0 else 0)) % len(lengths)]
            p.box((ln, 0.006, 0.018), (col_x + ln / 2, 0.048, z), "white")
            p.box((0.05, 0.006, 0.018), (col_x + 0.345, 0.048, z), "mustard")
    p.mirror_x()  # items on the left, prices on the right, as seen from the front
    return p


# -- Window coverings, for windows the player can't look through. They fill the opening of
#    scenes/structures/wall_window.tscn (1.085 x 0.86) on the room's side of the glass, which
#    is +Y. The origin is the middle of the opening.

def window_curtains():
    """Drawn mint curtains on a chrome rail: two pleated halves with a mustard hem."""
    p = Prop("window_curtains")
    p.box((1.06, 0.03, 0.03), (0, 0.105, 0.4), "chrome")
    pleats = 7
    for sx in (-1, 1):
        w = 0.525 / pleats
        for i in range(pleats):
            x = sx * (0.004 + w * (i + 0.5))
            y = 0.078 if i % 2 else 0.092
            c = "mint" if i % 2 == 0 else "mint_edge"
            p.box((w, 0.03, 0.7), (x, y, 0.035), {"front": c, "back": c, "side": "mint_edge", "bottom": "mint_edge"})
            p.box((w, 0.034, 0.07), (x, y, -0.355), {"front": "mustard", "back": "mustard", "side": "orange",
                                                     "bottom": "orange"})
    return p


def window_blinds():
    """Closed cream venetian blinds with a pull cord."""
    p = Prop("window_blinds")
    p.box((1.06, 0.05, 0.05), (0, 0.095, 0.395), {"front": "chrome", "back": "chrome", "side": "chrome_dark",
                                                  "bottom": "chrome_dark"})
    p.box((1.04, 0.008, 0.76), (0, 0.095, -0.01), "chrome_dark")
    for i in range(9):
        z = 0.33 - i * 0.084
        for side in (-1, 1):
            p.box((1.05, 0.008, 0.074), (0, 0.095 + side * 0.013, z), "cream", rot=(side * 8, 0, 0))
    p.box((1.05, 0.04, 0.03), (0, 0.095, -0.405), "chrome")
    p.box((0.01, 0.01, 0.45), (0.45, 0.128, 0.15), "white")
    p.box((0.03, 0.02, 0.05), (0.45, 0.128, -0.09), "red")
    return p


# -- Restroom (the level goal). Floor props with their back against a wall at -Y. ---

def toilet():
    """White toilet with the lid down, 0.45 x 0.6, 0.86 tall. Seat faces +Y, tank at the back."""
    p = Prop("toilet")
    p.box((0.24, 0.34, 0.34), (0, 0.04, 0.17), {"side": "white", "top": "white", "bottom": "chrome_light"},
          bevel=0.04, vertical_bevel_only=True)
    p.cylinder((0, 0.08, 0.32), 0.18, 0.06, {"side": "chrome_light", "top": "white"}, radius_top=0.2,
               segments=12)
    p.cylinder((0, 0.08, 0.38), 0.205, 0.04, {"side": "chrome_light", "top": "white"}, segments=12)
    p.box((0.44, 0.17, 0.36), (0, -0.19, 0.62), {"side": "white", "front": "white", "top": "white"}, bevel=0.02)
    p.box((0.47, 0.2, 0.04), (0, -0.19, 0.82), {"side": "chrome_light", "top": "white"}, bevel=0.01)
    p.box((0.07, 0.03, 0.02), (-0.16, -0.095, 0.74), "chrome")
    p.collider((0.47, 0.6, 0.86), (0, -0.03, 0.43))
    return p


def restroom_sink():
    """Pedestal sink with a mirror above it, 0.5 x 0.45. Back against the wall at y = -0.22."""
    p = Prop("restroom_sink")
    p.cylinder((0, 0.02, 0), 0.1, 0.04, "white", radius_top=0.08, segments=10)
    p.cylinder((0, 0.02, 0.04), 0.07, 0.68, {"side": "white", "top": "white"}, radius_top=0.06, segments=10)
    p.box((0.5, 0.4, 0.14), (0, 0.0, 0.79), {"side": "white", "top": "white", "bottom": "chrome_light"},
          bevel=0.03)
    p.box((0.36, 0.24, 0.01), (0, 0.03, 0.861), "chrome_light")
    p.cylinder((0, -0.14, 0.86), 0.015, 0.1, "chrome", segments=6)
    p.box((0.03, 0.09, 0.02), (0, -0.1, 0.95), "chrome")
    for x in (-0.09, 0.09):
        p.cylinder((x, -0.14, 0.86), 0.018, 0.03, "chrome_light", segments=6)
    # Mirror on the wall above.
    p.box((0.46, 0.02, 0.56), (0, -0.21, 1.4), {"front": "chrome", "side": "chrome_dark", "top": "chrome_light"})
    p.box((0.4, 0.01, 0.5), (0, -0.197, 1.4), "neon_blue")
    p.collider((0.5, 0.44, 0.9), (0, 0.0, 0.45))
    return p


def restroom_key():
    """Gold restroom key on a red 'WC' paddle, ~0.5 tall. A pickup, so no collider.

    It spins in game, so the letters are on both faces."""
    p = Prop("restroom_key")
    w, h, t = 0.16, 0.26, 0.03
    p.box((w, t, h), (0, 0, h / 2), {"front": "red", "back": "red", "side": "red_dark", "top": "red_dark",
                                     "bottom": "red_dark"})
    p.arch_xz((0, h), w / 2, -t / 2, t / 2, {"front": "red", "back": "red", "side": "red_dark",
                                             "top": "red_dark"}, segments=8)
    # Chrome eyelet at the top of the paddle.
    p.cylinder((0, -t / 2 - 0.005, h + 0.04), 0.018, t + 0.01, "chrome_light", segments=8, rot=(90, 0, 0))

    def stroke(x0, z0, x1, z1, y, col, th=0.016):
        length = math.hypot(x1 - x0, z1 - z0) + th
        angle = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
        p.box((length, 0.006, th), ((x0 + x1) / 2, y, (z0 + z1) / 2), col, rot=(0, angle, 0))

    # "WC" in white. Seen from the front (+Y), +X is the viewer's left, so the front
    # copy is drawn with x flipped; the back copy reads correctly as drawn.
    letters = [
        (-0.065, 0.19, -0.045, 0.07), (-0.045, 0.07, -0.025, 0.14), (-0.025, 0.14, -0.005, 0.07),
        (-0.005, 0.07, 0.015, 0.19),                                    # W
        (0.065, 0.19, 0.03, 0.19), (0.03, 0.19, 0.03, 0.07), (0.03, 0.07, 0.065, 0.07),  # C
    ]
    for x0, z0, x1, z1 in letters:
        stroke(-x0, z0, -x1, z1, t / 2 + 0.003, "white")
        stroke(x0, z0, x1, z1, -t / 2 - 0.003, "white")
    _gold_key(p, h)
    return p


def key_blank():
    """The restroom key's gold key and chain without the paddle, ~0.5 tall.

    KeyPickup hangs a fob on it in the shape and colour of the door it opens (LockMark).
    The eyelet sits where the paddle's top was, 0.3 up, so the fob hangs below it."""
    p = Prop("key_blank")
    h = 0.26
    p.cylinder((0, -0.02, h + 0.04), 0.018, 0.04, "chrome_light", segments=8, rot=(90, 0, 0))
    _gold_key(p, h)
    return p


def _gold_key(p, h):
    """The key above a fob whose top is at height h: chain link, bow ring, shaft, teeth."""

    def stroke(x0, z0, x1, z1, y, col, th=0.016):
        length = math.hypot(x1 - x0, z1 - z0) + th
        angle = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
        p.box((length, 0.006, th), ((x0 + x1) / 2, y, (z0 + z1) / 2), col, rot=(0, angle, 0))

    # The key, glowing gold so it stands out: bow ring, shaft and teeth.
    gold = glow("mustard")
    ring_z, ring_r = h + 0.11, 0.035
    for i in range(8):
        a = 2 * math.pi * i / 8
        stroke(ring_r * math.cos(a), ring_z + ring_r * math.sin(a),
               ring_r * math.cos(a + math.pi / 4), ring_z + ring_r * math.sin(a + math.pi / 4), 0, gold, th=0.02)
    p.box((0.02, 0.02, 0.18), (0, 0, ring_z + ring_r + 0.09), gold)
    for dz, length in ((0.14, 0.04), (0.165, 0.03)):
        p.box((length, 0.02, 0.018), (length / 2, 0, ring_z + ring_r + dz), gold)
    # Short chain link between the eyelet and the bow.
    p.box((0.012, 0.012, 0.05), (0, 0, h + 0.07), "chrome")


PROPS = {f.__name__: f for f in (
    booth_seat, booth_table, counter_stool, diner_counter, jukebox,
    cash_register, pie_stand, milkshake_mixer, coffee_machine, plate_stack,
    coat_stand, potted_plant, trash_can, wet_floor_sign,
    neon_open_sign, menu_board, window_curtains, window_blinds,
    toilet, restroom_sink, restroom_key, key_blank,
)}


def export(prop, folder="diner"):
    """Writes assets/props/<folder>/<prop>.glb, its import settings and its scene."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = [palette_material("Palette"), palette_material("PaletteGlow", emissive=True)]
    objs = prop.build_objects(materials)
    for o in objs:
        o.select_set(True)
    path = os.path.join(ROOT, "assets", "props", folder, prop.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE")
    write_import_settings(path, prop.material_names)
    write_wrapper_scene(prop.name, folder)
    tris = sum(len(p.vertices) - 2 for p in objs[0].data.polygons)
    print(f"BUILT {prop.name}: {tris} tris, {len(objs) - 1} collider(s), "
          f"materials {prop.material_names} -> {path}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = argv or list(PROPS)
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in names:
        if name not in PROPS:
            raise SystemExit(f"Unknown prop {name!r}. Known: {', '.join(PROPS)}")
        export(PROPS[name]())


# Guarded so other build scripts (build_characters.py) can import the Prop helpers.
if __name__ == "__main__":
    main()
