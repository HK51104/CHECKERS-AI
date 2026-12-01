import { ClockIcon, PersonIcon, RobotIcon } from "./Icons.jsx";
import { formatTime } from "../hooks/useClocks.js";

// A player's card: avatar, name, clock and the enemy pieces they have captured.
export default function PlayerCard({ colour, name, subtitle, time, active, captured, robot }) {
  const enemy = colour === "white" ? "black" : "white";
  return (
    <div className={`pcard ${active ? "active" : ""}`}>
      <div className="pcard-top">
        <div className="avatar">
          {robot ? <RobotIcon size={34} /> : <PersonIcon size={34} />}
          <span className={`chip side ${colour}`} />
        </div>
        <div className="pinfo">
          <div className="pname">{name}</div>
          <div className="psub">{subtitle}</div>
        </div>
      </div>
      <div className="pclock">
        <ClockIcon size={26} />
        <span>{formatTime(time)}</span>
      </div>
      <div className="ptray" aria-label={`${captured} pieces captured`}>
        {Array.from({ length: captured }, (_, i) => (
          <span key={i} className={`chip mini ${enemy}`} />
        ))}
      </div>
    </div>
  );
}
