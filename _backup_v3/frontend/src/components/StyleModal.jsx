import { PIECE_STYLES, THEMES } from "../settings.js";

// Pick the piece style and the table theme. Each preview carries its own
// data attribute, so it shows the real colours whatever is currently selected.
export default function StyleModal({ look, onChange, onClose }) {
  return (
    <div className="overlay" onClick={onClose}>
      <div className="modal wide" onClick={(e) => e.stopPropagation()}>
        <h3>Appearance</h3>

        <div className="field">
          <span className="field-label">Piece style</span>
          <div className="options">
            {PIECE_STYLES.map((p) => (
              <button
                key={p.id}
                className={`option ${look.pieces === p.id ? "on" : ""}`}
                onClick={() => onChange({ ...look, pieces: p.id })}
              >
                <span className="preview" data-pieces={p.id}>
                  <span className="chip white" />
                  <span className="chip black" />
                </span>
                <span>{p.label}</span>
              </button>
            ))}
          </div>
        </div>

        <div className="field">
          <span className="field-label">Table theme</span>
          <div className="options">
            {THEMES.map((t) => (
              <button
                key={t.id}
                className={`option ${look.board === t.id ? "on" : ""}`}
                onClick={() => onChange({ ...look, board: t.id })}
              >
                <span className="board-preview" data-board={t.id}>
                  <i />
                  <i />
                  <i />
                  <i />
                </span>
                <span>{t.label}</span>
              </button>
            ))}
          </div>
        </div>

        <button className="btn gold wide" onClick={onClose}>
          Done
        </button>
      </div>
    </div>
  );
}
