"""Runs copies of the game (tools/ai/training_ground.gd) and passes messages to and from them."""

import os
import selectors
import socket
import subprocess
import time
from pathlib import Path

import numpy as np

from layout import GIVEN_UP, HEADER, OVER, SENSES, TOLD

ROOT = Path(__file__).resolve().parent.parent
# The copy of the project to play. Set it to another one to go on editing the game while it trains.
PLAYED = Path(os.environ.get("PLAYED", ROOT))
# Not the console build: that runs the game as a child, which would outlive being killed.
GODOT = os.environ.get("GODOT", r"C:\Godot\Godot_v4.8-stable_win64.exe")
NUMBERS = HEADER + SENSES * 2
STUCK = 90.0  # seconds without a word before a game is started again


class Game:
    """One copy of the game. It's always either thinking (we owe it nothing) or waiting for us."""

    def __init__(self, index, log_folder, extra=()):
        self.index = index
        self.log_folder = log_folder
        self.extra = list(extra)
        self.size = (NUMBERS + (TOLD if "tell" in self.extra else 0)) * 4
        self.told = None  # what only the teacher knows
        self.starts = 0
        self.process = None
        self.socket = None

    def start(self, level, start):
        self.starts += 1
        with socket.socket() as door:
            door.bind(("127.0.0.1", 0))
            door.listen(1)
            door.settimeout(120)
            port = door.getsockname()[1]
            log = open(self.log_folder / f"game_{self.index}.log", "w")
            self.process = subprocess.Popen(
                [GODOT, "--headless", "--fixed-fps", "60", "--path", str(PLAYED), "-s", "tools/ai/training_ground.gd",
                 "--", str(port), str(self.index * 1000 + self.starts + int(time.time()) % 100000), *self.extra],
                stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                creationflags=subprocess.BELOW_NORMAL_PRIORITY_CLASS | subprocess.CREATE_NO_WINDOW)
            log.close()
            self.socket, _ = door.accept()
        self.socket.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        self.socket.settimeout(STUCK)
        self.heard = time.time()
        self.say(0, level, start)

    def say(self, choice, level, start):
        self.socket.sendall(np.array([choice, level, start, 0], np.int32).tobytes())

    def hear(self):
        parts, missing = [], self.size
        while missing:
            part = self.socket.recv(missing)
            if not part:
                raise ConnectionError("the game closed")
            parts.append(part)
            missing -= len(part)
        self.heard = time.time()
        numbers = np.frombuffer(b"".join(parts), np.float32)
        self.told = numbers[NUMBERS:]
        return numbers[:HEADER], numbers[HEADER:HEADER + SENSES], numbers[HEADER + SENSES:NUMBERS]

    def stop(self):
        if self.socket:
            self.socket.close()
            self.socket = None
        if self.process:
            try:
                self.process.wait(5)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
            self.process = None


class Fleet:
    """Several games at once. `pick(index)` says which (level, start) a game should play next."""

    def __init__(self, count, log_folder, pick, extra=()):
        log_folder.mkdir(parents=True, exist_ok=True)
        self.pick = pick
        self.games = [Game(i, log_folder, extra) for i in range(count)]
        self.selector = selectors.DefaultSelector()
        self.waiting = {}  # index: what it sees, for the games waiting for an answer
        self.thinking = set()
        self.told = {}  # index: the (level, start) it'll play next
        self.playing = {}  # index: the one it's playing now
        self.crashes = 0
        self.born = [0.0] * count
        for game in self.games:
            self._launch(game)

    def _launch(self, game):
        self.told[game.index] = self.playing[game.index] = self.pick(game.index)
        game.start(*self.told[game.index])
        self.selector.register(game.socket, selectors.EVENT_READ, game)
        self.thinking.add(game.index)
        self.waiting.pop(game.index, None)
        self.born[game.index] = time.time()

    def restart(self, index):
        game = self.games[index]
        try:
            self.selector.unregister(game.socket)
        except (KeyError, ValueError):
            pass
        game.stop()
        self._launch(game)

    def say(self, index, choice):
        """Answers a waiting game. False if it had crashed, and has been started again."""
        del self.waiting[index]
        self.told[index] = self.pick(index)
        try:
            self.games[index].say(choice, *self.told[index])
        except OSError:
            self.crashes += 1
            self.restart(index)
            return False
        self.thinking.add(index)
        if choice == -1:
            self.playing[index] = self.told[index]
        return True

    def drop_all(self):
        """Gives up on every run under way, and has everyone start another."""
        dropped = set()
        while len(dropped) < len(self.games):
            for index in [i for i in self.waiting if i not in dropped]:
                self.say(index, -1)
                dropped.add(index)
            if len(dropped) < len(self.games):
                self.listen()

    def listen(self):
        """Waits for some of the games to need an answer. Gives (index, header, last, now) for each,
        or (index, None, None, None) for one that crashed."""
        heard = []
        for key, _ in self.selector.select(timeout=5.0):
            game = key.data
            try:
                header, last, now = game.hear()
            except OSError:
                self.crashes += 1
                self.restart(game.index)
                heard.append((game.index, None, None, None))
                continue
            self.thinking.discard(game.index)
            self.waiting[game.index] = now
            if header[OVER] or header[GIVEN_UP]:
                self.playing[game.index] = self.told[game.index]
            heard.append((game.index, header, last, now))
        if not heard:
            for index in list(self.thinking):
                if time.time() - self.games[index].heard > STUCK:
                    self.crashes += 1
                    self.restart(index)
                    heard.append((index, None, None, None))
        return heard

    def stop(self):
        for game in self.games:
            game.stop()
