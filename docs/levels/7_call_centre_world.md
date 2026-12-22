# Level 7: call centre

`scenes/worlds/levels/7_call_centre_world.tscn` is built by `tools/levels/build_call_centre_level.gd`. One huge floor of cubicles, with three cameras.

## What's new

- **Cubicles.** Their 1.4 m partitions hide you from cameras as well as guards. The empty ones are for ducking into.
- **Three cameras,** one to an aisle.

## The objective

1. Cross the floor to the **supervisor's office** (x −12 to −4, at the back) and take the **restroom key** from the desk.
2. Go along the back aisle, or through the print room, to the **restroom** door (x 9, z −14).
3. Go back out to **Start**.

## Layout

The building is 24 × 16 (x −12 to 12, z −3 to −19).

| Area | Where | What's there |
| --- | --- | --- |
| Cubicles | z −3 to −14 | Four blocks, with a middle aisle at z −8.5, a back aisle at z −13 and a central aisle at x 0. |
| Supervisor's office | x −12 to −4, z −14 to −19 | Glass front. Doors onto the floor and into the print room. **Restroom key** on the desk. |
| Print room | x −4 to 4, z −14 to −19 | Open to the back aisle. Photocopiers and shelves. |
| Restroom | x 4 to 12, z −14 to −19 | **Locked.** The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | West wall, z −8.5 | The middle aisle. |
| Camera2 | Back aisle, x 3 | The middle of the floor from the back. |
| Camera3 | East wall, z −11.4 | The way to the restroom door. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| WestGuard | 2.6 | Round the west blocks. |
| EastGuard | 2.6 | Round the east blocks, the other way. |
| Supervisor | 2.2 | From his office along the middle aisle and back. |

## How to play it

Move from cubicle to cubicle, never along an aisle from end to end. The supervisor is away from his office long enough to take the key while he walks the middle aisle. Leave by the side door into the print room: Camera2 can't see in there.

## Windows

The front one at x −6 shows the floor. The one round the back at x −8 shows the office with the key.
