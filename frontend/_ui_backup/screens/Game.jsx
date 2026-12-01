import { useEffect, useRef, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton, SoundButton, Timer } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import { useClocks } from "../hooks/useClocks.js";
import { useGame } from "../hooks/useGame.js";
import { useWebSocket } from "../hooks/useWebSocket.js";
import { sfx } from "../sound.js";

function outcome(state, myColor) {
  if (state.status === "draw") return "It's a draw";
  const winner = state.status === "black_wins" ? "black" : "white";
  return winner === myColor ? "You won!" : "You lost";
}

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
  const opponent = me === "black" ? "white" : "black";
  const thinking = isAi && game.busy;
  const finished = !!state && state.status !== "ongoing";
  const interactive = !!state && !finished && state.turn === me && !thinking;
  const onMove = isAi ? game.move : socket.move;
  const times = useClocks(state);

  // The mandatory-jump plaque slides in at the start of a turn that must capture.
  const mustJump =
    interactive && state.legal_moves.length > 0 && state.legal_moves[0].captured.length > 0;
  const [plaque, setPlaque] = useState(false);
  const turnKey = state ? state.move_count : -1;
  useEffect(() => {
    if (!mustJump) {
      setPlaque(false);
      return undefined;
    }
    const show = setTimeout(() => setPlaque(true), 700);
    const hide = setTimeout(() => setPlaque(false), 3300);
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

  return (
    <div className="screen game">
      <div className="hud-top">
        <Timer
          colour={opponent}
          label={isAi ? "Computer" : "Opponent"}
          time={times[opponent]}
          active={!!state && !finished && state.turn === opponent}
        />
        <div className="hud-buttons">
          <SoundButton muted={muted} onToggle={onToggleSound} />
          <IconButton label="Leave game" onClick={leave}>
            <CloseIcon />
          </IconButton>
        </div>
      </div>

      <div className="plank">
        <span>{message}</span>
      </div>
      {!isAi && state && state.move_count === 0 && (
        <p className="hint center">Share this code with your friend so they can join.</p>
      )}

      {state ? (
        <Board
          grid={state.grid}
          legalMoves={state.legal_moves}
          lastMove={state.last_move}
          flipped={me === "white"}
          interactive={interactive}
          onMove={onMove}
        />
      ) : (
        <div className="placeholder" />
      )}
      {error && <div className="error">{error}</div>}

      <div className="hud-bottom">
        <div className={`plaque ${plaque ? "show" : ""}`}>
          MANDATORY
          <br />
          JUMP!
        </div>
        <Timer
          colour={me}
          label="You"
          time={times[me]}
          active={!!state && !finished && state.turn === me}
        />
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