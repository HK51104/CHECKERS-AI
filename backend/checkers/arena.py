"""Helpers to pit two players against each other (used by training and experiments).

A "player" is any object with a `choose_move(board) -> Move` method.
"""
from __future__ import annotations

import random
from typing import Optional

from checkers.engine import BLACK, Board, Move


class RandomPlayer:
    def __init__(self, seed: Optional[int] = None) -> None:
        self.rng = random.Random(seed)

    def choose_move(self, board: Board) -> Move:
        return self.rng.choice(board.legal_moves())


def play_game(
    black,
    white,
    opening_plies: int = 4,
    opening_seed: int = 0,
    max_plies: int = 200,
) -> str:
    """Play one game and return 'black_wins', 'white_wins' or 'draw'.

    The first `opening_plies` moves are random (seeded) so games differ.
    """
    rng = random.Random(opening_seed)
    board = Board.initial()
    for _ in range(opening_plies):
        if board.status() != "ongoing":
            break
        board = board.apply(rng.choice(board.legal_moves()), validate=False)
    for _ in range(max_plies):
        if board.status() != "ongoing":
            break
        player = black if board.turn == BLACK else white
        board = board.apply(player.choose_move(board), validate=False)
    status = board.status()
    return "draw" if status == "ongoing" else status


def play_match(a, b, games: int = 10, opening_plies: int = 4, seed: int = 0) -> dict:
    """Play `games` games between a and b, swapping colours on the same opening.

    Returns wins for a, wins for b, draws and a's score (win=1, draw=0.5).
    """
    if games % 2:
        games += 1
    wins_a = wins_b = draws = 0
    for i in range(games // 2):
        opening_seed = seed + i
        for a_is_black in (True, False):
            black, white = (a, b) if a_is_black else (b, a)
            result = play_game(black, white, opening_plies, opening_seed)
            if result == "draw":
                draws += 1
            elif (result == "black_wins") == a_is_black:
                wins_a += 1
            else:
                wins_b += 1
    total = wins_a + wins_b + draws
    return {
        "games": total,
        "wins_a": wins_a,
        "wins_b": wins_b,
        "draws": draws,
        "score_a": (wins_a + 0.5 * draws) / total if total else 0.0,
    }
