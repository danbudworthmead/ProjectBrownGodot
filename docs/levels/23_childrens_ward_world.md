# Level 23: children's ward

`scenes/worlds/levels/23_childrens_ward_world.tscn` is built by `tools/levels/build_childrens_ward_level.gd`. The nurses have the ward and the porters have the corridor, and there's a key at the end of each.

## The objective

1. Put on a **porter's jacket** in the cloakroom.
2. Walk up the porters' corridor and change into **scrubs**.
3. Cross the ward to the **laundry** (door at x −9, z −16) for the **playroom key**.
4. Change back into a jacket for the corridor and the **playroom** (door at x 11, z −16). Take the **restroom key**.
5. Change into scrubs again and cross the ward to the **restroom** door (x 1, z −16).
6. Go back out to **Start**.

## Layout

The building is 24 × 18 (x −12 to 12, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Reception | x −12 to 4, z −3 to −8 | Two gaps into the ward. |
| Cloakroom | x 4 to 12, z −3 to −8 | The jackets. |
| Ward | x −12 to 4, z −8 to −16 | Beds and screens. |
| Porters' corridor | x 4 to 12, z −8 to −16 | The scrubs. A gap to the ward at z −9. |
| Laundry | x −12 to −4, z −16 to −21 | **Playroom key**. |
| Playroom | x 4 to 12, z −16 to −21 | **Locked. Restroom key**. |
| Restroom | x −4 to 4, z −16 to −21 | **Locked.** The safe zone. |

## Rails

| Rail | Where |
| --- | --- |
| CloakroomJackets | Cloakroom, x 12, z −5.6 |
| CorridorScrubs | Porters' corridor, x 4, z −11.3 |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| WardNurse1 | 2.4 | Sentry facing the laundry door. |
| WardNurse2 | 2.4 | Sentry facing the restroom door. |
| ReceptionNurse | 2.1 | Reception. |
| Porter1 | 2.2 | Round the corridor. |
| Porter2 | 2.2 | Sentry facing the playroom door. |

## How to play it

You change four times. Don't change at the scrubs rail while Porter1 is looking: he'll have seen who it was.

## Windows

The ones round the back at x −8 and 8 show the laundry and the playroom, each with its key. The one in the east wall shows the porters' corridor.
