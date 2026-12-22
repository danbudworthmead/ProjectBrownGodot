# Level 17: art gallery

`scenes/worlds/levels/17_art_gallery_world.tscn` is built by `tools/levels/build_art_gallery_level.gd`. Two rooms with a lever each, and the levers are next to each other.

## The objective

1. Turn off the **modern room** and take the **restroom key** from its south-east corner.
2. Turn off the **sculpture hall** and cross it to the **restroom** door (x 4, z −13).
3. Go back out to **Start**.

## Layout

The building is 24 × 14 (x −12 to 12, z −3 to −17).

| Area | Where | What's there |
| --- | --- | --- |
| Foyer | x −4 to 4, z −3 to −10 | The modern room's lever. |
| Old masters | x −12 to −4, z −3 to −10 | The curator's round. The sculpture hall's lever. |
| Modern | x 4 to 12, z −3 to −10 | **Restroom key**. |
| Sculpture hall | x −12 to 4, z −10 to −17 | Statues to stand behind. |
| Restroom | x 4 to 12, z −10 to −17 | **Locked.** The safe zone. A lever for the sculpture hall, for the way out. |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| ModernLights | Foyer, x −3, and the modern room, x 8 | Modern | 13 s |
| SculptureLights | Old masters, x −7, and the restroom, x 6 | Sculpture hall | 15 s |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| ModernWatchman | 2.3 | Sentry in the middle of the modern room. |
| SculptureWatchman1 | 2.4 | Round the sculpture hall. |
| SculptureWatchman2 | 2.4 | Sentry across the way to the restroom. |
| Curator | 2.2 | Old masters and the foyer. |

## How to play it

Do the modern room first. The curator has light all the way round his patrol, so pull the second lever while he's in the foyer, or the first while he's among the old masters.

## Windows

The front one at x 8 shows the modern room with the key. The one round the back at x −8 shows the sculpture hall.
