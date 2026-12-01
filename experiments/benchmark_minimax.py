"""Benchmark the minimax engine: nodes searched and time per move, with and
without the transposition table. Produces the numbers for your resume bullets.

Run from the repo root:  python experiments/benchmark_minimax.py
Outputs: experiments/results/minimax_benchmark.csv and minimax_benchmark.png
"""
from __future__ import annotations

import csv
import random
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from checkers.ai.minimax import MinimaxAI  # noqa: E402
from checkers.engine import Board  # noqa: E402

RESULTS = ROOT / "experiments" / "results"
DEPTHS = (2, 4, 6, 8)


def opening_positions(count: int = 5, plies: int = 6, seed: int = 0) -> list:
    """Initial position plus a few positions reached by random opening moves."""
    rng = random.Random(seed)
    positions = [Board.initial()]
    while len(positions) < count:
        board = Board.initial()
        for _ in range(plies):
            if board.status() != "ongoing":
                break
            board = board.apply(rng.choice(board.legal_moves()), validate=False)
        if board.status() == "ongoing":
            positions.append(board)
    return positions


def benchmark(depths=DEPTHS, positions=None) -> list[dict]:
    positions = positions or opening_positions()
    rows = []
    for depth in depths:
        for use_tt in (False, True):
            nodes, started = 0, time.perf_counter()
            for board in positions:
                ai = MinimaxAI(depth=depth, use_tt=use_tt)
                ai.choose_move(board)
                nodes += ai.nodes
            elapsed = time.perf_counter() - started
            rows.append(
                {
                    "depth": depth,
                    "transposition_table": use_tt,
                    "avg_nodes": round(nodes / len(positions)),
                    "avg_seconds": round(elapsed / len(positions), 3),
                }
            )
            print(rows[-1])
    return rows


def save(rows: list[dict]) -> None:
    RESULTS.mkdir(parents=True, exist_ok=True)
    with open(RESULTS / "minimax_benchmark.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)

    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    fig, ax = plt.subplots(figsize=(6, 4))
    for use_tt, label in ((False, "alpha-beta only"), (True, "alpha-beta + transposition table")):
        pts = [(r["depth"], r["avg_nodes"]) for r in rows if r["transposition_table"] == use_tt]
        ax.plot(*zip(*pts), marker="o", label=label)
    ax.set_yscale("log")
    ax.set_xlabel("search depth")
    ax.set_ylabel("average nodes searched (log scale)")
    ax.set_title("Minimax search effort")
    ax.legend()
    fig.tight_layout()
    fig.savefig(RESULTS / "minimax_benchmark.png", dpi=150)


if __name__ == "__main__":
    results = benchmark()
    save(results)
    print(f"Saved results to {RESULTS}")
