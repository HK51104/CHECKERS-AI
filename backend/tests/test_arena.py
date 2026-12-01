from checkers.ai.minimax import MinimaxAI
from checkers.arena import RandomPlayer, play_game, play_match


def test_play_game_returns_valid_result():
    r = play_game(RandomPlayer(1), RandomPlayer(2), opening_seed=3)
    assert r in ("black_wins", "white_wins", "draw")


def test_minimax_dominates_random_in_a_match():
    result = play_match(MinimaxAI(depth=3), RandomPlayer(0), games=4)
    assert result["games"] == 4
    assert result["score_a"] >= 0.75
