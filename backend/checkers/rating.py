"""Elo rating system for bots and players (Phase 5).

Scores are from the first player's point of view: 1.0 = win, 0.5 = draw, 0.0 = loss.
"""
from __future__ import annotations

DEFAULT_RATING = 1500.0
DEFAULT_K = 32.0


def expected_score(rating_a: float, rating_b: float) -> float:
    """Probability-like expected score of A against B (between 0 and 1)."""
    return 1.0 / (1.0 + 10 ** ((rating_b - rating_a) / 400.0))


def update_ratings(
    rating_a: float, rating_b: float, score_a: float, k: float = DEFAULT_K
) -> tuple[float, float]:
    """Return the new (rating_a, rating_b) after one game."""
    if not 0.0 <= score_a <= 1.0:
        raise ValueError("score_a must be between 0 and 1")
    exp_a = expected_score(rating_a, rating_b)
    delta = k * (score_a - exp_a)
    return rating_a + delta, rating_b - delta


class EloSystem:
    """Keeps ratings for any number of named players or bots."""

    def __init__(self, k: float = DEFAULT_K, default: float = DEFAULT_RATING) -> None:
        self.k = k
        self.default = default
        self._ratings: dict[str, float] = {}
        self._games: dict[str, int] = {}

    def rating(self, name: str) -> float:
        return self._ratings.get(name, self.default)

    def games_played(self, name: str) -> int:
        return self._games.get(name, 0)

    def record(self, name_a: str, name_b: str, score_a: float) -> None:
        if name_a == name_b:
            raise ValueError("A player cannot play itself")
        new_a, new_b = update_ratings(
            self.rating(name_a), self.rating(name_b), score_a, self.k
        )
        self._ratings[name_a], self._ratings[name_b] = new_a, new_b
        self._games[name_a] = self.games_played(name_a) + 1
        self._games[name_b] = self.games_played(name_b) + 1

    def leaderboard(self) -> list[tuple[str, float]]:
        return sorted(self._ratings.items(), key=lambda kv: kv[1], reverse=True)
