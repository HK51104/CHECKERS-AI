import os

os.environ["DATABASE_URL"] = "sqlite:///:memory:"  # must be set before importing the app

import pytest  # noqa: E402

pytest.importorskip("fastapi")
pytest.importorskip("httpx")
pytest.importorskip("sqlalchemy")

from fastapi.testclient import TestClient  # noqa: E402
from starlette.websockets import WebSocketDisconnect  # noqa: E402

from app.main import app  # noqa: E402


@pytest.fixture()
def client():
    with TestClient(app) as c:  # runs the lifespan, which creates the tables
        yield c


def new_ai_game(client, **extra):
    r = client.post("/api/games", json={"mode": "ai", "ai_depth": 1, **extra})
    assert r.status_code == 200
    return r.json()


def test_health(client):
    assert client.get("/api/health").json() == {"status": "ok"}


def test_new_game_state(client):
    state = new_ai_game(client)
    assert state["turn"] == "white" and state["status"] == "ongoing"
    assert len(state["legal_moves"]) == 7
    assert len(state["grid"]) == 8 and all(len(row) == 8 for row in state["grid"])


def test_move_gets_computer_reply(client):
    state = new_ai_game(client)
    path = state["legal_moves"][0]["path"]
    r = client.post(
        f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]}
    )
    assert r.status_code == 200
    after = r.json()
    assert after["move_count"] == 2 and after["turn"] == "white" and len(after["history"]) == 2


def test_illegal_move_is_rejected(client):
    state = new_ai_game(client)
    r = client.post(f"/api/games/{state['id']}/move", json={"start": [0, 0], "end": [7, 7]})
    assert r.status_code == 400


def test_unknown_game_is_404(client):
    assert client.get("/api/games/nope").status_code == 404


def test_undo_returns_to_start(client):
    state = new_ai_game(client)
    path = state["legal_moves"][0]["path"]
    client.post(f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]})
    r = client.post(f"/api/games/{state['id']}/undo")
    assert r.status_code == 200 and r.json()["move_count"] == 0


def test_full_game_is_saved_rated_and_replayable(client):
    state = new_ai_game(client)
    for _ in range(400):
        if state["status"] != "ongoing":
            break
        path = state["legal_moves"][0]["path"]
        state = client.post(
            f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]}
        ).json()
    assert state["status"] != "ongoing"

    history = client.get("/api/history").json()
    assert any(g["id"] == state["id"] for g in history)
    names = {row["name"] for row in client.get("/api/leaderboard").json()}
    assert {"human", "minimax_1"} <= names

    replay = client.get(f"/api/games/{state['id']}/replay").json()
    assert replay["grids"][0][0] != "" and replay["grids"][-1] == state["grid"]


def test_online_game_over_websocket(client):
    game = client.post("/api/games", json={"mode": "human"}).json()
    gid = game["id"]
    with client.websocket_connect(f"/ws/{gid}?color=white") as white, client.websocket_connect(
        f"/ws/{gid}?color=black"
    ) as black:
        assert white.receive_json()["you"] == "white"
        assert black.receive_json()["you"] == "black"

        path = game["legal_moves"][0]["path"]
        white.send_json({"type": "move", "start": path[0], "end": path[-1]})  # white moves first
        assert white.receive_json()["state"]["turn"] == "black"
        assert black.receive_json()["state"]["turn"] == "black"

        white.send_json({"type": "move", "start": path[0], "end": path[-1]})  # not white's turn
        assert white.receive_json()["type"] == "error"


def test_websocket_rejects_unknown_game_and_taken_colour(client):
    with pytest.raises(WebSocketDisconnect):
        with client.websocket_connect("/ws/missing?color=black"):
            pass
    gid = client.post("/api/games", json={"mode": "human"}).json()["id"]
    with client.websocket_connect(f"/ws/{gid}?color=black"):
        with pytest.raises(WebSocketDisconnect):
            with client.websocket_connect(f"/ws/{gid}?color=black"):
                pass
