# Level 24: A&E

`scenes/worlds/levels/24_accident_emergency_world.tscn` is built by `tools/levels/build_accident_emergency_level.gd`. The first hospital with security, who aren't fooled by anything, and a porter there's no jacket for.

## The objective

1. Put on **scrubs** in the staff room.
2. Cross the ward to the **pharmacy** (door at x 11, z −16) for the **theatre key**.
3. Change into a **white coat** at the end of the ward.
4. Cross resus to the **theatre** (door at x −11, z −16) for the **restroom key**.
5. Go to the **restroom** door (x −3, z −16).
6. Go back out to **Start**.

## Layout

The building is 32 × 18 (x −16 to 16, z −3 to −21).

| Area | Where | What's there |
| --- | --- | --- |
| Waiting room | x −8 to 8, z −3 to −8 | Security walk up and down it. |
| Staff room | x 8 to 16, z −3 to −8 | The scrubs. |
| Ambulance bay | x −16 to −8, z −3 to −8 | Where the porter starts. |
| Ward | x 0 to 16, z −8 to −16 | Nurses. The coats, by the gap to resus. |
| Resus | x −16 to 0, z −8 to −16 | Doctors. |
| Pharmacy | x 4 to 16, z −16 to −21 | **Theatre key**. |
| Theatre | x −16 to −4, z −16 to −21 | **Locked. Restroom key**. |
| Restroom | x −4 to 4, z −16 to −21 | **Locked.** The safe zone. |

## Rails

| Rail | Where |
| --- | --- |
| Scrubs | Staff room, x 16, z −6 |
| Coats | Ward, x 0, z −14 |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Security | 2.4 | The waiting room. |
| Doctor1 | 2.4 | Along resus and down to the waiting room. |
| Doctor2 | 2.4 | Sentry facing the theatre door. |
| Nurse1 | 2.3 | Along the ward. |
| Nurse2 | 2.3 | Sentry facing the pharmacy door. |
| Porter | 2.1 | From the ambulance bay, along resus and into the ward. |

## How to play it

The porter crosses both rooms and nothing here fools him, so keep the beds' screens between you.

## Windows

The ones round the back at x −10 and 10 show the theatre and the pharmacy, each with its key. The one in the east wall shows the ward.
