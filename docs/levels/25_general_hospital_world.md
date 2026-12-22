# Level 25: general hospital

`scenes/worlds/levels/25_general_hospital_world.tscn` is built by `tools/levels/build_general_hospital_level.gd`. The last level: three uniforms, three keys, and one light switch for the two men no uniform will fool.

## What's new

- **Light switches in a hospital.** The one in the office works like the museums' (`museums.md`).

## The objective

1. Put on a **porter's jacket** and cross the porters' hall to the **laundry** (door at x −13, z −18) for the **office key**.
2. Go to the **office** (door at x 8, z −7), change into a **white coat** and pull the **lever** for the X-ray room.
3. Cross the X-ray room in the dark. Take the **theatre key** from its middle.
4. Take the **restroom key** from the **theatre** (door at x 13, z −18), among the surgeons.
5. Change into **scrubs** in the X-ray room and cross the ward to the **restroom** door (x 1, z −18).
6. Go back out to **Start**.

## Layout

The building is 32 × 22 (x −16 to 16, z −3 to −25).

| Area | Where | What's there |
| --- | --- | --- |
| Reception | x −8 to 8, z −3 to −10 | Security. Two gaps into the ward. |
| Cloakroom | x −16 to −8, z −3 to −10 | The jackets. |
| Office | x 8 to 16, z −3 to −10 | **Locked.** The coats and the lever. |
| Porters' hall | x −16 to −8, z −10 to −18 | A rail of scrubs. A gap to the ward. |
| Ward | x −8 to 8, z −10 to −18 | Nurses. |
| X-ray | x 8 to 16, z −10 to −18 | Security. **Theatre key**. A rail of scrubs. A gap to the ward. |
| Laundry | x −16 to −4, z −18 to −25 | **Office key**. |
| Theatre | x 4 to 16, z −18 to −25 | **Locked.** Surgeons. **Restroom key**. |
| Restroom | x −4 to 4, z −18 to −25 | **Locked.** The safe zone. |

## Rails

| Rail | Where |
| --- | --- |
| Jackets | Cloakroom, x −16, z −7 |
| CorridorScrubs | Porters' hall, x −8, z −15.6 |
| Coats | Office, x 16, z −8 |
| XRayScrubs | X-ray, x 8, z −15.6 |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| XRayLights | Office, x 10.4, and the theatre, x 9 | X-ray | 18 s |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| ReceptionSecurity | 2.4 | Reception. |
| Porter1 | 2.3 | Round the porters' hall. |
| Porter2 | 2.3 | Sentry facing the laundry door. |
| Nurse1 | 2.4 | Along the ward. |
| Nurse2 | 2.4 | Sentry facing the restroom door. |
| XRaySecurity1 | 2.3 | Round the X-ray room. |
| XRaySecurity2 | 2.3 | Sentry facing the theatre door. |
| Surgeon1 | 2.2 | Round the theatre. |
| Surgeon2 | 2.2 | Round it the other way. |

## How to play it

The coat is for the surgeons and the dark is for security, so you need both before you go through the X-ray room. Pull the lever in the theatre for the way back.

## Windows

The ones round the back at x −10 and 10 show the laundry and the theatre, each with its key. The one in the west wall shows the porters' hall.
