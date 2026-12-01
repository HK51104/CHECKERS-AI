// Decorative tilted board for the start page (pure CSS, no images).
export default function HeroBoard() {
  const cells = [];
  for (let r = 0; r < 8; r += 1) {
    for (let c = 0; c < 8; c += 1) {
      const dark = (r + c) % 2 === 1;
      // White starts at the bottom, as in the real game.
      const piece = dark && r < 3 ? "black" : dark && r > 4 ? "white" : null;
      cells.push(
        <div key={`${r}-${c}`} className={`hero-cell ${dark ? "dark" : "light"}`}>
          {piece && <span className={`hero-piece ${piece}`} />}
        </div>
      );
    }
  }
  return (
    <div className="hero" aria-hidden="true">
      <div className="hero-board">{cells}</div>
    </div>
  );
}

// Slowly rising pieces behind the title.
const FLOATIES = [
  { left: 6, size: 34, delay: 0, dur: 19, colour: "white" },
  { left: 16, size: 22, delay: 6, dur: 24, colour: "black" },
  { left: 27, size: 40, delay: 11, dur: 21, colour: "black" },
  { left: 41, size: 26, delay: 3, dur: 26, colour: "white" },
  { left: 55, size: 36, delay: 9, dur: 20, colour: "white" },
  { left: 66, size: 24, delay: 14, dur: 25, colour: "black" },
  { left: 77, size: 42, delay: 5, dur: 22, colour: "black" },
  { left: 88, size: 28, delay: 12, dur: 23, colour: "white" },
  { left: 94, size: 20, delay: 2, dur: 27, colour: "black" },
];

export function Floaties() {
  return (
    <div className="floaties" aria-hidden="true">
      {FLOATIES.map((f, i) => (
        <span
          key={i}
          className={`floaty chip ${f.colour}`}
          style={{
            left: `${f.left}%`,
            width: f.size,
            height: f.size,
            animationDelay: `-${f.delay}s`,
            animationDuration: `${f.dur}s`,
          }}
        />
      ))}
    </div>
  );
}
