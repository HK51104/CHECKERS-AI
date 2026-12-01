"""Core American checkers (English draughts) engine.

Rules implemented:
  * 8x8 board, pieces live on dark squares where (row + column) is odd.
  * White moves first, starts at the bottom (rows 5-7) and moves "up" (toward row 0);
    black starts at the top and moves "down".
  * Men move and capture diagonally forward only; kings in all four directions.
  * Captures are mandatory. Multi-jumps are supported.
  * A man that reaches the far row is crowned and its turn ends immediately.
  * A player with no legal move (or no pieces) loses.
  * Draw: 80 plies without a capture or man move, or threefold repetition.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

Square = tuple[int, int]

EMPTY = "."
BLACK, WHITE = "black", "white"
BLACK_MAN, BLACK_KING, WHITE_MAN, WHITE_KING = "b", "B", "w", "W"

SIZE = 8
DRAW_CLOCK_LIMIT = 80  # plies without capture / man move
REPETITION_LIMIT = 3


def color_of(piece: str) -> Optional[str]:
    if piece in (BLACK_MAN, BLACK_KING):
        return BLACK
    if piece in (WHITE_MAN, WHITE_KING):
        return WHITE
    return None


def is_king(piece: str) -> bool:
    return piece in (BLACK_KING, WHITE_KING)


def opponent(color: str) -> str:
    return WHITE if color == BLACK else BLACK


def in_bounds(sq: Square) -> bool:
    return 0 <= sq[0] < SIZE and 0 <= sq[1] < SIZE


def directions(piece: str) -> tuple[tuple[int, int], ...]:
    if is_king(piece):
        return ((-1, -1), (-1, 1), (1, -1), (1, 1))
    if piece == WHITE_MAN:
        return ((-1, -1), (-1, 1))
    return ((1, -1), (1, 1))


def promotion_row(color: str) -> int:
    return 0 if color == WHITE else SIZE - 1


@dataclass(frozen=True)
class Move:
    """A full turn: the squares visited and the enemy pieces removed."""

    path: tuple[Square, ...]
    captured: tuple[Square, ...] = ()

    @property
    def start(self) -> Square:
        return self.path[0]

    @property
    def end(self) -> Square:
        return self.path[-1]

    @property
    def is_capture(self) -> bool:
        return bool(self.captured)

    def __str__(self) -> str:
        return "->".join(f"({r},{c})" for r, c in self.path)


class Board:
    """Immutable-style game state. `apply` returns a new Board."""

    def __init__(
        self,
        grid: tuple[tuple[str, ...], ...],
        turn: str = WHITE,
        halfmove_clock: int = 0,
        position_counts: Optional[dict] = None,
    ) -> None:
        self.grid = grid
        self.turn = turn
        self.halfmove_clock = halfmove_clock
        self.position_counts = (
            position_counts if position_counts is not None else {self.key(): 1}
        )

    # ---------- construction ----------
    @classmethod
    def initial(cls) -> "Board":
        rows = []
        for r in range(SIZE):
            row = []
            for c in range(SIZE):
                if (r + c) % 2 == 1 and r < 3:
                    row.append(BLACK_MAN)
                elif (r + c) % 2 == 1 and r > 4:
                    row.append(WHITE_MAN)
                else:
                    row.append(EMPTY)
            rows.append(tuple(row))
        return cls(tuple(rows))

    @classmethod
    def from_ascii(
        cls, text: str, turn: str = WHITE, halfmove_clock: int = 0
    ) -> "Board":
        """Build a board from 8 lines of 8 chars ('.', b, B, w, W). Handy for tests."""
        lines = [ln.strip() for ln in text.strip().splitlines()]
        if len(lines) != SIZE or any(len(ln) != SIZE for ln in lines):
            raise ValueError("Expected an 8x8 diagram")
        return cls(tuple(tuple(ln) for ln in lines), turn, halfmove_clock)

    # ---------- helpers ----------
    def key(self) -> tuple:
        return (self.grid, self.turn)

    def piece_at(self, sq: Square) -> str:
        return self.grid[sq[0]][sq[1]]

    def pieces(self, color: str):
        for r in range(SIZE):
            for c in range(SIZE):
                if color_of(self.grid[r][c]) == color:
                    yield (r, c), self.grid[r][c]

    def __str__(self) -> str:
        return "\n".join("".join(row) for row in self.grid)

    # ---------- move generation ----------
    def legal_moves(self) -> list[Move]:
        captures: list[Move] = []
        simple: list[Move] = []
        for sq, piece in self.pieces(self.turn):
            captures.extend(self._jump_sequences(sq, piece))
            for dr, dc in directions(piece):
                dest = (sq[0] + dr, sq[1] + dc)
                if in_bounds(dest) and self.piece_at(dest) == EMPTY:
                    simple.append(Move((sq, dest)))
        return captures if captures else simple  # captures are mandatory

    def _jump_sequences(self, start: Square, piece: str) -> list[Move]:
        color = color_of(piece)
        king = is_king(piece)
        dirs = directions(piece)
        results: list[Move] = []

        def dfs(pos: Square, path: tuple, captured: tuple) -> None:
            extended = False
            for dr, dc in dirs:
                mid = (pos[0] + dr, pos[1] + dc)
                land = (pos[0] + 2 * dr, pos[1] + 2 * dc)
                if not in_bounds(land) or mid in captured:
                    continue
                mid_piece = self.piece_at(mid)
                if mid_piece == EMPTY or color_of(mid_piece) == color:
                    continue
                # Landing square must be empty; the start square counts as empty
                # because the moving piece has left it.
                if self.piece_at(land) != EMPTY and land != start:
                    continue
                extended = True
                new_path, new_cap = path + (land,), captured + (mid,)
                if not king and land[0] == promotion_row(color):
                    results.append(Move(new_path, new_cap))  # crowned: turn ends
                else:
                    dfs(land, new_path, new_cap)
            if not extended and captured:
                results.append(Move(path, captured))

        dfs(start, (start,), ())
        return results

    # ---------- applying moves ----------
    def apply(self, move: Move, validate: bool = True) -> "Board":
        if validate and move not in self.legal_moves():
            raise ValueError(f"Illegal move: {move}")
        grid = [list(row) for row in self.grid]
        (sr, sc), (er, ec) = move.start, move.end
        piece = grid[sr][sc]
        grid[sr][sc] = EMPTY
        for cr, cc in move.captured:
            grid[cr][cc] = EMPTY
        if not is_king(piece) and er == promotion_row(self.turn):
            piece = piece.upper()
        grid[er][ec] = piece

        reset = move.is_capture or not is_king(self.piece_at(move.start))
        clock = 0 if reset else self.halfmove_clock + 1
        new_turn = opponent(self.turn)
        new_grid = tuple(tuple(row) for row in grid)
        counts = dict(self.position_counts)
        key = (new_grid, new_turn)
        counts[key] = counts.get(key, 0) + 1
        return Board(new_grid, new_turn, clock, counts)

    # ---------- game status ----------
    def status(self) -> str:
        """'ongoing', 'black_wins', 'white_wins' or 'draw'."""
        if self.halfmove_clock >= DRAW_CLOCK_LIMIT:
            return "draw"
        if self.position_counts.get(self.key(), 0) >= REPETITION_LIMIT:
            return "draw"
        if not self.legal_moves():
            return f"{opponent(self.turn)}_wins"
        return "ongoing"
