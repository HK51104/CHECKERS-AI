"""Self-play training loop (AlphaZero-style) for checkers.

Run from the backend/ folder, for example:
    python -m checkers.ai.mcts_nn.train --iterations 2 --games 4 --sims 20 --eval-games 2
A real run (hours on CPU, faster with a GPU):
    python -m checkers.ai.mcts_nn.train --iterations 40 --games 20 --sims 60
Each iteration: self-play games -> train on the replay buffer -> save checkpoint ->
(every few iterations) play a match against minimax and log the win rate.
"""
from __future__ import annotations

import argparse
import csv
import random
import time
from collections import deque
from pathlib import Path

import numpy as np
import torch
import torch.nn.functional as F

from checkers.ai.mcts_nn.encoding import encode_board, policy_from_visits
from checkers.ai.mcts_nn.mcts import MCTSPlayer
from checkers.ai.mcts_nn.model import CheckersNet, NetEvaluator, save_checkpoint
from checkers.ai.minimax import MinimaxAI
from checkers.arena import play_match
from checkers.engine import BLACK, Board

BACKEND_DIR = Path(__file__).resolve().parents[3]
REPO_DIR = BACKEND_DIR.parent


def self_play_game(player: MCTSPlayer, max_plies: int = 150, temp_plies: int = 16):
    """Play one game against itself. Returns ([(state, policy, outcome)], status)."""
    board = Board.initial()
    samples = []
    for ply in range(max_plies):
        if board.status() != "ongoing":
            break
        player.temperature = 1.0 if ply < temp_plies else 0.0
        move = player.choose_move(board)
        if player.last_moves:
            pi = policy_from_visits(board, player.last_moves, player.last_visits)
            samples.append((encode_board(board), pi, board.turn))
        board = board.apply(move, validate=False)
    status = board.status()
    results = []
    for state, pi, turn in samples:
        if status == "black_wins":
            z = 1.0 if turn == BLACK else -1.0
        elif status == "white_wins":
            z = -1.0 if turn == BLACK else 1.0
        else:
            z = 0.0  # draw or game cut off
        results.append((state, pi, z))
    return results, status


def train_on_buffer(net, optimizer, buffer, epochs: int, batch_size: int, device: str) -> float:
    """Several passes over the replay buffer. Returns the mean loss."""
    net.train()
    data = list(buffer)
    total, batches = 0.0, 0
    for _ in range(epochs):
        random.shuffle(data)
        for i in range(0, len(data), batch_size):
            chunk = data[i : i + batch_size]
            if len(chunk) < 2:
                continue
            states = torch.from_numpy(np.stack([s for s, _, _ in chunk])).to(device)
            targets = torch.from_numpy(np.stack([p for _, p, _ in chunk])).to(device)
            values = torch.tensor([z for _, _, z in chunk], dtype=torch.float32, device=device)
            logits, pred = net(states)
            policy_loss = -(targets * F.log_softmax(logits, dim=1)).sum(dim=1).mean()
            value_loss = F.mse_loss(pred, values)
            loss = policy_loss + value_loss
            optimizer.zero_grad()
            loss.backward()
            optimizer.step()
            total += float(loss.item())
            batches += 1
    return total / max(1, batches)


def main() -> None:
    p = argparse.ArgumentParser(description="Self-play training for the checkers network")
    p.add_argument("--iterations", type=int, default=20)
    p.add_argument("--games", type=int, default=10, help="self-play games per iteration")
    p.add_argument("--sims", type=int, default=50, help="MCTS simulations per move")
    p.add_argument("--epochs", type=int, default=3)
    p.add_argument("--batch-size", type=int, default=128)
    p.add_argument("--lr", type=float, default=1e-3)
    p.add_argument("--channels", type=int, default=32)
    p.add_argument("--blocks", type=int, default=3)
    p.add_argument("--buffer", type=int, default=20000)
    p.add_argument("--eval-every", type=int, default=2)
    p.add_argument("--eval-games", type=int, default=10)
    p.add_argument("--eval-depth", type=int, default=2, help="minimax depth to test against")
    p.add_argument("--seed", type=int, default=0)
    p.add_argument("--out", default=str(BACKEND_DIR / "models" / "checkpoint.pt"))
    p.add_argument("--log", default=str(REPO_DIR / "experiments" / "results" / "training_log.csv"))
    args = p.parse_args()

    random.seed(args.seed)
    torch.manual_seed(args.seed)
    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"Training on {device}")

    net = CheckersNet(args.channels, args.blocks).to(device)
    optimizer = torch.optim.Adam(net.parameters(), lr=args.lr, weight_decay=1e-4)
    buffer: deque = deque(maxlen=args.buffer)
    log_path = Path(args.log)
    log_path.parent.mkdir(parents=True, exist_ok=True)
    new_log = not log_path.exists()
    log_file = open(log_path, "a", newline="")
    writer = csv.writer(log_file)
    if new_log:
        writer.writerow(["iteration", "samples", "loss", "eval_depth", "eval_score", "seconds"])

    for it in range(1, args.iterations + 1):
        start = time.time()
        net.eval()
        player = MCTSPlayer(
            NetEvaluator(net, device), simulations=args.sims, add_noise=True, seed=args.seed + it
        )
        outcomes = {"black_wins": 0, "white_wins": 0, "draw": 0}
        for _ in range(args.games):
            samples, status = self_play_game(player)
            buffer.extend(samples)
            outcomes[status if status in outcomes else "draw"] += 1
        loss = train_on_buffer(net, optimizer, buffer, args.epochs, args.batch_size, device)
        save_checkpoint(net, args.out, {"iteration": it})

        eval_score = ""
        if it % args.eval_every == 0 or it == args.iterations:
            net.eval()
            judge = MCTSPlayer(NetEvaluator(net, device), simulations=args.sims, temperature=0.0)
            match = play_match(
                judge, MinimaxAI(depth=args.eval_depth), games=args.eval_games, seed=it * 100
            )
            eval_score = round(match["score_a"], 3)
            print(f"  eval vs minimax depth {args.eval_depth}: {match}")

        seconds = round(time.time() - start, 1)
        print(f"iter {it}/{args.iterations} loss={loss:.4f} buffer={len(buffer)} games={outcomes} ({seconds}s)")
        writer.writerow([it, len(buffer), round(loss, 4), args.eval_depth, eval_score, seconds])
        log_file.flush()
    log_file.close()
    print(f"Saved checkpoint to {args.out}")


if __name__ == "__main__":
    main()
