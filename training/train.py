"""Teaches the pilot to play, by PPO (reinforcement learning) in many copies of the game at once.

    python train.py overnight --hours 7
    python train.py overnight --hours 7 --resume     carries on after a stop

It first copies the bot that follows the shortest way, then learns to stay out of sight. It starts with the
diner and takes on another set of levels when it's good enough at the ones it has, or their time is up. With
--grow it starts from an older pilot instead, and plays every level from the beginning. See README.md.
"""

import argparse
import json
import os
import random
import time
from collections import deque
from pathlib import Path

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np
import torch
from torch.nn import functional as F

from brain import Brain, follow_the_way
from games import ROOT, Fleet
from layout import CHOICES, GIVEN_UP, LEVELS, OVER, PART_WAY, REWARD, START, USUAL, VARIED, WON
from teacher import TeacherPool
from trials import run_trials, table, win_rate

EVERYTHING = list(range(25))
# Name, levels, the share of the time it ends by, and the win rate that ends it sooner.
STAGES = [
    ("diner", [0], 0.05, 0.90),
    ("restaurants", list(range(5)), 0.17, 0.80),
    ("offices", list(range(10)), 0.31, 0.75),
    ("building sites", list(range(15)), 0.46, 0.75),
    ("museums", list(range(20)), 0.60, 0.75),
    ("everything", EVERYTHING, 1.0, None),
]

DECISIONS = 24576  # per round, enough for a few runs of every level
EPOCHS = 6
BATCH = 2048
DISCOUNT = 0.998  # looks about 50 seconds ahead
TRACE = 0.95
CLIP = 0.2
RATE = 2.5e-4
LAST_RATE = 4e-5
WANDER = 0.01  # the entropy bonus
LAST_WANDER = 0.002
TOO_FAR = 0.03  # the KL divergence that ends a round's learning
EASE_OFF = 0.75  # the share of the time after which the rates come down
FRESH = 3600.0  # seconds before a game is started again, in case it leaks
# A little at random does better than always taking the best choice, which can go round in circles.
TRIAL_TEMPERATURE = 0.5
STARTS = [USUAL, VARIED, PART_WAY]
START_CHANCES = [0.15, 0.50, 0.35]
# For levels it hardly ever wins, so that it finds out what the ends of them are like.
HARD_START_CHANCES = [0.10, 0.25, 0.65]
WARM_UP = 5  # rounds in which only the critic learns, at the start and after being taught


class Trainer:
    def __init__(self, args):
        self.args = args
        self.folder = Path(__file__).parent / "runs" / args.name
        self.folder.mkdir(parents=True, exist_ok=True)
        self.brain = Brain()
        self.optimiser = torch.optim.Adam(self.brain.parameters(), RATE, eps=1e-5)
        self.stage = self.round = self.decisions = 0
        self.spent = 0.0  # seconds, over every start
        self.best = -1.0
        self.last_trial = 0.0
        self.recent = {i: deque(maxlen=60) for i in range(len(LEVELS))}
        self.part_way = {i: deque(maxlen=60) for i in range(len(LEVELS))}
        self.warm_until = WARM_UP
        self.pending = {}
        checkpoint = self.folder / "latest.pt"
        self.is_new = not (args.resume and checkpoint.exists())
        if not self.is_new:
            saved = torch.load(checkpoint, weights_only=True)
            self.brain.load_state_dict(saved["brain"])
            self.optimiser.load_state_dict(saved["optimiser"])
            for name in ("stage", "round", "decisions", "spent", "best", "last_trial"):
                setattr(self, name, saved[name])
            self.warm_until = saved.get("warm_until", 0)
            for level, wins in saved["recent"].items():
                self.recent[level].extend(wins)
        elif args.grow:
            self.brain.grow_from(torch.load(args.grow, weights_only=True)["brain"])
            self.stage = len(STAGES) - 1
            self.warm_until = WARM_UP * 2
            self.is_new = False
        self.began = time.time() - self.spent
        self.quick = self.brain.quick()
        self.fleet = Fleet(args.games, self.folder / "logs", self.pick, ["tell"])
        self.asking = []  # whose turn it is
        self.on_end = None

    # -- the plan ---------------------------------------------------------------------

    @property
    def share(self):
        return (time.time() - self.began) / (self.args.hours * 3600)

    def pick(self, _index):
        """Another run: more often a level it does badly in."""
        levels = STAGES[self.stage][1]
        chances = [1.15 - self.won_lately(level) for level in levels]
        level = random.choices(levels, chances)[0]
        return level, random.choices(STARTS, HARD_START_CHANCES if self.won_lately(level) < 0.2 else START_CHANCES)[0]

    def won_lately(self, level):
        wins = self.recent[level]
        return sum(wins) / len(wins) if len(wins) >= 10 else 0.0

    def move_on(self):
        name, levels, end, enough = STAGES[self.stage]
        if enough is None:
            return
        average = np.mean([self.won_lately(level) for level in levels])
        if self.share < end and not (average >= enough and all(len(self.recent[level]) >= 40 for level in levels)):
            return
        self.say(f"Stage '{name}' over at {average:.0%} won")
        self.stage += 1
        self.say(f"Stage '{STAGES[self.stage][0]}' begins")

    def say(self, text):
        line = f"[{(time.time() - self.began) / 60:6.1f} min] {text}"
        print(line, flush=True)
        with open(self.folder / "progress.log", "a", encoding="utf-8") as log:
            log.write(line + "\n")

    # -- playing ----------------------------------------------------------------------

    def play(self, count, act, at_once=1):
        """Has everyone play until they've made `count` decisions between them. `act` gives what to do and
        what to remember of it, for at least `at_once` games at a time, for when it's slow but can do several
        together. Gives a list of what each game remembers, in order."""
        memories = [[] for _ in self.fleet.games]
        made = 0

        def answer(indices):
            seen = np.stack([self.fleet.waiting[i] for i in indices])
            levels = np.array([self.fleet.playing[i][0] for i in indices])
            self.asking = indices
            choices, notes = act(seen, levels)
            for row, index in enumerate(indices):
                self.pending[index] = {"senses": seen[row], "level": levels[row], "choice": choices[row], **{k: v[row] for k, v in notes.items()}}
                if not self.fleet.say(index, int(choices[row])):
                    self.pending.pop(index, None)

        ready = list(self.fleet.waiting)
        while True:
            if ready and made < count and (len(ready) >= at_once or not self.fleet.thinking):
                answer(ready)
                ready = []
            if not self.fleet.thinking:
                break
            for index, header, _, _ in self.fleet.listen():
                memory = self.pending.pop(index, None)
                if header is None:
                    # It crashed: what it did before that can't be joined to what it does next.
                    if memories[index]:
                        memories[index][-1]["cut"] = True
                    continue
                if memory is None:
                    ready.append(index)
                    continue
                memory["reward"] = header[REWARD]
                # Giving up is an ending like any other. It mustn't look as if the run could have gone on.
                memory["over"] = bool(header[OVER] or header[GIVEN_UP])
                memories[index].append(memory)
                made += 1
                if header[OVER] or header[GIVEN_UP]:
                    level, start = int(memory["level"]), int(header[START])
                    (self.part_way if start == PART_WAY else self.recent)[level].append(float(header[WON]))
                    if self.on_end:
                        self.on_end(index)
                    if time.time() - self.fleet.born[index] > FRESH + index * 60:
                        self.fleet.restart(index)
                        continue
                ready.append(index)
            if made >= count:
                ready = []
        self.decisions += made
        return memories

    def act(self, senses, levels):
        choices, chances = self.quick.choose(senses)
        return choices, {"chance": chances, "value": self.quick.value(senses, levels)}

    def weigh_up(self, memories):
        """The advantage of each decision, and the return the critic should have expected (GAE)."""
        for index, run in enumerate(memories):
            advantage, value = 0.0, 0.0
            if run and index in self.fleet.waiting:
                value = self.quick.value(self.fleet.waiting[index][None], np.array([self.fleet.playing[index][0]]))[0]
            for memory in reversed(run):
                if memory["over"]:
                    advantage, value = 0.0, 0.0
                elif memory.get("cut"):
                    advantage, value = 0.0, memory["value"]
                surprise = memory["reward"] + DISCOUNT * value - memory["value"]
                advantage = surprise + DISCOUNT * TRACE * advantage
                value = memory["value"]
                memory["advantage"] = advantage
        return [memory for run in memories for memory in run]

    # -- learning ---------------------------------------------------------------------

    def copy_the_bot(self):
        self.say("Copying the bot")

        def act(senses, _levels):
            shown = follow_the_way(senses)
            wild = np.random.random(len(senses)) < 0.15
            return np.where(wild, np.random.randint(0, CHOICES, len(senses)), shown), {"shown": shown}

        stage, self.stage = self.stage, len(STAGES) - 1
        lessons = [memory for run in self.play(self.args.lessons, act) for memory in run]
        self.stage = stage
        senses = np.stack([memory["senses"] for memory in lessons])
        self.brain.fit_normal(senses)
        inputs = self.brain.normal(torch.as_tensor(senses))
        shown = torch.as_tensor(np.array([memory["shown"] for memory in lessons]))
        for _ in range(12):
            for rows in torch.randperm(len(shown)).split(1024):
                # Smoothed, so that it's still willing to try something else.
                loss = F.cross_entropy(self.brain.policy(inputs[rows]), shown[rows], label_smoothing=0.15)
                self.optimiser.zero_grad()
                loss.backward()
                self.optimiser.step()
        with torch.no_grad():
            right = (self.brain.policy(inputs).argmax(1) == shown).float().mean().item()
        self.say(f"Copied the bot from {len(lessons)} decisions: agrees {right:.0%} of the time")
        self.optimiser = torch.optim.Adam(self.brain.parameters(), RATE, eps=1e-5)
        self.quick = self.brain.quick()
        for wins in self.recent.values():
            wins.clear()
        self.fleet.drop_all()

    def be_taught(self, count):
        """Has it copy the teacher (teacher.py), in all the levels. The teacher shows it
        the way for a while. After that it plays half of the runs itself, and the teacher says what it would
        have done, so that it learns how to get out of the trouble it gets itself into."""
        ROUNDS = 4
        self.stage = len(STAGES) - 1
        teachers = TeacherPool(len(self.fleet.games))
        is_driving = {}

        def begin(index):
            teachers.begin(index)
            is_driving[index] = random.random() < (0.0 if lesson == 0 else 0.6)

        def act(senses, levels):
            shown = teachers.show(self.asking, levels, [self.fleet.games[i].told for i in self.asking])
            teacher_choices = (shown / np.maximum(shown.max(1, keepdims=True), 1e-9) * np.random.random(shown.shape)).argmax(1)
            choices = np.where([is_driving.get(i, False) for i in self.asking], self.quick.choose(senses)[0], teacher_choices)
            is_kept = np.isin(levels, [level - 1 for level in self.args.keep])
            shown = np.where(is_kept[:, None], self.quick.odds(senses), shown).astype(np.float32)
            wild = np.random.random(len(senses)) < 0.05
            return np.where(wild, np.random.randint(0, CHOICES, len(senses)), choices), {"shown": shown}

        lessons = []
        self.on_end = begin
        try:
            for lesson in range(ROUNDS):
                for index in range(len(self.fleet.games)):
                    begin(index)
                self.fleet.drop_all()
                self.pending.clear()
                began = self.decisions
                lessons += [memory for run in self.play(count // ROUNDS, act, len(self.fleet.games) * 3 // 4) for memory in run]
                inputs = self.brain.normal(torch.as_tensor(np.stack([memory["senses"] for memory in lessons])))
                shown = torch.as_tensor(np.stack([memory["shown"] for memory in lessons]))
                for _ in range(8 if lesson < ROUNDS - 1 else 14):
                    losses = []
                    for rows in torch.randperm(len(shown)).split(1024):
                        loss = F.cross_entropy(self.brain.policy(inputs[rows]), shown[rows])
                        self.optimiser.zero_grad()
                        loss.backward()
                        self.optimiser.step()
                        losses.append(loss.item())
                self.quick = self.brain.quick()
                won = " ".join(f"{level + 1}:{self.won_lately(level):.0%}" for level in STAGES[self.stage][1])
                self.say(f"Lesson {lesson + 1}, {self.decisions - began} decisions: loss {np.mean(losses):.3f} | {won}")
        finally:
            self.on_end = None
            teachers.stop()
        self.optimiser = torch.optim.Adam(self.brain.parameters(), RATE, eps=1e-5)
        self.warm_until = self.round + WARM_UP * 3
        for wins in [*self.recent.values(), *self.part_way.values()]:
            wins.clear()
        self.fleet.drop_all()
        self.pending.clear()
        self.best = -1.0
        self.save("latest")
        self.keep_if_best(6)
        self.save("latest")

    def learn(self, memories):
        def column(name, kind):
            return torch.as_tensor(np.array([memory[name] for memory in memories], kind))
        senses = self.brain.normal(torch.as_tensor(np.stack([memory["senses"] for memory in memories])))
        levels = F.one_hot(column("level", np.int64), len(LEVELS)).float()
        choices, chances = column("choice", np.int64), column("chance", np.float32)
        values, advantages = column("value", np.float32), column("advantage", np.float32)
        returns = values + advantages
        advantages = (advantages - advantages.mean()) / (advantages.std() + 1e-6)
        late = max(0.0, (self.share - EASE_OFF) / (1.0 - EASE_OFF))
        wander = WANDER + (LAST_WANDER - WANDER) * min(late, 1.0)
        for group in self.optimiser.param_groups:
            group["lr"] = RATE + (LAST_RATE - RATE) * min(late, 1.0)
        # The critic knows nothing at first, so it goes first.
        is_policy_learning = self.round >= self.warm_until
        far, spread = 0.0, 0.0
        for _ in range(EPOCHS):
            distances = []
            for rows in torch.randperm(len(memories)).split(BATCH):
                if len(rows) < BATCH // 4:
                    continue
                guess = self.brain.critic(torch.cat([senses[rows], levels[rows]], 1))[:, 0]
                loss = 0.5 * F.smooth_l1_loss(guess, returns[rows])
                if is_policy_learning:
                    odds = F.log_softmax(self.brain.policy(senses[rows]), 1)
                    change = odds.gather(1, choices[rows, None])[:, 0] - chances[rows]
                    ratio = change.exp()
                    gain = torch.minimum(ratio * advantages[rows], ratio.clamp(1 - CLIP, 1 + CLIP) * advantages[rows]).mean()
                    entropy = -(odds.exp() * odds).sum(1).mean()
                    loss = loss - gain - wander * entropy
                    distances.append((ratio - 1 - change).mean().item())
                    spread = entropy.item()
                self.optimiser.zero_grad()
                loss.backward()
                torch.nn.utils.clip_grad_norm_(self.brain.parameters(), 0.5)
                self.optimiser.step()
            far = float(np.mean(distances)) if distances else 0.0
            if far > TOO_FAR:
                break
        self.quick = self.brain.quick()
        explained = 1.0 - (returns - values).var().item() / max(returns.var().item(), 1e-6)
        return {"kl": far, "entropy": spread, "explained": explained}

    # -- keeping track ----------------------------------------------------------------

    def try_out(self, name, levels, runs, temperature=0.0):
        results = run_trials(self.fleet, lambda senses: self.quick.choose(senses, temperature)[0], [(level, VARIED) for level in levels for _ in range(runs)])
        self.pending.clear()
        self.fleet.drop_all()
        self.say(f"Trial: {name} (temperature {temperature})\n{table(results)}")
        with open(self.folder / "trials.jsonl", "a", encoding="utf-8") as log:
            log.write(json.dumps({"name": name, "minutes": (time.time() - self.began) / 60, "stage": STAGES[self.stage][0], "decisions": self.decisions,
                                  "temperature": temperature, "won": {LEVELS[level]: float(np.mean([row[WON] for row in rows])) for level, rows in sorted(results.items())}}) + "\n")
        return win_rate(results)

    def save(self, name):
        spare = self.folder / f"{name}.tmp"
        torch.save({"brain": self.brain.state_dict(), "optimiser": self.optimiser.state_dict(), "stage": self.stage, "round": self.round,
                    "decisions": self.decisions, "spent": time.time() - self.began, "best": self.best, "last_trial": self.last_trial, "warm_until": self.warm_until,
                    "recent": {level: list(wins) for level, wins in self.recent.items()}}, spare)
        spare.replace(self.folder / f"{name}.pt")

    def keep_if_best(self, runs):
        won = self.try_out("all levels", EVERYTHING, runs, TRIAL_TEMPERATURE)
        self.last_trial = time.time() - self.began
        if won > self.best:
            self.best = won
            self.save("best")
            self.hand_over(TRIAL_TEMPERATURE, won, self.decisions)
            self.say(f"Best yet: {won:.0%}")

    def hand_over(self, temperature, won, decisions, is_final=False):
        paths = [self.folder / "pilot_brain.json"] + ([ROOT / "scenes" / "ai" / "pilot_brain.json"] if self.args.deliver and is_final else [])
        for path in paths:
            self.brain.export(path, temperature, f"{won:.0%} won over all the levels, after {decisions:,} decisions")

    def run(self):
        if self.is_new:
            self.copy_the_bot()
        while self.share < 1.0:
            began = time.time()
            memories = self.weigh_up(self.play(DECISIONS, self.act))
            played = time.time()
            notes = self.learn(memories)
            self.round += 1
            if self.round % 10 == 0:
                levels = STAGES[self.stage][1]
                # From the start, then from part of the way.
                won = " ".join(f"{level + 1}:{self.won_lately(level):.0%}/{np.mean(self.part_way[level] or [0]):.0%}" for level in levels)
                self.say(f"round {self.round} {self.decisions / 1e6:.2f}M {len(memories) / (played - began):.0f}/s "
                         f"learn {time.time() - played:.1f}s reward {np.mean([m['reward'] for m in memories]) * 100:.2f} kl {notes['kl']:.3f} "
                         f"entropy {notes['entropy']:.2f} explained {notes['explained']:.2f} crashes {self.fleet.crashes} | {won}")
                self.save("latest")
            self.move_on()
            if time.time() - self.began - self.last_trial > self.args.trial_every * 60:
                self.keep_if_best(6)
        self.say("Out of time")
        self.keep_if_best(8)
        self.save("latest")

    def finish(self):
        """Scores the best one properly, both ways of choosing, and gives it to the game."""
        saved = torch.load(self.folder / "best.pt", weights_only=True)
        self.brain.load_state_dict(saved["brain"])
        self.quick = self.brain.quick()
        scores = {temperature: self.try_out("final", EVERYTHING, self.args.final_runs, temperature) for temperature in (0.0, TRIAL_TEMPERATURE)}
        temperature = max(scores, key=scores.get)
        self.hand_over(temperature, scores[temperature], saved["decisions"], True)
        self.say(f"Finished: {scores[temperature]:.0%} won at temperature {temperature}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("name")
    parser.add_argument("--hours", type=float, default=7.0)
    parser.add_argument("--games", type=int, default=12)
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--lessons", type=int, default=80000, help="decisions of the bot's to copy")
    parser.add_argument("--trial-every", type=float, default=35, help="minutes")
    parser.add_argument("--final-runs", type=int, default=30, help="per level, each way")
    parser.add_argument("--teach", type=int, default=0, help="only have the teacher teach it, for this many decisions")
    parser.add_argument("--keep", type=int, nargs="*", default=[], help="levels it's better at than the teacher, to go on playing its own way")
    parser.add_argument("--grow", help="a checkpoint to start from, which may have fewer senses")
    parser.add_argument("--deliver", action="store_true", help="put the best in scenes/ai/ for the game to use, at the end")
    arguments = parser.parse_args()
    torch.set_num_threads(8)
    trainer = Trainer(arguments)
    try:
        if arguments.teach:
            trainer.be_taught(arguments.teach)
            raise SystemExit
        trainer.run()
        trainer.finish()
    finally:
        trainer.fleet.stop()
