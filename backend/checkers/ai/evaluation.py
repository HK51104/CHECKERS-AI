"""Heuristic board evaluation (Phase 2).

evaluate(board, color) returns a score from `color`'s point of view:
positive means `color` is better, negative means the opponent is.
"""
from __future__ import annotations

from checkers.engine import SIZE, WHITE, Board, is_king, opponent

MAN_VALUE = 100
KING_VALUE = 160
ADVANCE_BONUS = 3      # per row a man has advanced toward promotion
CENTER_BONUS = 4       # piece on one of the 16 central squares
BACK_ROW_BONUS = 6     # man still guarding its home row
MOBILITY_WEIGHT = 2    # per available move

WIN_SCORE = 100_000    # used by the search for won/lost positions


def _side_score(board: Board, color: str) -> int:
    score = 0
    for (r, c), piece in board.pieces(color):
        if is_king(piece):
            score += KING_VALUE
        else:
            score += MAN_VALUE
            advanced = (SIZE - 1 - r) if color == WHITE else r
            score += ADVANCE_BONUS * advanced
            home_row = SIZE - 1 if color == WHITE else 0
            if r == home_row:
                score += BACK_ROW_BONUS
        if 2 <= r <= 5 and 2 <= c <= 5:
            score += CENTER_BONUS
    return score


def _mobility(board: Board, color: str) -> int:
    # Same pieces, but pretend it is `color`'s turn to count their moves.
    return len(Board(board.grid, color).legal_moves())


def evaluate(board: Board, color: str) -> int:
    them = opponent(color)
    score = _side_score(board, color) - _side_score(board, them)
    score += MOBILITY_WEIGHT * (_mobility(board, color) - _mobility(board, them))
    return score
