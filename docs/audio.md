# Audio

Every sound and song is synthesised by `tools/audio/build_audio.py`. There are no samples and nothing to license. Rebuilding gives the same files, because each sound's random numbers are seeded from its name.

## What sound is for

It's a stealth game seen from above, so sound tells the player what he can't see:

- **Who's nearby.** Each guard's footsteps come from where he is. The waiter's are light and quick, the cook's slow and heavy. The player's own are quieter than theirs.
- **Which room.** Anything behind a wall or a shut door is muffled. A clear footstep means the guard is in here with you.
- **What he knows.** "Hey!" when he sees you, "hm?" when he loses you, "hmph" when he gives up. The voices have no words.
- **Where it's safe.** The music is dulled outdoors and in the restroom, the two places guards can't go, and clear everywhere else.
- **What just happened.** An unlocked door clunks from where it is, so you know which way to go. A locked one rattles.

Guards don't hear anything. Sound is only for the player.

## Music

Every level plays one tune in its own style, and the menu plays it too. It's 32 bars (A A B A) with whole bars left empty, so footsteps can be heard.

| Song | Style | Lead |
| --- | --- | --- |
| `menu` | Swing, 104 bpm | Muted trumpet |
| `diner` | Swing, 112 | Vibraphone |
| `truck_stop` | Train beat, 108 | Twangy guitar |
| `night_shift` | Slow swing, 84 | Muted trumpet |
| `banquet_hall` | Tango, 116 | Accordion |
| `grand_hotel` | Bossa nova, 120 | Flute |
| `office` | Bossa nova, 110 (levels 6 and 7) | Vibraphone |
| `head_office` | Swing, 92 (levels 8 to 10) | Flute |
| `building_site` | Two-beat, 112 (levels 11 to 13) | Accordion |
| `high_rise` | Tango, 124 (levels 14 and 15) | Muted trumpet |
| `museum` | Two-beat with a ticking clock, 100 (levels 16 to 18) | Music box |
| `night_museum` | Tango with a ticking clock, 96 (levels 19 and 20) | Flute |
| `clinic` | Swing in time with a heart monitor, 116 (levels 21 to 23) | Marimba |
| `hospital` | Bossa nova with a heart monitor, 122 (levels 24 and 25) | Muted trumpet |

Each level's song has three stems of exactly the same length, always playing in step:

- `calm` plays all the time.
- `search` is a ticking clock, a heartbeat and nervous strings, on top while a guard is looking for you.
- `chase` is drums, driving bass and brass, on top while one is after you.

To change the tune, edit `TUNE` and `CHORDS` in `tools/audio/music.py`. Notes are steps through the chord that's playing, so they always fit it.

## The mix

The files are all made at about the same level. Balance the game in `Sounds.SOUNDS`, `Sounds.LOOPS` and `Soundtrack.MIX`, not in the files.

| Bus | What's on it |
| --- | --- |
| `Master` | A limiter |
| `Music` | The soundtrack, with the low-pass filter that dulls it |
| `Effects` | Menus, stings and ambience. The Sounds volume setting |
| `World` | Everything with a place in the level, with the room's echo |
| `BehindWall` | The same, muffled. Feeds `World` |

To measure a mix, record a run with Godot's `--write-movie <file>.avi`, which includes the sound. Calm play should average about -28 dB and a chase about -24 dB.

## Adding a sound

1. Write a function for it in `build_audio.py` with `@sound("name", variations)` or `@loop("name")`, and build it.
2. Run a headless import, and commit the `.import` files (`git add -f`).
3. Add it to `Sounds.SOUNDS` or `Sounds.LOOPS`.
4. Play it with `Sounds.play()` or `Sounds.play_at()`. For a prop that hums, put a `SoundLoop` in the prop's scene.
