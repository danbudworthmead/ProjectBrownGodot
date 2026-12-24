# The autopilot

A neural network that learns to play Caught Short by itself, by playing it over and over (reinforcement learning, PPO).

To watch it play: press F1 in a level and switch **Autopilot** on. Those runs count as cheated, so no times are saved. After each run it has another go, or carries on to the next level if that's open.

## Training it again

It's needed whenever the player, the guards or what the pilot sees (`PilotSenses`) changes. New and changed levels need it too: it can find its way in them without, but an earlier pilot won only 3% of its runs in five levels it had never practised.

The one in the game wins 94% of its runs when they start as the game starts them (24 in each level), and 74% when the guards start somewhere random on their rounds, as in the trials (30 in each level). It does better from the game's own start because the guards are always in the same places then, and it has practised that start. From there it wins at least 5 runs in 6 in every level but the General Hospital, where it wins 2 in 3. With the guards somewhere random it still loses most of its runs in the High Rise (10% won), the Executive Tower (23%) and the Grand Hotel (37%).

```powershell
# Once: Python 3.13 and a virtual environment. No GPU needed.
& "$env:LOCALAPPDATA\Programs\Python\Python313\python.exe" -m venv training\.venv
training\.venv\Scripts\python.exe -m pip install numpy torch --index-url https://download.pytorch.org/whl/cpu

# Write down the guards' rounds for the teacher. Needed again when the levels or the guards change. About 6 minutes, or name some levels after the folder and run several at once.
& C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . -s tools/ai/record_rounds.gd -- training/runs/rounds

# Have the teacher teach it. About half an hour. --grow starts from an older pilot, even one with fewer senses or a
# smaller network. Leave it out to start from nothing.
training\.venv\Scripts\python.exe training\train.py overnight --hours 7 --grow training\runs\old\best.pt --teach 320000

# Then let it practise. It carries on from where it was if it's stopped and started again with the same name.
./training/train.ps1 -Name overnight -Hours 7

# Score a pilot, or the bot that just follows the shortest way
training\.venv\Scripts\python.exe training\trials.py training\runs\overnight\best.pt --runs 20
training\.venv\Scripts\python.exe training\trials.py --bot --runs 20

# Score the teacher, or see how a pilot gets itself caught in a level
training\.venv\Scripts\python.exe training\teacher.py --levels 1 2 3 --runs 20
training\.venv\Scripts\python.exe training\diagnose.py training\runs\overnight\best.pt --level 1
```

To go on editing the game while it trains, copy the project somewhere and set `$env:PLAYED` to the copy. The games it starts again every hour would pick up your changes otherwise.

A run's folder in `training/runs/` (not in git) has `progress.log`, every trial's win rates in `trials.jsonl`, the `latest.pt` and `best.pt` checkpoints and the best network as `pilot_brain.json`. With `-Deliver` the best one is copied, at the end, to `scenes/ai/pilot_brain.json`, which is the one the game uses.

## How it works

| File | What it does |
| --- | --- |
| `scenes/ai/pilot_map.gd` | Works out a level from its colliders: where he can walk, the order to get the keys in, and how far everywhere is from the next one. No level needs a route written for it. |
| `scenes/ai/pilot_senses.gd` | What the network sees, as 248 numbers: the way ahead, walls, ground, and the nearest guards and where they're off to, cameras, levers, uniforms, platforms and moving walls. |
| `scenes/ai/pilot_hands.gd` | Its nine choices, as walk keys: stand still, or one of eight ways. It chooses 10 times a second. |
| `scenes/ai/pilot_brain.gd` | Runs the network in GDScript. |
| `scenes/ai/autopilot.gd` | The cheat, in `base_world`. |
| `tools/ai/training_ground.gd` | Plays levels headless for the trainer, and gives the rewards. |
| `games.py` | Starts and minds the copies of the game. |
| `brain.py` | The network (two layers of 384), its critic, and the bot it learns the basics from. |
| `tools/ai/record_rounds.gd` | Writes down each level's map, the guards' rounds and what they can see on them, the cameras' sweeps, and where the platforms and moving walls go, for the teacher. |
| `teacher.py` | A planner that knows all that, and looks 7 seconds ahead for a way past everyone. |
| `diagnose.py` | Shows how a pilot gets caught. |
| `train.py` | The training and its stages. |
| `trials.py` | Scores a pilot. |

- **The teacher.** Trying things at random hardly ever comes up with "wait three seconds for him to go by", so by practice alone it stays stuck at the hard spots. The teacher knows how to wait. The pilot copies it for a while, then plays half the runs itself while the teacher says what it would have done. The pilot never sees what the teacher knows: it has to manage with its own senses. The teacher knows nothing of light switches, uniforms or how to turn cameras off. The pilot has to work those out by practising.
- **Rewards.** Getting nearer to the next thing to do, each key, the Goal and winning, and more for winning quickly. It loses points for being caught, a little for every moment, and most of all for getting nowhere until its time runs out. If being caught were the worst, it'd learn to stand still at the start. All are at the top of `training_ground.gd`.
- **Starts.** The guards, cameras and platforms start somewhere else on their rounds, so that it can't learn one run by heart. Some runs start part of the way through, so that it gets to practise the ends of levels. Trials always start at the beginning.
- **Stages.** From nothing, it plays the diner, then a set of levels at a time. With `--grow` it plays them all from the beginning.

`layout.py` repeats some of `PilotSenses`' layout and `training_ground.gd`'s header. Change them together.
