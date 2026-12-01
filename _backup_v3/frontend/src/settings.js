// Appearance settings (piece style and table theme), remembered in the browser.
export const PIECE_STYLES = [
  { id: "classic", label: "Classic wood" },
  { id: "marble", label: "Marble" },
  { id: "neon", label: "Neon" },
  { id: "metal", label: "Gold and silver" },
  { id: "glass", label: "Glass" },
];

export const THEMES = [
  { id: "walnut", label: "Walnut" },
  { id: "midnight", label: "Midnight" },
  { id: "emerald", label: "Emerald" },
  { id: "sunset", label: "Sunset" },
];

const KEY = "checkers-look";
const DEFAULTS = { pieces: "classic", board: "walnut" };

export function loadLook() {
  try {
    const saved = JSON.parse(window.localStorage.getItem(KEY) || "{}");
    return {
      pieces: PIECE_STYLES.some((p) => p.id === saved.pieces) ? saved.pieces : DEFAULTS.pieces,
      board: THEMES.some((t) => t.id === saved.board) ? saved.board : DEFAULTS.board,
    };
  } catch (e) {
    return { ...DEFAULTS };
  }
}

export function saveLook(look) {
  try {
    window.localStorage.setItem(KEY, JSON.stringify(look));
  } catch (e) {
    /* ignore */
  }
}

// The CSS reads these two attributes on the <html> element.
export function applyLook(look) {
  document.documentElement.dataset.pieces = look.pieces;
  document.documentElement.dataset.board = look.board;
}
