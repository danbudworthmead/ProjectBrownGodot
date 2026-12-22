# The museums (levels 16 to 20)

What the museum levels share. Each level's own notes are in `<n>_<name>_world.md`. They're all at night, after closing time.

## Light switches

`LightSwitch` (`scenes/interactables/light_switch.tscn`) is a lever on a wall. Walk up to it and it turns off the lights in its `rooms`.

- **In the dark a guard only sees by his torch:** 3.2 m ahead and 28° to either side, and 1.2 m all round. The beam drawn on the floor is what it can really light up. In the light he sees 5 m ahead and 2 m all round.
- **Security cameras are blind** in a dark room.
- **Somebody comes to put them back on.** After `dark_time` the nearest free guard is called to the lever with `guard.investigate()`, and the lights come on when he gets there.
- **Two-way levers.** Most levers have a `twin` on the other side of the door they're for. Pulling either one works both, so you aren't shut in when the lights come back. The guard goes to the one that was pulled.

The dark is a set of decals. Whatever has to show in it (guards, the player, torches, levers) is on the `NEVER_DARK` render layer, set with `LightSwitch.never_dark()`.

## Sentries

A guard whose `patrol_path` has a single waypoint stands on it and faces the way it points. If he's called away he comes back to it. Each sentry watches a door you have to use, and in the light there's no way past him. That's what the levers are for.

## Curators

The curator keeps to the rooms whose lights stay on, so he always sees as well as ever.

## Building one

`tools/levels/museum_builder.gd` extends `level_builder.gd` with floors (`parquet()`, `marble()`, `soft()`), `museum()` and `hang()` for props, `light_switch()`, `two_way()`, and the grounds at night. `add_sentry()` is in `level_builder.gd`.

- Put a sentry less than 5 m from the door he watches, and more than 5.3 m from anywhere the player needs to stand in a lit room next door.
- A guard's eyes are at 1.5 m and he looks straight ahead, so only things at least that tall hide the player. See `docs/art/museum_and_hospital_props.md`.

`test/integration/test_light_switches.gd` tests how the lights and sentries behave. `test/scenes/test_museums_and_hospitals.gd` checks each level's levers.
