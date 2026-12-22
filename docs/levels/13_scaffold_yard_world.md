# Level 13: scaffold yard

`scenes/worlds/levels/13_scaffold_yard_world.tscn` is built by `tools/levels/build_scaffold_yard_level.gd`. It adds lifts and scaffolding: a way over the guards' heads.

## What's new

- **Scaffolding,** 2.3 m up, over the wall between the two yards. Guards don't look up.
- **Lifts** at the ends of it. You can be seen on one until it's nearly at the top.
- The boards fade when you're underneath, so you can still see yourself.

## The objective

1. Ride **LiftWest** up and take the **cabin key** (red circle) from the north end of the west scaffold.
2. Come down on **LiftMiddle** and take the **restroom key** (blue triangle) from the workbench in the **cabin** (x −7, z −16).
3. Cross the back yard to the **washroom** door (x 7, z −16).
4. Go back through the yard door (x 9, z −10), or over the east scaffold, to **Start**.

## Layout

The building is 24 × 18 (x −12 to 12, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Front yard | z −3 to −10 | LiftWest at x −9, LiftEast at x 3. |
| Back yard | z −10 to −16 | LiftMiddle at x −1, LiftBack at x 3. |
| West scaffold | x −9, z −7 to −15, and x −9 to −3 at z −13 | **Cabin key** at its north end. |
| East scaffold | x 3, z −7 to −11 | Between LiftEast and LiftBack. |
| Cabin | x −12 to −4, z −16 to −21 | **Locked** (cabin key). **Restroom key.** No guard goes in. |
| Washroom | x 4 to 12, z −16 to −21 | **Locked** (restroom key). The safe zone. |

## What moves

| Name | Route |
| --- | --- |
| LiftWest, LiftMiddle | The two ends of the west scaffold. |
| LiftEast, LiftBack | The two ends of the east scaffold. |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Foreman | 2.7 | Round the middle of the front yard. |
| Mate | 2.5 | The east side, through the yard door and back. |
| Builder | 2.5 | Round the back yard. |
| Lad | 2.4 | Round the stacks between the two back rooms. |

## How to play it

Up on the boards you're safe, so take your time and watch the back yard before you come down. The lifts are the risky part. Get on just after a guard has walked past.

## Windows

The front one at x −6 shows the front yard. Two round the back show the cabin with the second key (x −8) and the stacks (x 0).
