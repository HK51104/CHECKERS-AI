"""REST endpoints."""
from __future__ import annotations

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app import storage
from app.db import get_db
from app.game_service import (
    GameError,
    GameOver,
    IllegalMove,
    NotYourTurn,
    create_game,
    get_game,
    replay_from_paths,
)
from app.models import GameRecord

router = APIRouter(prefix="/api")


class NewGame(BaseModel):
    mode: Literal["ai", "human"] = "ai"
    ai_depth: int = Field(4, ge=1, le=8)
    human_color: Literal["black", "white"] = "white"


class MoveIn(BaseModel):
    start: tuple[int, int]
    end: tuple[int, int]


def _find(game_id: str):
    session = get_game(game_id)
    if session is None:
        raise HTTPException(status_code=404, detail="Game not found")
    return session


def _http_error(error: GameError) -> HTTPException:
    code = 409 if isinstance(error, (NotYourTurn, GameOver)) else 400
    return HTTPException(status_code=code, detail=str(error))


@router.get("/health")
def health() -> dict:
    return {"status": "ok"}


@router.post("/games")
def new_game(body: NewGame) -> dict:
    try:
        session = create_game(body.mode, body.ai_depth, body.human_color)
    except GameError as error:
        raise _http_error(error)
    return session.state()


@router.get("/games/{game_id}")
def read_game(game_id: str) -> dict:
    return _find(game_id).state()


@router.post("/games/{game_id}/move")
def make_move(game_id: str, body: MoveIn, db: Session = Depends(get_db)) -> dict:
    session = _find(game_id)
    if session.mode != "ai":
        raise HTTPException(status_code=400, detail="Online games use the WebSocket")
    try:
        session.play(body.start, body.end, session.human_color)
    except GameError as error:
        raise _http_error(error)
    session.ai_reply()
    storage.save_finished(db, session)
    return session.state()


@router.post("/games/{game_id}/undo")
def undo(game_id: str) -> dict:
    session = _find(game_id)
    if session.mode != "ai":
        raise HTTPException(status_code=400, detail="Undo is only available against the computer")
    try:
        session.undo()
    except GameError as error:
        raise _http_error(error)
    return session.state()


@router.get("/games/{game_id}/replay")
def replay(game_id: str, db: Session = Depends(get_db)) -> dict:
    session = get_game(game_id)
    if session is not None:
        return {
            "id": session.id,
            "black": session.black_name,
            "white": session.white_name,
            "result": session.status,
            "grids": session.replay_grids(),
        }
    record = db.get(GameRecord, game_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Game not found")
    try:
        grids = replay_from_paths(record.moves)
    except IllegalMove as error:
        raise _http_error(error)
    return {
        "id": record.id,
        "black": record.black,
        "white": record.white,
        "result": record.result,
        "grids": grids,
    }


@router.get("/history")
def history(limit: int = Query(20, ge=1, le=100), db: Session = Depends(get_db)) -> list:
    return storage.recent_games(db, limit)


@router.get("/leaderboard")
def leaderboard(db: Session = Depends(get_db)) -> list:
    return storage.leaderboard(db)
