# Level 15: high rise

`scenes/worlds/levels/15_high_rise_world.tscn` is built by `tools/levels/build_high_rise_level.gd`. The last level. It has everything from the sites at once, and two of the offices' cameras.

## What's new

- **A room with no door.** The lift shaft has the first key in it, and the only way in is over the wall.
- **Three keys, six guards and two cameras.** There's no desk to turn the cameras off.

## The objective

1. Get to the landing (z −16 to −20), by the causeway or over the west trench. Ride **LiftLanding** up, cross the scaffold, and ride **LiftShaft** down. Take the **store key** (red circle) from the tool chest.
2. Come back the same way. In the **store** (x 5, z −16), ride the platform over to the workbench for the **office key** (blue triangle).
3. Take the **restroom key** (green star) from the desk in the **site office** (x 1, z −20).
4. Cross the landing behind the panel to the **washroom** door (x 9, z −20), then go back out to **Start**.

## Layout

The building is 28 × 26 (x −14 to 14, z −3 to −29).

| Area | Where | What's there |
| --- | --- | --- |
| Ground floor | z −3 to −10 | A panel crosses it. |
| West trench | x −14 to −4, z −10 to −16 | Cement, with two platforms. |
| Causeway | x −4 to 4, z −10 to −16 | Camera1 watches it. |
| Store | x 4 to 14, z −10 to −16 | **Locked** (store key). Cement between the door and the **office key**. |
| Landing | z −16 to −20 | A panel goes along it. Camera2 watches the east end. |
| Lift shaft | x −14 to −4, z −20 to −29 | No door. **Store key.** No guard can get in. |
| Site office | x −4 to 4, z −20 to −29 | **Locked** (office key). **Restroom key** on the desk. |
| Washroom | x 4 to 14, z −20 to −29 | **Locked** (restroom key). The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | The store's west wall | The causeway. |
| Camera2 | East end of the landing | The way to the washroom door. |

## What moves

| Name | Route |
| --- | --- |
| PlatformWest, PlatformEast | Over the west trench, half a trip apart. |
| PlatformStore | Over the store's pit. |
| LiftLanding, LiftShaft | The two ends of the scaffold over the wall. |
| PanelFront | Across the ground floor. |
| PanelLanding | Along the landing, x 1.4 to 9.6. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Foreman | 2.8 | The front of the ground floor, the west half. |
| Security | 2.6 | The same, the east half. |
| Mate | 2.5 | The back of the ground floor, end to end. |
| CausewayBuilder | 2.5 | Round the causeway. |
| LandingBuilder | 2.5 | From the west end of the landing to the store's door and back. |
| SiteManager | 2.4 | Round the east side of the landing. |

## How to play it

Getting on the landing lift unseen is the hardest moment. Wait behind the block stacks beside it until the builder heads east. The shaft, the store and the office are all safe to wait in. For the last stretch, walk with the landing's panel: it goes most of the way to the washroom door.

## Windows

The front one at x −8 shows the ground floor. The one round the back at x −8 shows the lift shaft with the first key, and the one on the east side (z −13) shows the store with the second.
