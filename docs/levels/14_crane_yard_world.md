# Level 14: crane yard

`scenes/worlds/levels/14_crane_yard_world.tscn` is built by `tools/levels/build_crane_yard_level.gd`. Cranes swing wall panels through the yard, and you walk along behind them.

## What's new

- **Moving cover.** A panel is 4 m long and hides you from whoever is on its other side. Nobody can walk through one, and it stops if you're in its way.
- **An island** in the middle of the cement, with the first key on it.

## The objective

1. Ride **PlatformWest** or **PlatformEast** to the island and take the **store key** (red circle).
2. Take the **restroom key** (blue triangle) from the workbench in the **store** (x −9, z −20).
3. Cross to the **washroom** door (x 9, z −20), then go back out to **Start**.

## Layout

The building is 28 × 22 (x −14 to 14, z −3 to −25).

| Area | Where | What's there |
| --- | --- | --- |
| Front yard | z −3 to −9 | A panel crosses it between the two guards. |
| Foundations | x −7 to 7, z −9 to −17 | Cement round the island. **Store key** on the drum. |
| West road, east road | x −14 to −7 and 7 to 14 | A panel goes up and down each. |
| Back road | z −17 to −20 | The doors to both back rooms. |
| Store | x −14 to −4, z −20 to −25 | **Locked** (store key). **Restroom key.** No guard goes in. |
| Washroom | x 4 to 14, z −20 to −25 | **Locked** (restroom key). The safe zone. |

## What moves

| Name | Route |
| --- | --- |
| PlatformWest, PlatformEast | Between the island and each road. |
| PanelFront | Across the front yard, z −6.2. |
| PanelWest, PanelEast | Up and down the side roads, x −10.6 and 10.6. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Foreman | 2.7 | The front of the front yard, end to end. |
| Mate | 2.5 | The back of it, the other way. |
| WestBuilder | 2.5 | Round the west road, on both sides of its panel. |
| EastBuilder | 2.5 | Round the east road, the same. |
| BackBuilder | 2.4 | The back road and the stacks. |

## How to play it

Walk with a panel, not to it, and keep it between you and the nearer guard. Guards can see you on the island but can't get to you, so don't linger: they'll be waiting on the bank.

## Windows

The front one at x −8 shows the front yard. Two round the back show the store with the second key (x −10) and the stacks (x 0).
