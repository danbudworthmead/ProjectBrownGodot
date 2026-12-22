# Office and building site props

The props for levels 6 to 15, built by `tools/blender/build_theme_props.py` with the kit from `build_diner_props.py`. They follow the look, palette and scale in `diner_props.md`. The script takes prop names, or `office` or `site` for a whole set, and writes `assets/props/office/`, `assets/props/site/` and any missing scenes in `scenes/props/`. Run a headless import afterwards and commit the `.import` files (`git add -f`).

## Office

| Prop | Height | Hides the player |
| --- | --- | --- |
| `desk`, `desk_boss`, `meeting_table` | 0.75 m | No |
| `partition`, `partition_short` | 1.42 m | Yes, from cameras too |
| `filing_cabinet`, `bookshelf`, `server_rack` | 1.4 m or more | Yes, from cameras too |

There are also `office_chair`, `photocopier`, `water_cooler`, `reception_desk`, `sofa`, `whiteboard`, `poster`, and `facade_office` and `facade_tower` for the front. `server_rack` hums.

## Building site

- Cover: `block_stack` (1.6 m) and the lower `brick_stack` (1.1 m).
- Clutter: `cement_mixer`, `pipe_stack`, `beam_stack`, `plank_stack`, `cable_drum`, `sandbags`, `tool_chest`, `workbench`, `work_lamp`, `site_barrier`.
- `portaloo` is the washroom's toilet.
- Outside: `skip`, `digger`, `dump_truck`, `crane_mast`, `dirt_pile`, `fence_site`, `site_sign`, `facade_site`.

## Rules

- **Height is gameplay.** Cameras look at 1.2 m, so anything meant as cover from them is at least 1.4 m, and anything that isn't stays well under 1.2 m.
- **Yellow and black stripes** mean an edge or something that moves. Don't use them for anything else.
- Models in the script's `NO_SCENE` are used by hand-written scenes (cameras, platforms, lifts, panels, scaffolding, glass walls) and don't get a scene of their own.

## Walls

Each set has its own colours for the wall kit. `tools/levels/build_wall_kits.py` recolours the diner's walls through a copy of the palette atlas and writes `scenes/structures/office/` and `scenes/structures/site/`. A level script picks a set with `wall_kit`.
