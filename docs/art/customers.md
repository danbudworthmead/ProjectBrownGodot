# Customers

People eating in the restaurants of levels 1 to 5. They follow the look of `diner_props.md` and `guards.md`: low-poly, one flat Resurrect 64 colour per face, sharp shoulders, told apart from above by hat or hair and the colour of the top.

## The cast

| Look | From above |
| --- | --- |
| Trucker | Blue cap with a white front, denim jacket, beard |
| Granny | Silver bun, lilac cardigan, pearls, gold glasses |
| Salesman | Teal suit and hat, orange tie |
| Teen | Blond ponytail with a pink ribbon, pink sweater |
| Kid | Ginger tuft, green and white stripes. 85% size, swings the feet |
| Socialite | Black beehive with a jewelled comb, emerald dress, white gloves |
| Gent | Bald with silver sides, white dinner jacket, plum bow tie |
| Nighthawk | Dark curls, big purple jumper, tired eyes |

Nobody wears a red cap, a black waistcoat or a mustard coat. Those belong to the waiter and the player.

They eat a burger (in their hands), pancakes, pie, steak or a sundae (with a fork), and drink coffee, a milkshake, soda or wine.

## The meal

Reading the menu → calling, with a hand up → served → eating, with bites, sips and chat → full → the waiter takes the plate, and it starts again. If nobody comes, they lower the hand, wait with their chin on it, and try again.

The waiters who serve them are the guards. Any waiter on his round who passes within 4 m, with no wall between them, reaches out and the dish flies from his tray to the table. Cooks don't serve, nor does a waiter who is searching or chasing. One waiter serves one customer at a time.

When a guard within 8 m is chasing the player, customers put their hands down, sit up and stare until it's over.

## Rules

- **They're scenery.** They have no colliders and never affect what a guard sees, where he walks or how fast. Serving doesn't turn his head either, because his head shows the player where he's looking.
- **They go under `Customers`, beside `Environment`**, so they stay out of the navmesh.
- **Seat them on a waiter's round**, or nobody will ever serve them.
- **Leave some seats empty**, and keep them off the benches nearest a safe route the player has to read.

## How it's built

- `tools/blender/build_customers.py` builds the rigs (`assets/characters/customers/`) and the food and drinks (`assets/props/food/`). Run it like the other Blender scripts, then do a headless import and commit the `.import` files (`git add -f`). A dish has a `Plate` and a `Food` part, so the food can shrink as it's eaten.
- `scenes/characters/customer/customer.gd` (`class_name Customer`) runs the meal and poses the rig from code. Arms have an elbow and use inverse kinematics, so `seat_height`, `table_height` and `plate_distance` are all it needs to fit a seat.
- `GuardModel.serve()` is the waiter's side of it.
- `tools/levels/customer_seater.gd` puts them on booths, dining chairs and counter stools. Each level script calls it from `build_customers()`.
- `garden_customers.tscn` shows every look and every stage of a meal, with `LooksCamera1`/`2` and `MealCamera1`/`2` for screenshots. `tools/levels/build_customers_garden.gd` builds it.

`test/unit/test_customer.gd` covers the meal and who serves it. `test/scenes/test_customers.gd` checks each level's customers against the rules above.
