import { useEffect, useState } from "react";
import { FullscreenIcon, PaletteIcon, SpeakerIcon } from "./Icons.jsx";

export function IconButton({ label, onClick, children }) {
  return (
    <button className="icon-btn" aria-label={label} title={label} onClick={onClick}>
      {children}
    </button>
  );
}

// Toggles the browser's full-screen mode (hidden where the browser cannot do it).
export function FullscreenButton() {
  const [full, setFull] = useState(!!document.fullscreenElement);

  useEffect(() => {
    const onChange = () => setFull(!!document.fullscreenElement);
    document.addEventListener("fullscreenchange", onChange);
    return () => document.removeEventListener("fullscreenchange", onChange);
  }, []);

  if (!document.documentElement.requestFullscreen) return null;

  function toggle() {
    if (document.fullscreenElement) document.exitFullscreen();
    else document.documentElement.requestFullscreen().catch(() => {});
  }

  return (
    <IconButton label={full ? "Exit full screen" : "Full screen"} onClick={toggle}>
      <FullscreenIcon exit={full} />
    </IconButton>
  );
}

// Appearance (optional), full screen and sound buttons for a screen's top corner.
export function SoundButton({ muted, onToggle, onStyle }) {
  return (
    <>
      {onStyle && (
        <IconButton label="Appearance" onClick={onStyle}>
          <PaletteIcon />
        </IconButton>
      )}
      <FullscreenButton />
      <IconButton label={muted ? "Turn sound on" : "Turn sound off"} onClick={onToggle}>
        <SpeakerIcon muted={muted} />
      </IconButton>
    </>
  );
}
