# Level 10: executive tower

`scenes/worlds/levels/10_executive_tower_world.tscn` is built by `tools/levels/build_executive_tower_level.gd`. The last of the offices: three keys, six cameras and six guards.

## What's new

- **Three keys,** each at the other end of the building from the last.
- **Six cameras,** five of them on the security desk.

## The objective

1. Take the **server room key** (red circle) from the back of the **archive** (west).
2. Optional: turn off cameras 1 to 5 at the **security desk** in the middle.
3. Take the **suite key** (blue triangle) from the **server room** (east), past its own camera.
4. Take the **restroom key** (green star) from the desk in the **chief executive's suite** (west).
5. Cross the top corridor to the **restroom** door (x 9, z −20), then go back out to **Start**.

## Layout

The building is 28 × 24 (x −14 to 14, z −3 to −27).

| Area | Where | What's there |
| --- | --- | --- |
| Open plan | z −3 to −10 | Cubicles either side of the front desk. |
| Hall | x −6 to −2, z −10 to −16 | The only way to the back. |
| Archive | x −14 to −6, z −10 to −16 | Shelves. **Server room key.** |
| Security room | x −2 to 6, z −10 to −16 | **The switch.** |
| Server room | x 6 to 14, z −10 to −16 | **Locked** (server room key). Racks. **Suite key.** |
| Top corridor | z −16 to −20 | The full width of the building. |
| Chief executive's suite | x −14 to −4, z −20 to −27 | **Locked** (suite key). **Restroom key** on the desk. No guard goes in. |
| Boardroom | x −4 to 4, z −20 to −27 | Glass front. |
| Restroom | x 4 to 14, z −20 to −27 | **Locked** (restroom key). The safe zone. |

## Cameras

| Camera | Where | Watches |
| --- | --- | --- |
| Camera1 | West wall, z −8.8 | The west end of the open plan. |
| Camera2 | East wall, z −8.8 | The east end of the open plan. |
| Camera3 | Hall's east wall | The hall. |
| Camera4 | West end of the top corridor | The west half of it. |
| Camera5 | East end of the top corridor | The east half of it. |
| Camera6 | Server room's east wall | The suite key's corner. Always on. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| WestGuard | 2.6 | Round the west cubicles. |
| EastGuard | 2.6 | Round the east cubicles. |
| HallGuard | 2.8 | Up the hall, into the archive between the shelves and back. The top end of the hall is empty while he's in there. |
| CorridorGuard | 2.8 | The top corridor, end to end. |
| DeskGuard | 2.4 | Round the security room, with his back to the switch half the time. |
| ChiefExecutive | 2.4 | Round the boardroom table. He can see out through the glass. |

## How to play it

It can be done with every camera on, but that means a lot of waiting: the corridor has two beams in it as well as its guard. The security room is on the way from the archive to the server room, so the detour is short. Go in behind the desk guard as he walks away from the door. The suite and the server room are the places to wait.

## Windows

The front one at x −8 shows the open plan. The one round the back at x −8 shows the suite with the last key, and the one on the west side (z −13) shows the archive with the first.
