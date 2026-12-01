import { useEffect, useRef, useState } from "react";

export function formatTime(ms) {
  const total = Math.floor(ms / 1000);
  const minutes = Math.floor(total / 60);
  const seconds = total % 60;
  return `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;
}

// Thinking time for each side: the clock of whoever is to move keeps running.
export function useClocks(state) {
  const [times, setTimes] = useState({ black: 0, white: 0 });
  const gameId = useRef(null);
  const id = state ? state.id : null;
  const turn = state ? state.turn : null;
  const running = !!state && state.status === "ongoing";

  useEffect(() => {
    if (id !== gameId.current) {
      gameId.current = id;
      setTimes({ black: 0, white: 0 });
    }
    if (!running) return undefined;
    let last = performance.now();
    const timer = setInterval(() => {
      const now = performance.now();
      const elapsed = now - last;
      last = now;
      setTimes((t) => ({ ...t, [turn]: t[turn] + elapsed }));
    }, 250);
    return () => clearInterval(timer);
  }, [id, turn, running]);

  return times;
}
