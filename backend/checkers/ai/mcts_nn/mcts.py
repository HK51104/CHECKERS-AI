"""AlphaZero-style Monte Carlo Tree Search (pure Python).

The search only needs an *evaluator*: a callable
    evaluator(board, legal_moves) -> (priors, value)
where `priors` is a list of probabilities aligned with `legal_moves` and `value`
is in [-1, 1] from the point of view of the side to move. The neural network
provides one (model.NetEvaluator); `heuristic_evaluator` below needs no training.
"""
from __future__ import annotations

import math
import random
from typing import Callable, Optional

from checkers.ai.evaluation import evaluate
from checkers.engine import DRAW_CLOCK_LIMIT, REPETITION_LIMIT, Board, Move

Evaluator = Callable[[Board, list], tuple]


def uniform_evaluator(board: Board, moves: list) -> tuple:
    return [1.0 / len(moves)] * len(moves), 0.0


def heuristic_evaluator(board: Board, moves: list) -> tuple:
    """Uniform priors, value from the hand-written evaluation function."""
    value = math.tanh(evaluate(board, board.turn) / 300.0)
    return [1.0 / len(moves)] * len(moves), value


class Node:
    __slots__ = ("board", "prior", "visits", "value_sum", "moves", "children", "terminal_value")

    def __init__(self, board: Optional[Board], prior: float = 1.0) -> None:
        self.board = board
        self.prior = prior
        self.visits = 0
        self.value_sum = 0.0
        self.moves: Optional[list] = None
        self.children: Optional[list] = None
        self.terminal_value: Optional[float] = None

    @property
    def expanded(self) -> bool:
        return self.children is not None or self.terminal_value is not None

    def q(self) -> float:
        return self.value_sum / self.visits if self.visits else 0.0


class MCTS:
    def __init__(
        self,
        evaluator: Evaluator,
        simulations: int = 100,
        c_puct: float = 1.5,
        dirichlet_alpha: float = 0.3,
        noise_fraction: float = 0.25,
        rng: Optional[random.Random] = None,
    ) -> None:
        self.evaluator = evaluator
        self.simulations = simulations
        self.c_puct = c_puct
        self.alpha = dirichlet_alpha
        self.noise_fraction = noise_fraction
        self.rng = rng or random.Random()

    def search(self, board: Board, add_noise: bool = False) -> tuple:
        """Return (legal_moves, visit_counts) after running the simulations."""
        root = Node(board)
        self._expand(root)
        if root.terminal_value is not None:
            return [], []
        if add_noise:
            self._add_noise(root)
        for _ in range(self.simulations):
            self._simulate(root)
        return root.moves, [child.visits for child in root.children]

    # ---------- internals ----------
    def _simulate(self, root: Node) -> None:
        node, path = root, [root]
        while node.expanded and node.terminal_value is None:
            index = self._select(node)
            child = node.children[index]
            if child.board is None:
                child.board = node.board.apply(node.moves[index], validate=False)
            node = child
            path.append(node)
        value = node.terminal_value if node.terminal_value is not None else self._expand(node)
        for n in reversed(path):  # value flips sign at every ply
            n.visits += 1
            n.value_sum += value
            value = -value

    def _select(self, node: Node) -> int:
        sqrt_n = math.sqrt(max(1, node.visits))
        best_index, best_score = 0, -math.inf
        for i, child in enumerate(node.children):
            score = -child.q() + self.c_puct * child.prior * sqrt_n / (1 + child.visits)
            if score > best_score:
                best_index, best_score = i, score
        return best_index

    def _expand(self, node: Node) -> float:
        board = node.board
        if (
            board.halfmove_clock >= DRAW_CLOCK_LIMIT
            or board.position_counts.get(board.key(), 0) >= REPETITION_LIMIT
        ):
            node.terminal_value = 0.0
            return 0.0
        moves = board.legal_moves()
        if not moves:
            node.terminal_value = -1.0  # side to move has lost
            return -1.0
        priors, value = self.evaluator(board, moves)
        node.moves = moves
        node.children = [Node(None, p) for p in priors]
        return value

    def _add_noise(self, root: Node) -> None:
        noise = [self.rng.gammavariate(self.alpha, 1.0) for _ in root.children]
        total = sum(noise) or 1.0
        for child, n in zip(root.children, noise):
            child.prior = (1 - self.noise_fraction) * child.prior + self.noise_fraction * n / total


class MCTSPlayer:
    """Plays with MCTS. Same `choose_move` interface as MinimaxAI."""

    def __init__(
        self,
        evaluator: Evaluator,
        simulations: int = 100,
        temperature: float = 0.0,
        c_puct: float = 1.5,
        add_noise: bool = False,
        seed: Optional[int] = None,
    ) -> None:
        self.rng = random.Random(seed)
        self.mcts = MCTS(evaluator, simulations, c_puct, rng=self.rng)
        self.temperature = temperature
        self.add_noise = add_noise
        self.last_moves: list = []
        self.last_visits: list = []

    def choose_move(self, board: Board) -> Move:
        legal = board.legal_moves()
        if not legal:
            raise ValueError("No legal moves available")
        if len(legal) == 1:
            self.last_moves, self.last_visits = [], []  # forced move: nothing to learn
            return legal[0]
        moves, visits = self.mcts.search(board, add_noise=self.add_noise)
        self.last_moves, self.last_visits = moves, visits
        if self.temperature <= 1e-6:
            return moves[max(range(len(moves)), key=lambda i: visits[i])]
        weights = [v ** (1.0 / self.temperature) for v in visits]
        return self.rng.choices(moves, weights=weights, k=1)[0]
