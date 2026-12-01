"""Phase 4: learning-based checkers AI (AlphaZero-style MCTS + policy/value network).

encoding.py  board <-> tensor and move <-> action index (numpy)
mcts.py      Monte Carlo Tree Search with PUCT (pure Python, evaluator-agnostic)
model.py     PyTorch policy/value network and checkpoint helpers
train.py     self-play training loop with periodic evaluation against minimax
"""
