"""Database tables."""
from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import JSON, DateTime, Float, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db import Base


def _now() -> datetime:
    return datetime.now(timezone.utc)


class GameRecord(Base):
    """A finished game: who played, the result and every move (for replays)."""

    __tablename__ = "games"

    id: Mapped[str] = mapped_column(String(16), primary_key=True)
    black: Mapped[str] = mapped_column(String(64))
    white: Mapped[str] = mapped_column(String(64))
    result: Mapped[str] = mapped_column(String(16))
    moves: Mapped[list] = mapped_column(JSON)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=_now)


class PlayerRating(Base):
    """Elo rating for a named player or bot."""

    __tablename__ = "ratings"

    name: Mapped[str] = mapped_column(String(64), primary_key=True)
    rating: Mapped[float] = mapped_column(Float, default=1500.0)
    games: Mapped[int] = mapped_column(Integer, default=0)
