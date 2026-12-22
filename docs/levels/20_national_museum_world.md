# Level 20: national museum

`scenes/worlds/levels/20_national_museum_world.tscn` is built by `tools/levels/build_national_museum_level.gd`. The last museum: three keys, three sets of lights and three cameras.

## What's new

- **Cameras in the dark.** They can't see at all, so a lever does for them as well.

## The objective

1. Darken **the world** from Egypt and take the **archive key** from the store.
2. Darken the **treasures** and go through them to the **archive** (door at x 13, z −18) for the **security key**.
3. Go back round to **security** (door at x 8, z −7) for the **restroom key**.
4. Cross the rotunda to the **restroom** door (x 1, z −18).
5. Go back out to **Start**.

## Layout

The building is 32 × 22 (x −16 to 16, z −3 to −25).

| Area | Where | What's there |
| --- | --- | --- |
| Egypt | x −16 to −8, z −3 to −10 | A lever, x −11. |
| Foyer | x −8 to 8, z −3 to −10 | Gaps into the rotunda. |
| Security | x 8 to 16, z −3 to −10 | **Locked. Restroom key**. |
| The world | x −16 to −8, z −10 to −18 | Stone heads from everywhere. |
| Rotunda | x −8 to 8, z −10 to −18 | A T. rex and two cameras. |
| Treasures | x 8 to 16, z −10 to −18 | A camera and a security guard. |
| Store | x −16 to −4, z −18 to −25 | **Archive key**. Two levers. |
| Archive | x 4 to 16, z −18 to −25 | **Locked. Security key**. |
| Restroom | x −4 to 4, z −18 to −25 | **Locked.** The safe zone. |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| WorldLights | Egypt, x −11, and the store, x −10 | The world | 15 s |
| RotundaLights | The store, x −4 | The rotunda | 18 s |
| TreasureLights | The rotunda, z −11, and the archive, x 9 | Treasures | 15 s |

## Cameras

| Camera | Watches |
| --- | --- |
| RotundaCamera1 | The rotunda from the west. |
| RotundaCamera2 | The rotunda from the east. |
| TreasureCamera | The treasures. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| WorldWatchman1 | 2.4 | Round the world. |
| WorldWatchman2 | 2.4 | Sentry facing the store door. |
| RotundaWatchman | 2.5 | Round the T. rex. |
| TreasureGuard | 2.5 | Security. Sentry facing the archive door. |
| Curator | 2.4 | Egypt and the foyer. |

## How to play it

The rotunda's lever is at the far side of the store, so use it before you leave with the key. It puts out both cameras and buys time to reach the treasures' lever.

## Windows

The front ones at x −12 and 12 show Egypt, and security with its key. The one round the back at x −10 shows the store with the first key.
