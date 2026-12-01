from checkers.ai.minimax import MinimaxAI
from checkers.engine import BLACK, WHITE, Board
from checkers.rating import EloSystem

def play(black_ai, white_ai):
    board = Board.initial()
    for _ in range(200):
        if board.status() != "ongoing":
            break
        ai = black_ai if board.turn == BLACK else white_ai
        board = board.apply(ai.choose_move(board), validate=False)
    return board.status()

elo = EloSystem()
bots = {"minimax_2": MinimaxAI(depth=2), "minimax_4": MinimaxAI(depth=4)}
for _ in range(4):
    for a, b in [("minimax_4", "minimax_2"), ("minimax_2", "minimax_4")]:
        result = play(bots[a], bots[b])
        score = 1.0 if result == "black_wins" else 0.0 if result == "white_wins" else 0.5
        elo.record(a, b, score)
print(elo.leaderboard())