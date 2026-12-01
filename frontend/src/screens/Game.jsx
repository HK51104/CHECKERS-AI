import { useEffect, useRef, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton, SoundButton } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import MoveLog from "../components/MoveLog.jsx";
import PlayerCard from "../components/PlayerCard.jsx";
import { useClocks } from "../hooks/useClocks.js";
import { useGame } from "../hooks/useGame.js";
import { useWebSocket } from "../hooks/useWebSocket.js";
import { sfx } from "../sound.js";

const LEVEL_NAMES = { 2: "Easy", 4: "Medium", 6: "Hard", 8: "Expert" };
const START_PIECES = 12;

function outcome(state, myColor) {
  if (state.status === "draw") return "It's a draw";
  const winner = state.status === "black_wins" ? "black" : "white";
  return winner === myColor ? "You won!" : "You lost";
}

function countPieces(grid) {
  const count = { white: 0, black: 0 };
  grid.forEach((row) =>
    [...row].forEach((ch) => {
      if (ch === "w" || ch === "W") count.white += 1;
      else if (ch === "b" || ch === "B") count.black += 1;
    })
  );
  return count;
}

const sideLabel = (colour) => (colour === "white" ? "White - moves first" : "Black - moves second");

export default function Game({ config, onExit, onReplay, muted, onToggleSound }) {
  const isAi = config.mode === "ai";
  const game = useGame();
  const socket = useWebSocket(isAi ? "" : config.id, config.color);
  const started = useRef(false);

  useEffect(() => {
    if (isAi && !started.current) {
      started.current = true;
      game.newGame({ ai_depth: config.depth, human_color: config.color });
    }
  }, []); // start the game once when the screen opens

  const state = isAi ? game.state : socket.state;
  const error = isAi ? game.error : socket.error;
  const me = config.color;
  const opponent = me === "white" ? "black" : "white";
  const thinking = isAi && game.busy;
  const finished = !!state && state.status !== "ongoing";
  const interactive = !!state && !finished && state.turn === me && !thinking;
  const onMove = isAi ? game.move : socket.move;
  const times = useClocks(state);
  const counts = state ? countPieces(state.grid) : { white: START_PIECES, black: START_PIECES };

  // A ribbon sweeps across the board at the start of a turn that must capture.
  const mustJump =
    interactive && state.legal_moves.length > 0 && state.legal_moves[0].captured.length > 0;
  const [ribbon, setRibbon] = useState(false);
  const turnKey = state ? state.move_count : -1;
  useEffect(() => {
    if (!mustJump) {
      setRibbon(false);
      return undefined;
    }
    const show = setTimeout(() => setRibbon(true), 700);
    const hide = setTimeout(() => setRibbon(false), 3300);
    return () => {
      clearTimeout(show);
      clearTimeout(hide);
    };
  }, [mustJump, turnKey]);

  // Show the result after the last move has finished animating.
  const [showResult, setShowResult] = useState(false);
  useEffect(() => {
    if (!finished) {
      setShowResult(false);
      return undefined;
    }
    const timer = setTimeout(() => {
      setShowResult(true);
      if (state.status === "draw") sfx.draw();
      else if (outcome(state, me) === "You won!") sfx.win();
      else sfx.lose();
    }, 900);
    return () => clearTimeout(timer);
  }, [finished]); // eslint-disable-line react-hooks/exhaustive-deps

  let message = "Setting up the board...";
  if (state) {
    if (finished) message = outcome(state, me);
    else if (!isAi && state.move_count === 0) message = `Game code: ${config.id}`;
    else if (thinking) message = "Computer is thinking...";
    else message = state.turn === me ? "Your turn" : isAi ? "Computer's turn" : "Opponent's turn";
  }
  if (!state && error) message = "Could not start the game";

  function leave() {
    if (!state || finished || state.move_count === 0 || window.confirm("Leave this game?")) {
      onExit();
    }
  }

  const live = !!state && !finished;

  return (
    <div className="screen game">
      <div className="corner-buttons">
        <SoundButton muted={muted} onToggle={onToggleSound} />
        <IconButton label="Leave game" onClick={leave}>
          <CloseIcon />
        </IconButton>
      </div>

      <div className="arena">
        <div className="arena-side opponent">
          <PlayerCard
            colour={opponent}
            name={isAi ? "Computer" : "Opponent"}
            subtitle={isAi ? `${LEVEL_NAMES[config.depth] || "Custom"} level` : sideLabel(opponent)}
            time={times[opponent]}
            active={live && state.turn === opponent}
            captured={START_PIECES - counts[me]}
            robot={isAi}
          />
        </div>

        <div className="arena-center">
          <div className="plank">
            <span>{message}</span>
          </div>
          {!isAi && state && state.move_count === 0 && (
            <p className="hint center">Share this code with your friend so they can join.</p>
          )}
          <div className="board-wrap">
            {state ? (
              <Board
                grid={state.grid}
                legalMoves={state.legal_moves}
                lastMove={state.last_move}
                flipped={me === "black"}
                interactive={interactive}
                onMove={onMove}
              />
            ) : (
              <div className="placeholder" />
            )}
            <div className={`ribbon ${ribbon ? "show" : ""}`}>Mandatory jump</div>
          </div>
          {error && <div className="error">{error}</div>}
        </div>

        <div className="arena-side you">
          <PlayerCard
            colour={me}
            name="You"
            subtitle={sideLabel(me)}
            time={times[me]}
            active={live && state.turn === me}
            captured={START_PIECES - counts[opponent]}
          />
          <MoveLog history={state && state.history ? state.history : []} />
        </div>
      </div>

      {showResult && (
        <div className="overlay">
          <div className="modal result">
            <h2>{message}</h2>
            <p className="hint center">Moves played: {state.move_count}</p>
            <div className="row-buttons">
              {isAi && (
                <button className="btn gold" onClick={onReplay}>
                  Play again
                </button>
              )}
              <button className="btn" onClick={onExit}>
                Menu
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
