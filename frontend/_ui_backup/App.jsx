import { useEffect, useRef, useState } from "react";
import Board from "./components/Board.jsx";
import { useGame } from "./hooks/useGame.js";
import { useWebSocket } from "./hooks/useWebSocket.js";
import * as api from "./api";

const LEVELS = [
  { label: "Easy", depth: 2 },
  { label: "Medium", depth: 4 },
  { label: "Hard", depth: 6 },
  { label: "Expert", depth: 8 },
];

function describe(state, myColor, thinking) {
  if (!state) return "Setting up the board...";
  if (state.status !== "ongoing") {
    if (state.status === "draw") return "It's a draw";
    const winner = state.status === "black_wins" ? "black" : "white";
    return winner === myColor ? "You won!" : "You lost";
  }
  if (thinking) return "Computer is thinking...";
  return state.turn === myColor ? "Your turn" : `Waiting for ${state.turn}...`;
}

function Field({ label, children }) {
  return (
    <div className="field">
      <span className="field-label">{label}</span>
      {children}
    </div>
  );
}

/* ---------- Start page: every option lives here ---------- */
function StartPage({ onStart, onNavigate }) {
  const [mode, setMode] = useState("ai");
  const [color, setColor] = useState("black");
  const [depth, setDepth] = useState(4);
  const [joinCode, setJoinCode] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  async function createOnline() {
    setBusy(true);
    setError("");
    try {
      const created = await api.createGame({ mode: "human" });
      onStart({ mode: "online", id: created.id, color });
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }

  function joinOnline() {
    const id = joinCode.trim();
    if (!id) {
      setError("Enter a game code first.");
      return;
    }
    onStart({ mode: "online", id, color });
  }

  return (
    <main className="start">
      <h1 className="logo">Checkers</h1>
      <p className="tagline">Play the computer, or challenge a friend online.</p>

      <div className="card">
        <div className="segmented">
          <button className={mode === "ai" ? "active" : ""} onClick={() => setMode("ai")}>
            vs Computer
          </button>
          <button className={mode === "online" ? "active" : ""} onClick={() => setMode("online")}>
            Play online
          </button>
        </div>

        <Field label="Your colour">
          <div className="choice-row">
            {["black", "white"].map((c) => (
              <button
                key={c}
                className={`choice ${color === c ? "active" : ""}`}
                onClick={() => setColor(c)}
              >
                {c === "black" ? "Black (moves first)" : "White"}
              </button>
            ))}
          </div>
        </Field>

        {mode === "ai" ? (
          <>
            <Field label="Difficulty">
              <div className="choice-row">
                {LEVELS.map((l) => (
                  <button
                    key={l.depth}
                    className={`choice ${depth === l.depth ? "active" : ""}`}
                    onClick={() => setDepth(l.depth)}
                  >
                    {l.label}
                  </button>
                ))}
              </div>
            </Field>
            <button className="primary big" onClick={() => onStart({ mode: "ai", color, depth })}>
              Start game
            </button>
          </>
        ) : (
          <>
            <button className="primary big" disabled={busy} onClick={createOnline}>
              Create online game
            </button>
            <div className="divider">or join a friend</div>
            <div className="join">
              <input
                placeholder="Game code"
                value={joinCode}
                onChange={(e) => setJoinCode(e.target.value)}
              />
              <button onClick={joinOnline}>Join</button>
            </div>
            <p className="hint">Pick your colour above. Your opponent must take the other one.</p>
          </>
        )}
        {error && <div className="error">{error}</div>}
      </div>

      <div className="links">
        <button className="link" onClick={() => onNavigate("replays")}>
          Replays
        </button>
        <button className="link" onClick={() => onNavigate("leaderboard")}>
          Leaderboard
        </button>
      </div>
    </main>
  );
}

/* ---------- Game screen: just the board, the status and a way out ---------- */
function GameScreen({ config, onExit }) {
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
  const thinking = isAi && game.busy;
  const finished = !!state && state.status !== "ongoing";
  const interactive = !!state && !finished && state.turn === config.color && !thinking;
  const onMove = isAi ? game.move : socket.move;
  const message = describe(state, config.color, thinking);

  return (
    <main className="game">
      <div className="topbar">
        <button className="link" onClick={onExit}>
          &larr; Leave game
        </button>
        {!isAi && (
          <span className="code">
            Game code <b>{config.id}</b>
          </span>
        )}
      </div>

      {state ? (
        <Board
          grid={state.grid}
          legalMoves={state.legal_moves}
          lastMove={state.last_move}
          flipped={config.color === "white"}
          interactive={interactive}
          onMove={onMove}
        />
      ) : (
        <div className="placeholder">{error ? "" : "Setting up the board..."}</div>
      )}

      <div className="statusbar">
        <span className="status">{message}</span>
        {state && <span className="meta">Moves: {state.move_count}</span>}
      </div>
      {error && <div className="error">{error}</div>}

      {finished && (
        <div className="result">
          <h2>{message}</h2>
          <button className="primary" onClick={onExit}>
            Back to menu
          </button>
        </div>
      )}
    </main>
  );
}

/* ---------- Secondary pages, opened from the start page ---------- */
function ReplayPage({ onBack }) {
  const [games, setGames] = useState([]);
  const [replay, setReplay] = useState(null);
  const [step, setStep] = useState(0);
  const [error, setError] = useState("");

  useEffect(() => {
    api.getHistory().then(setGames).catch((e) => setError(e.message));
  }, []);

  async function open(id) {
    setError("");
    try {
      setReplay(await api.getReplay(id));
      setStep(0);
    } catch (e) {
      setError(e.message);
    }
  }

  return (
    <main className="game">
      <div className="topbar">
        <button className="link" onClick={onBack}>
          &larr; Back
        </button>
        <h2 className="page-title">Replays</h2>
      </div>

      {replay ? (
        <>
          <Board grid={replay.grids[step]} />
          <div className="card replay-controls">
            <div className="status">
              {replay.black} vs {replay.white}: {replay.result.replace("_", " ")}
            </div>
            <input
              type="range"
              min="0"
              max={replay.grids.length - 1}
              value={step}
              onChange={(e) => setStep(Number(e.target.value))}
            />
            <div className="join">
              <button disabled={step === 0} onClick={() => setStep(step - 1)}>
                Back
              </button>
              <button disabled={step === replay.grids.length - 1} onClick={() => setStep(step + 1)}>
                Forward
              </button>
            </div>
          </div>
        </>
      ) : null}

      <div className="card">
        <ul className="list">
          {games.length === 0 && <li className="meta">No finished games yet.</li>}
          {games.map((g) => (
            <li key={g.id}>
              <button onClick={() => open(g.id)}>
                {g.black} vs {g.white} ({g.moves} moves, {g.result.replace("_", " ")})
              </button>
            </li>
          ))}
        </ul>
      </div>
      {error && <div className="error">{error}</div>}
    </main>
  );
}

function LeaderboardPage({ onBack }) {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState("");

  useEffect(() => {
    api.getLeaderboard().then(setRows).catch((e) => setError(e.message));
  }, []);

  return (
    <main className="game">
      <div className="topbar">
        <button className="link" onClick={onBack}>
          &larr; Back
        </button>
        <h2 className="page-title">Leaderboard</h2>
      </div>
      <div className="card">
        {rows.length === 0 ? (
          <p className="meta">Finish a game against the computer to appear here.</p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Player</th>
                <th>Rating</th>
                <th>Games</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.name}>
                  <td>{r.name}</td>
                  <td>{r.rating}</td>
                  <td>{r.games}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
      {error && <div className="error">{error}</div>}
    </main>
  );
}

export default function App() {
  const [screen, setScreen] = useState("menu"); // menu | game | replays | leaderboard
  const [config, setConfig] = useState(null);

  const start = (cfg) => {
    setConfig(cfg);
    setScreen("game");
  };
  const toMenu = () => {
    setConfig(null);
    setScreen("menu");
  };

  return (
    <div className="app">
      {screen === "menu" && <StartPage onStart={start} onNavigate={setScreen} />}
      {screen === "game" && config && <GameScreen config={config} onExit={toMenu} />}
      {screen === "replays" && <ReplayPage onBack={toMenu} />}
      {screen === "leaderboard" && <LeaderboardPage onBack={toMenu} />}
    </div>
  );
}