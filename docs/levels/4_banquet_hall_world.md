# Level 4: the banquet hall

`scenes/worlds/levels/4_banquet_hall_world.tscn` is built by `tools/levels/build_banquet_hall_level.gd`. A function room in full swing: five staff, and very little tall cover.

## What's new

- **Open space and crossing rounds.** Three waiters work a 24 × 11 m hall at once: one walks the whole room, one circles the dance floor and one runs between the kitchen's two service gaps.
- **Hiding in lanes.** The banquet tables stand in two rows with a 1.2 m lane between them. No waiter's round goes down it, so it's where the player waits. A waiter who spots you there will come in after you.
- **Two cooks** in one long kitchen, and the key is at its far end.

## The objective

1. Cross the hall to one of the kitchen's two **service gaps** (x −9 or x −3).
2. Get along the kitchen to the **key shelf** on its east wall, past both cooks. The key (red circle) matches the restroom door.
3. Back out into the hall and along its back wall to the **restroom** door (x 9).
4. Back across the hall to **Start**.

## Layout

The building is 24 × 18 (x −12 to 12, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Hall | z −3 to −14 | Red carpet. Eight banquet tables in two blocks (x ±4 and ±8, rows at z −6.5 and −10.5). A dance floor in the middle with a centrepiece table, a bar along the east wall and a jukebox. |
| Kitchen | x −12 to 6, z −14 to −21 | Units on the west and back walls, two islands, the **key shelf** on the east wall. Two 2 m service gaps and a pass-through window onto the hall. |
| Restroom | x 6 to 12, z −14 to −21 | **Locked**. Door at x 9 off the hall's back wall. The whole room is the safe zone. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Waiter1 | 2.8 | The whole hall clockwise: down the west side, along the back wall (past both gaps and the restroom door), up the east side and along the front. About 21 s a lap. |
| Waiter2 | 2.8 | Round the dance floor's centrepiece, about 8 s a lap. |
| Waiter3 | 3.0 | The service run: in through the west gap, along the kitchen's front and out through the east gap. About 6 s a lap. |
| Cook1 | 3.0 | Round the west island. |
| Cook2 | 3.2 | Round the east island, past the key shelf. |

## How to play it

Work through the hall from lane to lane between the table rows. Waiter1 is slow but covers everything, so note where he is first. Enter the kitchen through a gap while Waiter3 is out in the hall. Then follow Cook2 round the east island, staying behind him, to reach the key.

## Windows

Two are open: the front one at x -4 shows the hall, and one round the back (x -2) shows the kitchen and the key. Stand at one, on the patch of light, and the camera shows the whole room until you walk away. Guards can't see out. The other windows have curtains or blinds.

## Customers

Thirteen wedding guests at the eight tables. Three chairs are empty. They're scenery, so they don't block, hide or give away the player. See `docs/art/customers.md`.
