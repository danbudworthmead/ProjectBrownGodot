# Level 11: building plot

`scenes/worlds/levels/11_building_plot_world.tscn` is built by `tools/levels/build_building_plot_level.gd`. It's the first building site, and the first level with moving platforms.

## What's new

- **A trench of wet cement** right across the building. Fall in and you climb out where you last stood on solid ground.
- **Two platforms** hanging from cranes, the only ways over. One leaves as the other arrives.

## The objective

1. Ride a platform over the trench.
2. Take the **restroom key** from the workbench on the west wall (z −16).
3. Cross to the **washroom** door (x 4, z −17).
4. Ride back, and go out to **Start**.

## Layout

The building is 20 × 16 (x −10 to 10, z −3 to −19).

| Area | Where | What's there |
| --- | --- | --- |
| Front yard | z −3 to −7 | Block stacks and a mixer to hide behind while you wait. |
| Trench | z −7 to −13 | 6 m of cement, wall to wall. |
| Footings | z −13 to −19 | Stacks of blocks. **Restroom key** on the workbench. |
| Washroom | x 4 to 10, z −14 to −19 | **Locked.** Portaloos. The safe zone. |

## What moves

| Name | Route |
| --- | --- |
| PlatformWest | x −6, over the trench and back. |
| PlatformEast | x 6, the same, half a trip behind. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Foreman | 2.6 | The front yard, end to end. |
| Builder | 2.3 | Round the stacks at the back. |

## How to play it

The foreman takes 6 to 7 s to walk each way, and a platform comes to each side every 8 s or so. Wait behind the blocks until he has passed, then get on. Guards can see you on a platform, so look at who's on the far side before you go. They can't follow you over.

## Windows

The front one at x −6 shows the front yard and the one round the back at x −6 shows the footings with the key.
