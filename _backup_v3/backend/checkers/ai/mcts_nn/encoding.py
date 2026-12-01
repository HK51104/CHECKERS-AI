"""Board and move encoding for the neural network.

Everything is expressed from the point of view of the side to move: when it is
black's turn (black moves down) the board is rotated 180 degrees, so "own men move up" always holds.
Rotation keeps dark squares dark, so square indices stay valid.
"""
from __future__ import annotations

from collections import Counter

import numpy as np

from checkers.engine import BLACK, DRAW_CLOCK_LIMIT, SIZE, Board, Move, color_of, is_king

NUM_SQUARES = 32                       # playable (dark) squares
ACTION_SIZE = NUM_SQUARES * NUM_SQUARES  # (from square, to square) pairs
NUM_PLANES = 5                         # own men, own kings, opp men, opp kings, clock


def _orient(board: Board, sq: tuple) -> tuple:
    r, c = sq
    return (SIZE - 1 - r, SIZE - 1 - c) if board.turn == BLACK else (r, c)


def square_index(sq: tuple) -> int:
    """Index 0..31 of a dark square."""
    r, c = sq
    return r * 4 + c // 2


def encode_board(board: Board) -> np.ndarray:
    planes = np.zeros((NUM_PLANES, SIZE, SIZE), dtype=np.float32)
    me = board.turn
    for r in range(SIZE):
        for c in range(SIZE):
            piece = board.grid[r][c]
            if piece == ".":
                continue
            rr, cc = _orient(board, (r, c))
            plane = (0 if color_of(piece) == me else 2) + (1 if is_king(piece) else 0)
            planes[plane, rr, cc] = 1.0
    planes[4, :, :] = board.halfmove_clock / DRAW_CLOCK_LIMIT
    return planes


def move_to_action(board: Board, move: Move) -> int:
    start = square_index(_orient(board, move.start))
    end = square_index(_orient(board, move.end))
    return start * NUM_SQUARES + end


def priors_for_moves(board: Board, moves: list, logits: np.ndarray) -> list:
    """Softmax the network logits over the legal moves only.

    If two legal moves share (start, end) they split that action's probability.
    """
    actions = [move_to_action(board, m) for m in moves]
    unique = sorted(set(actions))
    x = logits[unique].astype(np.float64)
    x -= x.max()
    e = np.exp(x)
    probs = dict(zip(unique, e / e.sum()))
    counts = Counter(actions)
    return [float(probs[a] / counts[a]) for a in actions]


def policy_from_visits(board: Board, moves: list, visits: list) -> np.ndarray:
    """Training target: MCTS visit distribution spread over the action space."""
    pi = np.zeros(ACTION_SIZE, dtype=np.float32)
    total = float(sum(visits)) or 1.0
    for move, v in zip(moves, visits):
        pi[move_to_action(board, move)] += v / total
    return pi
