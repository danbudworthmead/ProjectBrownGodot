# Level 1: the diner

`scenes/worlds/levels/1_diner_world.tscn` is built by `tools/levels/build_diner_level.gd`. It's the level the main menu's Play button starts, and the first level a player meets. There's one clear objective with one detour, a guard on each half of it, and plenty of cover.

## The objective

Get in, use the restroom, get out. But the restroom is locked, and the key is in the kitchen.

1. Sneak in from the sidewalk and get behind the counter.
2. Slip through the kitchen door and take the **restroom key** (a glowing gold key on a red circle fob) from the prep island. The restroom door is painted red with a circle window to match.
3. Get back out to the restroom (the **Goal**), past the waiter.
4. Walk back out to **Start** on the sidewalk to win.

The Goal sitting in the restroom follows `base_world.tscn`, where the Goal sits inside the toilet safe zone. That reads as the original *Drop & Run* premise, but it's an inference, so check it against the real game.

## Layout

The diner is a 16 × 12 building, the same footprint as the tutorial blockout. The camera looks north from the street.

| Area | Where | What's there |
| --- | --- | --- |
| Street | z > −3 | Sidewalk, parking lot with cars, a crossing to the door. The player starts here, inside the outside safe zone. A neon OPEN sign hangs in the curtained window west of the door. |
| Dining room | z −3 to −10 | Checker floor. Four booth sets along the front windows, one against the west wall, and the jukebox. The counter runs east to west in the middle (x −1 to 5) with six stools. Behind it is the staff side, a 1.5 m strip that joins the kitchen door to the restroom corridor. |
| Restroom corridor | x 5 to 8, z −3 to −10 | The open strip east of the counter, leading to the restroom door. |
| Restroom | x 4 to 8, z −10 to −15 | Behind a **locked door**. Toilet (the Goal), sink and mirror. The whole room is a safe zone that guards can't enter. |
| Kitchen | x −8 to 4, z −10 to −15 | Counters and fridge along the west wall, a cook line on the back wall, and the prep island (x −4 to −2) with **the key** on it. It joins the staff side through a door and a pass-through window. |

## Guards and what they teach

- **Waiter** (speed 2.5) walks the aisle between the booths and the stools, from the west end to the east end. He then turns up the restroom corridor to the restroom door and comes back. One lap takes about 12 s, and he spends about 4 s of it walking west with his back to the corridor: that's your window to reach the restroom. The counter hides the staff side from him.
- **Cook** (speed 3.0) guards the key. One lap takes about 10 s:
  1. He walks the kitchen east along the cook line.
  2. He steps out of the kitchen door and walks east behind the counter towards the register, with his back to the door. That's the moment to slip into the kitchen.
  3. He comes back in and walks west past the prep island. Hide in the narrow gap behind the island, which blocks his view of your feet.
  4. He grabs the key while he's at the east end, then leaves while he's walking west.

  You can watch him through the pass-through window before committing.

Safe zones teach themselves. The sidewalk and doorway are safe, the restroom is safe, and guards stop at both.

## How the lock works

- **The door:** `door.gd` has a `locked` export and an `unlock()` method. A locked door keeps its panel shut and fills the doorway with an invisible box on the Environment layer.
- **Why the box is needed:** the player's mask doesn't include the door layers. Doors only swing out of the way of characters and never block them, so a shut panel alone wouldn't stop anyone.
- **The key:** `scenes/interactables/key_pickup.tscn` (`KeyPickup`) is an Area3D on the Interactable layer that watches the Player layer. It unlocks its `door` when the player walks into it, emits `picked_up`, and frees itself. The model spins and bobs, and its fob and light take the colour and shape of its door's lock mark (the red circle here), so it reads from the game camera and shows which door it opens.

## Things to know

- **What comes next:** winning moves on to level 2, the truck stop (`docs/levels/2_truck_stop_world.md`). Levels 2 to 5 get harder in turn.
- **Being caught ends the game.** A guard who spots the player chases him, and catching him opens the game over screen. The tuning above assumes being seen should mean failing.
- **Navigation links:** the kitchen door has a `NavigationLink3D`, because the closed door cuts the navmesh. Its ends stay within 0.6 m of the door, or a guard who is chasing someone gets stuck in the doorway. The restroom door has no link on purpose: guards never need to go in.
- **Doors hide you:** a shut door blocks guards' line of sight, so the kitchen and restroom doors hide whoever is behind them. The front door is glass and doesn't.
- **Navmesh:** baked by the script, with an agent radius of 0.3 (the guards' own width, and the player's) and a 0.1 cell size, so guards can follow the player into any gap he fits in. A wider radius leaves dead spots beside the booths where a guard sees the player but can't get to him. `test_guard_reach.gd` looks for those.
- **Tests:**
  - `test/scenes/test_diner_level.gd` checks the Goal and safe zone placement, that every waypoint is on the navmesh, and that the door starts locked and is tied to the key.
  - It also walks two scripted routes with the guards parked. One goes straight to the restroom and must be stopped by the lock; the other fetches the key first and must win.
  - `test/unit/test_door_lock.gd` covers the lock and the pickup on their own.

## Windows

Two are open: the one by the front door (x 2) shows the dining room, and one round the back (x 0) shows the kitchen and the key. Stand at one, on the patch of light, and the camera shows the whole room until you walk away. Guards can't see out. The other windows have curtains or blinds.

## Customers

Seven, in three of the front booths and at the counter. The waiter serves them as he passes. The east booth and the west wall's are empty. They're scenery, so they don't block, hide or give away the player. See `docs/art/customers.md`.

## Ideas for later

- A fail state, a goal marker, or a sign on the restroom door saying the key is in the kitchen, so a first-time player knows where to go.
- A visible vision cone. Guards already show a "!" when they spot you and a "?" while they search (see `docs/art/guards.md`).
- A sound or a moment of feedback when the key is picked up and when the door unlocks.
- Bloom in the world `Environment`, so the neon and the key actually glow.
