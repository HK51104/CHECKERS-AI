import pytest

from checkers.ai.mcts_nn.mcts import MCTS, MCTSPlayer, heuristic_evaluator, uniform_evaluator
from checkers.arena import RandomPlayer, play_game
from checkers.engine import Board


def test_visit_counts_add_up_to_simulations():
    board = Board.initial()
    moves, visits = MCTS(uniform_evaluator, simulations=40).search(board)
    assert moves == board.legal_moves()
    assert sum(visits) == 40


def test_player_returns_legal_move():
    board = Board.initial()
    move = MCTSPlayer(heuristic_evaluator, simulations=30, seed=1).choose_move(board)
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
    # only one legal move here (capture is forced) -> must be the double jump
    move = MCTSPlayer(heuristic_evaluator, simulations=20).choose_move(board)
    assert move.path == ((5, 0), (3, 2), (1, 4))


def test_forced_move_records_no_training_sample():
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
    player = MCTSPlayer(heuristic_evaluator, simulations=10)
    player.choose_move(board)
    assert player.last_moves == []


def test_dirichlet_noise_keeps_priors_normalised():
    mcts = MCTS(uniform_evaluator, simulations=1, rng=__import__("random").Random(0))
    from checkers.ai.mcts_nn.mcts import Node

    root = Node(Board.initial())
    mcts._expand(root)
    mcts._add_noise(root)
    assert sum(c.prior for c in root.children) == pytest.approx(1.0)


def test_search_on_finished_game_returns_nothing():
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
    assert MCTS(uniform_evaluator, simulations=5).search(board) == ([], [])


def test_heuristic_mcts_beats_random_as_both_colours():
    mcts_player = MCTSPlayer(heuristic_evaluator, simulations=40, seed=0)
    assert play_game(mcts_player, RandomPlayer(1), opening_seed=1) == "black_wins"
    assert play_game(RandomPlayer(1), mcts_player, opening_seed=1) == "white_wins"
