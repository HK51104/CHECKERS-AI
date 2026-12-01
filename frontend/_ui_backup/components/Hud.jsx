import { ClockIcon, SpeakerIcon } from "./Icons.jsx";
import { formatTime } from "../hooks/useClocks.js";

export function IconButton({ label, onClick, children }) {
  return (
    <button className="icon-btn" aria-label={label} title={label} onClick={onClick}>
      {children}
    </button>
  );
}

export function SoundButton({ muted, onToggle }) {
  return (
    <IconButton label={muted ? "Turn sound on" : "Turn sound off"} onClick={onToggle}>
      <SpeakerIcon muted={muted} />
    </IconButton>
  );
}

// A player's clock: the side to move glows.
export function Timer({ colour, label, time, active }) {
  return (
    <div className={`timer ${active ? "active" : ""}`}>
      <ClockIcon />
      <div className="time-block">
        <span className="time">{formatTime(time)}</span>
        <small>{label}</small>
      </div>
      <span className={`chip ${colour}`} />
    </div>
  );
}
