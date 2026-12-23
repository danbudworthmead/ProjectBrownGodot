"""Scores a pilot over a fixed list of runs.

    python trials.py --bot                         the baseline
    python trials.py runs/<name>/best.pt --runs 40 a trained one
"""

import argparse
import os
import time
from collections import defaultdict
from pathlib import Path

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np

from games import Fleet
from layout import CAUGHT, DONE, GIVEN_UP, LEVELS, OVER, TIME, USUAL, VARIED, WON


def run_trials(fleet, choose, runs):
    """Plays every (level, start) in `runs` to its end, so quick failures don't count for more than long
    wins. Takes the fleet over: any runs under way are dropped. Gives {level: [header, ...]}."""
    todo = list(runs)[::-1]
    old_pick, results = fleet.pick, defaultdict(list)
    playing, coming = {}, {}

    def pick(index):
        return coming[index] or (0, USUAL)

    def deal(index):
        coming[index] = todo.pop() if todo else None

    for game in fleet.games:
        deal(game.index)
    fleet.pick = pick
    fleet.drop_all()
    for game in fleet.games:
        playing[game.index] = coming[game.index]
        deal(game.index)
    left = len(runs)
    # The first word from each is about a run that hasn't begun.
    is_first = {game.index: game.index not in fleet.waiting for game in fleet.games}
    while left:
        heard = fleet.listen()
        for index, header, _, _ in heard:
            if header is None:
                # It crashed. Whatever it was playing counts for nothing, and it's on the run after.
                if playing[index] is not None:
                    left -= 1
                playing[index] = coming[index]
                deal(index)
                is_first[index] = True
                continue
            if is_first[index]:
                is_first[index] = False
                continue
            if header[OVER] or header[GIVEN_UP]:
                if playing[index] is not None:
                    results[playing[index][0]].append(header.copy())
                    left -= 1
                playing[index] = coming[index]
                deal(index)
        ready = [i for i in fleet.waiting if playing[i] is not None]
        if ready:
            choices = choose(np.stack([fleet.waiting[i] for i in ready]))
            for index, choice in zip(ready, choices):
                fleet.say(index, int(choice))
    fleet.pick = old_pick
    return results


def table(results):
    lines = [f"{'level':<18}{'runs':>5}{'won':>7}{'caught':>8}{'gave up':>9}{'done':>7}{'time':>8}"]
    for level in sorted(results):
        rows = np.stack(results[level])
        won = rows[:, WON] > 0
        average = f"{rows[won, TIME].mean():.1f}" if won.any() else "-"
        lines.append(f"{LEVELS[level]:<18}{len(rows):>5}{won.mean():>7.0%}{(rows[:, CAUGHT] > 0).mean():>8.0%}"
                     f"{(rows[:, GIVEN_UP] > 0).mean():>9.0%}{rows[:, DONE].mean():>7.0%}{average:>8}")
    everyone = np.concatenate([np.stack(rows) for rows in results.values()])
    lines.append(f"{'all':<18}{len(everyone):>5}{(everyone[:, WON] > 0).mean():>7.0%}")
    return "\n".join(lines)


def win_rate(results):
    return float(np.mean([np.mean([row[WON] > 0 for row in rows]) for rows in results.values()]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("brain", nargs="?")
    parser.add_argument("--bot", action="store_true")
    parser.add_argument("--levels", type=int, nargs="*", default=list(range(1, len(LEVELS) + 1)))
    parser.add_argument("--runs", type=int, default=10)
    parser.add_argument("--games", type=int, default=12)
    parser.add_argument("--unseen", action="store_true", help="nobody can see the player")
    parser.add_argument("--temperature", type=float, default=0.0)
    args = parser.parse_args()
    if args.bot:
        from brain import follow_the_way as choose
    else:
        import torch
        from brain import Brain
        brain = Brain()
        brain.load_state_dict(torch.load(args.brain, weights_only=True)["brain"])
        quick = brain.quick()
        choose = lambda senses: quick.choose(senses, args.temperature)[0]
    began = time.time()
    fleet = Fleet(args.games, Path(__file__).parent / "runs" / "trials", lambda index: (args.levels[index % len(args.levels)] - 1, VARIED),
                  ["unseen"] if args.unseen else [])
    try:
        print(table(run_trials(fleet, choose, [(level - 1, VARIED) for level in args.levels for _ in range(args.runs)])))
        print(f"{time.time() - began:.0f} s, {fleet.crashes} crashes")
    finally:
        fleet.stop()
