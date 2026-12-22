# Museum and hospital props

The props for levels 16 to 25, built by `tools/blender/build_culture_and_care_props.py` with the kit from `build_diner_props.py`. They follow the look, palette and scale in `diner_props.md`. The script takes prop names, or `museum` or `hospital` for a whole set, and writes `assets/props/museum/`, `assets/props/hospital/` and any missing scenes in `scenes/props/`. Run a headless import afterwards and commit the `.import` files (`git add -f`).

## Rules

- **Height is gameplay.** A guard's eyes are at 1.5 m and he looks level, so a prop hides the player only if it's at least that tall. These are: `crate_tall`, `dolls_house`, `gift_shelf`, `diving_suit`, the statues, `stone_head`, `teddy`, `robot_toy`, `sailing_ship`, `vase_case`, `lighthouse_lamp`, `triceratops_skull`, `privacy_screen`, `medicine_cabinet`, `drip_stand` and `skeleton_model`. Beds, cases, benches and desks don't.
- **The fuse box and the clothes rails** (`rail_coat`, `rail_scrubs`, `rail_porter`) belong to the light switch's and the disguise's scenes, so they have no scene of their own.
- **A rail is the colour of the people it fools.** Keep those three colours (white, mint and burgundy) for the staff who wear them.
- Layered faces stay at least 2 mm apart. `test_z_fighting.gd` checks.

## Walls

`tools/levels/build_wall_kits.py` recolours the diner's walls into `scenes/structures/museum/` and `scenes/structures/hospital/`. The builders pick them with `wall_kit`.
