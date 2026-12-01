import { useEffect, useMemo, useState } from "react";
import Square from "./Square.jsx";

const FILES = "ABCDEFGH";

// grid: array of 8 strings (row 0 is the top of the board from black's side).
// legalMoves: [{ path: [[r, c], ...], captured: [...] }] for the side to move.
// Files (A-H) and ranks (1-8) are printed on the frame; a square keeps its
// name when the board is flipped for white.
export default function Board({
  grid,
  legalMoves = [],
  lastMove = null,
  flipped = false,
  interactive = false,
  onMove,
}) {
  const [selected, setSelected] = useState(null);

  // Forget the selection whenever the position changes.
  useEffect(() => setSelected(null), [grid]);

  // start square -> list of end squares
  const movesFrom = useMemo(() => {
    const map = new Map();
    legalMoves.forEach((m) => {
      const key = m.path[0].join(",");
      const end = m.path[m.path.length - 1];
      if (!map.has(key)) map.set(key, []);
      map.get(key).push(end);
    });
    return map;
  }, [legalMoves]);

  const targets = selected ? movesFrom.get(selected.join(",")) || [] : [];
  const isTarget = (r, c) => targets.some(([tr, tc]) => tr === r && tc === c);
  const isLast = (r, c) =>
    lastMove &&
    [lastMove.path[0], lastMove.path[lastMove.path.length - 1]].some(
      ([lr, lc]) => lr === r && lc === c
    );

  function handleClick(r, c) {
    if (!interactive) return;
    if (selected && isTarget(r, c)) {
      onMove(selected, [r, c]);
      setSelected(null);
    } else if (movesFrom.has(`${r},${c}`)) {
      setSelected([r, c]);
    } else {
      setSelected(null);
    }
  }

  const indices = [0, 1, 2, 3, 4, 5, 6, 7];
  const order = flipped ? [...indices].reverse() : indices;
  const files = order.map((c) => FILES[c]); // left to right as displayed
  const ranks = order.map((r) => 8 - r); // top to bottom as displayed

  const fileLabels = (
    <>
      {files.map((f) => (
        <span key={f}>{f}</span>
      ))}
    </>
  );
  const rankLabels = (
    <>
      {ranks.map((n) => (
        <span key={n}>{n}</span>
      ))}
    </>
  );

  return (
    <div className="frame">
      <div />
      <div className="files">{fileLabels}</div>
      <div />

      <div className="ranks">{rankLabels}</div>
      <div className="board">
        {order.flatMap((r) =>
          order.map((c) => (
            <Square
              key={`${r}-${c}`}
              r={r}
              c={c}
              piece={grid[r][c]}
              selected={selected && selected[0] === r && selected[1] === c}
              target={isTarget(r, c)}
              last={isLast(r, c)}
              onClick={() => handleClick(r, c)}
            />
          ))
        )}
      </div>
      <div className="ranks">{rankLabels}</div>

      <div />
      <div className="files">{fileLabels}</div>
      <div />
    </div>
  );
}
