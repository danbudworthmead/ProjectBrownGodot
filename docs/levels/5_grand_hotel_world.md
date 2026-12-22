# Level 5: the grand hotel

`scenes/worlds/levels/5_grand_hotel_world.tscn` is built by `tools/levels/build_grand_hotel_level.gd`. It's the last of the restaurants: winning it leads to the first of the offices. Seven staff, three keys in a chain, and the longest route.

## What's new

- **Three keys, each across the building from the door it opens.** The player zig-zags east, west, then east again, and every trip crosses the hallway.
- **A fast guard on the main artery.** The porter walks the 28 m hallway end to end at 3.5, faster than anyone so far.
- **A guard inside a locked room.** The manager paces his office, and his key is on the desk beside his route.

## The objective

1. Take the **office key** (red circle) from the far end of the reception desk, from the customer side.
2. Cross the hallway into the **office** (x 7), and take the **pantry key** (blue triangle) from the desk while the manager is at the far end.
3. Cross the hallway again into the **kitchen** (gap at x −7), and get into the **pantry** in its back-west corner. Take the **restroom key** (green star).
4. Cross the whole hallway to the **restroom** (x 11).
5. Back across the hallway and the lobby to **Start**.

## Layout

The building is 28 × 22 (x −14 to 14, z −3 to −25).

| Area | Where | What's there |
| --- | --- | --- |
| Lobby | z −3 to −10 | Marble checker. A lounge of two booths on the west side, the reception desk on the east side with **the office key** on its east end. Opens onto the hallway in the middle (x −2 to 2). |
| Hallway | z −10 to −14 | Red carpet, the full width of the building. Every back room opens off it. |
| Kitchen | x −14 to −4, z −14 to −25 | Units on the west and back walls and a prep island. A 2 m gap onto the hallway (x −7) and another into the restaurant (z −19). |
| Pantry | x −14 to −10, z −20 to −25 | **Locked** (pantry key). Shelves with **the restroom key**, and a fridge. No guard goes in. |
| Restaurant | x −4 to 6, z −14 to −25 | Four tables. Opens onto the hallway (x −2 to 2). The player doesn't need to go in, but its waiter can see out. |
| Office | x 6 to 10, z −14 to −25 | **Locked** (office key). The manager's desk with **the pantry key**. |
| Restroom | x 10 to 14, z −14 to −25 | **Locked** (restroom key). The whole room is the safe zone. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Receptionist | 2.5 | Paces behind the reception desk. |
| Bellhop | 3.2 | Round the lounge on the lobby's west side. |
| Porter | 3.5 | The hallway end to end, about 7.5 s each way. |
| RestaurantWaiter | 3.0 | Round the restaurant's tables, along the front where it opens onto the hallway. |
| Cook1 | 3.2 | Round the kitchen island, past the pantry door. |
| Cook2 | 3.2 | The back of the kitchen, then out through the gap into the restaurant. |
| Manager | 2.5 | The length of his office (z −15.4 to −23.8), past the desk. |

## How to play it

Each hallway crossing is short (4 m), but the porter is fast, so cross just after he passes heading the other way. In the office, wait by the door until the manager is walking away north, then take the key from the desk's west side and leave before he turns. The pantry is the one safe room. Wait in it for Cook1 to pass before you come out.

## Windows

Three are open: the front one at x 4 shows the lobby, one on the west side (z -17) the kitchen and pantry, and one round the back (x 8) the office and the pantry key. Stand at one, on the patch of light, and the camera shows the whole room until you walk away. Guards can't see out. The other windows have curtains or blinds.

## Customers

Three guests in the lounge, served by the bellhop, and six in the restaurant. They're scenery, so they don't block, hide or give away the player. See `docs/art/customers.md`.
