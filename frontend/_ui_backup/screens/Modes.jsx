import { useState } from "react";
import { IconButton, SoundButton } from "../components/Hud.jsx";
import { CloseIcon, PersonIcon, RobotIcon } from "../components/Icons.jsx";
import * as api from "../api";

const LEVELS = [
  { label: "Easy", depth: 2 },
  { label: "Medium", depth: 4 },
  { label: "Hard", depth: 6 },
  { label: "Expert", depth: 8 },
];

function ColourChoice({ color, onChange }) {
  return (
    <div className="choices">
      {["black", "white"].map((c) => (
        <button
          key={c}
          className={`choice ${color === c ? "on" : ""}`}
          onClick={() => onChange(c)}
        >
          <span className={`chip ${c}`} />
          <span className="choice-text">
            <b>{c === "black" ? "Black" : "White"}</b>
            <small>{c === "black" ? "moves first" : "moves second"}</small>
          </span>
        </button>
      ))}
    </div>
  );
}

function SetupModal({ kind, onClose, onStart }) {
  const [color, setColor] = useState("black");
  const [depth, setDepth] = useState(4);
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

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
    const id = code.trim();
    if (!id) {
      setError("Enter a game code first.");
      return;
    }
    onStart({ mode: "online", id, color });
  }

  return (
    <div className="overlay" onClick={onClose}>
      <div className="modal" onClick={(e) => e.stopPropagation()}>
        <h3>{kind === "ai" ? "Play the computer" : "Play a friend online"}</h3>

        <div className="field">
          <span className="field-label">Your colour</span>
          <ColourChoice color={color} onChange={setColor} />
        </div>

        {kind === "ai" ? (
          <>
            <div className="field">
              <span className="field-label">Difficulty</span>
              <div className="choices levels">
                {LEVELS.map((l) => (
                  <button
                    key={l.depth}
                    className={`choice slim ${depth === l.depth ? "on" : ""}`}
                    onClick={() => setDepth(l.depth)}
                  >
                    {l.label}
                  </button>
                ))}
              </div>
            </div>
            <button
              className="btn gold wide"
              onClick={() => onStart({ mode: "ai", color, depth })}
            >
              Start game
            </button>
          </>
        ) : (
          <>
            <button className="btn gold wide" disabled={busy} onClick={createOnline}>
              Create game
            </button>
            <div className="divider">or join with a code</div>
            <div className="join">
              <input
                placeholder="Game code"
                value={code}
                onChange={(e) => setCode(e.target.value)}
              />
              <button className="btn" onClick={joinOnline}>
                Join
              </button>
            </div>
            <p className="hint">Your friend must pick the other colour.</p>
          </>
        )}
        {error && <div className="error">{error}</div>}
        <button className="link" onClick={onClose}>
          Cancel
        </button>
      </div>
    </div>
  );
}

export default function Modes({ onBack, onStart, muted, onToggleSound }) {
  const [setup, setSetup] = useState(null); // null | "ai" | "online"
  return (
    <div className="screen modes">
      <div className="hud-top right">
        <SoundButton muted={muted} onToggle={onToggleSound} />
        <IconButton label="Back" onClick={onBack}>
          <CloseIcon />
        </IconButton>
      </div>

      <h2 className="heading">Choose game mode</h2>

      <button className="tile" style={{ "--tile-bg": "#dcb470" }} onClick={() => setSetup("online")}>
        <span className="row">
          <PersonIcon />
          <span className="vs">VS</span>
          <PersonIcon />
        </span>
        <small>Friend online</small>
      </button>

      <button className="tile" style={{ "--tile-bg": "#dcb470" }} onClick={() => setSetup("ai")}>
        <span className="row">
          <PersonIcon />
          <span className="vs">VS</span>
          <RobotIcon />
        </span>
        <small>Computer</small>
      </button>

      {setup && <SetupModal kind={setup} onClose={() => setSetup(null)} onStart={onStart} />}
    </div>
  );
}