import pytest

from checkers.rating import EloSystem, expected_score, update_ratings


def test_equal_ratings_expect_half():
    assert expected_score(1500, 1500) == pytest.approx(0.5)


def test_higher_rating_expected_to_win():
    assert expected_score(1700, 1500) > 0.5
    assert expected_score(1500, 1700) < 0.5


def test_ratings_are_zero_sum():
    a, b = update_ratings(1500, 1500, 1.0)
    assert a + b == pytest.approx(3000)
    assert a > 1500 > b


def test_draw_between_equals_changes_nothing():
    a, b = update_ratings(1500, 1500, 0.5)
    assert a == pytest.approx(1500) and b == pytest.approx(1500)


def test_upset_win_gains_more_than_expected_win():
    upset_gain = update_ratings(1400, 1600, 1.0)[0] - 1400
    normal_gain = update_ratings(1600, 1400, 1.0)[0] - 1600
    assert upset_gain > normal_gain


def test_invalid_score_rejected():
    with pytest.raises(ValueError):
        update_ratings(1500, 1500, 1.5)


def test_elo_system_leaderboard_and_game_counts():
    elo = EloSystem()
    elo.record("minimax_6", "random", 1.0)
    elo.record("minimax_6", "minimax_2", 1.0)
    assert elo.leaderboard()[0][0] == "minimax_6"
    assert elo.games_played("minimax_6") == 2
    assert elo.games_played("random") == 1
    with pytest.raises(ValueError):
        elo.record("random", "random", 1.0)
