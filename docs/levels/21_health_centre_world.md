# Level 21: health centre

`scenes/worlds/levels/21_health_centre_world.tscn` is built by `tools/levels/build_health_centre_level.gd`. The first hospital: a bare corridor with two doctors in it, and a rail of white coats outside.

## What's new

- **Uniforms.** See `hospitals.md`.

## The objective

1. Put on a **white coat** in the waiting room.
2. Go up the corridor to **surgery 2** (x −8 to −2, z −14 to −19) for the **restroom key**.
3. Cross the corridor to the **restroom** door (x 2, z −17).
4. Go back out to **Start**.

## Layout

The building is 16 × 16 (x −8 to 8, z −3 to −19).

| Area | Where | What's there |
| --- | --- | --- |
| Waiting room | z −3 to −8 | The coats, x −5. |
| Corridor | x −2 to 2, z −8 to −19 | Nothing to hide behind. |
| Surgery 1 | x −8 to −2, z −8 to −14 | Empty. |
| Surgery 2 | x −8 to −2, z −14 to −19 | **Restroom key**. |
| Treatment | x 2 to 8, z −8 to −14 | Doctor2 looks in. |
| Restroom | x 2 to 8, z −14 to −19 | **Locked.** The safe zone. |

## Rails

| Rail | Where |
| --- | --- |
| Coats | Waiting room, x −5, z −8 |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Doctor1 | 2.2 | Sentry at the end of the corridor, looking down it. |
| Doctor2 | 2.1 | Surgery 2, the corridor and the treatment room. |
| Nurse | 2.0 | The waiting room. The coat doesn't fool them. |

## How to play it

Change while the nurse is at the other end of the waiting room. Then walk straight up the corridor.

## Windows

The one round the back at x −6 shows surgery 2 with the key. The one in the east wall shows the treatment room.
