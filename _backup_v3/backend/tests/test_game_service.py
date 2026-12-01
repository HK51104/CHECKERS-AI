import pytest

from app.game_service import (
    GameOver,
    IllegalMove,
    NotYourTurn,
    create_game,
    get_game,
    replay_from_paths,
)
from checkers.engine import BLACK, WHITE, Board


def test_new_ai_game_white_to_move():
    s = create_game("ai", ai_depth=1, human_color=WHITE)
    st = s.state()
    assert st["turn"] == WHITE and st["move_count"] == 0
    assert len(st["legal_moves"]) == 7
    assert st["history"] == []
    assert get_game(s.id) is s


def test_human_move_gets_computer_reply():
    s = create_game("ai", ai_depth=1)  # the human plays white by default
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    s.ai_reply()
    st = s.state()
    assert st["move_count"] == 2 and len(st["history"]) == 2
    assert s.board.turn == WHITE


def test_computer_opens_when_human_is_black():
    s = create_game("ai", ai_depth=1, human_color=BLACK)
    assert s.state()["move_count"] == 1
    assert s.board.turn == BLACK


def test_illegal_and_wrong_turn_rejected():
    s = create_game("ai", ai_depth=1)
    with pytest.raises(IllegalMove):
        s.play((0, 0), (7, 7), WHITE)
    with pytest.raises(NotYourTurn):
        s.play((2, 1), (3, 0), BLACK)


def test_undo_restores_start_in_ai_mode():
    s = create_game("ai", ai_depth=1)
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    s.ai_reply()
    s.undo()
    assert s.state()["move_count"] == 0
    assert s.board.turn == WHITE


def test_undo_when_human_is_black_keeps_computer_opening():
    s = create_game("ai", ai_depth=1, human_color=BLACK)
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], BLACK)
    s.ai_reply()
    s.undo()
    assert s.state()["move_count"] == 1
    assert s.board.turn == BLACK


def test_human_vs_human_alternates_colours():
    s = create_game("human")
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    assert s.board.turn == BLACK
    with pytest.raises(NotYourTurn):
        s.play((5, 0), (4, 1), WHITE)
    assert s.ai_reply() is None


def test_game_over_blocks_moves():
    s = create_game("human")
    s.board = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    assert s.status == "black_wins"
    with pytest.raises(GameOver):
        s.play((7, 2), (6, 1), WHITE)
    assert s.state()["legal_moves"] == []


def test_replay_from_paths_matches_live_game():
    s = create_game("ai", ai_depth=1)
    for _ in range(3):
        m = s.state()["legal_moves"][0]["path"]
        s.play(m[0], m[-1], WHITE)
        s.ai_reply()
    paths = [[list(sq) for sq in mv.path] for mv in s.moves]
    assert replay_from_paths(paths) == s.replay_grids()
