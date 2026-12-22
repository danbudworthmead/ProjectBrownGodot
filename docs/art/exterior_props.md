# Exteriors: props and set dressing

The outside of every campaign level is dressed by the level builders. It follows the look, palette and scale in `diner_props.md`: low-poly, one flat Resurrect 64 colour per face, chunky shapes that read from a camera 6 m up.

## Themes

| Level | Outside |
| --- | --- |
| 1 Diner | Sunny roadside. White picket fence, finned 1950s cars, window boxes, a patio with parasols, blossom trees. |
| 2 Truck stop | Lorries, a row of fuel pumps under a GAS sign, motorbikes, tyres and drums on hard standing. Chain-link fence and pines. |
| 3 Night shift | Back streets. A taxi rank, phone box and soda machine, an alley of bins, a delivery bay with the pie van. Board fence. |
| 4 Banquet hall | A wedding. Red carpet, white limousine with ribbons, a fountain in the lot, a flower arch, party lights. Hedges. |
| 5 Grand hotel | Red carpet, flags, a luggage trolley, taxis and a limousine at the kerb, matching formal gardens. Hedges. |
| 6 to 10 Offices | Company cars, flower beds, benches and hedges, grander from level to level: flags, limousines and a fountain by the executive tower. `office_builder.gd` `grounds()`. |
| 11 to 15 Building sites | Orange and white hoarding, mud, a tower crane's foot, diggers, tipper lorries, skips and stacks. `site_builder.gd` `yard()`. Props in `office_and_site_props.md`. |

## How it's built

- `tools/blender/build_exterior_props.py` builds the props with the diner prop kit, the same way as `build_diner_props.py`. It writes `assets/props/exterior/*.glb` and creates `scenes/props/exterior/*.tscn`. Run a headless import afterwards and commit the `.import` files (`git add -f`).
- `tools/levels/exterior_dresser.gd` holds the shared steps: `ground()` (road, driveways, path, crossing), `perimeter()` (fences and the invisible boundary), `outer_trees()` and `scatter()`, plus `put()`, `park()` and `on_front()` for placing single props. Each level script calls them from its `build_exterior()`. Random placement is seeded, so a rebuild gives the same result.
- `garden_exterior_props.tscn` lines up every prop, with a `RowCamera<n>` per row for screenshots. `tools/levels/build_exterior_props_garden.gd` builds it, so add new props to its `ROWS`.

## Rules

- **Dressing goes under `Exterior`, beside `Environment`.** That keeps it out of the navmesh bake, so changing the outside can't change how guards move.
- **The player can't leave the plot.** `perimeter()` adds an invisible wall (`Exterior/Bounds`) along the fence line, which also closes the driveways.
- **Keep the way in clear:** nothing solid within 1 m of x = 0 between Start and the front door.
- **Keep props under about 3.4 m**, and don't stand anything tall on the front wall, where it would hide the dining room from a player looking in.
- **Call `scatter()` last.** It keeps clear of the footprint of everything placed before it.
- **Some palette entries shift in game.** `assets_resurrect-64-1x.png` is imported with VRAM compression, which blends each group of four neighbouring colours. Indexes 34 and 35 come out dark green, for example. Check new colours in a screenshot.

`test/scenes/test_exteriors.gd` checks these rules, that no props overlap, and each prop's collision layer. `test_z_fighting.gd` covers flicker.
