# Diner props: art direction

The tutorial level is a 1950s-style American diner. This sheet sets the look and scale of its props so they match the existing walls, doors and furniture and stay readable from the game camera.

## Look

- **Low-poly, flat colour.** Every face takes one colour from the 64-colour Resurrect 64 palette (`resurrect-64-1x.png`), the same atlas the walls and furniture use. No other textures, no gradients.
- **Chunky shapes, few details.** The camera looks down at about 65° from roughly 6 m away, so props are read by silhouette and colour, not small details. Bevels and rounded corners are cut as one or two flat chamfers, not smooth curves.
- **Chrome is a colour, not a material.** Chrome trim is painted with light grey-blue palette colours (a lighter top and a darker side), the same way the rest of the game fakes materials.
- **Retro diner signals:** red vinyl, mint/turquoise formica, chrome edging, black-and-white checks, cream panels and pink/blue neon.

## Palette

Indexes are pixel positions in the 64×1 palette.

| Use | Index | Colour |
| --- | --- | --- |
| Vinyl red | 15 | `#e83b3b` |
| Vinyl red, shadow side and piping | 14 | `#ae2334` |
| Chrome, light | 8 | `#c7dcd0` |
| Chrome, mid | 7 | `#9babb2` |
| Chrome, dark / rubber | 2 | `#625565` |
| Near-black (checks, bases, feet) | 0 | `#2e222f` |
| White (checks, plates, signs) | 9 | `#ffffff` |
| Cream panels | 63 | `#fdcbb0` |
| Formica mint | 43 | `#8ff8e2` |
| Formica turquoise (edges) | 41 | `#0eaf9b` |
| Mustard yellow | 18 | `#f9c22b` |
| Neon pink | 60 | `#f04f78` |
| Neon blue | 48 | `#8fd3ff` |
| Coffee / dark wood | 20 | `#9e4539` |

## Scale

These are game units, matched to what is already in the level:

- Walls are 2.0 high on a 2.0 grid. Doors are 0.9 wide and 1.65 high.
- Characters are 1.6-high capsules, 0.6 wide.
- The existing table is 1.0 × 1.0 and 0.8 high, and the chair is 1.15 to the top of its back.

New props snap to a **0.5 grid** for their footprint, sit on y = 0 and have their origin at floor level, centred on their footprint. They face **−Z in Godot** (which is +Y in Blender), so a booth's seat faces the same way in every scene.

## Props and stealth

Every prop with a collider is on physics layer 1 (Environment). That matters for gameplay:

- **They block guard vision.** The guard's `RayToPlayer` runs from 1.5 high on the guard down to the player's feet, so even a knee-high prop between them hides the player. Booths, counters and the jukebox are deliberate cover.
- **They are baked into the navmesh**, so guards walk around them. Leave at least one 1.0-wide gap (a character plus margin) wherever guards need to path.
- **Small clutter gets no collider:** plates, bottles, menus and napkin holders sit on top of other props and shouldn't snag the player or change the navmesh.

Colliders are simple boxes (one to three per prop), not the visual mesh.

## Prop list

**Batch 1, being built now:**

| Prop | Footprint (x × z) | Height | Notes |
| --- | --- | --- | --- |
| `booth_seat` | 1.5 × 0.6 | 1.1 | Single-sided booth bench: red tufted back, chrome trim. Two of them face each other across a `booth_table`. Tall cover. |
| `booth_table` | 1.5 × 0.8 | 0.75 | Mint formica top, chrome edge band, one pedestal. Includes a condiment set and napkin dispenser with no collider. |
| `counter_stool` | 0.5 × 0.5 | 0.75 | Chrome pole, round red seat. A small collider keeps the player out of the stool but not the gaps between stools. |
| `diner_counter` | 1.0 × 0.8 | 1.0 | 1.0-long module that tiles: cream front with a chrome stripe and a mint top. |
| `jukebox` | 0.8 × 0.5 | 1.5 | Arched top, neon pink and blue tubes, chrome grille. A landmark for the room. |

**Later batches:**

- **Counter dressing:** cash register, pie display case, milkshake mixer, coffee machine and pot, stacks of plates and cups.
- **Room dressing:** neon OPEN sign for the window, menu board, coat stand, potted plant, trash can, wet-floor sign (possibly a gameplay item).
- **Kitchen** (to match the existing counters): grill, fryer, shelving, mop and bucket.
- **Surfaces:** black-and-white checker floor tile to replace the wood floor in the dining room.

## How the props are made

- `tools/blender/build_diner_props.py` builds each prop from code in Blender (run headless). Each prop is a function, so changing a size or colour and rerunning is the normal way to edit.
- It writes one `.glb` per prop to `assets/props/diner/`. Collider boxes are exported as `*-convcolonly` meshes, which Godot's importer turns into a `StaticBody3D` on layer 1.
- `scenes/props/diner/<prop>.tscn` instances each `.glb`. Place those scenes in levels, under `Environment/Furniture`.
- All props share `materials/palette.tres`, set through each `.glb.import`. Those `.import` files hold that setting, so commit them (`git add -f`, because `*.import` is in `.gitignore`).
