"""The networks, and the bot that the pilot learns the basics from."""

import base64
import json

import numpy as np
import torch
from torch import nn

from layout import AHEAD, CHOICES, FLOOR, LEVELS, SENSES

HIDDEN = 384
CLIP = 5.0


def follow_the_way(senses):
    """The baseline: walks the shortest way, waits for platforms, and takes no notice of anyone."""
    ahead = senses[:, AHEAD]
    # The way is hardly ever along one of the eight, so mix the two on either side of it.
    turn = np.arctan2(ahead[:, 0], -ahead[:, 1]) % (2 * np.pi) / (np.pi / 4)
    first = np.floor(turn).astype(int) % 8
    is_second = np.random.random(len(senses)) < turn % 1.0
    rows, floor = np.arange(len(senses)), senses[:, FLOOR] > 0.5
    choices, others = (first + is_second) % 8, (first + ~is_second) % 8
    is_close = np.abs(turn % 1.0 - 0.5) < 0.35
    choices = np.where(~floor[rows, choices] & floor[rows, others] & is_close, others, choices)
    is_there = np.linalg.norm(ahead, axis=1) < 0.12
    return np.where(floor[rows, choices] & ~is_there, choices + 1, 0)


def layers(inputs, outputs, gain):
    net = nn.Sequential(nn.Linear(inputs, HIDDEN), nn.ReLU(), nn.Linear(HIDDEN, HIDDEN), nn.ReLU(), nn.Linear(HIDDEN, outputs))
    for layer, scale in zip(net[::2], (2 ** 0.5, 2 ** 0.5, gain)):
        nn.init.orthogonal_(layer.weight, scale)
        nn.init.zeros_(layer.bias)
    return net


class Brain(nn.Module):
    """The policy, which is what the game gets, and a critic that only the training needs. The critic is
    also told which level it is."""

    def __init__(self):
        super().__init__()
        self.policy = layers(SENSES, CHOICES, 0.01)
        self.critic = layers(SENSES + len(LEVELS), 1, 1.0)
        self.register_buffer("mean", torch.zeros(SENSES))
        self.register_buffer("spread", torch.ones(SENSES))

    def normal(self, senses):
        return ((senses - self.mean) / self.spread).clamp(-CLIP, CLIP)

    def fit_normal(self, senses):
        self.mean.copy_(torch.as_tensor(senses.mean(0)))
        # Some senses are hardly ever used in the first levels. Don't let those blow up later.
        self.spread.copy_(torch.as_tensor(np.maximum(senses.std(0), 0.15)))

    def grow_from(self, saved):
        """Takes over a smaller brain, one with fewer senses (the new ones come last) or narrower layers. It gives
        the same answers to begin with: what's new counts for nothing until it learns to use it."""
        old, narrow = len(saved["mean"]), len(saved["policy.0.bias"])
        with torch.no_grad():
            self.mean[:old], self.spread[:old] = saved["mean"], saved["spread"]
            self.mean[old:], self.spread[old:] = 0.0, 0.5
            for name, net in (("policy", self.policy), ("critic", self.critic)):
                first, second, last = net[::2]
                for i, layer in zip((0, 2, 4), (first, second, last)):
                    was = saved[f"{name}.{i}.bias"]
                    layer.bias[:len(was)] = was
                was = saved[f"{name}.0.weight"]
                first.weight[:narrow] = 0.0
                first.weight[:narrow, :old] = was[:, :old]
                first.weight[:narrow, SENSES:] = was[:, old:]
                second.weight[:narrow] = 0.0
                second.weight[:narrow, :narrow] = saved[f"{name}.2.weight"]
                last.weight[:] = 0.0
                last.weight[:, :narrow] = saved[f"{name}.4.weight"]

    def quick(self):
        return QuickBrain(self)

    def export(self, path, temperature, notes):
        def text(tensor):
            return base64.b64encode(tensor.detach().numpy().astype("<f4").tobytes()).decode()
        data = {"inputs": SENSES, "temperature": temperature, "notes": notes, "mean": text(self.mean), "spread": text(self.spread),
                "layers": [{"inputs": layer.in_features, "outputs": layer.out_features, "weights": text(layer.weight), "biases": text(layer.bias)}
                           for layer in self.policy[::2]]}
        spare = path.with_suffix(".tmp")
        spare.write_text(json.dumps(data, indent="\t"), encoding="utf-8", newline="\n")
        spare.replace(path)


class QuickBrain:
    """A copy in NumPy, which is faster than torch for a few rows at a time."""

    def __init__(self, brain):
        def arrays(net):
            return [(layer.weight.detach().numpy().T.copy(), layer.bias.detach().numpy().copy()) for layer in net[::2]]
        self.policy, self.critic = arrays(brain.policy), arrays(brain.critic)
        self.mean, self.spread = brain.mean.numpy().copy(), brain.spread.numpy().copy()

    @staticmethod
    def _run(net, x):
        for weights, biases in net[:-1]:
            x = np.maximum(x @ weights + biases, 0.0)
        return x @ net[-1][0] + net[-1][1]

    def _normal(self, senses):
        return np.clip((senses - self.mean) / self.spread, -CLIP, CLIP)

    def value(self, senses, levels):
        return self._run(self.critic, np.concatenate([self._normal(senses), np.eye(len(LEVELS), dtype=np.float32)[levels]], 1))[:, 0]

    def scores(self, senses):
        return self._run(self.policy, self._normal(senses))

    def odds(self, senses):
        scores = self.scores(senses)
        odds = np.exp(scores - scores.max(1, keepdims=True))
        return odds / odds.sum(1, keepdims=True)

    def choose(self, senses, temperature=1.0):
        """The choices, and how likely each was."""
        scores = self.scores(senses)
        if temperature <= 0.0:
            return scores.argmax(1), None
        scores = scores / temperature
        choices = (scores - np.log(-np.log(np.random.uniform(1e-9, 1 - 1e-9, scores.shape)))).argmax(1)
        top = scores.max(1, keepdims=True)
        chances = scores - top - np.log(np.exp(scores - top).sum(1, keepdims=True))
        return choices, chances[np.arange(len(choices)), choices]
