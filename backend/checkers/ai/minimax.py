"""Negamax search with alpha-beta pruning, iterative deepening and a
transposition table (Phase 2)."""
from __future__ import annotations

import time
from typing import Optional

from checkers.ai.evaluation import WIN_SCORE, evaluate
from checkers.ai.transposition import EXACT, LOWER, UPPER, Entry, TranspositionTable
from checkers.engine import DRAW_CLOCK_LIMIT, REPETITION_LIMIT, Board, Move

INF = 10**9


class _SearchTimeout(Exception):
    pass


class MinimaxAI:
    def __init__(
        self,
        depth: int = 6,
        time_limit: Optional[float] = None,
        use_tt: bool = True,
    ) -> None:
        self.max_depth = depth
        self.time_limit = time_limit
        self.tt = TranspositionTable() if use_tt else None
        self.nodes = 0
        self.last_depth = 0
        self.last_score = 0
        self._deadline: Optional[float] = None

    # ---------- public API ----------
    def choose_move(self, board: Board) -> Move:
        moves = board.legal_moves()
        if not moves:
            raise ValueError("No legal moves available")
        if len(moves) == 1:
            return moves[0]

        self.nodes = 0
        self._deadline = (
            time.monotonic() + self.time_limit if self.time_limit else None
        )
        best_move, best_score = moves[0], 0

        for depth in range(1, self.max_depth + 1):  # iterative deepening
            try:
                move, score = self._search_root(board, moves, depth)
            except _SearchTimeout:
                break  # keep the result of the last completed depth
            best_move, best_score = move, score
            self.last_depth = depth
            moves = [move] + [m for m in moves if m != move]  # best first next time
            if abs(score) >= WIN_SCORE - 1000:
                break  # forced win/loss found, deeper search won't change it

        self.last_score = best_score
        return best_move

    # ---------- search ----------
    def _search_root(self, board: Board, moves: list, depth: int):
        alpha, beta = -INF, INF
        best_move, best_score = moves[0], -INF
        for move in moves:
            child = board.apply(move, validate=False)
            score = -self._negamax(child, depth - 1, -beta, -alpha, 1)
            if score > best_score:
                best_score, best_move = score, move
            alpha = max(alpha, score)
        return best_move, best_score

    def _negamax(self, board: Board, depth: int, alpha: int, beta: int, ply: int) -> int:
        self.nodes += 1
        if self._deadline and self.nodes % 1024 == 0 and time.monotonic() > self._deadline:
            raise _SearchTimeout

        if (
            board.halfmove_clock >= DRAW_CLOCK_LIMIT
            or board.position_counts.get(board.key(), 0) >= REPETITION_LIMIT
        ):
            return 0

        moves = board.legal_moves()
        if not moves:
            return -WIN_SCORE + ply  # side to move lost; faster losses score worse

        # Quiescence-lite: don't stop the search in the middle of a capture sequence.
        if depth <= 0:
            if moves[0].is_capture:
                depth = 1
            else:
                return evaluate(board, board.turn)

        key = board.key()
        tt_move = None
        if self.tt is not None:
            entry = self.tt.get(key)
            if entry is not None:
                tt_move = entry.best_move
                if entry.depth >= depth:
                    if entry.flag == EXACT:
                        return entry.score
                    if entry.flag == LOWER:
                        alpha = max(alpha, entry.score)
                    elif entry.flag == UPPER:
                        beta = min(beta, entry.score)
                    if alpha >= beta:
                        return entry.score

        moves = self._order(moves, tt_move)
        original_alpha = alpha
        best_score, best_move = -INF, moves[0]

        for move in moves:
            child = board.apply(move, validate=False)
            score = -self._negamax(child, depth - 1, -beta, -alpha, ply + 1)
            if score > best_score:
                best_score, best_move = score, move
            alpha = max(alpha, score)
            if alpha >= beta:
                break  # beta cutoff

        if self.tt is not None:
            if best_score <= original_alpha:
                flag = UPPER
            elif best_score >= beta:
                flag = LOWER
            else:
                flag = EXACT
            self.tt.store(key, Entry(depth, best_score, flag, best_move))
        return best_score

    @staticmethod
    def _order(moves: list, tt_move: Optional[Move]) -> list:
        """Try the table move first, then longer captures."""
        ordered = sorted(moves, key=lambda m: -len(m.captured))
        if tt_move in ordered:
            ordered.remove(tt_move)
            ordered.insert(0, tt_move)
        return ordered
