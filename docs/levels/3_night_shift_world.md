# Level 3: night shift

`scenes/worlds/levels/3_night_shift_world.tscn` is built by `tools/levels/build_night_shift_level.gd`. It adds a second key and a guard who walks a corridor.

## What's new

- **Two keys in a chain.** The staff room holds the storeroom key, and the storeroom holds the restroom key, so the player crosses the back of house three times.
- **A corridor guard.** Every back room opens off one corridor, and the manager walks it end to end. You have to cross it, and duck through its doors, while he walks away.
- **Two cooks** share the kitchen and the staff room.

## The objective

1. Get into the **staff room**, either up the corridor or round through the kitchen and the gap between the two rooms. Take the **storeroom key** (red circle) from the units on the back wall.
2. Cross the corridor into the **storeroom** (east side, z −11) and take the **restroom key** (blue triangle) from the shelves on its east wall.
3. Cross to the **restroom** door (east side, z −15).
4. Go back down the corridor and out to **Start**.

## Layout

The building is 20 × 16 (x −10 to 10, z −3 to −19).

| Area | Where | What's there |
| --- | --- | --- |
| Dining room | z −3 to −8 | Four booths along the front, a jukebox. The corridor opens off its back wall (x −2 to 2), and a kitchen door is beside it at x −3. |
| Corridor | x −2 to 2, z −8 to −19 | 4 m wide. Doors at z −11 and z −15 on both sides. Every door is solid, so each one hides you. |
| Kitchen | x −10 to −2, z −8 to −14 | Units on the west wall, a prep island, a pass-through window onto the dining room, a door onto the corridor (z −11) and a 2 m gap north into the staff room. |
| Staff room | x −10 to −2, z −14 to −19 | Booth, fridge and units. **Storeroom key** on the units by the door. |
| Storeroom | x 2 to 10, z −8 to −14 | **Locked** (storeroom key). A shelving island and shelves on the east wall with the **restroom key**. No guard goes in. |
| Restroom | x 2 to 10, z −14 to −19 | **Locked** (restroom key). The whole room is the safe zone. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Waiter | 2.6 | The dining room aisle, end to end, past the corridor's mouth. |
| Manager | 3.0 | The corridor from z −18 out into the dining room (z −6.6) and back, 4 s each way. He turns at least 3 m past the doors, so you can slip through one behind him. |
| Cook | 3.0 | Round the kitchen island. |
| BreakCook | 2.8 | From the key shelf in the staff room through the gap, down the west side of the kitchen and back. The staff room is empty while he's gone. |

## How to play it

The storeroom is the safe spot: once you have its key, nobody comes in. The two corridor crossings are the hard part. From the kitchen's side door (z −11) the storeroom door is straight across, 4 m away. Cross behind the manager, while he walks north or once he's on his way out to the dining room. Take the first key while the second cook is down in the kitchen. To reach the restroom, wait in the storeroom until he passes its door heading north, then run the 4 m up to the restroom door at z −15 before he turns at z −18.

## Windows

Three are open: the front one at x -4 shows the dining room, and two round the back show the staff room with the storeroom key (x -6) and the corridor (x 0), so you can time the manager. Nothing shows the storeroom. Stand at one, on the patch of light, and the camera shows the whole room until you walk away. Guards can't see out. The other windows have curtains or blinds.

## Customers

Only three people are still up, one to a booth. They're scenery, so they don't block, hide or give away the player. See `docs/art/customers.md`.
