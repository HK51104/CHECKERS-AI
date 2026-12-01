"""Game sessions shared by the REST routes and the WebSocket rooms."""
from __future__ import annotations

import uuid
from dataclasses import dataclass, field
from typing import Optional

from checkers.ai.minimax import MinimaxAI
from checkers.engine import BLACK, WHITE, Board, Move

MAX_AI_DEPTH = 8
MAX_STORED_GAMES = 500


class GameError(Exception):
    """Base class for rule violations reported to API clients."""


class IllegalMove(GameError):
    pass


class NotYourTurn(GameError):
    pass


class GameOver(GameError):
    pass


def grid_rows(board: Board) -> list[str]:
    return ["".join(row) for row in board.grid]


def move_to_json(move: Move) -> dict:
    return {
        "path": [list(sq) for sq in move.path],
        "captured": [list(sq) for sq in move.captured],
    }


@dataclass
class GameSession:
    mode: str = "ai"                 # "ai" (vs computer) or "human" (online, two players)
    human_color: str = WHITE         # only meaningful in "ai" mode
    ai_depth: int = 4
    id: str = field(default_factory=lambda: uuid.uuid4().hex[:8])
    board: Board = field(default_factory=Board.initial)
    history: list = field(default_factory=list)   # boards before each move
    moves: list = field(default_factory=list)
    saved: bool = False
    ai: Optional[MinimaxAI] = field(default=None, repr=False)

    def __post_init__(self) -> None:
        if self.mode == "ai" and self.ai is None:
            self.ai = MinimaxAI(depth=self.ai_depth, time_limit=5.0)

    # ---------- names (used for storage and ratings) ----------
    @property
    def ai_name(self) -> str:
        return f"minimax_{self.ai_depth}"

    @property
    def black_name(self) -> str:
        if self.mode == "ai":
            return "human" if self.human_color == BLACK else self.ai_name
        return "player_black"

    @property
    def white_name(self) -> str:
        if self.mode == "ai":
            return "human" if self.human_color == WHITE else self.ai_name
        return "player_white"

    @property
    def status(self) -> str:
        return self.board.status()

    # ---------- playing ----------
    def _push(self, move: Move) -> None:
        self.history.append(self.board)
        self.moves.append(move)
        self.board = self.board.apply(move, validate=False)

    def play(self, start: tuple, end: tuple, color: str) -> Move:
        if self.status != "ongoing":
            raise GameOver("The game is over")
        if color != self.board.turn:
            raise NotYourTurn("It is not your turn")
        start, end = tuple(start), tuple(end)
        candidates = [
            m for m in self.board.legal_moves() if m.start == start and m.end == end
        ]
        if not candidates:
            raise IllegalMove(f"Illegal move {start} -> {end}")
        self._push(candidates[0])
        return candidates[0]

    def ai_reply(self) -> Optional[Move]:
        if (
            self.mode == "ai"
            and self.status == "ongoing"
            and self.board.turn != self.human_color
        ):
            move = self.ai.choose_move(self.board)
            self._push(move)
            return move
        return None

    def undo(self) -> None:
        if not self.moves:
            raise IllegalMove("Nothing to undo")
        self._pop()
        if self.mode == "ai" and self.board.turn != self.human_color and self.moves:
            self._pop()  # also take back the computer's reply
        self.saved = False
        self.ai_reply()  # only does something if the computer must move first

    def _pop(self) -> None:
        self.board = self.history.pop()
        self.moves.pop()

    # ---------- views ----------
    def state(self) -> dict:
        ongoing = self.status == "ongoing"
        return {
            "id": self.id,
            "mode": self.mode,
            "ai_depth": self.ai_depth,
            "human_color": self.human_color,
            "black": self.black_name,
            "white": self.white_name,
            "turn": self.board.turn,
            "status": self.status,
            "grid": grid_rows(self.board),
            "legal_moves": [move_to_json(m) for m in self.board.legal_moves()]
            if ongoing
            else [],
            "last_move": move_to_json(self.moves[-1]) if self.moves else None,
            "move_count": len(self.moves),
            "history": [[list(sq) for sq in m.path] for m in self.moves],
        }

    def replay_grids(self) -> list[list[str]]:
        return [grid_rows(b) for b in self.history] + [grid_rows(self.board)]


def replay_from_paths(paths: list) -> list[list[str]]:
    """Rebuild every board position of a finished game from its stored move paths."""
    board = Board.initial()
    grids = [grid_rows(board)]
    for raw in paths:
        path = tuple(tuple(sq) for sq in raw)
        for move in board.legal_moves():
            if move.path == path:
                board = board.apply(move, validate=False)
                break
        else:
            raise IllegalMove(f"Stored move {path} is not legal")
        grids.append(grid_rows(board))
    return grids


# ---------- in-memory registry ----------
_GAMES: dict[str, GameSession] = {}


def create_game(mode: str = "ai", ai_depth: int = 4, human_color: str = WHITE) -> GameSession:
    if mode not in ("ai", "human"):
        raise GameError("mode must be 'ai' or 'human'")
    if human_color not in (BLACK, WHITE):
        raise GameError("human_color must be 'black' or 'white'")
    session = GameSession(
        mode=mode,
        human_color=human_color,
        ai_depth=max(1, min(MAX_AI_DEPTH, int(ai_depth))),
    )
    session.ai_reply()  # computer opens when the human plays white
    _GAMES[session.id] = session
    while len(_GAMES) > MAX_STORED_GAMES:
        _GAMES.pop(next(iter(_GAMES)))
    return session


def get_game(game_id: str) -> Optional[GameSession]:
    return _GAMES.get(game_id)
