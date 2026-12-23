# The building sites (levels 11 to 15)

What the building sites share. Each level's own notes are in `<n>_<name>_world.md`.

## Things that move

They all use `MovingPlatform` (`scenes/interactables/moving_platform.gd`), which goes back and forth between its `stops`. Where it is depends only on the time since the level started, so platforms given matching timings always meet.

| Scene | What it's for |
| --- | --- |
| `site_platform` | A 2 × 2 m deck on a crane. Carries the player over a pit. Guards can see him on it. |
| `site_lift` | Goes up to the scaffolding, 2.28 m. |
| `crane_panel` | A 4 m wall panel. It blocks sight and it's solid, so the player walks along behind it. It stops for anyone in its way, and guards walk round it. |

Guards never ride anything. They have no path to a platform.

## Pits

`Pit` (`pit.tscn`) is a hole full of wet cement. The player sinks, and climbs out where he last stood on solid ground (`player.gd` `fall_in()`). It costs him about a second and doesn't end the run. An invisible wall on physics layer 9, `GuardBarrier`, keeps guards from stepping in on a tight corner. It doesn't block their sight.

## Scaffolding

`scaffold_deck` and `scaffold_rail` (`scenes/structures/site/`) make walkways 2.3 m up, high enough to cross a wall. Guards and cameras don't see up there. The boards fade while the player is underneath.

## Building one

`tools/levels/site_builder.gd` extends `level_builder.gd`:

- Set `pits` (a list of `Rect2`) before `ground_and_street()`, which cuts the floors round them, then call `dig()`.
- `platform()`, `panel()`, `lift()` and `scaffold()` go in groups beside `Environment`, so they aren't baked into the navmesh.
- A platform's middle has to stop 1 m from a pit's edge, so its own edge meets the ground.
- Keep panels out of the guards' lanes and off the stacks. A panel goes through a stack, and stops for a guard. Send them along their own length.
- Leave at least 0.7 m between a stack and a pit's edge, so guards can follow the player in.

`test/integration/test_building_site.gd` tests how they behave. `test/scenes/test_site_rides.gd` rides every platform and lift in the five levels, both ways, in real physics. Add new ones to its `RIDES`.
