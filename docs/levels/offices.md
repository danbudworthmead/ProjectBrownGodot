# The offices (levels 6 to 10)

What the office levels share. Each level's own notes are in `<n>_<name>_world.md`.

## Security cameras

`SecurityCamera` (`scenes/interactables/security_camera.tscn`) sweeps a room from a wall. Its beam on the floor is what it can really see, cut off by whatever is in the way.

| Colour | State | What happens |
| --- | --- | --- |
| Blue | Watching | It sweeps. |
| Yellow | Noticing | You're in the beam. It stops on you, and the alarm goes after `notice_time` (0.7 s). Step out and it forgets. |
| Red | Alarm | It keeps calling the nearest guard to where you are, until it loses you. |

- A camera never catches you. It calls `guard.investigate(place, seconds)`, which goes through the same Alert sequence as a guard who has lost sight of you.
- It looks at 1.2 m. Cubicle partitions (1.4 m), cabinets, shelves and shut doors hide you. Desks (0.75 m) and glass don't.
- It can't see into a safe zone, or up on to scaffolding.
- `CameraSwitch` (`camera_switch.tscn`) is the security desk. Walking up to it turns off its `cameras` for good. Levels 9 and 10 each have one camera that isn't on it.

## Glass walls

`glass_wall` and `glass_wall_door` (`scenes/structures/office/`) stop characters but not sight. Guards and cameras see through them, and so do you.

## Workers

`Worker` (`scenes/characters/worker/`) extends the restaurants' `Customer`. They type, read, stretch and daydream at their desks, and stop to watch a chase. Like the customers they're only scenery: no colliders, not in the navmesh, and they never give you away.

## Building one

`tools/levels/office_builder.gd` extends `level_builder.gd` with `carpet()`, `desk()`, `pod()`, `cubicles()`, `meeting_set()`, `camera_switch()` and the outside (`grounds()`). `camera()` is in `level_builder.gd`, because the last building site has some too. A `NOOK` in a `cubicles()` list is an empty cubicle to hide in.

`test/integration/test_security_cameras.gd` tests how they behave. `test/scenes/test_offices.gd` checks where each level's cameras, desks and workers are.
