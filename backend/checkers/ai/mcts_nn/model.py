"""PyTorch policy/value network for checkers (Phase 4)."""
from __future__ import annotations

from pathlib import Path

import torch
import torch.nn as nn
import torch.nn.functional as F

from checkers.ai.mcts_nn.encoding import ACTION_SIZE, NUM_PLANES, encode_board, priors_for_moves


class ResBlock(nn.Module):
    def __init__(self, channels: int) -> None:
        super().__init__()
        self.conv1 = nn.Conv2d(channels, channels, 3, padding=1, bias=False)
        self.bn1 = nn.BatchNorm2d(channels)
        self.conv2 = nn.Conv2d(channels, channels, 3, padding=1, bias=False)
        self.bn2 = nn.BatchNorm2d(channels)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        y = F.relu(self.bn1(self.conv1(x)))
        y = self.bn2(self.conv2(y))
        return F.relu(x + y)


class CheckersNet(nn.Module):
    """Small ResNet with a policy head (1024 move logits) and a value head (-1..1)."""

    def __init__(self, channels: int = 64, blocks: int = 4) -> None:
        super().__init__()
        self.channels, self.blocks = channels, blocks
        self.stem = nn.Sequential(
            nn.Conv2d(NUM_PLANES, channels, 3, padding=1, bias=False),
            nn.BatchNorm2d(channels),
            nn.ReLU(),
        )
        self.tower = nn.Sequential(*[ResBlock(channels) for _ in range(blocks)])
        self.policy_conv = nn.Sequential(
            nn.Conv2d(channels, 2, 1, bias=False), nn.BatchNorm2d(2), nn.ReLU()
        )
        self.policy_fc = nn.Linear(2 * 8 * 8, ACTION_SIZE)
        self.value_conv = nn.Sequential(
            nn.Conv2d(channels, 1, 1, bias=False), nn.BatchNorm2d(1), nn.ReLU()
        )
        self.value_fc = nn.Sequential(
            nn.Linear(8 * 8, 64), nn.ReLU(), nn.Linear(64, 1), nn.Tanh()
        )

    def forward(self, x: torch.Tensor):
        h = self.tower(self.stem(x))
        policy_logits = self.policy_fc(self.policy_conv(h).flatten(1))
        value = self.value_fc(self.value_conv(h).flatten(1)).squeeze(1)
        return policy_logits, value


class NetEvaluator:
    """Adapts a CheckersNet to the evaluator interface used by MCTS."""

    def __init__(self, net: CheckersNet, device: str = "cpu") -> None:
        self.net = net.to(device).eval()
        self.device = device

    @torch.no_grad()
    def __call__(self, board, moves) -> tuple:
        x = torch.from_numpy(encode_board(board)).unsqueeze(0).to(self.device)
        logits, value = self.net(x)
        priors = priors_for_moves(board, moves, logits[0].cpu().numpy())
        return priors, float(value.item())


def save_checkpoint(net: CheckersNet, path, extra: dict | None = None) -> None:
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    torch.save(
        {
            "state_dict": net.state_dict(),
            "channels": net.channels,
            "blocks": net.blocks,
            "extra": extra or {},
        },
        path,
    )


def load_checkpoint(path, device: str = "cpu") -> CheckersNet:
    ckpt = torch.load(path, map_location=device)
    net = CheckersNet(ckpt["channels"], ckpt["blocks"])
    net.load_state_dict(ckpt["state_dict"])
    return net.to(device).eval()
