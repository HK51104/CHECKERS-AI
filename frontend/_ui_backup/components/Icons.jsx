// Small inline SVG icons (they take their colour from the surrounding text colour).
export function PersonIcon({ size = 64 }) {
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <circle cx="32" cy="20" r="13" fill="currentColor" />
      <path d="M6 58c0-15 11-24 26-24s26 9 26 24z" fill="currentColor" />
    </svg>
  );
}

export function RobotIcon({ size = 64 }) {
  const cut = { fill: "var(--tile-bg)" };
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <rect x="30" y="7" width="4" height="10" fill="currentColor" />
      <circle cx="32" cy="7" r="4" fill="currentColor" />
      <rect x="14" y="16" width="36" height="30" rx="6" fill="currentColor" />
      <rect x="6" y="26" width="6" height="12" rx="2" fill="currentColor" />
      <rect x="52" y="26" width="6" height="12" rx="2" fill="currentColor" />
      <circle cx="25" cy="28" r="4" style={cut} />
      <circle cx="39" cy="28" r="4" style={cut} />
      <rect x="22" y="36" width="20" height="5" rx="2" style={cut} />
      <rect x="18" y="49" width="28" height="11" rx="3" fill="currentColor" />
    </svg>
  );
}

export function SpeakerIcon({ muted = false, size = 30 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      <path d="M4 12h6l8-6v20l-8-6H4z" fill="currentColor" />
      {muted ? (
        <path d="M22 11l7 10M29 11l-7 10" stroke="currentColor" strokeWidth="3" strokeLinecap="round" />
      ) : (
        <>
          <path d="M22 11c2 2.5 2 7.5 0 10" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
          <path d="M26 7c4 4.5 4 13.5 0 18" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
        </>
      )}
    </svg>
  );
}

export function CloseIcon({ size = 28 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      <path d="M7 7l18 18M25 7L7 25" stroke="currentColor" strokeWidth="5" strokeLinecap="round" />
    </svg>
  );
}

export function ClockIcon({ size = 34 }) {
  return (
    <svg viewBox="0 0 40 40" width={size} height={size} aria-hidden="true">
      <rect x="16" y="2" width="8" height="5" rx="1.5" fill="currentColor" />
      <circle cx="20" cy="23" r="14" fill="none" stroke="currentColor" strokeWidth="4" />
      <path d="M20 14v9l6 4" fill="none" stroke="currentColor" strokeWidth="3.4" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function PlayIcon({ size = 76 }) {
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <path d="M16 8l40 24-40 24z" fill="currentColor" />
    </svg>
  );
}