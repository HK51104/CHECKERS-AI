import { useCallback, useState } from "react";
import * as api from "../api";

// State and actions for a game against the computer (plain REST).
export function useGame() {
  const [state, setState] = useState(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  const run = useCallback(async (action) => {
    setBusy(true);
    setError("");
    try {
      const next = await action();
      setState(next);
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }, []);

  const newGame = useCallback(
    (options) => run(() => api.createGame({ mode: "ai", ...options })),
    [run]
  );
  const move = useCallback(
    (start, end) => (state ? run(() => api.sendMove(state.id, start, end)) : undefined),
    [run, state]
  );
  const undo = useCallback(
    () => (state ? run(() => api.undoMove(state.id)) : undefined),
    [run, state]
  );

  return { state, busy, error, newGame, move, undo };
}
