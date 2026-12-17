"""Build the diner props in Blender from code and export one .glb per prop.

Run headless from the repo root (Blender isn't on PATH):

    & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup `
        --python tools/blender/build_diner_props.py                # every prop
    ... --python tools/blender/build_diner_props.py -- jukebox     # just some

Conventions (see docs/art/diner_props.md):
- Blender units = game units. Z is up; the prop's front faces +Y, which is -Z in Godot.
- Origin at floor level, centred on the footprint.
- Every face is one palette colour: its UVs all sit on the centre of one pixel of
  the 64x1 Resurrect 64 atlas. Colours are given as palette indexes (see PAL below).
- Collision boxes are exported as separate "<prop>_colN-convcolonly" meshes, which
  Godot's importer turns into StaticBody3D convex shapes on layer 1 (Environment).
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PALETTE_PNG = os.path.join(ROOT, "assets_resurrect-64-1x.png")
OUT_DIR = os.path.join(ROOT, "assets", "props", "diner")

# Named palette indexes used by the diner. Keep in step with docs/art/diner_props.md.
PAL = {
    "black": 0,
    "chrome_dark": 2,
    "chrome": 7,
    "chrome_light": 8,
    "white": 9,
    "red_dark": 14,
    "red": 15,
    "mustard": 18,
    "wood": 20,
    "mint_edge": 41,
    "mint": 43,
    "neon_blue": 48,
    "neon_pink": 60,
    "cream": 63,
}


def colour_index(c):
    return PAL[c] if isinstance(c, str) else c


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

    def _finish(self, before, col, rot_z=0.0, origin=(0, 0, 0)):
        faces = self._new_faces(before)
        if rot_z:
            verts = list({v for f in faces for v in f.verts})
            bmesh.ops.rotate(self.bm, verts=verts, cent=Vector(origin),
                             matrix=Matrix.Rotation(math.radians(rot_z), 3, "Z"))
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        self._paint(faces, col)
        return faces

    # -- primitives --------------------------------------------------------

    def box(self, size, center, col, bevel=0.0, vertical_bevel_only=False, rot_z=0.0):
        """Axis-aligned box (optionally rotated about its centre), optional 1-step chamfer."""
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
        return self._finish(before, col, rot_z, center)

    def cylinder(self, base_center, radius, height, col, radius_top=None, segments=10):
        """Upright cylinder or cone frustum standing on base_center."""
        before = set(self.bm.faces)
        x, y, z = base_center
        m = Matrix.Translation((x, y, z + height / 2))
        bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=segments,
                              radius1=radius, radius2=radius if radius_top is None else radius_top,
                              depth=height, matrix=m)
        return self._finish(before, col)

    def prism_xz(self, points, y0, y1, col):
        """Extrude a polygon drawn in the XZ plane (front view) from y0 to y1."""
        before = set(self.bm.faces)
        verts = [self.bm.verts.new((px, y0, pz)) for px, pz in points]
        face = self.bm.faces.new(verts)
        ext = bmesh.ops.extrude_face_region(self.bm, geom=[face])
        moved = [g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)]
        bmesh.ops.translate(self.bm, verts=moved, vec=(0, y1 - y0, 0))
        return self._finish(before, col)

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

    # -- output ------------------------------------------------------------

    def build_objects(self, material):
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        uv = mesh.uv_layers.new(name="UVMap")
        pal = mesh.attributes["palette"].data
        for poly in mesh.polygons:
            u = (pal[poly.index].value + 0.5) / 64.0
            for li in poly.loop_indices:
                uv.data[li].uv = (u, 0.5)
            poly.use_smooth = False
        mesh.attributes.remove(mesh.attributes["palette"])
        mesh.materials.append(material)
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


def palette_material():
    mat = bpy.data.materials.new("Palette")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 1.0
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(PALETTE_PNG, check_existing=True)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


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
    # Chrome piping along the seat front.
    p.box((w, 0.03, 0.04), (0, 0.3, 0.4), "chrome_light")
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
    # Black kick plate, chrome stripes and a red band on the front.
    p.box((w, 0.03, 0.12), (0, 0.31, 0.06), "black")
    p.box((w, 0.025, 0.025), (0, 0.31, 0.62), "chrome_light")
    p.box((w, 0.02, 0.09), (0, 0.31, 0.68), {"front": "red", "side": "red_dark", "top": "red_dark"})
    p.box((w, 0.025, 0.025), (0, 0.31, 0.74), "chrome_light")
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
    p.arch_xz((0, body_h - 0.05), r - 0.05, front, front + 0.03, "neon_pink", segments=12, base_drop=0.0)
    p.arch_xz((0, body_h - 0.05), r - 0.11, front + 0.03, front + 0.05, "cream", segments=12)
    # Record window band under the dome.
    p.box((w - 0.18, 0.05, 0.08), (0, front + 0.025, body_h - 0.1), "neon_blue")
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
              "neon_blue")
    p.collider((w, d, body_h + r), (0, 0, (body_h + r) / 2))
    return p


PROPS = {f.__name__: f for f in (booth_seat, booth_table, counter_stool, diner_counter, jukebox)}


def export(prop):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = palette_material()
    objs = prop.build_objects(mat)
    for o in objs:
        o.select_set(True)
    path = os.path.join(OUT_DIR, prop.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE")
    tris = sum(len(p.vertices) - 2 for p in objs[0].data.polygons)
    print(f"BUILT {prop.name}: {tris} tris, {len(objs) - 1} collider(s) -> {path}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = argv or list(PROPS)
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in names:
        if name not in PROPS:
            raise SystemExit(f"Unknown prop {name!r}. Known: {', '.join(PROPS)}")
        export(PROPS[name]())


main()
