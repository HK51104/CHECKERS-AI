import pytest

torch = pytest.importorskip("torch")
np = pytest.importorskip("numpy")

from checkers.ai.mcts_nn.encoding import ACTION_SIZE, NUM_PLANES, encode_board, policy_from_visits  # noqa: E402
from checkers.ai.mcts_nn.mcts import MCTSPlayer  # noqa: E402
from checkers.ai.mcts_nn.model import CheckersNet, NetEvaluator, load_checkpoint, save_checkpoint  # noqa: E402
from checkers.ai.mcts_nn.train import train_on_buffer  # noqa: E402
from checkers.engine import Board  # noqa: E402


def test_forward_shapes():
    net = CheckersNet(channels=8, blocks=1).eval()
    logits, value = net(torch.zeros(3, NUM_PLANES, 8, 8))
    assert logits.shape == (3, ACTION_SIZE)
    assert value.shape == (3,)
    assert float(value.abs().max()) <= 1.0


def test_evaluator_gives_one_prior_per_move():
    board = Board.initial()
    moves = board.legal_moves()
    priors, value = NetEvaluator(CheckersNet(8, 1))(board, moves)
    assert len(priors) == len(moves)
    assert sum(priors) == pytest.approx(1.0, abs=1e-4)
    assert -1.0 <= value <= 1.0


def test_checkpoint_round_trip(tmp_path):
    net = CheckersNet(8, 1).eval()
    path = tmp_path / "ck.pt"
    save_checkpoint(net, path, {"iteration": 1})
    loaded = load_checkpoint(path)
    x = torch.randn(2, NUM_PLANES, 8, 8)
    assert torch.allclose(net(x)[0], loaded(x)[0], atol=1e-5)


def test_mcts_player_with_network_plays_legal_move():
    board = Board.initial()
    player = MCTSPlayer(NetEvaluator(CheckersNet(8, 1)), simulations=10, seed=0)
    assert player.choose_move(board) in board.legal_moves()


def test_one_training_pass_runs():
    net = CheckersNet(8, 1)
    board = Board.initial()
    moves = board.legal_moves()
    pi = policy_from_visits(board, moves, [1] * len(moves))
    buffer = [(encode_board(board), pi, 1.0), (encode_board(board), pi, -1.0)] * 4
    opt = torch.optim.Adam(net.parameters(), lr=1e-3)
    loss = train_on_buffer(net, opt, buffer, epochs=1, batch_size=4, device="cpu")
    assert loss > 0
