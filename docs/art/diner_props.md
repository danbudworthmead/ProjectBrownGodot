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
| Dark wood (jukebox shell, plant stem) | 20 | `#9e4539` |
| Pie crust, light and dark | 22, 21 | `#e6904e`, `#cd683d` |
| Cherry filling | 11 | `#b33831` |
| Decaf orange | 16 | `#fb6b1d` |
| Coffee, hat brown, soil | 24 | `#4c3e24` |
| Leaves: dark, mid, light (light also the register's display) | 29, 30, 31 | `#165a4c`, `#239063`, `#1ebc73` |

**Neon glows.** Faces built with `glow(colour)` use `materials/palette_glow.tres`, the same palette with emission switched on. That covers the OPEN sign, the jukebox tubes, the register display and the coffee machine's lights. Bloom isn't on in the world `Environment` yet, so they look bright but don't spill light onto anything around them.

## Scale

These are game units, matched to what is already in the level:

- Walls are 2.0 high on a 2.0 grid. Doors are 0.9 wide and 1.65 high.
- Characters are 1.6-high capsules, 0.6 wide.
- The existing table is 1.0 × 1.0 and 0.8 high, and the chair is 1.15 to the top of its back.

New props snap to a **0.5 grid** for their footprint and face **−Z in Godot** (which is +Y in Blender), so a booth's seat faces the same way in every scene. Where a prop's origin sits depends on what it stands on:

- **Floor props** have their origin at floor level, centred on their footprint.
- **Counter-top props** have their origin on the surface they sit on. Place them at y = 0.97 on a `diner_counter`.
- **Wall props** have their origin at the bottom-centre of their back, which goes flat against the wall. An outer wall's face is 0.13 from its centre line.

Seen from a prop's front, Blender's +X is on the viewer's left. Anything that has to read left to right, like text or a menu, is drawn along +X and then flipped with `Prop.mirror_x()`.

## Props and stealth

Every prop with a collider is on physics layer 1 (Environment). That matters for gameplay:

- **They block guard vision.** The guard's `RayToPlayer` runs from 1.5 high on the guard down to the player's feet, so even a knee-high prop between them hides the player. Booths, counters and the jukebox are deliberate cover.
- **They are baked into the navmesh**, so guards walk around them. Leave at least one 1.0-wide gap (a character plus margin) wherever guards need to path.
- **Small clutter gets no collider:** plates, bottles, menus and napkin holders sit on top of other props and shouldn't snag the player or change the navmesh.

Colliders are simple boxes (one to three per prop), not the visual mesh.

## Prop list

**Batch 1 (built):**

| Prop | Footprint (x × z) | Height | Notes |
| --- | --- | --- | --- |
| `booth_seat` | 1.5 × 0.6 | 1.1 | Single-sided booth bench: red tufted back, chrome trim. Two of them face each other across a `booth_table`. Tall cover. |
| `booth_table` | 1.5 × 0.8 | 0.75 | Mint formica top, chrome edge band, one pedestal. Includes a condiment set and napkin dispenser with no collider. |
| `counter_stool` | 0.5 × 0.5 | 0.75 | Chrome pole, round red seat. A small collider keeps the player out of the stool but not the gaps between stools. |
| `diner_counter` | 1.0 × 0.8 | 1.0 | 1.0-long module that tiles: cream front with a chrome stripe and a mint top. |
| `jukebox` | 0.8 × 0.5 | 1.5 | Arched top, neon pink and blue tubes, chrome grille. A landmark for the room. |

**Batch 2 (built): counter, floor and wall dressing**

| Prop | Kind | Size (x × z, height) | Notes |
| --- | --- | --- | --- |
| `cash_register` | Counter top | 0.36 × 0.32, 0.38 | Chrome, sloped cream key deck, green total display on both sides. The operator's side is the front. |
| `pie_stand` | Counter top | 0.34 dia, 0.19 | Chrome cake stand with a lattice cherry pie. The missing slice faces the front. |
| `milkshake_mixer` | Counter top | 0.18 × 0.26, 0.48 | Mint spindle mixer with a steel cup of pink shake. |
| `coffee_machine` | Counter top | 0.38 × 0.30, 0.54 | Twin-warmer brewer with two pots: black lid for regular, orange for decaf. |
| `plate_stack` | Counter top | 0.38 × 0.26, 0.1 | Six slightly messy plates and two mugs. |
| `coat_stand` | Floor | 0.4 × 0.4, 1.6 | Chrome stand with a red jacket and a hat. Collides as a 0.4 box. |
| `potted_plant` | Floor | 0.45 dia, 1.1 | Palm in a cream pot with a red rim. Only the pot collides (0.37 high), but that still blocks guard sight to the player's feet. |
| `trash_can` | Floor | 0.38 dia, 0.65 | Chrome pedal bin. |
| `wet_floor_sign` | Floor | 0.3 × 0.26, 0.62 | Yellow A-frame with a slipping figure on both faces. It could become a gameplay item later. |
| `neon_open_sign` | Wall or window | 0.7 × 0.3 | Glowing pink OPEN with a blue border, and chains up from the top corners. |
| `menu_board` | Wall | 1.0 × 0.6 | Chrome-framed black board with a red header, and white items with mustard prices. |
| `window_curtains` | In a window | 1.06 × 0.8 | Drawn, pleated mint curtains with a mustard hem, on a chrome rail. Used by `wall_window_curtains`. |
| `window_blinds` | In a window | 1.06 × 0.84 | Closed cream venetian blinds with a red-ended cord. Used by `wall_window_blinds`. |

Counter-top and wall props have no collider, and a test checks that.

**Restroom (built for the diner level's goal):**

| Prop | Size (x × z, height) | Notes |
| --- | --- | --- |
| `toilet` | 0.47 × 0.6, 0.86 | White, lid down, with the tank against the wall. |
| `restroom_sink` | 0.5 × 0.44, 0.9 | Pedestal sink with a chrome-framed mirror above it. The back goes against the wall. |
| `restroom_key` | 0.16 × 0.03, 0.52 | Red paddle with "WC" on both faces and a glowing gold key. No collider. No longer used in game, since keys hang a lock mark instead (see `key_blank`). |
| `key_blank` | 0.1 × 0.07, 0.3 (from 0.28 to 0.59 up) | The restroom key's chrome eyelet, chain and glowing gold key without the paddle. No collider. Used as the model of `scenes/interactables/key_pickup.tscn`, which shows it at 1.8× scale and hangs a fob in its door's lock mark (`LockMark`) below the eyelet. |

**Later batches:**

- **Kitchen** (to match the existing counters): grill, fryer, shelving, mop and bucket.
- **Surfaces:** black-and-white checker floor tile to replace the wood floor in the dining room.

## How the props are made

- `tools/blender/build_diner_props.py` builds each prop from code in Blender (run headless). Each prop is a function, so changing a size or colour and rerunning is the normal way to edit.
- It writes one `.glb` per prop to `assets/props/diner/`. Collider boxes are exported as `*-convcolonly` meshes, which Godot's importer turns into a `StaticBody3D` on layer 1.
- `scenes/props/diner/<prop>.tscn` instances each `.glb`. The script creates it the first time a prop is built. Place those scenes in levels, under `Environment/Furniture`.
- All props share `materials/palette.tres`, plus `palette_glow.tres` for neon. The script writes that mapping into each `.glb.import`, before Godot's first import if needed. Commit those `.import` files (`git add -f`, because `*.import` is in `.gitignore`).
- To add a prop, write a function that returns a `Prop`, add it to `PROPS`, run the script, and run Godot's headless import once so the `.import` file gets its UID.
