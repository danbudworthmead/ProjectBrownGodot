# Level 16: toy museum

`scenes/worlds/levels/16_toy_museum_world.tscn` is built by `tools/levels/build_toy_museum_level.gd`. The first museum: one room everything goes through, and one lever for its lights.

## What's new

- **Light switches and sentries.** See `museums.md`.

## The objective

1. Pull the lever in the foyer to darken **the toys**.
2. Cross to the **workshop** door (x −5, z −14) and take the **restroom key**.
3. Cross back to the **restroom** door (x 5, z −14).
4. Go back out to **Start**.

## Layout

The building is 16 × 16 (x −8 to 8, z −3 to −19).

| Area | Where | What's there |
| --- | --- | --- |
| Foyer | z −3 to −8 | Ticket desk and gift shop. The lever, x 5. |
| The toys | z −8 to −14 | A train table, a doll's house and a teddy. |
| Workshop | x −8 to 0, z −14 to −19 | **Restroom key**. A second lever by the east wall. |
| Restroom | x 0 to 8, z −14 to −19 | **Locked.** The safe zone. |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| ToyLights | Foyer, x 5, and the workshop, z −16.4 | The toys | 16 s |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Watchman1 | 2.2 | Round the toys. |
| Watchman2 | 2.2 | Sentry in the west of the toys, by the workshop door. |

## How to play it

Lights off, then straight to the workshop while Watchman1 is on the east side. Someone will be on his way to the foyer lever by the time you have the key. Pull the lever in the workshop and cross to the restroom in the dark.

## Windows

The one round the back at x −6 shows the workshop with the key. The one in the east wall shows the toys.
