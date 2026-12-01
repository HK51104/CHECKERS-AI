// One board square. Pieces are drawn on a separate animated layer (see Board.jsx).
export default function Square({ r, c, selected, target, last, movable, must, onClick }) {
  const dark = (r + c) % 2 === 1;
  const className = [
    "square",
    dark ? "dark" : "light",
    selected && "selected",
    last && "last",
    movable && "movable",
    movable && must && "must",
  ]
    .filter(Boolean)
    .join(" ");
  return (
    <div className={className} onClick={onClick}>
      {target && <span className="dot" />}
    </div>
  );
}
