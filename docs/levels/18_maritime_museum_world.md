# Level 18: maritime museum

`scenes/worlds/levels/18_maritime_museum_world.tscn` is built by `tools/levels/build_maritime_museum_level.gd`. A liner fills the middle of the ship hall, so there's always a side of it to be on.

## The objective

1. Darken the **ship hall** and take the **diving room key** from the store.
2. Darken the **lighthouse gallery** and go through it to the **diving room** (door at x 9, z −16) for the **restroom key**.
3. Cross back to the **restroom** door (x 1, z −16).
4. Go back out to **Start**.

## Layout

The building is 24 × 18 (x −12 to 12, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Foyer | x −12 to 4, z −3 to −8 | Two gaps into the ship hall. |
| Chart room | x 4 to 12, z −3 to −8 | The ship hall's lever, x 6. |
| Ship hall | x −12 to 4, z −8 to −16 | The liner. The lighthouse gallery's lever, by the gap. |
| Lighthouse gallery | x 4 to 12, z −8 to −16 | The lamp from a lighthouse. |
| Store | x −12 to −4, z −16 to −21 | **Diving room key**. |
| Diving room | x 4 to 12, z −16 to −21 | **Locked.** Diving suits. **Restroom key**. |
| Restroom | x −4 to 4, z −16 to −21 | **Locked.** The safe zone. |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| ShipLights | Chart room, x 6, and the store, z −18.8 | Ship hall | 15 s |
| LighthouseLights | Ship hall, z −13.6, and the diving room, z −19 | Lighthouse gallery | 15 s |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| ShipWatchman1 | 2.5 | Round the liner. |
| ShipWatchman2 | 2.5 | Sentry at the back of the ship hall, by the restroom door. |
| LighthouseWatchman | 2.2 | Sentry facing the diving room door. |
| Curator | 2.3 | The chart room and the foyer. |

## How to play it

The lever for the lighthouse gallery is in the ship hall, so the hall has to be dark first. Use the lever in the store to darken it again on your way back. There's one in the diving room for the same reason.

## Windows

The ones round the back at x −8 and 8 show the store and the diving room, each with its key. The one in the east wall shows the lighthouse gallery.
