# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Caught Short (ProjectBrown was its working title, and is still the name of the repository) is a 3D stealth game in Godot 4.8 (GDScript only, Forward+ renderer). It's a remake and continuation of the user's final-year university project, "Drop & Run" (trailer: https://youtu.be/4cWcLQsMH3A). The player sneaks past patrolling guards, reaches a **Goal** area, then returns to the **Start** area to win. Main scene: `res://scenes/ui/main_menu.tscn`, whose Play button starts the diner level, `res://scenes/worlds/levels/1_diner_world.tscn`.

## Commands

There is no build step or linter. Godot isn't on PATH. It's installed at `C:\Godot`. Use the console build so output reaches the terminal:

```powershell
# Re-import assets and surface script parse errors without opening the editor UI.
# Exit code 255 and "RID allocations ... leaked at exit" lines are normal noise here.
& C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --editor --quit

# Run the main scene, or a specific one, for N frames on a hidden desktop (no window pops up)
./tools/run_game.ps1 -Frames 600
./tools/run_game.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn

# Open the editor
& C:\Godot\Godot_v4.8-stable_win64.exe --path . --editor
```

### Tests

Tests use [GUT](https://github.com/bitwes/Gut) 9.7.1 (`addons/gut`, configured by `.gutconfig.json`) and live in `test/`. Run them through the wrapper, which first does an editor scan so new `class_name` scripts resolve, then filters Beehave/engine shutdown noise:

```powershell
./tools/run_tests.ps1                                       # whole suite, ~20 s
./tools/run_tests.ps1 -Test test_guard                      # one script (matched by file name)
./tools/run_tests.ps1 -Test test_guard -Name follow_path    # tests whose name contains "follow_path"
./tools/run_tests.ps1 -SkipImport -Test test_door           # skip the scan when no class_name was added
```

- `test/unit/` exercises scripts directly: BT leaves with a fake guard, `guard.gd` with its tree removed and physics off, the camera and world scripts.
- `test/integration/` runs real physics in worlds built by `test/helpers/world_builder.gd` (`TestWorldBuilder`: floors, walls on a chosen layer, a synchronously baked navmesh, patrol paths). It covers player input, guard vision, the full guard behaviour tree, doors and Goal/Start detection.
- `test/scenes/` checks scene configuration: the collision layers/masks listed below, the BT priority order, and smoke-loads every level. `test_campaign_levels.gd` checks levels 2 to 25. It covers the `next_level` chain, the restroom safe zones, that every locked door blocks its doorway until its key opens it, and that guard patrols are on the navmesh and joined up. It also follows a scripted route through each level with the guards parked, sweeping the player's capsule along each leg and teleporting between points, so it's fast. A route crosses a pit in one leg and takes lifts between heights. Add to a level's entry there when you change its layout.
- `test/scenes/test_guard_reach.gd` sweeps every spot the player can stand in, in every campaign level, and fails if he can be seen there but no guard can catch him. Rooms that are safe on purpose are listed in its `LEVELS`. It also keeps the safe zones out of the other rooms and chases a moving target through a door.
- `test/scenes/test_exteriors.gd` checks the set dressing outside every campaign level: it stays out of the building and the navmesh, leaves the front door clear, doesn't overlap itself, and keeps the player on the plot.
- `test/scenes/test_customers.gd` checks the customers in levels 1 to 5: no colliders, not in the navmesh, on real seats, and near enough to a waiter's round to be served.
- `test/scenes/test_peek_windows.gd` checks that every campaign level has only two or three open windows, that each shows its own room and can be walked up to, and that one of them shows a key.
- `test/scenes/test_offices.gd` checks the workers in levels 6 to 10 and every security camera and switch.
- `test/scenes/test_museums_and_hospitals.gd` checks the light switches, uniforms and sentries in levels 16 to 25. `test/integration/test_light_switches.gd` and `test_disguises.gd` cover how they behave.
- `test/scenes/test_site_rides.gd` rides every platform and lift in levels 11 to 15, both ways, in real physics at 8 times speed. Add new ones to its `RIDES`.
- `test/integration/test_security_cameras.gd` and `test_building_site.gd` cover how cameras, platforms, lifts, crane panels and pits behave.
- `test/scenes/test_z_fighting.gd` checks every level in `scenes/worlds/levels/` (it scans the folder) for overlapping surfaces in the same plane that the player could see flicker. `ZFightFinder` (`test/helpers/z_fight_finder.gd`) does the work on the CPU, and skips overlaps that are culled, buried or the same colour. Failures are grouped by the model or scene at fault, so fix the source: the prop/character scripts in `tools/blender/` or the level builders. Keep layered surfaces at least 2 mm apart.

- `test/unit/test_sounds.gd` checks that `Sounds.SOUNDS`/`LOOPS` and the files in `assets/audio` match, the volume settings, and who makes a noise when. `test/integration/test_guard_sounds.gd` checks muffling, the player's ears and the chase music. `test/scenes/test_level_sound.gd` checks each level's song and floors: a new kind of room floor has to go in `Sounds.FLOORS`.

GUT fails a test on any engine error logged during it. Level loads log the stale-UID warnings described under "Working with Godot files", so `test_levels.gd` marks those as handled. Anything else that errors is a real failure. When placing physics bodies in a test, set `position` before `add_child`: a body that spawns at the origin for a frame can shove nearby rigid bodies, or push a door open.

### Seeing the game screen

`tools/screenshot/screenshot.ps1` runs a scene in a small window, saves PNGs of the game view to `screenshots/` (gitignored, with a `.gdignore` so Godot doesn't import them) and quits. Use the Read tool on the PNG to view it. It can hold input actions from the Input Map to drive the player, so you can check movement, doors, guard behaviour or layout changes:

```powershell
./tools/screenshot/screenshot.ps1                                   # main menu, one shot after 2 s
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn -Delay 3
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/levels/1_diner_world.tscn -Hold walk_up=1.5,walk_left=0.5 -Shots 3 -Interval 0.5 -Name walk
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/levels/1_diner_world.tscn -PlayerAt "6,0,-12" -Name restroom  # start the player elsewhere to see another part of a level
./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_commuter_styles.tscn -Camera CloseUpCamera  # shoot through a Camera3D in the scene (path from its root)
```

Files are named `<Name>_<n>.png` and overwritten on each run. Shots are downscaled to 1280 px wide by default (`-MaxWidth 0` turns that off). The script behind it is `tools/screenshot/screenshot.gd`, a `SceneTree` script run with `-s`, so the project's autoloads still load.

Hidden runs use the dummy audio driver, so they're silent. Game runs don't pop up on the user's screen: by default they start on a hidden Windows desktop (`tools/hidden_desktop.ps1`, `Invoke-HiddenDesktop`), where Godot still renders on the GPU but has no visible window, taskbar entry or focus. Add `-Visible` to show the window. Hidden runs are killed after `-TimeoutSeconds` (120 for screenshots). Don't launch the game directly with `& $Godot ...` (that opens a window); use these scripts, or dot-source `hidden_desktop.ps1` for anything else. To run the game and read its log (runtime errors, prints) without screenshots:

```powershell
./tools/run_game.ps1                                                    # main menu for 600 frames, noise filtered
./tools/run_game.ps1 -Scene res://scenes/worlds/gardens/garden_guard_ai.tscn -Frames 1200
./tools/run_game.ps1 -Raw                                               # unfiltered output
```

## Architecture

### World scene inheritance
`scenes/worlds/base_world.tscn` (script `world.gd`) is the base that every playable level inherits. It provides the camera rig, player, sun, the `Environment` `NavigationRegion3D`, the `Goal`/`Start` areas, the end screens (see below), and the safe-zone static bodies. The gardens in `scenes/worlds/gardens/` are test levels. `0_tutorial_world.tscn` is the original blockout level. The campaign is five sets of five levels, each of rising difficulty. The restaurants are `1_diner_world.tscn` (played first, see below), `2_truck_stop_world`, `3_night_shift_world`, `4_banquet_hall_world` and `5_grand_hotel_world`. The offices, which add security cameras, are `6_startup_office_world`, `7_call_centre_world`, `8_law_firm_world`, `9_headquarters_world` and `10_executive_tower_world`. The building sites, which add moving platforms, lifts, pits and scaffolding, are `11_building_plot_world`, `12_roadworks_world`, `13_scaffold_yard_world`, `14_crane_yard_world` and `15_high_rise_world`. The museums, which add light switches, are `16_toy_museum_world`, `17_art_gallery_world`, `18_maritime_museum_world`, `19_dinosaur_hall_world` and `20_national_museum_world`. The hospitals, which add disguises, are `21_health_centre_world`, `22_dental_practice_world`, `23_childrens_ward_world`, `24_accident_emergency_world` and `25_general_hospital_world`. Each world's `next_level` export names the level its win screen moves on to. The last level leaves it empty, so its win screen replays it. Level geometry goes under `Environment` so it gets baked into the navmesh. Guards path through doors using `NavigationLink3D` nodes placed on the door instances. The base Goal sits in the toilet safe zone at (5, 0, -12). It must not overlap Start or the player spawn, or the level is won on its first frame.

### Guard AI (Beehave behaviour trees)
`scenes/characters/guard/guard.tscn` holds the `BeehaveTree`: Selector → [ChasePlayer, Alert, Patrol] sequences. The work is split across two places:
- `guard.gd` owns perception and movement. It sets `can_see_player` from a `VisionArea` plus a `RayToPlayer` line-of-sight check, and moves with `NavigationAgent3D`. It exposes `chase_player()`, `follow_path()` and `set_target_position()`.
- Leaves in `scenes/characters/guard/ai/leaves/` are thin `ActionLeaf`/`ConditionLeaf` scripts. They call the methods above on `actor` and share state through the blackboard. `last_known_player_location` is the key that drives the Alert sequence.

Guards are in the `guards` group (set in `guard.tscn`). When a guard can see the player and gets within `catch_distance` (1 m, measured along the ground), it emits `caught_player`. A player inside a safe zone or behind a wall can't be caught, because the catch needs `can_see_player`.

Runs end in `world.gd`. It connects to its own guards in `_ready`. A catch sets `is_game_over`, emits `game_over` and opens `GameOverScreen`. Reaching the Goal and then entering Start sets `has_won`, emits `won` and opens `WinScreen`. Once one of them happens, the other is ignored. Both screens use `EndScreen` (`scenes/ui/end_screen.gd`): `game_over_screen.tscn` is the layout, and `win_screen.tscn` inherits it with its own text and tint. Both are instanced in `base_world`. An end screen pauses the tree and reloads the scene on `ui_accept`, or goes to the main menu on `ui_cancel` (Esc). The win screen loads its `next_scene` instead when there is one (World sets it from `next_level`), and its hint changes to say so. A paused tree stops GUT too, so tests that load a level set `pause_game` to false on both screens.

Patrol routes are plain `Node3D` parents whose children are waypoints, assigned to a guard instance's `patrol_path` export in the level scene. A path with one waypoint makes a sentry: he stands on it, faces its -Z and comes back to it (`add_sentry()` in the level builders).

`RayToPlayer` is level at 1.5 m, so only things at least that tall hide the player from a guard.

### Menus
`MainMenu` (`scenes/ui/main_menu.tscn`) has Play, Levels, Sound and Quit. Its `LEVELS` constant is the campaign list, so add new levels there as well as to the `next_level` chain. It all happens in `Town` (`scenes/ui/town/town.gd`), a 3D town built from code: a car park with the title and the menu's words painted on it, then a street for each set (`SETS`: Restaurants, Offices, Construction Sites, Museums, Hospitals) with its levels along it. The commuter runs to whatever is picked and the camera follows. The menu's real buttons are invisible and lie over the painted bays (`_follow_town()`), so change a button's text and the paint follows. `LevelSelect` only takes the input for choosing a level. The words are drawn by `RoadLettering`, whose letters are also the UI font, `assets/fonts/road_paint.ttf` (`-s tools/ui/build_font.gd` writes it, so rerun that after changing a letter). The levels in the town are pictures from `assets/level_pictures/`, framed by `PlotPicture` and taken by `./tools/levels/take_level_pictures.ps1 [1_diner ...]`. Take them again, then run a headless import, when a level's look or layout changes. A new picture's `.import` needs VRAM compression and mipmaps on, like the others'. Design notes are in `docs/art/menus.md`.

Stars unlock the levels. `Progress` (`scenes/ui/progress.gd`, static) keeps the best time for each level in `user://progress.cfg` and works out the stars and locks from the `par` and `needs` in `MainMenu.LEVELS`. `World.time` runs from the player's first move, `StarClock` (in `base_world`) shows the stars draining, and the win screen awards them and only offers the next level if it's open. Opening a level's scene directly ignores the locks. The tests run with `Progress.path` empty, set by `test/helpers/run_start.gd`, so they never touch the player's progress. Any script that finishes levels or shows the menu must do the same. Never name a static function `reload()`: scripts already have one, and it resets their static variables.

`PauseMenu` (`scenes/ui/pause_menu.tscn`) is instanced in `base_world`, so every level has it: `ui_cancel` pauses and offers Resume, Restart level, Sound and Main menu. It ignores `ui_cancel` when the tree is already paused, which means an end screen is up. Both fill `MenuList` columns from code with `add_button()` and share `menu_theme.tres`.

### Cheat menu
F1 opens `CheatMenu` (`scenes/debug/cheat_menu.tscn`, instanced in `base_world` and `main_menu`) in any debug build. Release builds remove it. What's switched on is in `Cheats` (`scenes/debug/cheats.gd`, static), which lasts until the game closes; the code that a cheat changes asks `Cheats.is_on()`. A run with help sets `World.cheated`, and its time isn't saved. Tests that switch a cheat on must call `Cheats.clear()` afterwards. To add one, give it a value in the enum and a line in `CheatMenu._ready()`.

### Autopilot
The Autopilot cheat (`scenes/ai/`) plays the levels with a neural network trained by `training/train.py`, which runs many copies of the game headless through `tools/ai/training_ground.gd`. It starts by copying a planner, `training/teacher.py`, which knows the guards' rounds. `PilotMap` works out each level from its colliders, so new levels need nothing written for them, but the network has to practise a level to be any good at it. `PilotSenses` is what the network sees: changing its numbers, or how the player or guards behave, means training it again. `training/README.md` has the commands and how it works. `test/unit/test_autopilot.gd` and `test/scenes/test_pilot_map.gd` cover it.

### Guard models
A guard's visual is its `Model` node (`guard_model.gd`, `class_name GuardModel`, a `@tool` script). The guard's `outfit` export (`GuardModel.Outfit`: `WAITER`, `COOK`, `SECURITY`, `BOSS`, `FOREMAN`, `BUILDER`, `WATCHMAN`, `CURATOR`, `DOCTOR`, `NURSE` or `PORTER`) picks the rig, which the model instances at runtime and in the editor as an unsaved `Rig` child from `assets/characters/guards/<outfit>.glb`. The rigs are jointed like the player (`Body` with `Head`, `ArmL`, `ArmR`; `LegL`, `LegR`) plus `Exclaim` and `Question` alert marks. The model animates from code: it reads the guard's velocity, its facing and `guard.get_alertness()` (PATROL, SEARCH from the blackboard's `last_known_player_location`, CHASE from `can_see_player`, CAUGHT), and acts each state out. Once caught it switches to `PROCESS_MODE_ALWAYS` so the lunge plays behind the paused game over screen. Gaits per outfit are in `GuardModel.STYLES`. Design notes are in `docs/art/guards.md`, and `garden_guard_poses.tscn` shows both guards in every state.

### Player model
The player (`scenes/characters/player/player.tscn`) is still a `CharacterBody3D` with a 1.6 × 0.6 capsule collider. Its visual is `PlayerModel` (`player_model.tscn`): the commuter in a mustard mac, from `assets/characters/player/commuter.glb`. The model is split into parts with origins at the joints: `Body` (parent of `Head`, `ArmL`, `ArmR`), `LegL` and `LegR`. `player_model.gd` animates it from code. It reads the parent's velocity, turns to face the movement, swings the limbs in step with the distance covered and bobs, and when he's still it breathes and glances around. There are no imported animations.

Note: `guard.gd` declares `class_name Player`. `player.gd` has no class_name, so the `Player` type refers to the guard.

### Sound
Everything in `assets/audio/` is synthesised from code by `tools/audio/build_audio.py` (`blender.exe -b --factory-startup --python tools/audio/build_audio.py [-- name|sounds|loops|music ...]`, Blender only for its Python). `synth.py` has the instruments and voices, `music.py` the score. Run a headless import afterwards, and commit the `.import` files (`git add -f`). Design notes are in `docs/audio.md`.
- `Sounds` (`scenes/audio/sounds.gd`) is a static class with the tables that hold the whole mix: every sound's volume, pitch spread and reach. Play with `Sounds.play(name)` (menus, stings) or `Sounds.play_at(name, node)` (in the world), never with a hand-made player. A wall or shut door between a sound and the player's ears puts it on the `BehindWall` bus, which muffles it.
- `Soundtrack` (autoload `Music`) plays each level's `World.song` as three synchronised stems (`calm`, `search`, `chase`) and mixes them by mood. Use its static functions, not the autoload's name: scripts run with `-s`, like the level builders, are compiled before autoloads exist.
- `LevelSound` (in `base_world`) sets the mood from the guards' alertness, plays the stings, and works out which floor the player is on from the mesh names under `Environment/Ground`. That decides footsteps, echo, crowd, and whether the music is muffled (outdoors and in the restroom).
- `PlayerSounds` and `GuardSounds` are nodes in the character scenes, driven by the models' `stepped` signal and `get_alertness()`. The listener is on the player, not the camera, and moves into the room while he looks in at a window. Humming props have a `SoundLoop` in their scene.
- Sound never affects gameplay: guards don't hear.
- Volumes are in `user://sound.cfg` (`SoundSettings`). Tests must point `SoundSettings.path` elsewhere before changing them.

### Physics layers carry gameplay meaning
Layers are named in `project.godot`: 1 Environment, 2 Player, 3 Enemy, 4 Area, 5 Interactable, 6 Safezone, 7 Door, 8 DoorFrame, 9 GuardBarrier. The rules that matter:
- Safe zones are `StaticBody3D` on layer 6. Guards collide with them (guard mask includes 6) but the player doesn't, so guards physically can't enter.
- `RayToPlayer` masks Environment + Safezone + Door. Walls, safe zones and door panels block line of sight, so a shut door hides the player. A `see_through` door (the glass `door_01`) takes its panel off the Door layer.
- GuardBarrier is an invisible wall that only guards bump into. It fills pits and stands under lifts, and doesn't block sight. The offices' glass walls are on Interactable + GuardBarrier: they stop everyone and hide nobody.
- Doors (`scenes/interactables/door_base.tscn` + `door.gd`) are swing doors turned from code: the panel (`PhysicsDoor`) is an `AnimatableBody3D`, not a physics body. Each frame `door.gd` works out how far open the panel must be to clear the player and guards in `DoorArea`, as if they had pushed it. It swings away from whoever comes through first, up to `max_open_degrees`, holds while `DoorArea` is occupied, and eases shut once it has been clear for `close_delay`. `door_01` (glass, the diner's front door) and `door_02` (solid) inherit `door_base`. Characters' masks leave out the door layers, so doors never block anyone, and a `locked` door also fills its doorway with an Environment-layer box until `unlock()` is called, for example by a `KeyPickup` (`scenes/interactables/key_pickup.tscn`).
- Locked doors and their keys are colour coded with a lock mark (`LockMark`, `scenes/interactables/lock_mark.gd`): a shape in a colour. A door's `mark_shape`/`mark_colour` repaint its panel, swap its glass `window` for the shape, lit, and add a coloured glow while it's locked. The key's fob copies its door's mark, so a key can't disagree with its door. The fob hangs on `key_blank.glb`, the restroom key without its WC paddle. `LockMark.PRESETS` lists the pairs (red circle, blue triangle, green star, purple diamond, orange square). The level builders give a level's locks the presets in the order the player opens them, via `key(..., mark)`. `door.gd`, `key_pickup.gd` and `lock_mark.gd` are `@tool` scripts so the marks show in the editor. Their gameplay code is guarded with `Engine.is_editor_hint()`, and the mark nodes are internal children, never saved.

Check the layers and masks whenever you add colliders. Getting them wrong silently breaks vision, safe zones or doors.

### Security cameras
`SecurityCamera` (`scenes/interactables/security_camera.gd`) sweeps a beam round a room (levels 6 to 10, 15 and 20). It looks at 1.2 m, so desks and glass don't hide the player and cubicle partitions do. The beam drawn on the floor is what it can really see. When it has seen him for `notice_time`, it calls the nearest guard with `guard.investigate(place, seconds)`, which sets the same blackboard key as losing sight of him. It never catches him. `CameraSwitch` turns its `cameras` off for good. See `docs/levels/offices.md`.

### Moving platforms, pits and scaffolding
`MovingPlatform` (`scenes/interactables/moving_platform.gd`) moves the building sites' platforms, lifts and crane panels between `stops`, timed only by the level's clock. A crane panel is a solid wall: it stops for anyone in its way, and guards steer round it with `MovingPlatform.way_round()`, because the navmesh doesn't know about it. The scenes save `sync_to_physics` off and the script turns it on when the game runs, because with it on a level script can't place the body. `Pit` holds wet cement: a player who falls in climbs out where he last stood (`player.gd` `fall_in()`), and the run goes on. All of these go beside `Environment`, never under it, so they aren't baked into the navmesh. Guards stay on the ground and don't see up on to the scaffolding. See `docs/levels/building_sites.md`.

### Light switches
`LightSwitch` (`scenes/interactables/light_switch.gd`, the museums and level 25) turns off the lights in its `rooms` (rects on the ground). In a dark room `guard.can_make_out()` only lets a guard see by his torch (`GuardTorch` draws the beam), and cameras see nothing. After `dark_time` the nearest free guard comes to turn them back on. A lever's `twin` works the same lights from the other side of a door; only the one that was pulled counts as making it dark. The dark is decals, so anything that must show in it goes on the `NEVER_DARK` render layer with `LightSwitch.never_dark()`. See `docs/levels/museums.md`.

### Disguises
`Disguise` (`scenes/interactables/disguise.gd`, the hospitals) is a rail of uniforms that sets the player's `disguise`. `Disguise.FOOLS` says which outfit each uniform fools, and `guard.is_taken_in()` keeps `can_see_player` false for them, unless they were already watching when he changed. See `docs/levels/hospitals.md`.

### Looking through windows
Every campaign level has two or three outside windows the player can look in through. The rest are covered: `wall_window_curtains` in the public rooms and `wall_window_blinds` in the back rooms. Each open one (a plain `wall_window`) has a `PeekWindow` (`scenes/interactables/peek_window.tscn`), an `Area3D` on the ground outside it. While the player stands there, `FollowCamera` (`scenes/camera/follow_camera.gd`, on the camera rig) moves its `Camera` to frame the window's whole `room`, at any aspect ratio. When he leaves, the camera snaps back. The rig itself keeps following him throughout. Light on the ground marks each window, because the camera can't see the windows in the back wall. Guards can't see out: the wall piece's collider blocks `RayToPlayer`. `tools/levels/window_placer.gd` adds the windows under a `PeekWindows` node beside `Environment`. It works from the `wall_window` pieces in `OuterWalls` and the rooms' floors (recorded by `room_floor()`), so opening or covering a window only means changing its piece in the `shell()` call (`win`, `curtains` or `blinds`). The restrooms have no windows.

### Levels and assets
- Structure and furniture pieces (`scenes/structures/`, `scenes/furniture/`) are modular scenes with embedded meshes and their own `StaticBody3D` colliders. They're textured from the `assets_resurrect-64-1x.png` palette atlas. Source models live in `assets.blend` / `assets.glb`.
- The diner level `1_diner_world.tscn` is generated by `tools/levels/build_diner_level.gd` (`& C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_diner_level.gd`). The script places walls, doors, props and guards, bakes the navmesh and saves the scene. Rerunning it overwrites editor edits to the scene, so make layout changes in the script. The design notes are in `docs/levels/1_diner_world.md`.
- Levels 2 to 5 are generated the same way, by `tools/levels/build_truck_stop_level.gd`, `build_night_shift_level.gd`, `build_banquet_hall_level.gd` and `build_grand_hotel_level.gd`. Run each the same way as the diner's. They extend `tools/levels/level_builder.gd`, which holds the shared helpers. It builds the outer shell and inner walls on the 2 m grid, adds doors, nav links, keys, kitchen units, booths and tables, sizes the restroom safe zone to its room, adds guards with their patrols, and bakes and saves the level. The navmesh is as tight as the guards' bodies (0.3 m radius, 0.1 m cells, matching `navigation/3d/default_cell_size`), so they can follow the player into any gap. A shut door cuts it, so each doorway a guard walks through needs a `nav_link()`. Every level keeps the diner's front: door at x = 0 on z = −3, the player at the origin. Each level also gets an `OverviewCamera` over the whole building (`screenshot.ps1 -Camera OverviewCamera`). Design notes, with the guards and how to play each level, are in `docs/levels/<level>.md`.
- Levels 6 to 10 are generated by `build_startup_office_level.gd`, `build_call_centre_level.gd`, `build_law_firm_level.gd`, `build_headquarters_level.gd` and `build_executive_tower_level.gd`, which extend `office_builder.gd`. Levels 11 to 15 are generated by `build_building_plot_level.gd`, `build_roadworks_level.gd`, `build_scaffold_yard_level.gd`, `build_crane_yard_level.gd` and `build_high_rise_level.gd`, which extend `site_builder.gd`. Levels 16 to 20 are generated by `build_toy_museum_level.gd`, `build_art_gallery_level.gd`, `build_maritime_museum_level.gd`, `build_dinosaur_hall_level.gd` and `build_national_museum_level.gd`, which extend `museum_builder.gd`. Levels 21 to 25 are generated by `build_health_centre_level.gd`, `build_dental_practice_level.gd`, `build_childrens_ward_level.gd`, `build_accident_emergency_level.gd` and `build_general_hospital_level.gd`, which extend `hospital_builder.gd`. All four builders extend `level_builder.gd`. Their walls are the diner's, recoloured by `tools/levels/build_wall_kits.py` into `scenes/structures/office/`, `site/`, `museum/` and `hospital/`, and picked with `wall_kit`.
- Office and building site props come from `tools/blender/build_theme_props.py`, into `scenes/props/office/` and `scenes/props/site/`. Notes are in `docs/art/office_and_site_props.md`. Museum and hospital props come from `tools/blender/build_culture_and_care_props.py` in the same way. Notes are in `docs/art/museum_and_hospital_props.md`.
- The office workers in levels 6 to 10 are `Worker` scenes (`scenes/characters/worker/`), which extend `Customer` and are placed by `office_builder.gd` under a `Workers` node. They're scenery too.
- Diner props are built from code: `tools/blender/build_diner_props.py` is run headless with Blender 5.3 (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe -b --factory-startup --python tools/blender/build_diner_props.py [-- prop ...]`). It writes `assets/props/diner/*.glb`. `scenes/props/diner/*.tscn` instance those files, and `garden_diner_props.tscn` shows them together. The script also writes each `.glb.import` (mapping the `Palette`/`PaletteGlow` materials to `materials/palette.tres`/`palette_glow.tres`) and creates missing prop scenes. Run a headless import afterwards, and keep the `.import` files committed. Art direction and the prop list are in `docs/art/diner_props.md`.
- The outsides of the campaign levels are dressed by `tools/levels/exterior_dresser.gd`, called from each level script's `build_exterior()`. It places props from `scenes/props/exterior/`, which `tools/blender/build_exterior_props.py` builds with the diner prop kit. Everything goes under an `Exterior` node beside `Environment`, so it isn't baked into the navmesh, and `Exterior/Bounds` is an invisible wall that keeps the player on the plot. `garden_exterior_props.tscn` shows every prop. Themes and rules are in `docs/art/exterior_props.md`.
- The seated customers in levels 1 to 5 are `Customer` scenes (`scenes/characters/customer/`), placed by `tools/levels/customer_seater.gd` from each level script's `build_customers()`. They're scenery: no colliders, and under a `Customers` node beside `Environment`, so they aren't in the navmesh. `customer.gd` runs each one through a meal and poses the arms with inverse kinematics. Waiter guards on patrol serve them in passing through `GuardModel.serve()`, which doesn't change how the guard moves or sees. Rigs and food come from `tools/blender/build_customers.py`. `garden_customers.tscn` shows them all. Design notes are in `docs/art/customers.md`.
- Characters are built the same way by `tools/blender/build_characters.py` (`... --python tools/blender/build_characters.py [-- player | waiter | cook | security | boss | foreman | builder | watchman | curator | doctor | nurse | porter | <concept> ...]`), which imports the prop kit from `build_diner_props.py`. `player` writes the jointed player model, drawn by `draw_commuter_angular()`, and `waiter`/`cook` write the guards, drawn by `draw_waiter()`/`draw_cook()`. The `p.part = "..."` lines there choose which part each piece belongs to, so add new pieces under the right part. The other functions are static design concepts in `assets/characters/concepts/`, lined up in `garden_player_concepts.tscn` and `garden_commuter_styles.tscn`.
- Addons: **Beehave** (behaviour trees, plus autoloaded metrics/debugger), **Cyclops Level Builder** (blockout geometry) and **GUT** (tests). Beehave has one local patch: `debug/debugger_messages.gd` `can_send_message()` also checks `EngineDebugger.is_active()`, so running outside the editor doesn't spam "No active debugger" errors. Re-apply it if Beehave is upgraded. Cyclops blocks store their mesh data inline, which is why the garden/level `.tscn` files are thousands of lines. Make geometry changes in the editor, not by hand-editing those files.

## Working with Godot files

- When hand-editing `.tscn`/`.tres`, keep `ext_resource` `uid`s and ids consistent and don't rename or move files outside the editor. References are by uid and path. Some misspelled names (e.g. `move_to_last_kown_player_location.gd`, `ToiiletSafeZone`) are referenced from scenes, so leave them as they are unless you update every reference.
- `.gitignore` lists `*.import`, but most `.import` files are tracked anyway. Engine upgrades and re-imports rewrite them in bulk, so keep that churn out of feature commits.
- The 4.8 re-import gave textures and `assets.glb` new UIDs, so many scenes still reference stale ones. Godot logs `invalid UID ... using text path instead` and loads them by path, which works. Saving a scene in the editor rewrites its UIDs, so expect small UID-only diffs.
