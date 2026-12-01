import { useEffect, useRef } from "react";

const FILES = "ABCDEFGH";
const square = ([r, c]) => `${FILES[c]}${8 - r}`;

// "C3-D4" for a step, "C3xE5xG7" for a (multi-)jump.
export function notate(path) {
  const jump = Math.abs(path[1][0] - path[0][0]) === 2;
  return path.map(square).join(jump ? "x" : "-");
}

export default function MoveLog({ history }) {
  const listRef = useRef(null);
  useEffect(() => {
    if (listRef.current) listRef.current.scrollTop = listRef.current.scrollHeight;
  }, [history.length]);

  const rows = [];
  for (let i = 0; i < history.length; i += 2) rows.push([history[i], history[i + 1]]);

  return (
    <div className="movelog">
      <h4>Move log</h4>
      <ol ref={listRef}>
        {rows.length === 0 && <li className="empty">No moves yet</li>}
        {rows.map((pair, i) => (
          <li key={i}>
            <span className="no">{i + 1}.</span>
            <span className="mv">{notate(pair[0])}</span>
            <span className="mv">{pair[1] ? notate(pair[1]) : ""}</span>
          </li>
        ))}
      </ol>
    </div>
  );
}
