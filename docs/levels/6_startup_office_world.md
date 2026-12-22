# Level 6: startup office

`scenes/worlds/levels/6_startup_office_world.tscn` is built by `tools/levels/build_startup_office_level.gd`. It's the first office, and the first level with a security camera.

## What's new

- **A security camera.** It sweeps the way to the restroom door. Its beam on the floor shows exactly what it can see.
- **A boss,** who goes round from the meeting room through the break room and back in at the front.

## The objective

1. Get into the **meeting room**, through its glass front door or the break room's side door, and take the **restroom key** from the table.
2. Cross the open plan, or go through the break room, to the **restroom** door (x 5, z −10) while the camera looks away.
3. Go back out to **Start**.

## Layout

The building is 16 × 12 (x −8 to 8, z −3 to −15).

| Area | Where | What's there |
| --- | --- | --- |
| Open plan | z −3 to −10 | Two pods of desks. Desks are 0.75 m, so they don't hide you from the camera. |
| Meeting room | x −8 to −2, z −10 to −15 | Glass front wall. **Restroom key** on the table. |
| Break room | x −2 to 2, z −10 to −15 | Open to the front. A side door into the meeting room. |
| Restroom | x 2 to 8, z −10 to −15 | **Locked.** The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | East wall, z −6.5 | The east side of the open plan, up to the restroom door. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Guard | 2.4 | Round the open plan. |
| Boss | 2.2 | Across the meeting room and back, out through the break room, and in again by the front door. |

## How to play it

The meeting room is empty while the boss goes round through the break room. Go in by the front door as he goes out of the side one, and be out before he gets back to it. The camera takes 4 s to swing each way: follow its beam to the restroom rather than running ahead of it.

## Windows

The front one at x −4 shows the open plan, and the one round the back at x −4 shows the meeting room with the key.
