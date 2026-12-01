"""Transposition table: caches search results per position (Phase 2)."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from checkers.engine import Move

EXACT, LOWER, UPPER = 0, 1, 2  # how to interpret a stored score


@dataclass(slots=True)
class Entry:
    depth: int
    score: int
    flag: int
    best_move: Optional[Move]


class TranspositionTable:
    def __init__(self, max_size: int = 1_000_000) -> None:
        self.max_size = max_size
        self._table: dict = {}
        self.hits = 0
        self.lookups = 0

    def get(self, key) -> Optional[Entry]:
        self.lookups += 1
        entry = self._table.get(key)
        if entry is not None:
            self.hits += 1
        return entry

    def store(self, key, entry: Entry) -> None:
        old = self._table.get(key)
        if old is not None and old.depth > entry.depth:
            return  # keep the deeper (more valuable) result
        if len(self._table) >= self.max_size:
            self._table.clear()  # simple eviction; swap for LRU if you like
        self._table[key] = entry

    def clear(self) -> None:
        self._table.clear()
        self.hits = self.lookups = 0

    def __len__(self) -> int:
        return len(self._table)
