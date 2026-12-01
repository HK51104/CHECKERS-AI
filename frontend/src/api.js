// Thin wrapper around the FastAPI REST endpoints.
async function request(path, options = {}) {
  const res = await fetch(`/api${path}`, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const detail = typeof data.detail === "string" ? data.detail : "Request failed";
    throw new Error(detail);
  }
  return data;
}

export const createGame = (body) =>
  request("/games", { method: "POST", body: JSON.stringify(body) });

export const sendMove = (id, start, end) =>
  request(`/games/${id}/move`, { method: "POST", body: JSON.stringify({ start, end }) });

export const undoMove = (id) => request(`/games/${id}/undo`, { method: "POST" });
export const getReplay = (id) => request(`/games/${id}/replay`);
export const getHistory = () => request("/history?limit=20");
export const getLeaderboard = () => request("/leaderboard");
