import { useEffect, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import * as api from "../api";

function PageHeader({ title, onBack }) {
  return (
    <div className="page-head">
      <h2 className="page-title">{title}</h2>
      <IconButton label="Back" onClick={onBack}>
        <CloseIcon />
      </IconButton>
    </div>
  );
}

export function ReplayPage({ onBack }) {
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
    <div className="screen page">
      <PageHeader title="Replays" onBack={onBack} />
      {replay && (
        <>
          <Board grid={replay.grids[step]} />
          <div className="panel">
            <div className="panel-title">
              {replay.black} vs {replay.white}: {replay.result.replace("_", " ")}
            </div>
            <input
              type="range"
              min="0"
              max={replay.grids.length - 1}
              value={step}
              onChange={(e) => setStep(Number(e.target.value))}
            />
            <div className="row-buttons">
              <button className="btn" disabled={step === 0} onClick={() => setStep(step - 1)}>
                Back
              </button>
              <button
                className="btn"
                disabled={step === replay.grids.length - 1}
                onClick={() => setStep(step + 1)}
              >
                Forward
              </button>
            </div>
          </div>
        </>
      )}
      <div className="panel">
        <ul className="list">
          {games.length === 0 && <li className="hint">No finished games yet.</li>}
          {games.map((g) => (
            <li key={g.id}>
              <button className="btn wide left" onClick={() => open(g.id)}>
                {g.black} vs {g.white} ({g.moves} moves, {g.result.replace("_", " ")})
              </button>
            </li>
          ))}
        </ul>
      </div>
      {error && <div className="error">{error}</div>}
    </div>
  );
}

export function LeaderboardPage({ onBack }) {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState("");

  useEffect(() => {
    api.getLeaderboard().then(setRows).catch((e) => setError(e.message));
  }, []);

  return (
    <div className="screen page">
      <PageHeader title="Leaderboard" onBack={onBack} />
      <div className="panel">
        {rows.length === 0 ? (
          <p className="hint">Finish a game against the computer to appear here.</p>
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
    </div>
  );
}
