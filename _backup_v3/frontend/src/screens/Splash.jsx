import HeroBoard, { Floaties } from "../components/HeroBoard.jsx";
import { SoundButton } from "../components/Hud.jsx";
import { PlayIcon } from "../components/Icons.jsx";

export default function Splash({ onPlay, onNavigate, onStyle, muted, onToggleSound }) {
  return (
    <div className="screen splash">
      <Floaties />
      <div className="corner-buttons">
        <SoundButton muted={muted} onToggle={onToggleSound} onStyle={onStyle} />
      </div>
      <h1 className="title">Checkers</h1>
      <p className="subtitle">Classic draughts. Smart AI.</p>
      <HeroBoard />
      <button className="play-btn" aria-label="Play" onClick={onPlay}>
        <PlayIcon />
      </button>
      <div className="links">
        <button className="link" onClick={() => onNavigate("replays")}>
          Replays
        </button>
        <span className="sep">|</span>
        <button className="link" onClick={() => onNavigate("leaderboard")}>
          Leaderboard
        </button>
      </div>
    </div>
  );
}
