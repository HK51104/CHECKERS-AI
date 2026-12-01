import random
import time

import pytest

from checkers.ai.minimax import MinimaxAI
from checkers.engine import BLACK, WHITE, Board


def test_returns_a_legal_move_from_start():
    board = Board.initial()
    move = MinimaxAI(depth=4).choose_move(board)
    assert move in board.legal_moves()


def test_takes_the_double_jump():
    board = Board.from_ascii(
        """
        ........
        ........
        ...b....
        ........
        .b......
        w.......
        ........
        ........
        """
    )
    move = MinimaxAI(depth=4).choose_move(board)
    assert move.path == ((5, 0), (3, 2), (1, 4))


def test_raises_when_no_moves():
    board = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    with pytest.raises(ValueError):
        MinimaxAI(depth=2).choose_move(board)


def test_transposition_table_gives_same_score_with_fewer_nodes():
    board = Board.initial()
    with_tt = MinimaxAI(depth=6, use_tt=True)
    without_tt = MinimaxAI(depth=6, use_tt=False)
    with_tt.choose_move(board)
    without_tt.choose_move(board)
    assert with_tt.last_score == without_tt.last_score
    assert with_tt.nodes < without_tt.nodes


def test_time_limit_is_respected():
    ai = MinimaxAI(depth=30, time_limit=0.3)
    board = Board.initial()
    start = time.monotonic()
    move = ai.choose_move(board)
    assert time.monotonic() - start < 2.0
    assert move in board.legal_moves()
    assert ai.last_depth >= 1


def _play_vs_random(ai_color: str, seed: int) -> str:
    rng = random.Random(seed)
    ai = MinimaxAI(depth=3)
    board = Board.initial()
    for _ in range(300):
        if board.status() != "ongoing":
            break
        if board.turn == ai_color:
            move = ai.choose_move(board)
        else:
            move = rng.choice(board.legal_moves())
        board = board.apply(move, validate=False)
    return board.status()


def test_beats_random_as_black():
    assert _play_vs_random(BLACK, seed=1) == "black_wins"


def test_beats_random_as_white():
    assert _play_vs_random(WHITE, seed=1) == "white_wins"
