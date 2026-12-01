import Piece from "./Piece.jsx";

export default function Square({ r, c, piece, selected, target, last, onClick }) {
  const dark = (r + c) % 2 === 1;
  const className = ["square", dark ? "dark" : "light", selected && "selected", last && "last"]
    .filter(Boolean)
    .join(" ");
  return (
    <div className={className} onClick={onClick}>
      {piece !== "." && <Piece piece={piece} />}
      {target && <span className="dot" />}
    </div>
  );
}
