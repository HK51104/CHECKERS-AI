// A wooden checker. Lower-case letter = man, upper-case = king (b/B black, w/W white).
export default function Piece({ piece }) {
  const king = piece === piece.toUpperCase();
  const colour = piece.toLowerCase() === "b" ? "black" : "white";
  return (
    <div className={`piece ${colour}`}>
      <span className="ring" />
      {king && <span className="crown">&#9819;</span>}
    </div>
  );
}
