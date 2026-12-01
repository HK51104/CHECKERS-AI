// Decorative tilted board for the start page (pure CSS, no images).
export default function HeroBoard() {
  const cells = [];
  for (let r = 0; r < 8; r += 1) {
    for (let c = 0; c < 8; c += 1) {
      const dark = (r + c) % 2 === 1;
      const piece = dark && r < 3 ? "white" : dark && r > 4 ? "black" : null;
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