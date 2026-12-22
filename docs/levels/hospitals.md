# The hospitals (levels 21 to 25)

What the hospital levels share. Each level's own notes are in `<n>_<name>_world.md`.

## Uniforms

`Disguise` (`scenes/interactables/disguise.tscn`) is a rail of uniforms. Walk up to it and you change into one, and stay in it until you change again.

| Rail | Uniform | Who it fools |
| --- | --- | --- |
| Coats | White coat | Doctors, surgeons and dentists |
| Scrubs | Mint scrubs | Nurses |
| Jackets | Burgundy jacket | Porters |

- **Wear their colours and they let you by.** They say hello and carry on. Everybody else sees through it, and there's nothing that fools security.
- **Not in front of them.** Someone who's already watching you when you change isn't fooled until he's lost sight of you.
- Which uniform fools whom is in `Disguise.FOOLS`. `guard.is_taken_in()` is the check, and the guard's vision uses it.

The levels turn on the order you change in, because a room of doctors and a room of nurses need different clothes.

## Sentries

As in the museums (`museums.md`), a guard with a single waypoint stands and watches a door. Here you walk past him in his own uniform.

## Building one

`tools/levels/hospital_builder.gd` extends `level_builder.gd` with `lino()` floors, `ward()`, `office()` and `hang()` for props, `beds()` for a row of them, `uniforms()` and the grounds.

A rail has to be somewhere the player can get to in what he's already wearing. Leave a way to change back too: the uniform that got him into a room may not be the one that gets him to the next.

`test/integration/test_disguises.gd` tests how they behave. `test/scenes/test_museums_and_hospitals.gd` checks each level's rails.
