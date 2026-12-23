"""A teacher for the pilot: it knows the guards' rounds, and works out a way past them by looking ahead in time.

    python teacher.py --levels 1 2 --runs 20        how good it is

It needs what tools/ai/record_rounds.gd wrote down in runs/rounds. For every moment of the next few seconds it
knows roughly where each guard will be and what he'll be able to see, where each camera will be looking, and
where the platforms, lifts and moving walls will be. Working backwards from the end of that, it finds what each
spot costs at each moment, in seconds: the time to finish the level from there, and more for being seen. Then it
takes the cheapest way. It knows nothing of light switches, uniforms or how to turn cameras off.

The pilot never gets to know any of this. It has to learn to do the same from what it can see for itself.
"""

import argparse
import multiprocessing
import time
from collections import defaultdict, namedtuple
from pathlib import Path

import numpy as np

from layout import CHOICES

ROUNDS = Path(__file__).parent / "runs" / "rounds"
STEP = 0.2  # metres, PilotMap.STEP
LEFT, TOP = -22.0, -36.0  # PilotMap.AREA
FAR = 1 << 29
COST_PER_SECOND = 50.0 * 5.0  # PilotMap.COST_PER_METRE, at the player's speed
DECK = 2.3
RIDE = 2
DECKS, LIFT, WALL = range(3)  # what a mover is, in the recording

TICK = STEP / 5.0  # how long he takes to cross a cell
POSE = 0.2  # seconds between the poses in the recording
POSES = 33  # how many of them it looks ahead
TICKS = round(POSE / TICK)
REACH = 44  # how far around him it looks, in cells

SEEN = 6.0  # what each second in somebody's view costs, in seconds: it hardly ever stops there
CLOSE = 40.0  # and right beside him
FORGET = 1.2  # how many seconds ahead a guard who's after him matters
PATIENCE = 6.0  # after waiting about this many seconds he starts to take more risks
NARROW = 0.4  # and beside a wall
HURRY = 0.25  # and for each second there still is to go, or he'd always put off setting out
STUCK = 1000.0
SHUT = 100.0  # to be where there's a wall at the moment, or no platform
FILMED = 4.0  # what each second in a camera's view costs
BODY = 0.3  # the player's radius
BEHIND = 15.0  # right beside somebody who can't see him, for the moment: he may be about to open a door
UNSURE = 0.5  # how much of a danger counts just beside it, and just before and after


GUARDS_AT, MOVERS_AT, CAMERAS_AT = 4, 4 + 7 * 9, 4 + 7 * 9 + 8  # in what the teacher's told
Mover = namedtuple("Mover", "kind half places")
Camera = namedtuple("Camera", "place views")


def unpack(numbers):
    """Lists that were written one after another, each after its length."""
    lists, i = [], 0
    while i < len(numbers):
        lists.append(numbers[i + 1:i + 1 + numbers[i]])
        i += 1 + numbers[i]
    return lists


class Level:
    def __init__(self, path):
        with open(path, "rb") as file:
            count = np.fromfile(file, np.int32, 1)[0]
            numbers = np.fromfile(file, np.int32, count)
            wide, deep, layers, things, guards, poses = numbers[:6]
            self.wide, self.deep = int(wide), int(deep)
            at = 6
            self.speeds = numbers[at:at + guards] / 1000.0
            at += guards
            rest = numbers[at:at + things]
            at += things
            size = wide * deep * layers
            fields = numbers[at:at + things * size].reshape(things, layers, deep, wide)
            at += things * size
            self.views = []
            for _ in range(guards):
                length = numbers[at]
                self.views.append(unpack(numbers[at + 1:at + 1 + length]))
                at += 1 + length
            self.cells = np.fromfile(file, np.uint8, size).reshape(layers, deep, wide)
            self.rounds = np.fromfile(file, np.float32, guards * poses * 4).reshape(guards, poses, 4)
            self.movers, self.cameras = [], []
            for _ in range(np.fromfile(file, np.int32, 1)[0]):
                kind, count = np.fromfile(file, np.int32, 2)
                half = np.fromfile(file, np.float32, 2)
                self.movers.append(Mover(int(kind), half, np.fromfile(file, np.float32, count * 3).reshape(count, 3)))
            for _ in range(np.fromfile(file, np.int32, 1)[0]):
                place = np.fromfile(file, np.float32, 2)
                self.cameras.append(Camera(place, unpack(np.fromfile(file, np.int32, np.fromfile(file, np.int32, 1)[0]))))
        # Seconds to finish the level from each cell, for each thing he might be off to.
        self.left = np.where(fields < FAR, (fields + rest[:, None, None, None]) / COST_PER_SECOND, STUCK).astype(np.float32)
        self.there = fields == 0
        self.things = int(things)


def spread(cost, is_straight, rows, columns, out):
    """The least of each cell and its neighbours, where `cost` has a border of one cell. Every other step he
    can't go diagonally, or he'd go too fast."""
    np.minimum(cost[..., :-2, :], cost[..., 2:, :], out=rows)
    np.minimum(rows, cost[..., 1:-1, :], out=rows)
    if is_straight:
        np.minimum(cost[..., 1:-1, :-2], cost[..., 1:-1, 2:], out=columns)
        np.minimum(columns, rows[..., 1:-1], out=out)
    else:
        np.minimum(rows[..., :-2], rows[..., 2:], out=columns)
        np.minimum(columns, rows[..., 1:-1], out=out)


def is_hidden(x, z, from_x, from_z, wall_x, wall_z, half):
    """Which of some places a wall hides from somebody: the line between them goes through it."""
    enters, leaves = np.zeros_like(x), np.ones_like(x)
    for to, start, middle, reach in ((x, from_x, wall_x, half[0]), (z, from_z, wall_z, half[1])):
        way = to - start
        way = np.where(np.abs(way) < 1e-6, 1e-6, way)
        one, other = (middle - reach - start) / way, (middle + reach - start) / way
        enters, leaves = np.maximum(enters, np.minimum(one, other)), np.minimum(leaves, np.maximum(one, other))
    return enters < leaves


class Teacher:
    def __init__(self):
        self.levels = {}
        self.waits = {}  # game: [the least there's been left to do, decisions since]

    def level(self, index):
        if index not in self.levels:
            self.levels[index] = Level(ROUNDS / f"{index}.rounds")
        return self.levels[index]

    def begin(self, game):
        self.waits.pop(game, None)

    def show(self, game, index, told):
        """How good each choice is, as chances that add up to 1. `game` is whose turn it is, and `index` the level."""
        level = self.level(index)
        way = self._plan(level, told, game)
        shown = np.zeros(CHOICES, np.float32)
        if np.hypot(*way) < 0.17:
            shown[0] = 1.0
            return shown
        turn = np.arctan2(way[0], -way[1]) % (2 * np.pi) / (np.pi / 4)
        first = int(turn)
        shown[1 + first % 8] = 1.0 - (turn - first)
        shown[1 + (first + 1) % 8] = turn - first
        return shown

    def _plan(self, level, told, game):
        """Which way to go, as x and z in metres."""
        x, y, z, thing = told[:4]
        thing = int(thing)
        layers = len(level.cells)
        layer = 1 if layers > 1 and y > DECK / 2 else 0
        column, row = int((x - LEFT) / STEP), int((z - TOP) / STEP)
        # The window starts on an even cell, because the guards' views are in blocks of two.
        top, left = max(row - REACH, 0) // 2 * 2, max(column - REACH, 0) // 2 * 2
        bottom, right = min(row + REACH, level.deep) // 2 * 2, min(column + REACH, level.wide) // 2 * 2
        window = (slice(None), slice(top, bottom), slice(left, right))
        now = level.left[(thing,) + window]
        here = self._stand(now[layer], row - top, column - left)
        if here is None:
            return 0.0, 0.0
        wait = self.waits.setdefault(game, [1e9, 0])
        wait[1] += 1
        if now[layer][here] < wait[0] - 0.2:
            wait[:] = now[layer][here], 0
        risk = np.exp(-max(wait[1] / 10 - PATIENCE, 0.0) / PATIENCE)
        # What he's off to now, and what's next, so that it knows the way out before it goes in.
        left_to_go = level.left[[thing, min(thing + 1, level.things - 1)]][(slice(None),) + window]
        blocked = left_to_go >= STUCK
        is_last = thing == level.things - 1
        danger = self._danger(level, told, top, left, bottom, right) * risk
        _, _, high, wide = left_to_go.shape
        cost = np.full((2, layers, high + 2, wide + 2), STUCK, np.float32)
        inner = cost[..., 1:-1, 1:-1]
        inner[:] = left_to_go
        walls = np.ones_like(cost)
        walls[..., 1:-1, 1:-1] = blocked
        rows, columns = np.empty((2, layers, high, wide + 2), np.float32), np.empty((2, layers, high, wide), np.float32)
        least = np.empty((2, layers, high, wide), np.float32)
        spread(-walls, False, rows, columns, least)
        # Never worth it to go through a wall, whatever's behind him.
        beside = -least * NARROW * TICK + blocked * STUCK + np.where(blocked, 0.0, left_to_go) * HURRY * TICK
        # Where only a platform makes it possible to stand.
        gaps = np.where(level.cells[window] == RIDE, np.float32(SHUT), np.float32(0.0))
        there = np.nonzero(level.there[(thing,) + window])
        movers = self._movers(level, told, top, left, high, wide)
        kept = []
        for pose in range(POSES - 1, -1, -1):
            open_price = beside.copy()
            open_price[:, 0] += danger[pose] * TICK
            shut_price = open_price + gaps
            for tick in range(TICKS - 1, -1, -1):
                at = pose * TICKS + tick
                spread(cost, tick % 2 == 0, rows, columns, least)
                price = shut_price.copy() if movers else shut_price
                for kind, boxes, rings, heights in movers:
                    box = boxes[at]
                    if kind == WALL:
                        price[(slice(None), 0) + box] += SHUT
                    elif kind == DECKS:
                        price[(slice(None), 0) + box] = open_price[(slice(None), 0) + box]
                    else:
                        # He's on whichever level it's nearer to, and can only get on or off when it's there.
                        on, soon = int(heights[at] > DECK / 2), int(heights[at + 1] > DECK / 2)
                        if on != soon:
                            least[(slice(None), on) + box] = least[(slice(None), soon) + box]
                        ring, inside = rings[at], open_price[(slice(None), on) + box].copy()
                        price[(slice(None), 1 - on) + box] = open_price[(slice(None), 1 - on) + box] + SHUT
                        if abs(heights[at] - on * DECK) > 0.25:
                            price[(slice(None), on) + ring] += SHUT
                            if on:
                                # They can see him as soon as he's on the way down.
                                inside += danger[pose][box] * TICK
                        price[(slice(None), on) + box] = inside
                np.add(least, price, out=inner)
                # Once he's there he goes for the next one.
                inner[0][there] = 0.0 if is_last else inner[1][there]
                if pose == 0:
                    kept.append(np.minimum(inner[0, layer], STUCK))
        # Follow it for a moment.
        at_row, at_column = here
        for tick in range(1, TICKS):
            costs = kept[TICKS - 1 - tick]
            best = (costs[at_row, at_column] - 1e-4, at_row, at_column)
            for down in (-1, 0, 1):
                for across in (-1, 0, 1):
                    r, c = at_row + down, at_column + across
                    if 0 <= r < costs.shape[0] and 0 <= c < costs.shape[1] and costs[r, c] < best[0]:
                        best = (costs[r, c], r, c)
            _, at_row, at_column = best
        carried = self._carried(level, told)
        if (at_row, at_column) == here and carried is None:
            return 0.0, 0.0
        across, down = carried or (0.0, 0.0)
        return LEFT + (left + at_column + 0.5) * STEP - x - across, TOP + (top + at_row + 0.5) * STEP - z - down

    @staticmethod
    def _movers(level, told, top, left, high, wide):
        """The cells that each platform, lift and moving wall fills at each tick ahead."""
        movers = []
        for mover, clock in zip(level.movers, told[MOVERS_AT:]):
            places = mover.places[(int(clock / TICK) + np.arange(POSES * TICKS + 1)) % len(mover.places)]
            across, down = mover.half + BODY if mover.kind == WALL else (1.0, 1.0)
            edges = np.stack([(places[:, 2] - down - TOP) / STEP - top, (places[:, 2] + down - TOP) / STEP - top,
                              (places[:, 0] - across - LEFT) / STEP - left, (places[:, 0] + across - LEFT) / STEP - left], 1)
            edges = np.rint(edges).astype(int)
            if (edges[:, 1] < 0).all() or (edges[:, 0] > high).all() or (edges[:, 3] < 0).all() or (edges[:, 2] > wide).all():
                continue
            def boxes(out):
                return [(slice(max(a - out, 0), max(b + out, 0)), slice(max(c - out, 0), max(d + out, 0))) for a, b, c, d in edges.tolist()]
            movers.append((mover.kind, boxes(0), boxes(2) if mover.kind == LIFT else None, places[:, 1]))
        # Walls last: one can stand where a platform goes.
        return sorted(movers, key=lambda mover: mover[0])

    @staticmethod
    def _carried(level, told):
        """How far the platform he's on takes him in the time that he follows the plan, or None."""
        for mover, clock in zip(level.movers, told[MOVERS_AT:]):
            at = int(clock / TICK)
            place = mover.places[at % len(mover.places)]
            if mover.kind == DECKS and abs(place[0] - told[0]) < 1.1 and abs(place[2] - told[2]) < 1.1 and abs(place[1] - told[1]) < 0.4:
                move = mover.places[(at + TICKS - 1) % len(mover.places)] - place
                return float(move[0]), float(move[2])
        return None

    @staticmethod
    def _stand(now, row, column):
        best, least = None, 1e9
        for down in range(-3, 4):
            for across in range(-3, 4):
                r, c = row + down, column + across
                if 0 <= r < now.shape[0] and 0 <= c < now.shape[1] and now[r, c] < STUCK and down * down + across * across < least:
                    best, least = (r, c), down * down + across * across
        return best

    @staticmethod
    def _danger(level, told, top, left, bottom, right):
        """What a second in each cell on the ground costs, for each pose ahead."""
        rows, columns = (bottom - top) // 2, (right - left) // 2
        danger = np.zeros((POSES, rows, columns), np.float32)
        z = TOP + (top + 1 + 2 * np.arange(rows)) * STEP
        x = LEFT + (left + 1 + 2 * np.arange(columns)) * STEP
        walls = [(mover, int(clock / TICK)) for mover, clock in zip(level.movers, told[MOVERS_AT:]) if mover.kind == WALL]

        def in_view(blocks, pose, from_x, from_z):
            """The blocks in the window that he'd be seen in, and how far off they are."""
            r, c = blocks // (level.wide // 2) - top // 2, blocks % (level.wide // 2) - left // 2
            inside = (r >= 0) & (r < rows) & (c >= 0) & (c < columns)
            r, c = r[inside], c[inside]
            for wall, clock in walls:
                place = wall.places[(clock + pose * TICKS) % len(wall.places)]
                if abs(place[0] - from_x) + abs(place[2] - from_z) < 12:
                    shown = ~is_hidden(x[c], z[r], from_x, from_z, place[0], place[2], wall.half)
                    r, c = r[shown], c[shown]
            return r, c, np.hypot(z[r] - from_z, x[c] - from_x)

        for camera, (is_on, clock) in zip(level.cameras, told[CAMERAS_AT:].reshape(-1, 2)):
            if not is_on or abs(camera.place[0] - told[0]) > 16 or abs(camera.place[1] - told[2]) > 16:
                continue
            for pose in range(POSES):
                r, c, _ = in_view(camera.views[(int(clock / POSE) + pose) % len(camera.views)], pose, *camera.place)
                danger[pose, r, c] += FILMED
        for i, (there, gx, gz, stop, alertness, is_fooled, turn) in enumerate(told[GUARDS_AT:MOVERS_AT].reshape(-1, 7)):
            if not there or is_fooled or abs(gx - told[0]) > 18 or abs(gz - told[2]) > 18:
                continue
            far = np.hypot(z[:, None] - gz, x[None] - gx)
            after = np.arange(POSES)[:, None, None] * POSE
            poses = level.rounds[i]
            off = (poses[:, 0] - gx) ** 2 + (poses[:, 1] - gz) ** 2 + 100.0 * (poses[:, 3] != stop) + 0.3 * (1.0 - np.cos(poses[:, 2] - turn))
            is_lost = off.min() > 0.7
            if alertness >= 1 or is_lost:
                # He could go anywhere, but he's not as quick as the player.
                gap = far[None] - level.speeds[i] * np.minimum(after, 2.4) * (0.8 if alertness >= 1 else 0.4)
                danger += CLOSE * np.exp(-np.maximum(gap - 0.9, 0.0) / 0.35) * np.exp(-after / FORGET)
                if alertness >= 2 or is_lost:
                    continue
            # The first time round that he's about there, so that there's plenty of recording left.
            first = int(np.argmax(off < off.min() + 0.05))
            for pose in range(POSES):
                place = min(first + pose, len(poses) - 1)
                r, c, far = in_view(level.views[i][place], pose, poses[place, 0], poses[place, 1])
                around = np.hypot(z[:, None] - poses[place, 1], x[None] - poses[place, 0])
                danger[pose] += BEHIND * np.exp(-np.maximum(around - 1.0, 0.0) / 0.2)
                danger[pose, r, c] += SEEN * (1.0 + np.maximum(3.5 - far, 0.0)) + CLOSE * np.exp(-np.maximum(far - 1.0, 0.0) / 0.3)
        beside = np.pad(danger, 1)
        beside = np.maximum.reduce([beside[:-2, 1:-1, 1:-1], beside[2:, 1:-1, 1:-1], beside[1:-1, :-2, 1:-1], beside[1:-1, 2:, 1:-1],
                                    beside[1:-1, 1:-1, :-2], beside[1:-1, 1:-1, 2:]])
        return np.maximum(danger, beside * UNSURE).repeat(2, 1).repeat(2, 2)


def _teach(pipe):
    teacher = Teacher()
    while True:
        asked = pipe.recv()
        if asked is None:
            return
        if asked == "begin":
            teacher.begin(0)
        else:
            pipe.send(teacher.show(0, *asked))


class TeacherPool:
    """A teacher for each game, in processes of their own because they take a while to think."""

    def __init__(self, count):
        self.pipes, self.processes = [], []
        for _ in range(count):
            ours, theirs = multiprocessing.Pipe()
            process = multiprocessing.Process(target=_teach, args=(theirs,), daemon=True)
            process.start()
            self.pipes.append(ours)
            self.processes.append(process)

    def begin(self, game):
        self.pipes[game].send("begin")

    def show(self, games, levels, told):
        for game, level, secrets in zip(games, levels, told):
            self.pipes[game].send((int(level), secrets))
        return np.stack([self.pipes[game].recv() for game in games])

    def stop(self):
        for pipe, process in zip(self.pipes, self.processes):
            pipe.send(None)
            process.join(5)


if __name__ == "__main__":
    from games import Fleet
    from layout import GIVEN_UP, LEVEL, LEVELS, OVER, VARIED

    parser = argparse.ArgumentParser()
    parser.add_argument("--levels", type=int, nargs="*", default=list(range(1, len(LEVELS) + 1)))
    parser.add_argument("--runs", type=int, default=10)
    parser.add_argument("--games", type=int, default=4)
    args = parser.parse_args()
    teacher = Teacher()
    todo = [level - 1 for _ in range(args.runs) for level in args.levels]
    left = len(todo)
    results, thinking, thoughts = defaultdict(list), 0.0, 0
    fleet = Fleet(args.games, Path(__file__).parent / "runs" / "trials", lambda index: (todo.pop() if todo else args.levels[0] - 1, VARIED), ["tell"])
    # Pick a run only when one ends, or most of the list would go unplayed.
    pick, fleet.pick = fleet.pick, lambda index: fleet.told[index]
    fresh = set(range(args.games))
    try:
        for index in range(args.games):
            fleet.told[index] = pick(index)
        while left > 0:
            for index, header, _, _ in fleet.listen():
                if header is None:
                    continue
                if header[OVER] or header[GIVEN_UP]:
                    results[int(header[LEVEL])].append(header.copy())
                    left -= 1
                    fleet.told[index] = pick(index)
                    teacher.begin(index)
                began = time.time()
                shown = teacher.show(index, fleet.playing[index][0], fleet.games[index].told)
                thinking += time.time() - began
                thoughts += 1
                fleet.say(index, int(np.random.choice(CHOICES, p=shown / shown.sum())))
    finally:
        fleet.stop()
    from trials import table
    print(table(results))
    print(f"{thinking / thoughts * 1000:.1f} ms a decision")
