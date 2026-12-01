"""Saving finished games and reading history / leaderboard."""
from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.game_service import GameSession
from app.models import GameRecord, PlayerRating
from checkers.rating import DEFAULT_RATING, update_ratings


def _rating_row(db: Session, name: str) -> PlayerRating:
    row = db.get(PlayerRating, name)
    if row is None:
        row = PlayerRating(name=name, rating=DEFAULT_RATING, games=0)
        db.add(row)
    return row


def save_finished(db: Session, session: GameSession) -> bool:
    """Store a finished game (and update Elo for games against the computer)."""
    if session.saved or session.status == "ongoing":
        return False
    result = session.status
    paths = [[list(sq) for sq in move.path] for move in session.moves]

    existing = db.get(GameRecord, session.id)
    if existing is not None:  # game was undone and replayed: update, don't double count
        existing.result, existing.moves = result, paths
        db.commit()
        session.saved = True
        return True

    db.add(
        GameRecord(
            id=session.id,
            black=session.black_name,
            white=session.white_name,
            result=result,
            moves=paths,
        )
    )
    if session.mode == "ai":
        black, white = _rating_row(db, session.black_name), _rating_row(db, session.white_name)
        score = 1.0 if result == "black_wins" else 0.0 if result == "white_wins" else 0.5
        black.rating, white.rating = update_ratings(black.rating, white.rating, score)
        black.games += 1
        white.games += 1
    db.commit()
    session.saved = True
    return True


def recent_games(db: Session, limit: int = 20) -> list[dict]:
    rows = db.scalars(
        select(GameRecord).order_by(GameRecord.created_at.desc()).limit(limit)
    ).all()
    return [
        {
            "id": r.id,
            "black": r.black,
            "white": r.white,
            "result": r.result,
            "moves": len(r.moves),
            "created_at": r.created_at.isoformat() if r.created_at else None,
        }
        for r in rows
    ]


def leaderboard(db: Session) -> list[dict]:
    rows = db.scalars(select(PlayerRating).order_by(PlayerRating.rating.desc())).all()
    return [{"name": r.name, "rating": round(r.rating, 1), "games": r.games} for r in rows]
