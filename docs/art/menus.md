# The menus

There's no menu screen. The menus happen in the town the game is set in.

- **The title** is painted on a car park, with Play, Levels, Sound and Quit in its bays. The commuter runs to the bay that's picked.
- **The levels** stand along five streets, one for each set. He runs along the road to the one that's picked, with its name painted in front. Left and right go along the street and on to the next one, and up and down go to the same place on the next street. Enter sends him in through the front door. Left from the first level is the car park, so it goes back to the title.
- **The pause and end screens** use the same lettering and colours over a dimmed level.
- **The cheat menu** (F1) looks like the pause menu. It's for trying things out, so release builds don't have it.

## Stars and locks

- Finishing a level is worth a star, finishing within twice its par two, and within its par three. The best time counts. The clock starts when he first moves.
- A level opens once there are enough stars from all the others. An average of two each opens everything, and one each doesn't.
- In a level, three stars on a strip of tarmac in the corner drain one after another. What's left is what he earns. There's no stopwatch.
- In the town, his stars are painted after the level's name, with the ones he hasn't got in faint paint. A locked level has its lights out, its name in faint paint and how many of the stars it needs he has, like 6/16. He can go and look at it, but not in.
- Play goes to the next level he hasn't finished. If that's locked it goes to the levels.
- The pars are about 1.6 times the quickest way through without being seen, plus 5 seconds, worked out by a search over the guards', cameras' and lifts' real movements. If a level's layout or guards change, its `par` in `MainMenu.LEVELS` may need to as well.

## Rules

- Words are paint on the ground, flat and clean like everything else, never on cards, panels or with outlines. The exception is the Back button, which only shows once the mouse moves.
- A level gets its name and its stars and nothing else: no descriptions, times or icons. The building shows the rest.
- Words are white paint, `#c7dcd0`, on tarmac, `#313638`, and never yellow or gold. What's picked is where he's standing, so it needs no colour of its own. In the pause menu it's a bar of the same white. They're the colours the levels' streets already use.
- Everything is seen from one angle: 50 degrees down and 14 to the right, with no perspective (`PlotPicture`). That's what lets a flat picture of a level pass for the real thing. Changing the angle means taking every picture again.

## The lettering

Road Paint is drawn in `scenes/ui/town/road_lettering.gd` as strokes of one width, with bowls cut from a few straight edges like the models' curves. On the ground it's stretched up the road by a quarter, the way real road lettering is. A new character needs a line in `_glyph()`, a place in `CHARS` in `tools/ui/build_font.gd`, and the font built again.
