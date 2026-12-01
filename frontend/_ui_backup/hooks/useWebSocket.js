import { useCallback, useEffect, useRef, useState } from "react";

// Connects to an online (human vs human) game and keeps its state in sync.
export function useWebSocket(gameId, color) {
  const [state, setState] = useState(null);
  const [connected, setConnected] = useState(false);
  const [error, setError] = useState("");
  const socketRef = useRef(null);

  useEffect(() => {
    if (!gameId) return undefined;
    const protocol = window.location.protocol === "https:" ? "wss" : "ws";
    const query = color ? `?color=${color}` : "";
    const ws = new WebSocket(`${protocol}://${window.location.host}/ws/${gameId}${query}`);
    socketRef.current = ws;
    setState(null);

    ws.onopen = () => {
      setConnected(true);
      setError("");
    };
    ws.onclose = () => {
      setConnected(false);
      setError("Could not join this game. Check the code, or the colour may be taken.");
    };
    ws.onmessage = (event) => {
      const message = JSON.parse(event.data);
      if (message.type === "state") {
        setState(message.state);
        setError("");
      } else if (message.type === "error") {
        setError(message.message);
      }
    };

    return () => {
      // Silence handlers so closing on purpose does not show an error.
      ws.onclose = null;
      ws.onmessage = null;
      ws.close();
    };
  }, [gameId, color]);

  const move = useCallback((start, end) => {
    const ws = socketRef.current;
    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify({ type: "move", start, end }));
    }
  }, []);

  return { state, connected, error, move };
}
