import { useEffect, useMemo, useRef, useState } from "react";
import Square from "./Square.jsx";
import Piece from "./Piece.jsx";
import { sfx } from "../sound.js";

const FILES = "ABCDEFGH";
const HOP_MS = 320; // time for one step of a move (matches the CSS transition)

let nextId = 0;

// grid: 8 strings, e.g. "b.b.b.b." (b/B black man/king, w/W white man/king, . empty)
function piecesFromGrid(grid) {
  const list = [];
  grid.forEach((row, r) => {
    [...row].forEach((kind, c) => {
      if (kind !== ".") {
        nextId += 1;
        list.push({ id: `p${nextId}`, kind, r, c, status: "idle" });
      }
    });
  });
  return list;
}

// Same rules as the backend: jumped pieces vanish, a man reaching the far row is crowned.
function applyMoveToGrid(grid, move) {
  const cells = grid.map((row) => row.split(""));
  const [sr, sc] = move.path[0];
  const [er, ec] = move.path[move.path.length - 1];
  let piece = cells[sr][sc];
  cells[sr][sc] = ".";
  move.captured.forEach(([r, c]) => {
    cells[r][c] = ".";
  });
  const isMan = piece === piece.toLowerCase();
  if (isMan && ((piece === "w" && er === 0) || (piece === "b" && er === 7))) {
    piece = piece.toUpperCase();
  }
  cells[er][ec] = piece;
  return cells.map((row) => row.join(""));
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// grid: array of 8 strings (row 0 is the top of the board from black's side).
// legalMoves: [{ path: [[r, c], ...], captured: [...] }] for the side to move.
// lastMove: the most recent move (used to animate the opponent's reply).
// Files (A-H) and ranks (1-8) are printed on the frame.
export default function Board({
  grid,
  legalMoves = [],
  lastMove = null,
  flipped = false,
  interactive = false,
  onMove,
}) {
  const [selected, setSelected] = useState(null);
  const [pieces, setPieces] = useState(() => piecesFromGrid(grid));
  const [shownMove, setShownMove] = useState(lastMove);
  const [animating, setAnimating] = useState(false);

  const piecesRef = useRef(pieces);
  const targetGrid = useRef(grid); // the position once every queued move has played
  const queue = useRef([]);
  const running = useRef(false);
  const epoch = useRef(0); // bumped on a hard reset to cancel running animations
  const alive = useRef(true);
  const awaiting = useRef(false); // we moved optimistically and wait for the server
  const sawBusy = useRef(false);
  const latest = useRef({ grid, interactive });
  latest.current = { grid, interactive };

  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
    };
  }, []);

  function commit(next) {
    piecesRef.current = next;
    setPieces(next);
  }

  // Jump straight to a position with no animation (used to resync with the server).
  function hardReset(g, move = null) {
    epoch.current += 1;
    queue.current = [];
    running.current = false;
    awaiting.current = false;
    sawBusy.current = false;
    targetGrid.current = g;
    setShownMove(move);
    setAnimating(false);
    commit(piecesFromGrid(g));
  }

  async function play(move, myEpoch) {
    const [sr, sc] = move.path[0];
    const mover = piecesRef.current.find(
      (p) => p.r === sr && p.c === sc && p.status !== "captured"
    );
    if (!mover) return;
    const id = mover.id;
    setShownMove(move);

    for (let i = 1; i < move.path.length; i += 1) {
      if (!alive.current || myEpoch !== epoch.current) return;
      const [r, c] = move.path[i];
      const jumped = move.captured[i - 1];
      sfx.move();
      if (jumped) sfx.capture();
      commit(
        piecesRef.current.map((p) => {
          if (p.id === id) return { ...p, r, c, status: "moving" };
          if (jumped && p.r === jumped[0] && p.c === jumped[1] && p.status !== "captured") {
            return { ...p, status: "captured" };
          }
          return p;
        })
      );
      await sleep(HOP_MS);
    }
    if (!alive.current || myEpoch !== epoch.current) return;

    const endRow = move.path[move.path.length - 1][0];
    commit(
      piecesRef.current
        .filter((p) => p.status !== "captured")
        .map((p) => {
          if (p.id !== id) return p;
          const crowned =
            (p.kind === "w" && endRow === 0) || (p.kind === "b" && endRow === 7);
          return {
            ...p,
            kind: crowned ? p.kind.toUpperCase() : p.kind,
            status: crowned ? "crowned" : "idle",
          };
        })
    );
    const pause = crownedPause(move, piecesRef.current);
    if (pause > 200) sfx.crown();
    await sleep(pause);
  }

  function crownedPause(move, list) {
    const [er, ec] = move.path[move.path.length - 1];
    const piece = list.find((p) => p.r === er && p.c === ec);
    return piece && piece.status === "crowned" ? 450 : 120;
  }

  async function run() {
    if (running.current) return;
    running.current = true;
    setAnimating(true);
    const myEpoch = epoch.current;
    while (queue.current.length && alive.current && myEpoch === epoch.current) {
      await play(queue.current.shift(), myEpoch);
    }
    if (myEpoch === epoch.current) {
      running.current = false;
      setAnimating(false);
    }
  }

  function enqueue(move) {
    targetGrid.current = applyMoveToGrid(targetGrid.current, move);
    queue.current.push(move);
    run();
  }

  // A new position arrived from the server: animate the move that led to it.
  useEffect(() => {
    const incoming = grid.join("|");
    if (incoming === targetGrid.current.join("|")) {
      awaiting.current = false; // we already show it (our own move, or first render)
      return;
    }
    if (lastMove && applyMoveToGrid(targetGrid.current, lastMove).join("|") === incoming) {
      awaiting.current = false;
      enqueue(lastMove);
      return;
    }
    hardReset(grid, lastMove);
  }, [grid]); // eslint-disable-line react-hooks/exhaustive-deps

  // The server answered without a new position: our move was rejected, so take it back.
  useEffect(() => {
    if (!awaiting.current) {
      sawBusy.current = false;
      return;
    }
    if (!interactive) {
      sawBusy.current = true;
      return;
    }
    if (sawBusy.current) hardReset(latest.current.grid, null);
  }, [interactive]); // eslint-disable-line react-hooks/exhaustive-deps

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

  const ready = interactive && !animating;
  const mustJump = legalMoves.length > 0 && legalMoves[0].captured.length > 0;
  const targets = selected ? movesFrom.get(selected.join(",")) || [] : [];
  const isTarget = (r, c) => targets.some(([tr, tc]) => tr === r && tc === c);
  const isLast = (r, c) =>
    shownMove &&
    [shownMove.path[0], shownMove.path[shownMove.path.length - 1]].some(
      ([lr, lc]) => lr === r && lc === c
    );

  function handleClick(r, c) {
    if (!ready || awaiting.current) return;
    if (selected && isTarget(r, c)) {
      const move = legalMoves.find((m) => {
        const end = m.path[m.path.length - 1];
        return (
          m.path[0][0] === selected[0] &&
          m.path[0][1] === selected[1] &&
          end[0] === r &&
          end[1] === c
        );
      });
      if (!move) return;
      const from = selected;
      setSelected(null);
      awaiting.current = true;
      enqueue(move); // optimistic: start the animation right away
      setTimeout(() => {
        // Safety net for online games: no answer in 3 s means the move was refused.
        if (alive.current && awaiting.current && latest.current.interactive) {
          hardReset(latest.current.grid, null);
        }
      }, 3000);
      onMove(from, [r, c]);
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
              selected={selected && selected[0] === r && selected[1] === c}
              target={isTarget(r, c)}
              last={isLast(r, c)}
              movable={ready && movesFrom.has(`${r},${c}`)}
              must={mustJump}
              onClick={() => handleClick(r, c)}
            />
          ))
        )}

        <div className="pieces">
          {pieces.map((p) => {
            const x = flipped ? 7 - p.c : p.c;
            const y = flipped ? 7 - p.r : p.r;
            const lifted = selected && selected[0] === p.r && selected[1] === p.c;
            const className = ["piece-slot", p.status !== "idle" && p.status, lifted && "lifted"]
              .filter(Boolean)
              .join(" ");
            return (
              <div
                key={p.id}
                className={className}
                style={{ transform: `translate(${x * 100}%, ${y * 100}%)` }}
              >
                <Piece piece={p.kind} />
              </div>
            );
          })}
        </div>
      </div>
      <div className="ranks">{rankLabels}</div>

      <div />
      <div className="files">{fileLabels}</div>
      <div />
    </div>
  );
}
