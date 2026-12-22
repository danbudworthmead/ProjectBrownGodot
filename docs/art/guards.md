# Guards: design and animation

The guards are the staff of wherever the level is, drawn in the same faceted, angular style as the player's commuter: one flat Resurrect 64 colour per face, sharp shoulders, six-sided heads with pointed or square jaws. They're built from code by `tools/blender/build_characters.py` (`-- waiter cook security boss foreman builder watchman curator doctor nurse porter`) into `assets/characters/guards/`, and animated from code by `scenes/characters/guard/guard_model.gd`. There are no imported animations.

## The restaurants' guards

Each one has to read from the game camera (about 65° down, 6 m away) by silhouette and colour block, and be told apart from the other and from the mustard commuter at a glance.

| | Waiter | Cook |
| --- | --- | --- |
| Build | Tall, lanky, nose in the air | Big, broad, red-faced |
| From above | Red cap, black shoulders, a chrome tray beside his head | A tall white pleated toque, white shoulders |
| Outfit | Black waistcoat over white shirtsleeves, red bow tie, long white bistro apron, black trousers, pointed shoes | White double-breasted jacket with rolled sleeves, red neckerchief, blue-and-white butcher's apron, checked trousers, clogs |
| Face | Half-shut eyes, high arched brows, long upturned nose, pencil moustache | Glaring eyes under V brows, pink nose, handlebar moustache |
| Prop | Silver tray with a cloche, held high on his left hand | Cleaver in his right hand |

Both are about 1.7 to 1.9 m tall with their hats, so they stand a little over the 1.64 m commuter. Neither changes the guard's 1.6 × 0.6 capsule collider.

## The offices' and building sites' guards

| | Security | Boss | Foreman | Builder |
| --- | --- | --- | --- | --- |
| Build | Square and stern | A paunch, a comb-over | Lean and shouty | Built like a shed |
| From above | Navy peaked cap | Bald patch, pinstripe shoulders | White hard hat, yellow hi-vis | Yellow hard hat, orange hi-vis |
| Outfit | Navy uniform, gold buttons, badge | Pinstripe suit, long red tie | Shirt and tie under a waistcoat | Checked shirt, jeans |
| Prop | Torch in his right hand | Mug of coffee in his left, cigar | Clipboard under his left arm | Lump hammer in his right fist |

They're the same guard underneath: `outfit` only changes the model, its gait (`GuardModel.STYLES`) and its voice and footsteps (`GuardSounds`).

## The museums' and hospitals' guards

| | Watchman | Curator | Doctor | Nurse | Porter |
| --- | --- | --- | --- | --- | --- |
| Build | Old and stooped | Thin and prim | Tidy, in a hurry | Brisk | Big and slow |
| From above | Flat cap, brown greatcoat | Tufts of white hair, plum jacket | Silver hair, white coat | Mint scrubs and cap | Burgundy pillbox cap and shoulders |
| Prop | Lantern in his right hand | Feather duster | Clipboard under the left arm | An enormous syringe | Mop |

The doctor, nurse and porter are blocked out in one colour each, because the player has to match them to the uniforms on the rails (`docs/levels/hospitals.md`). In a dark room every guard has a torch beam on the floor in front of him (`GuardTorch`, `docs/levels/museums.md`).

## Rig

Same layout as the player: separate mesh parts with their origins at the joints. `Body` (hips) is the parent of `Head`, `ArmL` and `ArmR`. `LegL` and `LegR` hang off the root. The waiter's tray and the cook's cleaver are modelled onto their arms, so they move with them.

Two extra root parts are the alert marks, a glowing red **!** and a mustard **?** with a dark backing so they read on the white checks. They pivot at their base above the head. The game scales them in and out and turns them to face the camera.

## Animation

`GuardModel` (the `Model` node in `guard.tscn`) reads the guard's velocity, its facing (the vision cone's direction) and `get_alertness()`, which comes from the AI:

| State | When | What he does |
| --- | --- | --- |
| Patrol | Default | Walks in step with the distance covered. The waiter glides upright with the tray level; the cook stomps and rolls side to side. Standing still, he breathes and glances about. |
| Search | The blackboard has `last_known_player_location` but he can't see the player | Hunched forward, head sweeping side to side, **?** pops up. The cook holds his cleaver at the ready. |
| Chase | `can_see_player` | A startled hop and a **!** on the first frame, then a lean-forward run with pumping arms. The cook raises his cleaver and shakes it. |
| Caught | `has_caught_player` | Lunges with the free arm out (the cook also brings the cleaver up). The model switches to always process, so this plays behind the paused game over screen. |

The body turns to face where he walks, but the head turns towards where the guard is really looking, up to about 70°. Guards face their navigation target rather than their next step, so around corners the head shows the player where the vision cone points.

Each outfit's gait and poses are in `GuardModel.STYLES`.

## Where to look

- `scenes/worlds/gardens/garden_guard_poses.tscn` lines up both guards in every state, on the spot. Shoot it with `-Camera WaiterCamera`, `CookCamera`, `WaiterAngleCamera` or `CookAngleCamera`.
- A guard instance picks its look with its `outfit` export. In the diner, `tools/levels/build_diner_level.gd` sets the Cook's.
- Tests: `test/unit/test_guard_model.gd`.
