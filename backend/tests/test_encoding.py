import pytest

np = pytest.importorskip("numpy")

from checkers.ai.mcts_nn.encoding import (  # noqa: E402
    ACTION_SIZE,
    NUM_PLANES,
    encode_board,
    move_to_action,
    policy_from_visits,
    priors_for_moves,
    square_index,
)
from checkers.engine import Board  # noqa: E402


def test_square_indices_are_unique_and_in_range():
    idx = [square_index((r, c)) for r in range(8) for c in range(8) if (r + c) % 2 == 1]
    assert sorted(idx) == list(range(32))


def test_encode_initial_board():
    planes = encode_board(Board.initial())
    assert planes.shape == (NUM_PLANES, 8, 8)
    assert planes[0].sum() == 12 and planes[2].sum() == 12
    assert planes[1].sum() == 0 and planes[3].sum() == 0


def test_encoding_is_from_side_to_move_perspective():
    board = Board.initial()
    after = board.apply(board.legal_moves()[0])  # white to move now
    planes = encode_board(after)
    # white's own men must appear at the bottom of the board after the rotation
    assert planes[0][5:].sum() == 12 - planes[0][:5].sum()
    assert planes[0][5:].sum() > 0


def test_actions_in_range_and_priors_normalised():
    board = Board.initial()
    moves = board.legal_moves()
    assert all(0 <= move_to_action(board, m) < ACTION_SIZE for m in moves)
    priors = priors_for_moves(board, moves, np.random.randn(ACTION_SIZE))
    assert len(priors) == len(moves)
    assert sum(priors) == pytest.approx(1.0)


def test_policy_target_sums_to_one():
    board = Board.initial()
    moves = board.legal_moves()
    pi = policy_from_visits(board, moves, list(range(1, len(moves) + 1)))
    assert pi.shape == (ACTION_SIZE,)
    assert pi.sum() == pytest.approx(1.0)
