# Level 19: dinosaur hall

`scenes/worlds/levels/19_dinosaur_hall_world.tscn` is built by `tools/levels/build_dinosaur_hall_level.gd`. One enormous room with three watchmen in it, and only its skeletons to hide behind.

## The objective

1. Darken the **great hall** from the shop and cross it to the store for the **ice age key**.
2. Darken the **fossils** from the office and go through them to the **ice age** room (door at x 13, z −18) for the **restroom key**.
3. Cross the great hall again to the **restroom** door (x 1, z −18).
4. Go back out to **Start**.

## Layout

The building is 32 × 20 (x −16 to 16, z −3 to −23).

| Area | Where | What's there |
| --- | --- | --- |
| Shop | x −16 to −8, z −3 to −8 | The great hall's lever, x −10. |
| Foyer | x −8 to 8, z −3 to −8 | Two gaps into the great hall. |
| Office | x 8 to 16, z −3 to −8 | The curator's. The fossils' lever, x 10. |
| Great hall | x −16 to 8, z −8 to −18 | A diplodocus and a T. rex. |
| Fossils | x 8 to 16, z −8 to −18 | A gap from the great hall. |
| Store | x −16 to −4, z −18 to −23 | **Ice age key**. |
| Ice age | x 4 to 16, z −18 to −23 | **Locked. Restroom key**. |
| Restroom | x −4 to 4, z −18 to −23 | **Locked.** The safe zone. |

## Levers

| Lever | Where | Lights | Dark for |
| --- | --- | --- | --- |
| HallLights | Shop, x −10, and the store, x −8 | Great hall | 17 s |
| FossilLights | Office, x 10, and the ice age room, x 10 | Fossils | 16 s |

## Guards

| Guard | Speed | Route |
| --- | --- | --- |
| HallWatchman1 | 2.6 | Round the great hall. |
| HallWatchman2 | 2.6 | Sentry between the store and the restroom. |
| HallWatchman3 | 2.2 | Up and down between the skeletons. |
| FossilWatchman | 2.3 | Sentry facing the ice age door. |
| Curator | 2.3 | From his office to the foyer and back. |

## How to play it

Three torches in one dark room is still a lot of light, so watch where they're pointing. Get out of the shop as soon as you've pulled the lever: that's where one of them is coming.

## Windows

The ones round the back at x −10 and 10 show the store and the ice age room, each with its key. The one in the west wall shows the great hall.
