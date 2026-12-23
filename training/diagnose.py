"""Shows how a pilot gets caught in a level: python diagnose.py runs/<name>/latest.pt --level 1"""

import argparse
from collections import Counter
from pathlib import Path

import numpy as np
import torch

from brain import Brain
from games import Fleet
from layout import CAUGHT, CLOCK, DONE, GIVEN_UP, OVER, VARIED, WON

GUARDS = slice(48, 113)
PEEPS = slice(209, 228)  # who'd see him 1.5 m and 3 m each way, and on the way ahead
NAMES = ["still", "up", "up-right", "right", "down-right", "down", "down-left", "left", "up-left"]

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("brain")
    parser.add_argument("--level", type=int, default=1)
    parser.add_argument("--runs", type=int, default=60)
    parser.add_argument("--temperature", type=float, default=0.5)
    parser.add_argument("--start", type=int, default=VARIED)
    parser.add_argument("--stories", type=int, default=4)
    args = parser.parse_args()
    brain = Brain()
    brain.load_state_dict(torch.load(args.brain, weights_only=True)["brain"])
    quick = brain.quick()
    fleet = Fleet(4, Path(__file__).parent / "runs" / "trials", lambda index: (args.level - 1, args.start))
    runs, stories = [], {i: [] for i in range(4)}
    try:
        while len(runs) < args.runs:
            for index, header, _, now in fleet.listen():
                if header is None:
                    stories[index] = []
                    continue
                if (header[OVER] or header[GIVEN_UP]) and stories[index]:
                    runs.append((header.copy(), stories[index]))
                    stories[index] = []
                choice = int(quick.choose(now[None], args.temperature)[0][0])
                stories[index].append((now.copy(), choice, header[CLOCK], header[DONE]))
                fleet.say(index, choice)
    finally:
        fleet.stop()
    print("won", np.mean([h[WON] > 0 for h, _ in runs]), "caught", np.mean([h[CAUGHT] > 0 for h, _ in runs]))
    # How often a chase was got away from, and how the last one began.
    chases, escapes, first = 0, 0, []
    for header, story in runs:
        chased = [s[0][GUARDS].reshape(5, 13)[:, 9].max() > 0 for s in story]
        starts = [i for i in range(1, len(chased)) if chased[i] and not chased[i - 1]]
        chases += len(starts)
        escapes += len(starts) - int(header[CAUGHT] > 0)
        if header[CAUGHT] > 0 and starts:
            i = starts[-1]
            before = story[max(i - 1, 0)][0]
            guard = before[GUARDS].reshape(5, 13)[0]
            seen = before[PEEPS][:16].reshape(2, 8)
            first.append((round(story[i][3], 1), round(float(np.hypot(guard[1], guard[2]) * 10), 1), (len(story) - i) / 10, bool(guard[10]), seen[0].sum(), bool(before[PEEPS][16])))
    print(f"chases {chases}, got away from {escapes}")
    print("how far through the last chase began:", sorted(Counter(f[0] for f in first).items()))
    print("guard's distance then:", np.percentile([f[1] for f in first], [10, 50, 90]), "seconds until caught:", np.percentile([f[2] for f in first], [10, 50, 90]))
    print("way ahead was watched just before:", np.mean([f[5] for f in first]), "ways that were watched, of 8:", np.mean([f[4] for f in first]))
    for header, story in [r for r in runs if r[0][CAUGHT] > 0][:args.stories]:
        print("--- caught at", header[CLOCK])
        for now, choice, clock, done in story[-22:]:
            guards = now[GUARDS].reshape(5, 13)
            peeps = "".join(str(int(x)) for x in now[PEEPS])
            told = " ".join(f"({g[1]*10:.1f},{g[2]*10:.1f} face {g[4]:.1f},{g[5]:.1f}{' CHASE' if g[9] else ' search' if g[8] else ''}{' los' if g[10] else ''}{' area' if g[11] else ''})" for g in guards if g[0])
            print(f"{done:4.0%} {NAMES[choice]:<11} ahead {now[0]:.1f},{now[1]:.1f} seen1.5 {peeps[:8]} seen3 {peeps[8:16]} way {peeps[16:]} | {told}")
