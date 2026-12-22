# Level 2: the truck stop

`scenes/worlds/levels/2_truck_stop_world.tscn` is built by `tools/levels/build_truck_stop_level.gd`. Winning the diner leads here. It's the diner's idea with one more guard: same objective (fetch the key, use the restroom, leave), but the dining room has two waiters and the key is in a room the cook walks through.

## What's new

- **Two waiters in one room.** Their rounds cross, so the player has to read both before moving.
- **The key is in a room with a guard's route through it.** The cook doesn't stay in the kitchen: his loop goes through the manager's office, right up to the key.

## The objective

1. Get behind the counter and through the **office door** (solid, so it hides you).
2. Take the **restroom key** (red circle, matching the restroom door) from the filing cabinets on the office's east wall. The cook doesn't go into the narrow gap between the desk and the cabinets on his round, but he will if he sees you there.
3. Get out and cross to the **restroom** in the north-east corner. Its door is locked until you have the key.
4. Walk back out to **Start**.

## Layout

The building is 20 × 14 (x −10 to 10, z −3 to −17).

| Area | Where | What's there |
| --- | --- | --- |
| Dining room | z −3 to −10 | Checker floor. Four booths along the front, a five-module counter (x 1.5 to 6.5) with stools, a jukebox. |
| Kitchen | x −10 to −2, z −10 to −17 | Units and fridge on the west wall, a cook line on the back wall, a prep island. Opens onto the dining room through a 2 m gap and a pass-through window, and into the office through a 2 m gap. |
| Office | x −2 to 4, z −10 to −17 | Desk, filing cabinets with **the key**. Door at x 1 onto the dining room, at the west end of the counter. |
| Restroom | x 4 to 10, z −10 to −17 | Locked door at x 7. The whole room is the safe zone, and the Goal is by the toilet. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| WaiterA | 2.5 | The aisle between the booths and the stools, then up the east side to the restroom door and back. Same as the diner's waiter. |
| WaiterB | 2.5 | Paces the back of the dining room from the west wall to the office door. With his back to the office door on the walk west, about 3.6 s. |
| Cook | 3.0 | Round the kitchen island, through the gap into the office, down the west side of the desk, along the back to the key corner, and back. About 10 s a lap, half of it in the office. |

## How to play it

Wait in the doorway for WaiterB to start walking west, then go along the staff side behind the counter to the office door. Inside, wait until the cook has turned back from the key corner, run down the gap beside the desk, grab the key and get out. Watch WaiterA's back for the run to the restroom.

## Windows

Three are open: the front one at x 4 shows the dining room, one round the back (x 0) the office and the restroom key, and one on the west side (z -13) the kitchen. Stand at one, on the patch of light, and the camera shows the whole room until you walk away. Guards can't see out. The other windows have curtains or blinds.

## Customers

Eight: truckers on their break and people passing through, in the booths and at the counter. Both waiters serve them as they pass. They're scenery, so they don't block, hide or give away the player. See `docs/art/customers.md`.
