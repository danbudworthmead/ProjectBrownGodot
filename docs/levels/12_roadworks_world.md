# Level 12: roadworks

`scenes/worlds/levels/12_roadworks_world.tscn` is built by `tools/levels/build_roadworks_level.gd`. Two trenches either side of a guarded causeway, and a change of platforms.

## What's new

- **Changing platforms.** Two meet in the middle of the west trench, side by side, then part again.
- **Two keys** in a chain.

## The objective

1. From the causeway, ride **PlatformA** out, step across to **PlatformB** when they meet, and take the **store key** (red circle) from the west end of the trench.
2. Take the **restroom key** (blue triangle) from the workbench in the **store** (x −7, z −18).
3. Cross to the **washroom** door (x 7, z −18), then go back out to **Start**.

## Layout

The building is 24 × 20 (x −12 to 12, z −3 to −23).

| Area | Where | What's there |
| --- | --- | --- |
| Front road | z −3 to −8 | Barriers and blocks. |
| West trench | x −10 to −2, z −8 to −14 | Cement. **Store key** on the ledge at its west end, which only the platforms reach. |
| Causeway | x −2 to 3, z −8 to −14 | The way through on foot. |
| East trench | x 3 to 12, z −8 to −14 | Cement, with a platform across. |
| Top road | z −14 to −18 | The doors to both back rooms. |
| Store | x −12 to −4, z −18 to −23 | **Locked** (store key). **Restroom key.** No guard goes in. |
| Washroom | x 4 to 12, z −18 to −23 | **Locked** (restroom key). The safe zone. |

## What moves

| Name | Route |
| --- | --- |
| PlatformA | The east half of the west trench. |
| PlatformB | The west half, in step with A, so they're both in the middle together. |
| PlatformC | x 7, over the east trench. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Foreman | 2.7 | The front road, end to end. |
| CausewayBuilder | 2.4 | Up and down the causeway. |
| RoadBuilder | 2.5 | The top road, end to end. |
| Lad | 2.6 | Round the stacks between the two back rooms. |

## How to play it

The ledge with the first key is safe, so you can wait there and watch. PlatformC, over the east trench, is a second way between the two roads when the causeway is busy. It comes out near the washroom.

## Windows

The front one at x 6 shows the front road. Two round the back show the store with the second key (x −8) and the stacks (x 0).
