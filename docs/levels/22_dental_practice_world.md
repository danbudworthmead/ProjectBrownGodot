# Level 22: dental practice

`scenes/worlds/levels/22_dental_practice_world.tscn` is built by `tools/levels/build_dental_practice_level.gd`. Two uniforms: the nurses are on the way to the coats, and the coats are the way past the dentists.

## The objective

1. Put on **scrubs** in the staff room.
2. Walk through **sterilising** and change into a **white coat**.
3. Take the **restroom key** from the surgery.
4. Cross the surgery to the **restroom** door (x 4, z −13).
5. Go back out to **Start**.

## Layout

The building is 24 × 14 (x −12 to 12, z −3 to −17).

| Area | Where | What's there |
| --- | --- | --- |
| Waiting room | x −4 to 4, z −3 to −10 | A gap up to the surgery. |
| Staff room | x 4 to 12, z −3 to −10 | The scrubs, x 9. |
| Sterilising | x −12 to −4, z −3 to −10 | The coats, x −7. |
| Surgery | x −12 to 4, z −10 to −17 | Dentists' chairs. **Restroom key**. |
| Restroom | x 4 to 12, z −10 to −17 | **Locked.** The safe zone. |

## Rails

| Rail | Where |
| --- | --- |
| Scrubs | Staff room, x 9, z −10 |
| Coats | Sterilising, x −7, z −10 |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| Dentist1 | 2.4 | Round the surgery. |
| Dentist2 | 2.4 | Sentry in the surgery. |
| Dentist3 | 2.1 | The waiting room and the staff room. |
| Nurse1 | 2.1 | Round sterilising. |
| Nurse2 | 2.1 | Sentry in sterilising. |

## How to play it

Dentist3 is the only one you have to dodge out of uniform. Get into the staff room behind him. A quick player can slip past the nurses to the coats without the scrubs.

## Windows

The front one at x −8 and the one in the west wall show sterilising and its coats. The one round the back at x 0 shows the surgery.
