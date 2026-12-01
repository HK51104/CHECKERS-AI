# Checkers: full-stack game platform with classical and learning-based AI

A complete American checkers (English draughts) project: a tested rules engine, a minimax AI,
an AlphaZero-style self-play agent (MCTS + PyTorch), a FastAPI backend with live multiplayer,
a React frontend, Elo ratings, benchmarks and Docker deployment.

![architecture](docs/architecture.svg)

## Features

* **Rules engine**: forced captures, multi-jumps, men vs kings, crowning ends the turn,
  win / draw by 80-ply clock and threefold repetition.
* **Minimax AI**: negamax with alpha-beta pruning, iterative deepening with a time limit,
  transposition table, move ordering, capture extension, heuristic evaluation
  (material, advancement, centre control, back row, mobility).
* **Learning AI**: policy/value ResNet in PyTorch, MCTS with PUCT, Dirichlet noise,
  self-play training loop with periodic evaluation against minimax.
* **Backend**: FastAPI REST API (new game, move, undo, replay, history, leaderboard) and
  WebSocket rooms for human-vs-human play; SQLAlchemy storage (SQLite locally, PostgreSQL in Docker).
* **Frontend**: React + Vite board with click-to-move, difficulty slider, undo,
  online games by game code, replays and an Elo leaderboard.
* **Engineering**: pytest suite, GitHub Actions CI, Dockerfiles and docker-compose.

## Project layout

```
backend/
  checkers/            engine.py, rating.py, arena.py
    ai/                evaluation.py, minimax.py, transposition.py
      mcts_nn/         encoding.py, mcts.py, model.py, train.py
  app/                 main.py, routes.py, websocket.py, models.py, db.py,
                       game_service.py, storage.py
  tests/               engine, minimax, rating, mcts, encoding, nn, game service, api
frontend/              React app (src/components, src/hooks)
experiments/           benchmark_minimax.py, minimax_vs_rl.ipynb, results/
docs/                  architecture diagram
```

## Quick start (Windows PowerShell)

### 1. Backend and tests

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
python -m pytest
uvicorn app.main:app --reload        # API on http://localhost:8000 (docs at /docs)
```

### 2. Frontend (second terminal)

```powershell
cd frontend
npm install
npm run dev                          # http://localhost:5173
```

### 3. Everything with Docker

```powershell
docker compose up --build            # app on http://localhost:8080
```

### 4. Train the neural agent (optional)

```powershell
cd backend
pip install -r requirements-ml.txt
# quick smoke test (a couple of minutes)
python -m checkers.ai.mcts_nn.train --iterations 2 --games 4 --sims 20 --eval-games 2
# a real run (hours on CPU)
python -m checkers.ai.mcts_nn.train --iterations 40 --games 20 --sims 60
```

The checkpoint is saved to `backend/models/checkpoint.pt` and the training curve to
`experiments/results/training_log.csv`. Then open `experiments/minimax_vs_rl.ipynb` to compare
the agent with minimax at several depths.

### 5. Benchmarks

```powershell
python experiments/benchmark_minimax.py
```

## API summary

| Method | Path | Purpose |
|---|---|---|
| POST | `/api/games` | create a game (`mode`: `ai` or `human`, `ai_depth`, `human_color`) |
| GET | `/api/games/{id}` | current state with legal moves |
| POST | `/api/games/{id}/move` | play `{start, end}`; the computer replies |
| POST | `/api/games/{id}/undo` | take back the last turn (vs computer) |
| GET | `/api/games/{id}/replay` | every position of a game |
| GET | `/api/history` | recent finished games |
| GET | `/api/leaderboard` | Elo ratings |
| WS | `/ws/{id}?color=black\|white` | live online play (omit `color` to spectate) |

## Benchmarks

Search effort per move, averaged over 5 opening positions (`experiments/benchmark_minimax.py`):

| Depth | Nodes, alpha-beta only | Nodes, + transposition table | Time per move (before / after) |
|---|---|---|---|
| 4 | 332 | 199 | 0.049 s / 0.029 s |
| 6 | 4,336 | 1,307 | 0.419 s / 0.121 s |
| 8 | 49,800 | 8,355 | 4.7 s / 0.85 s |

At depth 8 the transposition table cuts nodes searched by about 83% (6x fewer) and per-move time by
about 5.6x. Times depend on the machine, so re-run the script on yours and update this table.
The node counts are deterministic.

### Reinforcement learning results

*Fill in after your training run:* training budget, win rate against minimax at depths 1-6
(`experiments/results/rl_vs_minimax.csv`) and the Elo table from the notebook.

## Design notes

* The engine is immutable-style (`Board.apply` returns a new board), which keeps search and MCTS simple.
* Neural-network inputs are always from the side to move's point of view (the board is rotated
  for white), so one network plays both colours.
* MCTS depends only on an `evaluator(board, moves) -> (priors, value)` callable, so it is tested
  with a hand-written evaluator without needing PyTorch.

## Known limitations and next steps

* Online games have no authentication, so anyone with the game code and an unused colour can join.
* Game sessions live in memory (finished games are stored in the database).
* Board states are tuples; a bitboard representation and Zobrist hashing would make search much faster.
* Neural MCTS evaluates one position per call; batching positions would speed up training on a GPU.

## Resume bullets (replace the bracketed values with your own measurements)

* Built a full-stack checkers platform (React, FastAPI, WebSockets, SQLAlchemy/PostgreSQL) with
  real-time multiplayer, undo, replays and Elo ratings, deployed with Docker and GitHub Actions CI.
* Implemented a minimax engine with alpha-beta pruning, iterative deepening and a transposition table,
  cutting nodes searched by 83% at depth 8 (49.8k to 8.4k per move, 4.7 s to 0.85 s).
* Trained an AlphaZero-style agent (MCTS + PyTorch ResNet, self-play) that scored [X]% against
  depth-[N] minimax over [M] games; wrote a [N]-test pytest suite covering rules, search and API.
