"""Live human-vs-human games over WebSockets.

Connect to /ws/{game_id}?color=black|white to play, or without `color` to watch.
Messages from the client:  {"type": "move", "start": [r, c], "end": [r, c]}
Messages from the server:  {"type": "state", "you": colour, "state": {...}}
                           {"type": "error", "message": "..."}
"""
from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app import storage
from app.db import SessionLocal
from app.game_service import GameError, GameSession, get_game

router = APIRouter()

# game id -> {websocket: colour or None (spectator)}
_rooms: dict[str, dict] = {}


def _save(session: GameSession) -> None:
    if session.status == "ongoing" or session.saved:
        return
    db = SessionLocal()
    try:
        storage.save_finished(db, session)
    finally:
        db.close()


async def _broadcast(game_id: str, session: GameSession) -> None:
    room = _rooms.get(game_id, {})
    for socket, colour in list(room.items()):
        try:
            await socket.send_json({"type": "state", "you": colour, "state": session.state()})
        except Exception:
            room.pop(socket, None)


@router.websocket("/ws/{game_id}")
async def game_socket(websocket: WebSocket, game_id: str, color: Optional[str] = None):
    session = get_game(game_id)
    if session is None or session.mode != "human":
        await websocket.close(code=4404)
        return
    if color not in (None, "black", "white"):
        await websocket.close(code=4400)
        return
    room = _rooms.setdefault(game_id, {})
    if color is not None and color in room.values():
        await websocket.close(code=4409)  # that colour is already taken
        return

    await websocket.accept()
    room[websocket] = color
    await websocket.send_json({"type": "state", "you": color, "state": session.state()})
    try:
        while True:
            data = await websocket.receive_json()
            if not isinstance(data, dict) or data.get("type") != "move":
                continue
            if color is None:
                await websocket.send_json({"type": "error", "message": "Spectators cannot move"})
                continue
            try:
                session.play(data["start"], data["end"], color)
            except (GameError, KeyError, TypeError, ValueError) as error:
                await websocket.send_json({"type": "error", "message": str(error) or "Bad move"})
                continue
            _save(session)
            await _broadcast(game_id, session)
    except WebSocketDisconnect:
        pass
    finally:
        room.pop(websocket, None)
        if not room:
            _rooms.pop(game_id, None)
