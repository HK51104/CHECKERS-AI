# Applies update v3: white moves first, new layout, piece styles, themes and fonts.
# Usage:  powershell -ExecutionPolicy Bypass -File apply_v3_update.ps1
# Optional: -Root "C:\path\to\CHECKERS"
param([string]$Root = "C:\Users\Himanshu Khureja\Desktop\CHECKERS")
$ErrorActionPreference = "Stop"

if (-not (Test-Path (Join-Path $Root "frontend\src"))) {
  Write-Host "Cannot find the project at $Root"
  Write-Host 'Run again with:  -Root "C:\full\path\to\CHECKERS"'
  exit 1
}

$backup = Join-Path $Root "_backup_v3"

function Write-File($rel, $content) {
  $rel = $rel.Replace("/", "\")
  $path = Join-Path $Root $rel
  if (Test-Path $path) {
    $dest = Join-Path $backup $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    Copy-Item $path $dest -Force
  }
  New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
  Set-Content -Encoding utf8 -Path $path -Value $content
  Write-Host "  wrote $rel"
}

$content = @'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Checkers</title>
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link
      href="https://fonts.googleapis.com/css2?family=Cinzel:wght@600;800&family=Outfit:wght@400;600;800&display=swap"
      rel="stylesheet"
    />
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
'@
Write-File "frontend/index.html" $content

$content = @'
import { useEffect, useState } from "react";
import StyleModal from "./components/StyleModal.jsx";
import Splash from "./screens/Splash.jsx";
import Modes from "./screens/Modes.jsx";
import Game from "./screens/Game.jsx";
import { LeaderboardPage, ReplayPage } from "./screens/Pages.jsx";
import { applyLook, loadLook, saveLook } from "./settings.js";
import { isMuted, setMuted, sfx } from "./sound.js";

export default function App() {
  const [screen, setScreen] = useState("splash"); // splash | modes | game | replays | leaderboard
  const [config, setConfig] = useState(null);
  const [gameKey, setGameKey] = useState(0);
  const [muted, setMutedState] = useState(isMuted());
  const [styleOpen, setStyleOpen] = useState(false);
  const [look, setLook] = useState(() => {
    const saved = loadLook();
    applyLook(saved); // set before the first paint so there is no flash
    return saved;
  });

  useEffect(() => {
    applyLook(look);
    saveLook(look);
  }, [look]);

  const go = (next) => {
    sfx.click();
    setScreen(next);
  };
  const start = (cfg) => {
    sfx.click();
    setConfig(cfg);
    setGameKey((k) => k + 1);
    setScreen("game");
  };
  const toggleSound = () => {
    const next = !muted;
    setMuted(next);
    setMutedState(next);
    if (!next) sfx.click();
  };
  const sound = { muted, onToggleSound: toggleSound };
  const openStyle = () => {
    sfx.click();
    setStyleOpen(true);
  };

  return (
    <div className="app">
      <div className="stage">
        {screen === "splash" && (
          <Splash onPlay={() => go("modes")} onNavigate={go} onStyle={openStyle} {...sound} />
        )}
        {screen === "modes" && (
          <Modes onBack={() => go("splash")} onStart={start} onStyle={openStyle} {...sound} />
        )}
        {screen === "game" && config && (
          <Game
            key={gameKey}
            config={config}
            onExit={() => go("modes")}
            onReplay={() => setGameKey((k) => k + 1)}
            {...sound}
          />
        )}
        {screen === "replays" && <ReplayPage onBack={() => go("splash")} />}
        {screen === "leaderboard" && <LeaderboardPage onBack={() => go("splash")} />}
      </div>
      {styleOpen && (
        <StyleModal look={look} onChange={setLook} onClose={() => setStyleOpen(false)} />
      )}
    </div>
  );
}
'@
Write-File "frontend/src/App.jsx" $content

$content = @'
/* =====================================================================
   Variables: default theme (Walnut) and default pieces (Classic wood).
   Other themes / piece styles are overrides further down.
   ===================================================================== */
:root {
  --font-ui: "Outfit", "Segoe UI", system-ui, sans-serif;
  --font-display: "Cinzel", "Palatino Linotype", Georgia, serif;
  --board-size: min(92vw, 660px, calc(100vh - 240px));
  color-scheme: dark;
}

/* default theme (Walnut) and default pieces (Classic wood); also usable on preview elements */
:root, [data-board="walnut"] {
  --bg-1: #1b0d06; --bg-2: #4b210d; --bg-3: #35170a;
  --glow: rgba(255, 170, 80, 0.2);
  --grain-a: rgba(0, 0, 0, 0.12); --grain-b: rgba(70, 25, 0, 0.14);
  --panel: #2a170b; --panel-2: #3b2212; --line: #6b4529;
  --text: #f6e7c8; --muted: #c9b295;

  --accent-1: #f8dc96; --accent-2: #d6a050; --accent-edge: #7a4c1e;
  --accent-ink: #2b1608; --accent-glow: rgba(241, 199, 106, 0.5);
  --title-1: #fff1c6; --title-2: #f1c76a; --title-3: #b8791f; --title-edge: #5a360f;
  --plank-1: #f0d49b; --plank-2: #d6a85f; --plank-edge: #b78243; --plank-ink: #3a2212;

  --frame-1: #6b4226; --frame-2: #3d2413; --label: #e8cf9f;
  --sq-dark: #8a5a2f; --sq-light: #e9cc94;
}

:root, [data-pieces="classic"] {
  --pb-bg: radial-gradient(circle at 35% 30%, #5b4636, #1d130c 70%);
  --pw-bg: radial-gradient(circle at 35% 30%, #fff6e2, #d9c29a 75%);
  --pb-shadow: 0 4px 7px rgba(0, 0, 0, 0.55), inset 0 2px 3px rgba(255, 255, 255, 0.25), inset 0 -3px 5px rgba(0, 0, 0, 0.35);
  --pw-shadow: 0 4px 7px rgba(0, 0, 0, 0.55), inset 0 2px 3px rgba(255, 255, 255, 0.25), inset 0 -3px 5px rgba(0, 0, 0, 0.35);
  --pb-ring: rgba(255, 255, 255, 0.16); --pw-ring: rgba(90, 60, 30, 0.28);
  --pb-crown: #f2c14e; --pw-crown: #8a5a14;
}

/* ---- table themes ---- */
[data-board="midnight"] {
  --bg-1: #070b16; --bg-2: #16233f; --bg-3: #0d1730; --glow: rgba(90, 160, 255, 0.22);
  --grain-a: rgba(255, 255, 255, 0.03); --grain-b: rgba(0, 0, 40, 0.2);
  --panel: #10192e; --panel-2: #17233f; --line: #2f4570; --text: #e7eefc; --muted: #9db0d3;
  --accent-1: #b9f0ff; --accent-2: #4cc3e8; --accent-edge: #1d6f8c; --accent-ink: #06202b; --accent-glow: rgba(76, 195, 232, 0.55);
  --title-1: #f2fbff; --title-2: #9fe6ff; --title-3: #3a9fc4; --title-edge: #0f3f55;
  --plank-1: #dbe6f7; --plank-2: #a9bddb; --plank-edge: #6f8bb8; --plank-ink: #18253f;
  --frame-1: #2a3b5e; --frame-2: #141d33; --label: #b7c7e6;
  --sq-dark: #3b4a63; --sq-light: #aab7cf;
}
[data-board="emerald"] {
  --bg-1: #04140c; --bg-2: #0f4a2c; --bg-3: #093320; --glow: rgba(80, 220, 140, 0.2);
  --grain-a: rgba(0, 0, 0, 0.14); --grain-b: rgba(0, 40, 20, 0.2);
  --panel: #0d2a1b; --panel-2: #143a27; --line: #2f6b4a; --text: #eaf6ea; --muted: #a8c9b2;
  --accent-1: #f7e4a0; --accent-2: #caa24a; --accent-edge: #7a5a14; --accent-ink: #1f1606; --accent-glow: rgba(230, 196, 102, 0.5);
  --title-1: #fff3c4; --title-2: #e6c466; --title-3: #a8802a; --title-edge: #4c390d;
  --plank-1: #efe2b8; --plank-2: #cdb877; --plank-edge: #9a8644; --plank-ink: #33290f;
  --frame-1: #5a3d1e; --frame-2: #33210f; --label: #e6d49a;
  --sq-dark: #2f6b4a; --sq-light: #dcd2a4;
}
[data-board="sunset"] {
  --bg-1: #1a0612; --bg-2: #5a1f3d; --bg-3: #3a1230; --glow: rgba(255, 140, 100, 0.22);
  --grain-a: rgba(0, 0, 0, 0.12); --grain-b: rgba(60, 0, 30, 0.2);
  --panel: #2a0f22; --panel-2: #3d1a31; --line: #7a3a5c; --text: #fbeee4; --muted: #d8b3a6;
  --accent-1: #ffd2a6; --accent-2: #ff8f5a; --accent-edge: #9a3f1a; --accent-ink: #2b0f0a; --accent-glow: rgba(255, 143, 90, 0.55);
  --title-1: #fff0dc; --title-2: #ffb27a; --title-3: #d9603a; --title-edge: #5a1c10;
  --plank-1: #ffe2c8; --plank-2: #f0b48c; --plank-edge: #c27a58; --plank-ink: #3a1a14;
  --frame-1: #6a2a44; --frame-2: #3a1226; --label: #f3c9b0;
  --sq-dark: #7a2f4a; --sq-light: #f1cfa0;
}

/* ---- piece styles ---- */
[data-pieces="marble"] {
  --pb-bg: radial-gradient(circle at 30% 25%, rgba(255, 255, 255, 0.2), transparent 42%), repeating-linear-gradient(115deg, rgba(255, 255, 255, 0.07) 0 2px, transparent 2px 8px), radial-gradient(circle, #3b3f4a, #12141a 78%);
  --pw-bg: repeating-linear-gradient(110deg, rgba(110, 125, 150, 0.2) 0 1px, transparent 1px 9px), radial-gradient(circle at 35% 30%, #ffffff, #d4d9e2 78%);
  --pb-ring: rgba(255, 255, 255, 0.14); --pw-ring: rgba(80, 95, 120, 0.3);
  --pb-crown: #e8d28a; --pw-crown: #6b7a96;
}
[data-pieces="neon"] {
  --pb-bg: radial-gradient(circle, #2a0a3d 0 55%, #12041d 100%);
  --pw-bg: radial-gradient(circle, #063a45 0 55%, #021a20 100%);
  --pb-shadow: 0 0 0 2px #ff3fd8, 0 0 14px #ff3fd8, inset 0 0 12px rgba(255, 63, 216, 0.55);
  --pw-shadow: 0 0 0 2px #35f0ff, 0 0 14px #35f0ff, inset 0 0 12px rgba(53, 240, 255, 0.55);
  --pb-ring: rgba(255, 120, 235, 0.6); --pw-ring: rgba(120, 245, 255, 0.6);
  --pb-crown: #ff9bf0; --pw-crown: #9ff8ff;
}
[data-pieces="metal"] {
  --pb-bg: radial-gradient(circle at 30% 25%, #ffeaa6, #d4a63a 48%, #8a5f10 100%);
  --pw-bg: radial-gradient(circle at 30% 25%, #ffffff, #c9ced6 45%, #8d94a0 100%);
  --pb-ring: rgba(255, 245, 200, 0.5); --pw-ring: rgba(255, 255, 255, 0.6);
  --pb-crown: #5a3a06; --pw-crown: #4a5362;
}
[data-pieces="glass"] {
  --pb-bg: radial-gradient(circle at 30% 25%, rgba(255, 255, 255, 0.4), rgba(50, 55, 80, 0.92) 55%);
  --pw-bg: radial-gradient(circle at 30% 25%, rgba(255, 255, 255, 0.95), rgba(190, 220, 255, 0.5) 62%, rgba(150, 190, 255, 0.4));
  --pb-shadow: 0 5px 9px rgba(0, 0, 0, 0.5), 0 0 0 1.5px rgba(255, 255, 255, 0.45), inset 0 2px 4px rgba(255, 255, 255, 0.35);
  --pw-shadow: 0 5px 9px rgba(0, 0, 0, 0.4), 0 0 0 1.5px rgba(255, 255, 255, 0.9), inset 0 2px 4px rgba(255, 255, 255, 0.8);
  --pb-ring: rgba(255, 255, 255, 0.35); --pw-ring: rgba(255, 255, 255, 0.85);
  --pb-crown: #bfe1ff; --pw-crown: #2f6fb0;
}

/* =====================================================================
   Base
   ===================================================================== */
* { box-sizing: border-box; }
html, body, #root { min-height: 100%; }
body {
  margin: 0;
  color: var(--text);
  font-family: var(--font-ui);
  background: var(--bg-1);
}
button, input { font: inherit; color: inherit; }
button { cursor: pointer; }
button:disabled { opacity: 0.5; cursor: not-allowed; }

.app {
  min-height: 100vh;
  background:
    radial-gradient(ellipse at 50% 38%, var(--glow), transparent 62%),
    repeating-linear-gradient(100deg, var(--grain-a) 0 3px, rgba(255, 255, 255, 0.02) 3px 9px, var(--grain-b) 9px 15px),
    linear-gradient(180deg, var(--bg-1) 0%, var(--bg-2) 45%, var(--bg-3) 100%);
}
.stage { position: relative; width: 100%; min-height: 100vh; overflow: hidden; }
.screen {
  position: relative;
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
  padding: 16px 12px 24px;
}
.corner-buttons { position: absolute; top: 14px; right: 18px; display: flex; gap: 8px; z-index: 3; }

/* ---------- buttons ---------- */
.btn {
  padding: 11px 16px;
  border-radius: 12px;
  border: 1px solid var(--line);
  background: var(--panel-2);
  font-weight: 700;
}
.btn:hover:not(:disabled) { border-color: var(--accent-2); }
.btn.gold {
  background: linear-gradient(var(--accent-1), var(--accent-2));
  color: var(--accent-ink);
  border-color: var(--accent-1);
  box-shadow: 0 4px 0 var(--accent-edge);
}
.btn.wide { width: 100%; }
.btn.left { text-align: left; font-weight: 600; }
.link { background: none; border: none; color: var(--muted); text-decoration: underline; padding: 6px 8px; }
.link:hover { color: var(--text); }

.icon-btn {
  width: 50px;
  height: 50px;
  display: grid;
  place-items: center;
  border-radius: 12px;
  border: 2px solid var(--accent-1);
  color: var(--accent-ink);
  background: linear-gradient(145deg, var(--accent-1), var(--accent-2));
  box-shadow: 0 4px 0 var(--accent-edge), 0 8px 14px rgba(0, 0, 0, 0.4);
  transition: transform 0.1s;
}
.icon-btn:hover { transform: translateY(-2px); }
.icon-btn:active { transform: translateY(3px); box-shadow: 0 1px 0 var(--accent-edge); }

/* ---------- start page ---------- */
.splash::before {
  content: "";
  position: absolute;
  inset: 0 0 auto 0;
  height: 46%;
  background: linear-gradient(rgba(0, 0, 0, 0.85), rgba(0, 0, 0, 0.45) 55%, transparent 100%);
  pointer-events: none;
}
.splash > * { position: relative; }
.splash > .floaties { position: absolute; }
.splash > .corner-buttons { position: absolute; }
.floaties { inset: 0; overflow: hidden; pointer-events: none; }
.floaty {
  position: absolute;
  bottom: -70px;
  opacity: 0.5;
  animation: rise linear infinite;
}
@keyframes rise {
  from { transform: translateY(0) rotate(0deg); }
  to { transform: translateY(-125vh) rotate(360deg); }
}

.title {
  margin: 8px 0 0;
  font-family: var(--font-display);
  font-weight: 800;
  font-size: clamp(3rem, 14vw, 6.4rem);
  letter-spacing: 0.08em;
  text-transform: uppercase;
  line-height: 0.95;
  text-align: center;
  background: linear-gradient(180deg, var(--title-1) 0%, var(--title-2) 42%, var(--title-3) 100%);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
  filter: drop-shadow(0 3px 0 var(--title-edge)) drop-shadow(0 10px 14px rgba(0, 0, 0, 0.6));
}
.subtitle { margin: 0; opacity: 0.85; letter-spacing: 0.26em; font-size: 0.78rem; text-transform: uppercase; text-align: center; }

.hero { perspective: 1000px; margin: 6px 0 0; }
.hero-board {
  --hero: min(70vw, 460px, 44vh);
  width: var(--hero);
  height: var(--hero);
  display: grid;
  grid-template-columns: repeat(8, 1fr);
  border: 7px solid var(--accent-2);
  border-radius: 6px;
  transform: rotateX(58deg) rotateZ(-34deg);
  box-shadow: -5px 9px 0 var(--accent-edge), -10px 18px 0 var(--frame-2), -28px 46px 46px rgba(0, 0, 0, 0.7);
  animation: hero-float 6s ease-in-out infinite;
}
.hero-cell { display: flex; align-items: center; justify-content: center; }
.hero-cell.dark { background: var(--sq-dark); }
.hero-cell.light { background: var(--sq-light); }
.hero-piece { width: 76%; height: 76%; border-radius: 50%; }
.hero-piece.black { background: var(--pb-bg); box-shadow: var(--pb-shadow); }
.hero-piece.white { background: var(--pw-bg); box-shadow: var(--pw-shadow); }
@keyframes hero-float {
  0%, 100% { transform: rotateX(58deg) rotateZ(-34deg) translateY(0); }
  50% { transform: rotateX(58deg) rotateZ(-34deg) translateY(-8px); }
}

.play-btn {
  width: 140px;
  height: 140px;
  margin-top: 14px;
  display: grid;
  place-items: center;
  border-radius: 18px;
  border: 3px solid var(--accent-1);
  color: var(--accent-ink);
  background: linear-gradient(145deg, var(--accent-1), var(--accent-2));
  box-shadow: 0 8px 0 var(--accent-edge), 0 18px 30px rgba(0, 0, 0, 0.55), inset 0 0 0 5px rgba(0, 0, 0, 0.12);
  transition: transform 0.12s, box-shadow 0.12s;
}
.play-btn:hover { transform: translateY(-3px); }
.play-btn:active { transform: translateY(5px); box-shadow: 0 3px 0 var(--accent-edge), 0 8px 14px rgba(0, 0, 0, 0.5); }
.links { display: flex; align-items: center; gap: 4px; margin-top: 6px; }
.sep { opacity: 0.4; }

/* ---------- mode selection ---------- */
.modes { gap: 22px; }
.heading {
  margin: 40px 0 0;
  text-align: center;
  text-transform: uppercase;
  font-family: var(--font-display);
  font-size: clamp(1.9rem, 7vw, 2.8rem);
  font-weight: 800;
  letter-spacing: 0.06em;
  color: var(--text);
  text-shadow: 0 3px 0 rgba(0, 0, 0, 0.5);
}
.tile {
  --tile-bg: var(--accent-1);
  width: min(78vw, 330px);
  aspect-ratio: 1.3;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 8px;
  border-radius: 16px;
  border: 3px solid var(--accent-1);
  color: var(--accent-ink);
  background: linear-gradient(145deg, var(--accent-1), var(--accent-2));
  box-shadow: 0 8px 0 var(--accent-edge), 0 18px 28px rgba(0, 0, 0, 0.5), inset 0 0 0 4px rgba(255, 255, 255, 0.25);
  transition: transform 0.12s;
}
.tile:hover { transform: translateY(-3px); }
.tile:active { transform: translateY(4px); }
.tile .row { display: flex; align-items: center; gap: 6px; }
.tile .vs { font-family: var(--font-display); font-size: 2.2rem; font-weight: 800; }
.tile small { font-weight: 800; letter-spacing: 0.14em; text-transform: uppercase; opacity: 0.7; }

/* ---------- pieces: chips and the board layer ---------- */
.chip {
  display: inline-block;
  width: 26px;
  height: 26px;
  flex: none;
  border-radius: 50%;
}
.chip.black { background: var(--pb-bg); box-shadow: var(--pb-shadow); }
.chip.white { background: var(--pw-bg); box-shadow: var(--pw-shadow); }
.chip.mini { width: 20px; height: 20px; }

/* ---------- overlays and modals ---------- */
.overlay {
  position: fixed;
  inset: 0;
  z-index: 40;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 16px;
  background: rgba(6, 3, 2, 0.74);
  animation: fade-in 0.25s ease;
}
.modal {
  width: min(92vw, 420px);
  max-height: 92vh;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 22px;
  border-radius: 18px;
  border: 2px solid var(--plank-edge);
  background: linear-gradient(180deg, var(--panel-2), var(--panel));
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.7);
  animation: pop-in 0.3s cubic-bezier(0.2, 0.9, 0.25, 1);
}
.modal.wide { width: min(92vw, 520px); }
.modal h2, .modal h3 { margin: 0; text-align: center; font-family: var(--font-display); letter-spacing: 0.04em; }
.modal h2 { font-size: 2.1rem; color: var(--title-2); }
.modal.result { text-align: center; }
.row-buttons { display: flex; gap: 10px; justify-content: center; }
.row-buttons .btn { flex: 1; }
@keyframes fade-in { from { opacity: 0; } to { opacity: 1; } }
@keyframes pop-in { from { opacity: 0; transform: translateY(14px) scale(0.96); } to { opacity: 1; transform: none; } }

.field { display: flex; flex-direction: column; gap: 8px; }
.field-label { color: var(--muted); font-size: 0.76rem; text-transform: uppercase; letter-spacing: 0.14em; }
.choices { display: flex; gap: 8px; flex-wrap: wrap; }
.choice {
  flex: 1 1 0;
  min-width: 90px;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 10px 12px;
  border-radius: 12px;
  border: 2px solid var(--line);
  background: var(--panel-2);
  font-weight: 700;
  text-align: left;
}
.choice-text { display: flex; flex-direction: column; line-height: 1.2; }
.choice small { display: block; font-weight: 500; opacity: 0.65; font-size: 0.72rem; white-space: nowrap; }
.choices.levels { flex-wrap: nowrap; }
.choice.slim { min-width: 0; justify-content: center; text-align: center; padding: 9px 4px; }
.choice.on, .option.on { border-color: var(--accent-2); box-shadow: 0 0 0 2px var(--accent-glow); background: var(--line); }
.divider { text-align: center; color: var(--muted); font-size: 0.82rem; }
.join { display: flex; gap: 8px; }
input {
  width: 100%;
  min-width: 0;
  padding: 10px 12px;
  border-radius: 12px;
  border: 1px solid var(--line);
  background: rgba(0, 0, 0, 0.3);
}
input::placeholder { color: var(--muted); opacity: 0.7; }
.hint { margin: 0; color: var(--muted); font-size: 0.88rem; }
.hint.center { text-align: center; }
.error { color: #ffb4a0; font-size: 0.9rem; text-align: center; }

/* appearance picker */
.options { display: grid; grid-template-columns: repeat(auto-fill, minmax(112px, 1fr)); gap: 10px; }
.option {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  padding: 10px 6px;
  border-radius: 12px;
  border: 2px solid var(--line);
  background: var(--panel-2);
  font-size: 0.85rem;
  font-weight: 600;
}
.preview {
  display: flex;
  gap: 8px;
  padding: 10px 12px;
  border-radius: 10px;
  background: linear-gradient(135deg, var(--sq-dark) 50%, var(--sq-light) 50%);
}
.board-preview {
  width: 56px;
  height: 56px;
  display: grid;
  grid-template-columns: 1fr 1fr;
  overflow: hidden;
  border-radius: 8px;
  border: 3px solid var(--frame-1);
}
.board-preview i:nth-child(1), .board-preview i:nth-child(4) { background: var(--sq-light); }
.board-preview i:nth-child(2), .board-preview i:nth-child(3) { background: var(--sq-dark); }

/* ---------- game arena ---------- */
.game { gap: 0; padding-top: 78px; }
.arena {
  width: 100%;
  max-width: 1300px;
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto minmax(0, 1fr);
  gap: 28px;
  align-items: start;
  margin: 0 auto;
}
.arena-side { display: flex; flex-direction: column; gap: 16px; padding-top: 8px; }
.arena-side.opponent { justify-self: end; }
.arena-side.you { justify-self: start; }
.arena-center { display: flex; flex-direction: column; align-items: center; gap: 12px; }
.board-wrap { position: relative; }

.plank {
  width: var(--board-size);
  min-width: 280px;
  min-height: 54px;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 8px 16px;
  text-align: center;
  font-size: 1.1rem;
  font-weight: 800;
  letter-spacing: 0.04em;
  color: var(--plank-ink);
  text-shadow: 0 1px 0 rgba(255, 255, 255, 0.45);
  border-radius: 14px;
  border: 2px solid var(--plank-edge);
  background: repeating-linear-gradient(90deg, rgba(0, 0, 0, 0.05) 0 2px, transparent 2px 7px), linear-gradient(180deg, var(--plank-1), var(--plank-2));
  box-shadow: inset 0 2px 0 rgba(255, 255, 255, 0.4), 0 6px 14px rgba(0, 0, 0, 0.4);
}

.pcard {
  width: 270px;
  display: grid;
  gap: 12px;
  padding: 16px;
  border-radius: 20px;
  border: 1px solid var(--line);
  background: linear-gradient(160deg, var(--panel-2), var(--panel));
  box-shadow: 0 14px 30px rgba(0, 0, 0, 0.4);
  transition: border-color 0.25s, box-shadow 0.25s;
}
.pcard.active {
  border-color: var(--accent-2);
  box-shadow: 0 0 0 1px var(--accent-2), 0 0 30px var(--accent-glow), 0 14px 30px rgba(0, 0, 0, 0.4);
}
.pcard-top { display: flex; align-items: center; gap: 12px; }
.avatar {
  position: relative;
  width: 56px;
  height: 56px;
  flex: none;
  display: grid;
  place-items: center;
  border-radius: 50%;
  color: var(--text);
  background: rgba(0, 0, 0, 0.3);
  border: 3px solid var(--line);
}
.avatar .side { position: absolute; right: -6px; bottom: -6px; width: 22px; height: 22px; }
.pname { font-weight: 800; font-size: 1.1rem; letter-spacing: 0.02em; }
.psub { font-size: 0.74rem; color: var(--muted); text-transform: uppercase; letter-spacing: 0.1em; }
.pclock {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 2.2rem;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}
.ptray { display: flex; flex-wrap: wrap; gap: 4px; min-height: 22px; }

.movelog {
  width: 270px;
  display: flex;
  flex-direction: column;
  border-radius: 20px;
  border: 1px solid var(--line);
  background: linear-gradient(160deg, var(--panel-2), var(--panel));
  box-shadow: 0 14px 30px rgba(0, 0, 0, 0.4);
  overflow: hidden;
}
.movelog h4 {
  margin: 0;
  padding: 12px 16px;
  font-size: 0.74rem;
  letter-spacing: 0.16em;
  text-transform: uppercase;
  color: var(--muted);
  border-bottom: 1px solid var(--line);
}
.movelog ol { list-style: none; margin: 0; padding: 8px 10px; max-height: 240px; overflow-y: auto; display: flex; flex-direction: column; gap: 2px; }
.movelog li { display: grid; grid-template-columns: 2.2rem 1fr 1fr; padding: 3px 6px; border-radius: 8px; font-size: 0.95rem; font-variant-numeric: tabular-nums; }
.movelog li:last-child:not(.empty) { background: rgba(255, 255, 255, 0.07); }
.movelog .no { color: var(--muted); }
.movelog .empty { display: block; color: var(--muted); }

.ribbon {
  position: absolute;
  left: -2%;
  right: -2%;
  top: 50%;
  padding: 16px 0;
  text-align: center;
  font-family: var(--font-display);
  font-weight: 800;
  font-size: clamp(1.1rem, 3.4vw, 1.7rem);
  letter-spacing: 0.3em;
  text-transform: uppercase;
  color: var(--accent-ink);
  background: linear-gradient(90deg, transparent, var(--accent-1) 10%, var(--accent-2) 90%, transparent);
  box-shadow: 0 10px 30px rgba(0, 0, 0, 0.5);
  transform: translate(-110%, -50%);
  opacity: 0;
  transition: transform 0.55s cubic-bezier(0.2, 0.9, 0.25, 1), opacity 0.3s ease;
  pointer-events: none;
  z-index: 8;
}
.ribbon.show { transform: translate(0, -50%); opacity: 1; }

/* narrower screens: cards above and below the board, log last */
@media (max-width: 1260px) {
  .arena { grid-template-columns: 1fr; justify-items: center; gap: 14px; }
  .arena-side.opponent { order: 1; justify-self: center; padding-top: 0; }
  .arena-center { order: 2; }
  .arena-side.you { order: 3; justify-self: center; }
  .pcard {
    width: max(var(--board-size), 280px);
    grid-template-columns: 1fr auto;
    align-items: center;
    padding: 12px 16px;
  }
  .pclock { font-size: 1.6rem; }
  .pcard { gap: 4px 12px; padding: 10px 14px; }
  .avatar { width: 46px; height: 46px; }
  .pname { font-size: 1rem; }
  .ptray { grid-column: 1 / -1; min-height: 20px; }
  .movelog { width: max(var(--board-size), 280px); }
  .movelog ol { max-height: 150px; }
  .corner-buttons { top: 10px; right: 10px; }
  .game { padding-top: 70px; }
}

/* ---------- secondary pages ---------- */
.page-head { width: min(92vw, 640px); display: flex; align-items: center; justify-content: space-between; gap: 10px; }
.page-title { margin: 6px 0 0; font-family: var(--font-display); font-size: 1.8rem; }
.panel {
  width: min(92vw, 640px);
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding: 16px;
  border-radius: 18px;
  border: 1px solid var(--line);
  background: linear-gradient(180deg, var(--panel-2), var(--panel));
  box-shadow: 0 10px 28px rgba(0, 0, 0, 0.45);
}
.panel-title { font-weight: 700; }
.list { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 6px; max-height: 280px; overflow-y: auto; }
table { width: 100%; border-collapse: collapse; }
th, td { text-align: left; padding: 8px; border-bottom: 1px solid var(--line); }
input[type="range"] { padding: 0; }

/* ---------- wooden board ---------- */
.frame {
  --gutter: clamp(18px, 4.6vw, 30px);
  display: grid;
  grid-template-columns: var(--gutter) 1fr var(--gutter);
  grid-template-rows: var(--gutter) 1fr var(--gutter);
  width: var(--board-size);
  min-width: 280px;
  aspect-ratio: 1;
  background-color: var(--frame-1);
  background-image:
    repeating-linear-gradient(90deg, rgba(255, 255, 255, 0.045) 0 3px, rgba(0, 0, 0, 0.09) 3px 8px),
    linear-gradient(135deg, var(--frame-1), var(--frame-2));
  border-radius: 14px;
  box-shadow: 0 16px 36px rgba(0, 0, 0, 0.6), inset 0 0 0 2px rgba(255, 255, 255, 0.12);
}
.files, .ranks {
  display: grid;
  align-items: center;
  justify-items: center;
  color: var(--label);
  font-weight: 800;
  font-size: clamp(11px, 2.6vw, 15px);
  letter-spacing: 0.05em;
  user-select: none;
}
.files { grid-template-columns: repeat(8, 1fr); }
.ranks { grid-template-rows: repeat(8, 1fr); }

.board {
  position: relative;
  display: grid;
  grid-template-columns: repeat(8, 1fr);
  grid-template-rows: repeat(8, 1fr);
  box-shadow: 0 0 0 2px rgba(0, 0, 0, 0.55);
}
.placeholder {
  width: var(--board-size);
  min-width: 280px;
  aspect-ratio: 1;
  border-radius: 14px;
  border: 2px dashed var(--line);
}

.square { position: relative; display: flex; align-items: center; justify-content: center; }
.square.dark {
  background-color: var(--sq-dark);
  background-image: repeating-linear-gradient(95deg, rgba(0, 0, 0, 0.08) 0 2px, rgba(255, 255, 255, 0.03) 2px 6px);
}
.square.light {
  background-color: var(--sq-light);
  background-image: repeating-linear-gradient(85deg, rgba(0, 0, 0, 0.05) 0 2px, rgba(255, 255, 255, 0.08) 2px 6px);
}
.square.selected { outline: 4px solid #ffd35c; outline-offset: -4px; }
.square.last::after { content: ""; position: absolute; inset: 0; background: rgba(255, 215, 90, 0.28); pointer-events: none; }
.square.movable { cursor: pointer; }
.square.movable:hover::before { content: ""; position: absolute; inset: 0; background: rgba(255, 230, 150, 0.2); pointer-events: none; }
.square.must { animation: must-pulse 1.3s ease-in-out infinite; }
@keyframes must-pulse {
  0%, 100% { box-shadow: inset 0 0 0 3px rgba(255, 214, 90, 0.35), inset 0 0 8px rgba(255, 214, 90, 0.2); }
  50% { box-shadow: inset 0 0 0 3px rgba(255, 214, 90, 0.95), inset 0 0 22px rgba(255, 214, 90, 0.65); }
}
.dot {
  position: absolute;
  width: 28%;
  height: 28%;
  border-radius: 50%;
  background: rgba(255, 236, 170, 0.9);
  box-shadow: 0 0 6px rgba(0, 0, 0, 0.5);
  pointer-events: none;
}

/* ---------- pieces (animated layer) ---------- */
.pieces { position: absolute; inset: 0; pointer-events: none; }
.piece-slot {
  position: absolute;
  top: 0;
  left: 0;
  width: 12.5%;
  height: 12.5%;
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1;
  will-change: transform;
  transition: transform 300ms cubic-bezier(0.22, 0.8, 0.28, 1), opacity 260ms ease;
}
.piece-slot.moving { z-index: 3; }
.piece-slot.captured { z-index: 0; opacity: 0; transition-delay: 0s, 120ms; }

.piece {
  position: relative;
  width: 80%;
  height: 80%;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: transform 220ms ease, filter 220ms ease;
}
.piece.black { background: var(--pb-bg); box-shadow: var(--pb-shadow); }
.piece.white { background: var(--pw-bg); box-shadow: var(--pw-shadow); }
.piece .ring { position: absolute; inset: 14%; border-radius: 50%; border: 2px solid; }
.piece.black .ring { border-color: var(--pb-ring); }
.piece.white .ring { border-color: var(--pw-ring); }
.crown { position: relative; font-size: clamp(14px, 4.6vw, 30px); line-height: 1; }
.piece.black .crown { color: var(--pb-crown); }
.piece.white .crown { color: var(--pw-crown); }

.piece-slot.moving .piece { transform: scale(1.14); filter: drop-shadow(0 10px 8px rgba(0, 0, 0, 0.45)); }
.piece-slot.lifted .piece { transform: translateY(-5%) scale(1.08); filter: drop-shadow(0 8px 7px rgba(0, 0, 0, 0.45)); }
.piece-slot.captured .piece { transform: scale(0.5) rotate(30deg); }
.piece-slot.crowned .piece { animation: crown-pop 480ms ease-out; }
.piece-slot.crowned .crown { animation: crown-drop 480ms ease-out; }
@keyframes crown-pop {
  0% { transform: scale(1); }
  40% { transform: scale(1.3); }
  70% { transform: scale(0.94); }
  100% { transform: scale(1); }
}
@keyframes crown-drop {
  0% { opacity: 0; transform: translateY(-60%) scale(1.6); }
  100% { opacity: 1; transform: translateY(0) scale(1); }
}

@media (prefers-reduced-motion: reduce) {
  .piece-slot, .piece { transition-duration: 1ms; }
  .piece-slot.crowned .piece, .piece-slot.crowned .crown, .hero-board, .square.must, .floaty { animation: none; }
  .ribbon { transition-duration: 1ms; }
}
'@
Write-File "frontend/src/styles.css" $content

$content = @'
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
'@
Write-File "frontend/src/settings.js" $content

$content = @'
// Tiny synthesized sound effects (no audio files needed). Mute state is remembered.
let ctx = null;
let muted = false;
try {
  muted = window.localStorage.getItem("checkers-muted") === "1";
} catch (e) {
  muted = false;
}

function audio() {
  if (muted) return null;
  try {
    if (!ctx) {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (!AudioCtx) return null;
      ctx = new AudioCtx();
    }
    if (ctx.state === "suspended") ctx.resume();
    return ctx;
  } catch (e) {
    return null;
  }
}

function tone(freq, { to = freq, dur = 0.12, type = "sine", gain = 0.2, delay = 0 } = {}) {
  const ac = audio();
  if (!ac) return;
  const t0 = ac.currentTime + delay;
  const osc = ac.createOscillator();
  const amp = ac.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(freq, t0);
  osc.frequency.exponentialRampToValueAtTime(Math.max(1, to), t0 + dur);
  amp.gain.setValueAtTime(gain, t0);
  amp.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  osc.connect(amp);
  amp.connect(ac.destination);
  osc.start(t0);
  osc.stop(t0 + dur + 0.02);
}

const arpeggio = (notes, opts) =>
  notes.forEach((f, i) => tone(f, { ...opts, delay: i * (opts.step || 0.1) }));

export const isMuted = () => muted;

export function setMuted(value) {
  muted = value;
  try {
    window.localStorage.setItem("checkers-muted", value ? "1" : "0");
  } catch (e) {
    /* ignore */
  }
}

export const sfx = {
  click: () => tone(620, { to: 420, dur: 0.06, type: "triangle", gain: 0.12 }),
  move: () => tone(230, { to: 90, dur: 0.1, type: "triangle", gain: 0.28 }),
  capture: () => {
    tone(300, { to: 110, dur: 0.12, type: "triangle", gain: 0.3 });
    tone(180, { to: 70, dur: 0.14, type: "square", gain: 0.08, delay: 0.04 });
  },
  crown: () => arpeggio([523, 659, 784], { dur: 0.14, type: "triangle", gain: 0.16, step: 0.09 }),
  win: () => arpeggio([523, 659, 784, 1047], { dur: 0.2, type: "triangle", gain: 0.18, step: 0.13 }),
  lose: () => arpeggio([392, 330, 262], { dur: 0.25, type: "triangle", gain: 0.16, step: 0.18 }),
  draw: () => arpeggio([440, 440], { dur: 0.2, type: "triangle", gain: 0.14, step: 0.2 }),
};
'@
Write-File "frontend/src/sound.js" $content

$content = @'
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
'@
Write-File "frontend/src/hooks/useClocks.js" $content

$content = @'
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
'@
Write-File "frontend/src/components/Board.jsx" $content

$content = @'
// One board square. Pieces are drawn on a separate animated layer (see Board.jsx).
export default function Square({ r, c, selected, target, last, movable, must, onClick }) {
  const dark = (r + c) % 2 === 1;
  const className = [
    "square",
    dark ? "dark" : "light",
    selected && "selected",
    last && "last",
    movable && "movable",
    movable && must && "must",
  ]
    .filter(Boolean)
    .join(" ");
  return (
    <div className={className} onClick={onClick}>
      {target && <span className="dot" />}
    </div>
  );
}
'@
Write-File "frontend/src/components/Square.jsx" $content

$content = @'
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
'@
Write-File "frontend/src/components/Piece.jsx" $content

$content = @'
// Small inline SVG icons (they take their colour from the surrounding text colour).
export function PersonIcon({ size = 64 }) {
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <circle cx="32" cy="20" r="13" fill="currentColor" />
      <path d="M6 58c0-15 11-24 26-24s26 9 26 24z" fill="currentColor" />
    </svg>
  );
}

export function RobotIcon({ size = 64 }) {
  const cut = { fill: "var(--tile-bg)" };
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <rect x="30" y="7" width="4" height="10" fill="currentColor" />
      <circle cx="32" cy="7" r="4" fill="currentColor" />
      <rect x="14" y="16" width="36" height="30" rx="6" fill="currentColor" />
      <rect x="6" y="26" width="6" height="12" rx="2" fill="currentColor" />
      <rect x="52" y="26" width="6" height="12" rx="2" fill="currentColor" />
      <circle cx="25" cy="28" r="4" style={cut} />
      <circle cx="39" cy="28" r="4" style={cut} />
      <rect x="22" y="36" width="20" height="5" rx="2" style={cut} />
      <rect x="18" y="49" width="28" height="11" rx="3" fill="currentColor" />
    </svg>
  );
}

export function SpeakerIcon({ muted = false, size = 30 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      <path d="M4 12h6l8-6v20l-8-6H4z" fill="currentColor" />
      {muted ? (
        <path d="M22 11l7 10M29 11l-7 10" stroke="currentColor" strokeWidth="3" strokeLinecap="round" />
      ) : (
        <>
          <path d="M22 11c2 2.5 2 7.5 0 10" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
          <path d="M26 7c4 4.5 4 13.5 0 18" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
        </>
      )}
    </svg>
  );
}

export function CloseIcon({ size = 28 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      <path d="M7 7l18 18M25 7L7 25" stroke="currentColor" strokeWidth="5" strokeLinecap="round" />
    </svg>
  );
}

export function ClockIcon({ size = 34 }) {
  return (
    <svg viewBox="0 0 40 40" width={size} height={size} aria-hidden="true">
      <rect x="16" y="2" width="8" height="5" rx="1.5" fill="currentColor" />
      <circle cx="20" cy="23" r="14" fill="none" stroke="currentColor" strokeWidth="4" />
      <path d="M20 14v9l6 4" fill="none" stroke="currentColor" strokeWidth="3.4" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function PlayIcon({ size = 76 }) {
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <path d="M16 8l40 24-40 24z" fill="currentColor" />
    </svg>
  );
}

export function FullscreenIcon({ exit = false, size = 28 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      {exit ? (
        <path d="M12 4v8H4M20 4v8h8M12 28v-8H4M20 28v-8h8" fill="none" stroke="currentColor" strokeWidth="3.4" strokeLinecap="round" strokeLinejoin="round" />
      ) : (
        <path d="M4 12V4h8M28 12V4h-8M4 20v8h8M28 20v8h-8" fill="none" stroke="currentColor" strokeWidth="3.4" strokeLinecap="round" strokeLinejoin="round" />
      )}
    </svg>
  );
}

export function PaletteIcon({ size = 28 }) {
  return (
    <svg viewBox="0 0 32 32" width={size} height={size} aria-hidden="true">
      <path
        d="M16 3C8.8 3 3 8.4 3 15c0 6.4 5 11.4 11.2 11.4 2.2 0 3-1.3 2.4-2.8-.7-1.7.3-3.4 2.3-3.4h3.2c2.4 0 4.9-1.9 4.9-5.2C27 8.6 22.2 3 16 3z"
        fill="currentColor"
      />
      <circle cx="9.5" cy="15" r="2" style={{ fill: "var(--accent-1)" }} />
      <circle cx="13" cy="9.5" r="2" style={{ fill: "var(--accent-1)" }} />
      <circle cx="19.5" cy="9" r="2" style={{ fill: "var(--accent-1)" }} />
    </svg>
  );
}
'@
Write-File "frontend/src/components/Icons.jsx" $content

$content = @'
import { useEffect, useState } from "react";
import { FullscreenIcon, PaletteIcon, SpeakerIcon } from "./Icons.jsx";

export function IconButton({ label, onClick, children }) {
  return (
    <button className="icon-btn" aria-label={label} title={label} onClick={onClick}>
      {children}
    </button>
  );
}

// Toggles the browser's full-screen mode (hidden where the browser cannot do it).
export function FullscreenButton() {
  const [full, setFull] = useState(!!document.fullscreenElement);

  useEffect(() => {
    const onChange = () => setFull(!!document.fullscreenElement);
    document.addEventListener("fullscreenchange", onChange);
    return () => document.removeEventListener("fullscreenchange", onChange);
  }, []);

  if (!document.documentElement.requestFullscreen) return null;

  function toggle() {
    if (document.fullscreenElement) document.exitFullscreen();
    else document.documentElement.requestFullscreen().catch(() => {});
  }

  return (
    <IconButton label={full ? "Exit full screen" : "Full screen"} onClick={toggle}>
      <FullscreenIcon exit={full} />
    </IconButton>
  );
}

// Appearance (optional), full screen and sound buttons for a screen's top corner.
export function SoundButton({ muted, onToggle, onStyle }) {
  return (
    <>
      {onStyle && (
        <IconButton label="Appearance" onClick={onStyle}>
          <PaletteIcon />
        </IconButton>
      )}
      <FullscreenButton />
      <IconButton label={muted ? "Turn sound on" : "Turn sound off"} onClick={onToggle}>
        <SpeakerIcon muted={muted} />
      </IconButton>
    </>
  );
}
'@
Write-File "frontend/src/components/Hud.jsx" $content

$content = @'
// Decorative tilted board for the start page (pure CSS, no images).
export default function HeroBoard() {
  const cells = [];
  for (let r = 0; r < 8; r += 1) {
    for (let c = 0; c < 8; c += 1) {
      const dark = (r + c) % 2 === 1;
      // White starts at the bottom, as in the real game.
      const piece = dark && r < 3 ? "black" : dark && r > 4 ? "white" : null;
      cells.push(
        <div key={`${r}-${c}`} className={`hero-cell ${dark ? "dark" : "light"}`}>
          {piece && <span className={`hero-piece ${piece}`} />}
        </div>
      );
    }
  }
  return (
    <div className="hero" aria-hidden="true">
      <div className="hero-board">{cells}</div>
    </div>
  );
}

// Slowly rising pieces behind the title.
const FLOATIES = [
  { left: 6, size: 34, delay: 0, dur: 19, colour: "white" },
  { left: 16, size: 22, delay: 6, dur: 24, colour: "black" },
  { left: 27, size: 40, delay: 11, dur: 21, colour: "black" },
  { left: 41, size: 26, delay: 3, dur: 26, colour: "white" },
  { left: 55, size: 36, delay: 9, dur: 20, colour: "white" },
  { left: 66, size: 24, delay: 14, dur: 25, colour: "black" },
  { left: 77, size: 42, delay: 5, dur: 22, colour: "black" },
  { left: 88, size: 28, delay: 12, dur: 23, colour: "white" },
  { left: 94, size: 20, delay: 2, dur: 27, colour: "black" },
];

export function Floaties() {
  return (
    <div className="floaties" aria-hidden="true">
      {FLOATIES.map((f, i) => (
        <span
          key={i}
          className={`floaty chip ${f.colour}`}
          style={{
            left: `${f.left}%`,
            width: f.size,
            height: f.size,
            animationDelay: `-${f.delay}s`,
            animationDuration: `${f.dur}s`,
          }}
        />
      ))}
    </div>
  );
}
'@
Write-File "frontend/src/components/HeroBoard.jsx" $content

$content = @'
import { ClockIcon, PersonIcon, RobotIcon } from "./Icons.jsx";
import { formatTime } from "../hooks/useClocks.js";

// A player's card: avatar, name, clock and the enemy pieces they have captured.
export default function PlayerCard({ colour, name, subtitle, time, active, captured, robot }) {
  const enemy = colour === "white" ? "black" : "white";
  return (
    <div className={`pcard ${active ? "active" : ""}`}>
      <div className="pcard-top">
        <div className="avatar">
          {robot ? <RobotIcon size={34} /> : <PersonIcon size={34} />}
          <span className={`chip side ${colour}`} />
        </div>
        <div className="pinfo">
          <div className="pname">{name}</div>
          <div className="psub">{subtitle}</div>
        </div>
      </div>
      <div className="pclock">
        <ClockIcon size={26} />
        <span>{formatTime(time)}</span>
      </div>
      <div className="ptray" aria-label={`${captured} pieces captured`}>
        {Array.from({ length: captured }, (_, i) => (
          <span key={i} className={`chip mini ${enemy}`} />
        ))}
      </div>
    </div>
  );
}
'@
Write-File "frontend/src/components/PlayerCard.jsx" $content

$content = @'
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
'@
Write-File "frontend/src/components/MoveLog.jsx" $content

$content = @'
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
'@
Write-File "frontend/src/components/StyleModal.jsx" $content

$content = @'
import HeroBoard, { Floaties } from "../components/HeroBoard.jsx";
import { SoundButton } from "../components/Hud.jsx";
import { PlayIcon } from "../components/Icons.jsx";

export default function Splash({ onPlay, onNavigate, onStyle, muted, onToggleSound }) {
  return (
    <div className="screen splash">
      <Floaties />
      <div className="corner-buttons">
        <SoundButton muted={muted} onToggle={onToggleSound} onStyle={onStyle} />
      </div>
      <h1 className="title">Checkers</h1>
      <p className="subtitle">Classic draughts. Smart AI.</p>
      <HeroBoard />
      <button className="play-btn" aria-label="Play" onClick={onPlay}>
        <PlayIcon />
      </button>
      <div className="links">
        <button className="link" onClick={() => onNavigate("replays")}>
          Replays
        </button>
        <span className="sep">|</span>
        <button className="link" onClick={() => onNavigate("leaderboard")}>
          Leaderboard
        </button>
      </div>
    </div>
  );
}
'@
Write-File "frontend/src/screens/Splash.jsx" $content

$content = @'
import { useState } from "react";
import { IconButton, SoundButton } from "../components/Hud.jsx";
import { CloseIcon, PersonIcon, RobotIcon } from "../components/Icons.jsx";
import * as api from "../api";

const LEVELS = [
  { label: "Easy", depth: 2 },
  { label: "Medium", depth: 4 },
  { label: "Hard", depth: 6 },
  { label: "Expert", depth: 8 },
];

function ColourChoice({ color, onChange }) {
  return (
    <div className="choices">
      {["white", "black"].map((c) => (
        <button
          key={c}
          className={`choice ${color === c ? "on" : ""}`}
          onClick={() => onChange(c)}
        >
          <span className={`chip ${c}`} />
          <span className="choice-text">
            <b>{c === "white" ? "White" : "Black"}</b>
            <small>{c === "white" ? "moves first" : "moves second"}</small>
          </span>
        </button>
      ))}
    </div>
  );
}

function SetupModal({ kind, onClose, onStart }) {
  const [color, setColor] = useState("white");
  const [depth, setDepth] = useState(4);
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  async function createOnline() {
    setBusy(true);
    setError("");
    try {
      const created = await api.createGame({ mode: "human" });
      onStart({ mode: "online", id: created.id, color });
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }

  function joinOnline() {
    const id = code.trim();
    if (!id) {
      setError("Enter a game code first.");
      return;
    }
    onStart({ mode: "online", id, color });
  }

  return (
    <div className="overlay" onClick={onClose}>
      <div className="modal" onClick={(e) => e.stopPropagation()}>
        <h3>{kind === "ai" ? "Play the computer" : "Play a friend online"}</h3>

        <div className="field">
          <span className="field-label">Your colour</span>
          <ColourChoice color={color} onChange={setColor} />
        </div>

        {kind === "ai" ? (
          <>
            <div className="field">
              <span className="field-label">Difficulty</span>
              <div className="choices levels">
                {LEVELS.map((l) => (
                  <button
                    key={l.depth}
                    className={`choice slim ${depth === l.depth ? "on" : ""}`}
                    onClick={() => setDepth(l.depth)}
                  >
                    {l.label}
                  </button>
                ))}
              </div>
            </div>
            <button
              className="btn gold wide"
              onClick={() => onStart({ mode: "ai", color, depth })}
            >
              Start game
            </button>
          </>
        ) : (
          <>
            <button className="btn gold wide" disabled={busy} onClick={createOnline}>
              Create game
            </button>
            <div className="divider">or join with a code</div>
            <div className="join">
              <input
                placeholder="Game code"
                value={code}
                onChange={(e) => setCode(e.target.value)}
              />
              <button className="btn" onClick={joinOnline}>
                Join
              </button>
            </div>
            <p className="hint">Your friend must pick the other colour.</p>
          </>
        )}
        {error && <div className="error">{error}</div>}
        <button className="link" onClick={onClose}>
          Cancel
        </button>
      </div>
    </div>
  );
}

export default function Modes({ onBack, onStart, onStyle, muted, onToggleSound }) {
  const [setup, setSetup] = useState(null); // null | "ai" | "online"
  return (
    <div className="screen modes">
      <div className="corner-buttons">
        <SoundButton muted={muted} onToggle={onToggleSound} onStyle={onStyle} />
        <IconButton label="Back" onClick={onBack}>
          <CloseIcon />
        </IconButton>
      </div>

      <h2 className="heading">Choose game mode</h2>

      <button className="tile" onClick={() => setSetup("online")}>
        <span className="row">
          <PersonIcon />
          <span className="vs">VS</span>
          <PersonIcon />
        </span>
        <small>Friend online</small>
      </button>

      <button className="tile" onClick={() => setSetup("ai")}>
        <span className="row">
          <PersonIcon />
          <span className="vs">VS</span>
          <RobotIcon />
        </span>
        <small>Computer</small>
      </button>

      {setup && <SetupModal kind={setup} onClose={() => setSetup(null)} onStart={onStart} />}
    </div>
  );
}
'@
Write-File "frontend/src/screens/Modes.jsx" $content

$content = @'
import { useEffect, useRef, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton, SoundButton } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import MoveLog from "../components/MoveLog.jsx";
import PlayerCard from "../components/PlayerCard.jsx";
import { useClocks } from "../hooks/useClocks.js";
import { useGame } from "../hooks/useGame.js";
import { useWebSocket } from "../hooks/useWebSocket.js";
import { sfx } from "../sound.js";

const LEVEL_NAMES = { 2: "Easy", 4: "Medium", 6: "Hard", 8: "Expert" };
const START_PIECES = 12;

function outcome(state, myColor) {
  if (state.status === "draw") return "It's a draw";
  const winner = state.status === "black_wins" ? "black" : "white";
  return winner === myColor ? "You won!" : "You lost";
}

function countPieces(grid) {
  const count = { white: 0, black: 0 };
  grid.forEach((row) =>
    [...row].forEach((ch) => {
      if (ch === "w" || ch === "W") count.white += 1;
      else if (ch === "b" || ch === "B") count.black += 1;
    })
  );
  return count;
}

const sideLabel = (colour) => (colour === "white" ? "White - moves first" : "Black - moves second");

export default function Game({ config, onExit, onReplay, muted, onToggleSound }) {
  const isAi = config.mode === "ai";
  const game = useGame();
  const socket = useWebSocket(isAi ? "" : config.id, config.color);
  const started = useRef(false);

  useEffect(() => {
    if (isAi && !started.current) {
      started.current = true;
      game.newGame({ ai_depth: config.depth, human_color: config.color });
    }
  }, []); // start the game once when the screen opens

  const state = isAi ? game.state : socket.state;
  const error = isAi ? game.error : socket.error;
  const me = config.color;
  const opponent = me === "white" ? "black" : "white";
  const thinking = isAi && game.busy;
  const finished = !!state && state.status !== "ongoing";
  const interactive = !!state && !finished && state.turn === me && !thinking;
  const onMove = isAi ? game.move : socket.move;
  const times = useClocks(state);
  const counts = state ? countPieces(state.grid) : { white: START_PIECES, black: START_PIECES };

  // A ribbon sweeps across the board at the start of a turn that must capture.
  const mustJump =
    interactive && state.legal_moves.length > 0 && state.legal_moves[0].captured.length > 0;
  const [ribbon, setRibbon] = useState(false);
  const turnKey = state ? state.move_count : -1;
  useEffect(() => {
    if (!mustJump) {
      setRibbon(false);
      return undefined;
    }
    const show = setTimeout(() => setRibbon(true), 700);
    const hide = setTimeout(() => setRibbon(false), 3300);
    return () => {
      clearTimeout(show);
      clearTimeout(hide);
    };
  }, [mustJump, turnKey]);

  // Show the result after the last move has finished animating.
  const [showResult, setShowResult] = useState(false);
  useEffect(() => {
    if (!finished) {
      setShowResult(false);
      return undefined;
    }
    const timer = setTimeout(() => {
      setShowResult(true);
      if (state.status === "draw") sfx.draw();
      else if (outcome(state, me) === "You won!") sfx.win();
      else sfx.lose();
    }, 900);
    return () => clearTimeout(timer);
  }, [finished]); // eslint-disable-line react-hooks/exhaustive-deps

  let message = "Setting up the board...";
  if (state) {
    if (finished) message = outcome(state, me);
    else if (!isAi && state.move_count === 0) message = `Game code: ${config.id}`;
    else if (thinking) message = "Computer is thinking...";
    else message = state.turn === me ? "Your turn" : isAi ? "Computer's turn" : "Opponent's turn";
  }
  if (!state && error) message = "Could not start the game";

  function leave() {
    if (!state || finished || state.move_count === 0 || window.confirm("Leave this game?")) {
      onExit();
    }
  }

  const live = !!state && !finished;

  return (
    <div className="screen game">
      <div className="corner-buttons">
        <SoundButton muted={muted} onToggle={onToggleSound} />
        <IconButton label="Leave game" onClick={leave}>
          <CloseIcon />
        </IconButton>
      </div>

      <div className="arena">
        <div className="arena-side opponent">
          <PlayerCard
            colour={opponent}
            name={isAi ? "Computer" : "Opponent"}
            subtitle={isAi ? `${LEVEL_NAMES[config.depth] || "Custom"} level` : sideLabel(opponent)}
            time={times[opponent]}
            active={live && state.turn === opponent}
            captured={START_PIECES - counts[me]}
            robot={isAi}
          />
        </div>

        <div className="arena-center">
          <div className="plank">
            <span>{message}</span>
          </div>
          {!isAi && state && state.move_count === 0 && (
            <p className="hint center">Share this code with your friend so they can join.</p>
          )}
          <div className="board-wrap">
            {state ? (
              <Board
                grid={state.grid}
                legalMoves={state.legal_moves}
                lastMove={state.last_move}
                flipped={me === "black"}
                interactive={interactive}
                onMove={onMove}
              />
            ) : (
              <div className="placeholder" />
            )}
            <div className={`ribbon ${ribbon ? "show" : ""}`}>Mandatory jump</div>
          </div>
          {error && <div className="error">{error}</div>}
        </div>

        <div className="arena-side you">
          <PlayerCard
            colour={me}
            name="You"
            subtitle={sideLabel(me)}
            time={times[me]}
            active={live && state.turn === me}
            captured={START_PIECES - counts[opponent]}
          />
          <MoveLog history={state && state.history ? state.history : []} />
        </div>
      </div>

      {showResult && (
        <div className="overlay">
          <div className="modal result">
            <h2>{message}</h2>
            <p className="hint center">Moves played: {state.move_count}</p>
            <div className="row-buttons">
              {isAi && (
                <button className="btn gold" onClick={onReplay}>
                  Play again
                </button>
              )}
              <button className="btn" onClick={onExit}>
                Menu
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
'@
Write-File "frontend/src/screens/Game.jsx" $content

$content = @'
import { useEffect, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import * as api from "../api";

function PageHeader({ title, onBack }) {
  return (
    <div className="page-head">
      <h2 className="page-title">{title}</h2>
      <IconButton label="Back" onClick={onBack}>
        <CloseIcon />
      </IconButton>
    </div>
  );
}

export function ReplayPage({ onBack }) {
  const [games, setGames] = useState([]);
  const [replay, setReplay] = useState(null);
  const [step, setStep] = useState(0);
  const [error, setError] = useState("");

  useEffect(() => {
    api.getHistory().then(setGames).catch((e) => setError(e.message));
  }, []);

  async function open(id) {
    setError("");
    try {
      setReplay(await api.getReplay(id));
      setStep(0);
    } catch (e) {
      setError(e.message);
    }
  }

  return (
    <div className="screen page">
      <PageHeader title="Replays" onBack={onBack} />
      {replay && (
        <>
          <Board grid={replay.grids[step]} />
          <div className="panel">
            <div className="panel-title">
              {replay.black} vs {replay.white}: {replay.result.replace("_", " ")}
            </div>
            <input
              type="range"
              min="0"
              max={replay.grids.length - 1}
              value={step}
              onChange={(e) => setStep(Number(e.target.value))}
            />
            <div className="row-buttons">
              <button className="btn" disabled={step === 0} onClick={() => setStep(step - 1)}>
                Back
              </button>
              <button
                className="btn"
                disabled={step === replay.grids.length - 1}
                onClick={() => setStep(step + 1)}
              >
                Forward
              </button>
            </div>
          </div>
        </>
      )}
      <div className="panel">
        <ul className="list">
          {games.length === 0 && <li className="hint">No finished games yet.</li>}
          {games.map((g) => (
            <li key={g.id}>
              <button className="btn wide left" onClick={() => open(g.id)}>
                {g.black} vs {g.white} ({g.moves} moves, {g.result.replace("_", " ")})
              </button>
            </li>
          ))}
        </ul>
      </div>
      {error && <div className="error">{error}</div>}
    </div>
  );
}

export function LeaderboardPage({ onBack }) {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState("");

  useEffect(() => {
    api.getLeaderboard().then(setRows).catch((e) => setError(e.message));
  }, []);

  return (
    <div className="screen page">
      <PageHeader title="Leaderboard" onBack={onBack} />
      <div className="panel">
        {rows.length === 0 ? (
          <p className="hint">Finish a game against the computer to appear here.</p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Player</th>
                <th>Rating</th>
                <th>Games</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.name}>
                  <td>{r.name}</td>
                  <td>{r.rating}</td>
                  <td>{r.games}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
      {error && <div className="error">{error}</div>}
    </div>
  );
}
'@
Write-File "frontend/src/screens/Pages.jsx" $content

$content = @'
"""Core American checkers (English draughts) engine.

Rules implemented:
  * 8x8 board, pieces live on dark squares where (row + column) is odd.
  * White moves first, starts at the bottom (rows 5-7) and moves "up" (toward row 0);
    black starts at the top and moves "down".
  * Men move and capture diagonally forward only; kings in all four directions.
  * Captures are mandatory. Multi-jumps are supported.
  * A man that reaches the far row is crowned and its turn ends immediately.
  * A player with no legal move (or no pieces) loses.
  * Draw: 80 plies without a capture or man move, or threefold repetition.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

Square = tuple[int, int]

EMPTY = "."
BLACK, WHITE = "black", "white"
BLACK_MAN, BLACK_KING, WHITE_MAN, WHITE_KING = "b", "B", "w", "W"

SIZE = 8
DRAW_CLOCK_LIMIT = 80  # plies without capture / man move
REPETITION_LIMIT = 3


def color_of(piece: str) -> Optional[str]:
    if piece in (BLACK_MAN, BLACK_KING):
        return BLACK
    if piece in (WHITE_MAN, WHITE_KING):
        return WHITE
    return None


def is_king(piece: str) -> bool:
    return piece in (BLACK_KING, WHITE_KING)


def opponent(color: str) -> str:
    return WHITE if color == BLACK else BLACK


def in_bounds(sq: Square) -> bool:
    return 0 <= sq[0] < SIZE and 0 <= sq[1] < SIZE


def directions(piece: str) -> tuple[tuple[int, int], ...]:
    if is_king(piece):
        return ((-1, -1), (-1, 1), (1, -1), (1, 1))
    if piece == WHITE_MAN:
        return ((-1, -1), (-1, 1))
    return ((1, -1), (1, 1))


def promotion_row(color: str) -> int:
    return 0 if color == WHITE else SIZE - 1


@dataclass(frozen=True)
class Move:
    """A full turn: the squares visited and the enemy pieces removed."""

    path: tuple[Square, ...]
    captured: tuple[Square, ...] = ()

    @property
    def start(self) -> Square:
        return self.path[0]

    @property
    def end(self) -> Square:
        return self.path[-1]

    @property
    def is_capture(self) -> bool:
        return bool(self.captured)

    def __str__(self) -> str:
        return "->".join(f"({r},{c})" for r, c in self.path)


class Board:
    """Immutable-style game state. `apply` returns a new Board."""

    def __init__(
        self,
        grid: tuple[tuple[str, ...], ...],
        turn: str = WHITE,
        halfmove_clock: int = 0,
        position_counts: Optional[dict] = None,
    ) -> None:
        self.grid = grid
        self.turn = turn
        self.halfmove_clock = halfmove_clock
        self.position_counts = (
            position_counts if position_counts is not None else {self.key(): 1}
        )

    # ---------- construction ----------
    @classmethod
    def initial(cls) -> "Board":
        rows = []
        for r in range(SIZE):
            row = []
            for c in range(SIZE):
                if (r + c) % 2 == 1 and r < 3:
                    row.append(BLACK_MAN)
                elif (r + c) % 2 == 1 and r > 4:
                    row.append(WHITE_MAN)
                else:
                    row.append(EMPTY)
            rows.append(tuple(row))
        return cls(tuple(rows))

    @classmethod
    def from_ascii(
        cls, text: str, turn: str = WHITE, halfmove_clock: int = 0
    ) -> "Board":
        """Build a board from 8 lines of 8 chars ('.', b, B, w, W). Handy for tests."""
        lines = [ln.strip() for ln in text.strip().splitlines()]
        if len(lines) != SIZE or any(len(ln) != SIZE for ln in lines):
            raise ValueError("Expected an 8x8 diagram")
        return cls(tuple(tuple(ln) for ln in lines), turn, halfmove_clock)

    # ---------- helpers ----------
    def key(self) -> tuple:
        return (self.grid, self.turn)

    def piece_at(self, sq: Square) -> str:
        return self.grid[sq[0]][sq[1]]

    def pieces(self, color: str):
        for r in range(SIZE):
            for c in range(SIZE):
                if color_of(self.grid[r][c]) == color:
                    yield (r, c), self.grid[r][c]

    def __str__(self) -> str:
        return "\n".join("".join(row) for row in self.grid)

    # ---------- move generation ----------
    def legal_moves(self) -> list[Move]:
        captures: list[Move] = []
        simple: list[Move] = []
        for sq, piece in self.pieces(self.turn):
            captures.extend(self._jump_sequences(sq, piece))
            for dr, dc in directions(piece):
                dest = (sq[0] + dr, sq[1] + dc)
                if in_bounds(dest) and self.piece_at(dest) == EMPTY:
                    simple.append(Move((sq, dest)))
        return captures if captures else simple  # captures are mandatory

    def _jump_sequences(self, start: Square, piece: str) -> list[Move]:
        color = color_of(piece)
        king = is_king(piece)
        dirs = directions(piece)
        results: list[Move] = []

        def dfs(pos: Square, path: tuple, captured: tuple) -> None:
            extended = False
            for dr, dc in dirs:
                mid = (pos[0] + dr, pos[1] + dc)
                land = (pos[0] + 2 * dr, pos[1] + 2 * dc)
                if not in_bounds(land) or mid in captured:
                    continue
                mid_piece = self.piece_at(mid)
                if mid_piece == EMPTY or color_of(mid_piece) == color:
                    continue
                # Landing square must be empty; the start square counts as empty
                # because the moving piece has left it.
                if self.piece_at(land) != EMPTY and land != start:
                    continue
                extended = True
                new_path, new_cap = path + (land,), captured + (mid,)
                if not king and land[0] == promotion_row(color):
                    results.append(Move(new_path, new_cap))  # crowned: turn ends
                else:
                    dfs(land, new_path, new_cap)
            if not extended and captured:
                results.append(Move(path, captured))

        dfs(start, (start,), ())
        return results

    # ---------- applying moves ----------
    def apply(self, move: Move, validate: bool = True) -> "Board":
        if validate and move not in self.legal_moves():
            raise ValueError(f"Illegal move: {move}")
        grid = [list(row) for row in self.grid]
        (sr, sc), (er, ec) = move.start, move.end
        piece = grid[sr][sc]
        grid[sr][sc] = EMPTY
        for cr, cc in move.captured:
            grid[cr][cc] = EMPTY
        if not is_king(piece) and er == promotion_row(self.turn):
            piece = piece.upper()
        grid[er][ec] = piece

        reset = move.is_capture or not is_king(self.piece_at(move.start))
        clock = 0 if reset else self.halfmove_clock + 1
        new_turn = opponent(self.turn)
        new_grid = tuple(tuple(row) for row in grid)
        counts = dict(self.position_counts)
        key = (new_grid, new_turn)
        counts[key] = counts.get(key, 0) + 1
        return Board(new_grid, new_turn, clock, counts)

    # ---------- game status ----------
    def status(self) -> str:
        """'ongoing', 'black_wins', 'white_wins' or 'draw'."""
        if self.halfmove_clock >= DRAW_CLOCK_LIMIT:
            return "draw"
        if self.position_counts.get(self.key(), 0) >= REPETITION_LIMIT:
            return "draw"
        if not self.legal_moves():
            return f"{opponent(self.turn)}_wins"
        return "ongoing"
'@
Write-File "backend/checkers/engine.py" $content

$content = @'
"""Heuristic board evaluation (Phase 2).

evaluate(board, color) returns a score from `color`'s point of view:
positive means `color` is better, negative means the opponent is.
"""
from __future__ import annotations

from checkers.engine import SIZE, WHITE, Board, is_king, opponent

MAN_VALUE = 100
KING_VALUE = 160
ADVANCE_BONUS = 3      # per row a man has advanced toward promotion
CENTER_BONUS = 4       # piece on one of the 16 central squares
BACK_ROW_BONUS = 6     # man still guarding its home row
MOBILITY_WEIGHT = 2    # per available move

WIN_SCORE = 100_000    # used by the search for won/lost positions


def _side_score(board: Board, color: str) -> int:
    score = 0
    for (r, c), piece in board.pieces(color):
        if is_king(piece):
            score += KING_VALUE
        else:
            score += MAN_VALUE
            advanced = (SIZE - 1 - r) if color == WHITE else r
            score += ADVANCE_BONUS * advanced
            home_row = SIZE - 1 if color == WHITE else 0
            if r == home_row:
                score += BACK_ROW_BONUS
        if 2 <= r <= 5 and 2 <= c <= 5:
            score += CENTER_BONUS
    return score


def _mobility(board: Board, color: str) -> int:
    # Same pieces, but pretend it is `color`'s turn to count their moves.
    return len(Board(board.grid, color).legal_moves())


def evaluate(board: Board, color: str) -> int:
    them = opponent(color)
    score = _side_score(board, color) - _side_score(board, them)
    score += MOBILITY_WEIGHT * (_mobility(board, color) - _mobility(board, them))
    return score
'@
Write-File "backend/checkers/ai/evaluation.py" $content

$content = @'
"""Board and move encoding for the neural network.

Everything is expressed from the point of view of the side to move: when it is
black's turn (black moves down) the board is rotated 180 degrees, so "own men move up" always holds.
Rotation keeps dark squares dark, so square indices stay valid.
"""
from __future__ import annotations

from collections import Counter

import numpy as np

from checkers.engine import BLACK, DRAW_CLOCK_LIMIT, SIZE, Board, Move, color_of, is_king

NUM_SQUARES = 32                       # playable (dark) squares
ACTION_SIZE = NUM_SQUARES * NUM_SQUARES  # (from square, to square) pairs
NUM_PLANES = 5                         # own men, own kings, opp men, opp kings, clock


def _orient(board: Board, sq: tuple) -> tuple:
    r, c = sq
    return (SIZE - 1 - r, SIZE - 1 - c) if board.turn == BLACK else (r, c)


def square_index(sq: tuple) -> int:
    """Index 0..31 of a dark square."""
    r, c = sq
    return r * 4 + c // 2


def encode_board(board: Board) -> np.ndarray:
    planes = np.zeros((NUM_PLANES, SIZE, SIZE), dtype=np.float32)
    me = board.turn
    for r in range(SIZE):
        for c in range(SIZE):
            piece = board.grid[r][c]
            if piece == ".":
                continue
            rr, cc = _orient(board, (r, c))
            plane = (0 if color_of(piece) == me else 2) + (1 if is_king(piece) else 0)
            planes[plane, rr, cc] = 1.0
    planes[4, :, :] = board.halfmove_clock / DRAW_CLOCK_LIMIT
    return planes


def move_to_action(board: Board, move: Move) -> int:
    start = square_index(_orient(board, move.start))
    end = square_index(_orient(board, move.end))
    return start * NUM_SQUARES + end


def priors_for_moves(board: Board, moves: list, logits: np.ndarray) -> list:
    """Softmax the network logits over the legal moves only.

    If two legal moves share (start, end) they split that action's probability.
    """
    actions = [move_to_action(board, m) for m in moves]
    unique = sorted(set(actions))
    x = logits[unique].astype(np.float64)
    x -= x.max()
    e = np.exp(x)
    probs = dict(zip(unique, e / e.sum()))
    counts = Counter(actions)
    return [float(probs[a] / counts[a]) for a in actions]


def policy_from_visits(board: Board, moves: list, visits: list) -> np.ndarray:
    """Training target: MCTS visit distribution spread over the action space."""
    pi = np.zeros(ACTION_SIZE, dtype=np.float32)
    total = float(sum(visits)) or 1.0
    for move, v in zip(moves, visits):
        pi[move_to_action(board, move)] += v / total
    return pi
'@
Write-File "backend/checkers/ai/mcts_nn/encoding.py" $content

$content = @'
"""Game sessions shared by the REST routes and the WebSocket rooms."""
from __future__ import annotations

import uuid
from dataclasses import dataclass, field
from typing import Optional

from checkers.ai.minimax import MinimaxAI
from checkers.engine import BLACK, WHITE, Board, Move

MAX_AI_DEPTH = 8
MAX_STORED_GAMES = 500


class GameError(Exception):
    """Base class for rule violations reported to API clients."""


class IllegalMove(GameError):
    pass


class NotYourTurn(GameError):
    pass


class GameOver(GameError):
    pass


def grid_rows(board: Board) -> list[str]:
    return ["".join(row) for row in board.grid]


def move_to_json(move: Move) -> dict:
    return {
        "path": [list(sq) for sq in move.path],
        "captured": [list(sq) for sq in move.captured],
    }


@dataclass
class GameSession:
    mode: str = "ai"                 # "ai" (vs computer) or "human" (online, two players)
    human_color: str = WHITE         # only meaningful in "ai" mode
    ai_depth: int = 4
    id: str = field(default_factory=lambda: uuid.uuid4().hex[:8])
    board: Board = field(default_factory=Board.initial)
    history: list = field(default_factory=list)   # boards before each move
    moves: list = field(default_factory=list)
    saved: bool = False
    ai: Optional[MinimaxAI] = field(default=None, repr=False)

    def __post_init__(self) -> None:
        if self.mode == "ai" and self.ai is None:
            self.ai = MinimaxAI(depth=self.ai_depth, time_limit=5.0)

    # ---------- names (used for storage and ratings) ----------
    @property
    def ai_name(self) -> str:
        return f"minimax_{self.ai_depth}"

    @property
    def black_name(self) -> str:
        if self.mode == "ai":
            return "human" if self.human_color == BLACK else self.ai_name
        return "player_black"

    @property
    def white_name(self) -> str:
        if self.mode == "ai":
            return "human" if self.human_color == WHITE else self.ai_name
        return "player_white"

    @property
    def status(self) -> str:
        return self.board.status()

    # ---------- playing ----------
    def _push(self, move: Move) -> None:
        self.history.append(self.board)
        self.moves.append(move)
        self.board = self.board.apply(move, validate=False)

    def play(self, start: tuple, end: tuple, color: str) -> Move:
        if self.status != "ongoing":
            raise GameOver("The game is over")
        if color != self.board.turn:
            raise NotYourTurn("It is not your turn")
        start, end = tuple(start), tuple(end)
        candidates = [
            m for m in self.board.legal_moves() if m.start == start and m.end == end
        ]
        if not candidates:
            raise IllegalMove(f"Illegal move {start} -> {end}")
        self._push(candidates[0])
        return candidates[0]

    def ai_reply(self) -> Optional[Move]:
        if (
            self.mode == "ai"
            and self.status == "ongoing"
            and self.board.turn != self.human_color
        ):
            move = self.ai.choose_move(self.board)
            self._push(move)
            return move
        return None

    def undo(self) -> None:
        if not self.moves:
            raise IllegalMove("Nothing to undo")
        self._pop()
        if self.mode == "ai" and self.board.turn != self.human_color and self.moves:
            self._pop()  # also take back the computer's reply
        self.saved = False
        self.ai_reply()  # only does something if the computer must move first

    def _pop(self) -> None:
        self.board = self.history.pop()
        self.moves.pop()

    # ---------- views ----------
    def state(self) -> dict:
        ongoing = self.status == "ongoing"
        return {
            "id": self.id,
            "mode": self.mode,
            "ai_depth": self.ai_depth,
            "human_color": self.human_color,
            "black": self.black_name,
            "white": self.white_name,
            "turn": self.board.turn,
            "status": self.status,
            "grid": grid_rows(self.board),
            "legal_moves": [move_to_json(m) for m in self.board.legal_moves()]
            if ongoing
            else [],
            "last_move": move_to_json(self.moves[-1]) if self.moves else None,
            "move_count": len(self.moves),
            "history": [[list(sq) for sq in m.path] for m in self.moves],
        }

    def replay_grids(self) -> list[list[str]]:
        return [grid_rows(b) for b in self.history] + [grid_rows(self.board)]


def replay_from_paths(paths: list) -> list[list[str]]:
    """Rebuild every board position of a finished game from its stored move paths."""
    board = Board.initial()
    grids = [grid_rows(board)]
    for raw in paths:
        path = tuple(tuple(sq) for sq in raw)
        for move in board.legal_moves():
            if move.path == path:
                board = board.apply(move, validate=False)
                break
        else:
            raise IllegalMove(f"Stored move {path} is not legal")
        grids.append(grid_rows(board))
    return grids


# ---------- in-memory registry ----------
_GAMES: dict[str, GameSession] = {}


def create_game(mode: str = "ai", ai_depth: int = 4, human_color: str = WHITE) -> GameSession:
    if mode not in ("ai", "human"):
        raise GameError("mode must be 'ai' or 'human'")
    if human_color not in (BLACK, WHITE):
        raise GameError("human_color must be 'black' or 'white'")
    session = GameSession(
        mode=mode,
        human_color=human_color,
        ai_depth=max(1, min(MAX_AI_DEPTH, int(ai_depth))),
    )
    session.ai_reply()  # computer opens when the human plays white
    _GAMES[session.id] = session
    while len(_GAMES) > MAX_STORED_GAMES:
        _GAMES.pop(next(iter(_GAMES)))
    return session


def get_game(game_id: str) -> Optional[GameSession]:
    return _GAMES.get(game_id)
'@
Write-File "backend/app/game_service.py" $content

$content = @'
"""REST endpoints."""
from __future__ import annotations

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app import storage
from app.db import get_db
from app.game_service import (
    GameError,
    GameOver,
    IllegalMove,
    NotYourTurn,
    create_game,
    get_game,
    replay_from_paths,
)
from app.models import GameRecord

router = APIRouter(prefix="/api")


class NewGame(BaseModel):
    mode: Literal["ai", "human"] = "ai"
    ai_depth: int = Field(4, ge=1, le=8)
    human_color: Literal["black", "white"] = "white"


class MoveIn(BaseModel):
    start: tuple[int, int]
    end: tuple[int, int]


def _find(game_id: str):
    session = get_game(game_id)
    if session is None:
        raise HTTPException(status_code=404, detail="Game not found")
    return session


def _http_error(error: GameError) -> HTTPException:
    code = 409 if isinstance(error, (NotYourTurn, GameOver)) else 400
    return HTTPException(status_code=code, detail=str(error))


@router.get("/health")
def health() -> dict:
    return {"status": "ok"}


@router.post("/games")
def new_game(body: NewGame) -> dict:
    try:
        session = create_game(body.mode, body.ai_depth, body.human_color)
    except GameError as error:
        raise _http_error(error)
    return session.state()


@router.get("/games/{game_id}")
def read_game(game_id: str) -> dict:
    return _find(game_id).state()


@router.post("/games/{game_id}/move")
def make_move(game_id: str, body: MoveIn, db: Session = Depends(get_db)) -> dict:
    session = _find(game_id)
    if session.mode != "ai":
        raise HTTPException(status_code=400, detail="Online games use the WebSocket")
    try:
        session.play(body.start, body.end, session.human_color)
    except GameError as error:
        raise _http_error(error)
    session.ai_reply()
    storage.save_finished(db, session)
    return session.state()


@router.post("/games/{game_id}/undo")
def undo(game_id: str) -> dict:
    session = _find(game_id)
    if session.mode != "ai":
        raise HTTPException(status_code=400, detail="Undo is only available against the computer")
    try:
        session.undo()
    except GameError as error:
        raise _http_error(error)
    return session.state()


@router.get("/games/{game_id}/replay")
def replay(game_id: str, db: Session = Depends(get_db)) -> dict:
    session = get_game(game_id)
    if session is not None:
        return {
            "id": session.id,
            "black": session.black_name,
            "white": session.white_name,
            "result": session.status,
            "grids": session.replay_grids(),
        }
    record = db.get(GameRecord, game_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Game not found")
    try:
        grids = replay_from_paths(record.moves)
    except IllegalMove as error:
        raise _http_error(error)
    return {
        "id": record.id,
        "black": record.black,
        "white": record.white,
        "result": record.result,
        "grids": grids,
    }


@router.get("/history")
def history(limit: int = Query(20, ge=1, le=100), db: Session = Depends(get_db)) -> list:
    return storage.recent_games(db, limit)


@router.get("/leaderboard")
def leaderboard(db: Session = Depends(get_db)) -> list:
    return storage.leaderboard(db)
'@
Write-File "backend/app/routes.py" $content

$content = @'
import pytest

from checkers.engine import BLACK, WHITE, Board, Move


def play(board: Board, start, end) -> Board:
    """Apply the legal move that goes from `start` to `end`."""
    for m in board.legal_moves():
        if m.start == start and m.end == end:
            return board.apply(m)
    raise AssertionError(f"No legal move {start}->{end}")


def test_initial_setup():
    b = Board.initial()
    assert len(list(b.pieces(BLACK))) == 12
    assert len(list(b.pieces(WHITE))) == 12
    assert b.turn == WHITE


def test_initial_first_player_has_seven_moves():
    assert len(Board.initial().legal_moves()) == 7


def test_apply_switches_turn_and_moves_piece():
    b = Board.initial().apply(Move(((5, 0), (4, 1))))
    assert b.turn == BLACK
    assert b.piece_at((4, 1)) == "w"
    assert b.piece_at((5, 0)) == "."


def test_illegal_move_rejected():
    with pytest.raises(ValueError):
        Board.initial().apply(Move(((5, 0), (3, 2))))


def test_capture_is_mandatory():
    b = Board.from_ascii(
        """
        ........
        ........
        ........
        ..b.....
        ...w....
        ........
        ........
        w.......
        """
    )
    # black man at (4,3) can jump white (3,2) -> (2,1); the other black man's
    # simple move is not allowed because a capture exists
    moves = b.legal_moves()
    assert moves and all(m.is_capture for m in moves)


def test_multi_jump():
    b = Board.from_ascii(
        """
        ........
        ........
        ...b....
        ........
        .b......
        w.......
        ........
        ........
        """
    )
    moves = b.legal_moves()
    assert len(moves) == 1
    m = moves[0]
    assert m.path == ((5, 0), (3, 2), (1, 4))
    assert m.captured == ((4, 1), (2, 3))
    after = b.apply(m)
    assert len(list(after.pieces(BLACK))) == 0


def test_men_cannot_capture_backward():
    b = Board.from_ascii(
        """
        ........
        ........
        ........
        ..w.....
        ...b....
        ........
        ........
        ........
        """
    )
    moves = b.legal_moves()
    assert moves and not any(m.is_capture for m in moves)


def test_king_can_capture_backward():
    b = Board.from_ascii(
        """
        ........
        ........
        ........
        ..W.....
        ...b....
        ........
        ........
        ........
        """
    )
    moves = b.legal_moves()
    assert [m.path for m in moves] == [((3, 2), (5, 4))]


def test_promotion_ends_turn():
    # After being crowned on (0,3) a king could continue over (1,4); a man may not.
    b = Board.from_ascii(
        """
        ........
        ..b.b...
        .w......
        ........
        ........
        ........
        ........
        ........
        """
    )
    moves = b.legal_moves()
    assert [m.path for m in moves] == [((2, 1), (0, 3))]
    after = b.apply(moves[0])
    assert after.piece_at((0, 3)) == "W"


def test_no_pieces_means_loss():
    b = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    assert b.turn == WHITE
    assert b.status() == "black_wins"


def test_draw_by_move_clock():
    b = Board.from_ascii(
        """
        .......B
        ........
        ........
        ........
        ........
        ........
        ........
        W.......
        """,
        halfmove_clock=80,
    )
    assert b.status() == "draw"


def test_draw_by_repetition():
    b = Board.from_ascii(
        """
        .......B
        ........
        ........
        ........
        ........
        ........
        ........
        W.......
        """
    )
    for _ in range(2):
        b = play(b, (7, 0), (6, 1))
        b = play(b, (0, 7), (1, 6))
        b = play(b, (6, 1), (7, 0))
        b = play(b, (1, 6), (0, 7))
    assert b.status() == "draw"


def test_king_moves_do_not_reset_clock():
    b = Board.from_ascii(
        """
        .......B
        ........
        ........
        ........
        ........
        ........
        ........
        W.......
        """
    )
    b = play(b, (7, 0), (6, 1))
    assert b.halfmove_clock == 1
'@
Write-File "backend/tests/test_engine.py" $content

$content = @'
import random
import time

import pytest

from checkers.ai.minimax import MinimaxAI
from checkers.engine import BLACK, WHITE, Board


def test_returns_a_legal_move_from_start():
    board = Board.initial()
    move = MinimaxAI(depth=4).choose_move(board)
    assert move in board.legal_moves()


def test_takes_the_double_jump():
    board = Board.from_ascii(
        """
        ........
        ........
        ...b....
        ........
        .b......
        w.......
        ........
        ........
        """
    )
    move = MinimaxAI(depth=4).choose_move(board)
    assert move.path == ((5, 0), (3, 2), (1, 4))


def test_raises_when_no_moves():
    board = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    with pytest.raises(ValueError):
        MinimaxAI(depth=2).choose_move(board)


def test_transposition_table_gives_same_score_with_fewer_nodes():
    board = Board.initial()
    with_tt = MinimaxAI(depth=6, use_tt=True)
    without_tt = MinimaxAI(depth=6, use_tt=False)
    with_tt.choose_move(board)
    without_tt.choose_move(board)
    assert with_tt.last_score == without_tt.last_score
    assert with_tt.nodes < without_tt.nodes


def test_time_limit_is_respected():
    ai = MinimaxAI(depth=30, time_limit=0.3)
    board = Board.initial()
    start = time.monotonic()
    move = ai.choose_move(board)
    assert time.monotonic() - start < 2.0
    assert move in board.legal_moves()
    assert ai.last_depth >= 1


def _play_vs_random(ai_color: str, seed: int) -> str:
    rng = random.Random(seed)
    ai = MinimaxAI(depth=3)
    board = Board.initial()
    for _ in range(300):
        if board.status() != "ongoing":
            break
        if board.turn == ai_color:
            move = ai.choose_move(board)
        else:
            move = rng.choice(board.legal_moves())
        board = board.apply(move, validate=False)
    return board.status()


def test_beats_random_as_black():
    assert _play_vs_random(BLACK, seed=1) == "black_wins"


def test_beats_random_as_white():
    assert _play_vs_random(WHITE, seed=1) == "white_wins"
'@
Write-File "backend/tests/test_minimax.py" $content

$content = @'
import pytest

from checkers.ai.mcts_nn.mcts import MCTS, MCTSPlayer, heuristic_evaluator, uniform_evaluator
from checkers.arena import RandomPlayer, play_game
from checkers.engine import Board


def test_visit_counts_add_up_to_simulations():
    board = Board.initial()
    moves, visits = MCTS(uniform_evaluator, simulations=40).search(board)
    assert moves == board.legal_moves()
    assert sum(visits) == 40


def test_player_returns_legal_move():
    board = Board.initial()
    move = MCTSPlayer(heuristic_evaluator, simulations=30, seed=1).choose_move(board)
    assert move in board.legal_moves()


def test_takes_the_double_jump():
    board = Board.from_ascii(
        """
        ........
        ........
        ...b....
        ........
        .b......
        w.......
        ........
        ........
        """
    )
    # only one legal move here (capture is forced) -> must be the double jump
    move = MCTSPlayer(heuristic_evaluator, simulations=20).choose_move(board)
    assert move.path == ((5, 0), (3, 2), (1, 4))


def test_forced_move_records_no_training_sample():
    board = Board.from_ascii(
        """
        ........
        ........
        ...b....
        ........
        .b......
        w.......
        ........
        ........
        """
    )
    player = MCTSPlayer(heuristic_evaluator, simulations=10)
    player.choose_move(board)
    assert player.last_moves == []


def test_dirichlet_noise_keeps_priors_normalised():
    mcts = MCTS(uniform_evaluator, simulations=1, rng=__import__("random").Random(0))
    from checkers.ai.mcts_nn.mcts import Node

    root = Node(Board.initial())
    mcts._expand(root)
    mcts._add_noise(root)
    assert sum(c.prior for c in root.children) == pytest.approx(1.0)


def test_search_on_finished_game_returns_nothing():
    board = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    assert MCTS(uniform_evaluator, simulations=5).search(board) == ([], [])


def test_heuristic_mcts_beats_random_as_both_colours():
    mcts_player = MCTSPlayer(heuristic_evaluator, simulations=40, seed=0)
    assert play_game(mcts_player, RandomPlayer(1), opening_seed=1) == "black_wins"
    assert play_game(RandomPlayer(1), mcts_player, opening_seed=1) == "white_wins"
'@
Write-File "backend/tests/test_mcts.py" $content

$content = @'
import pytest

from app.game_service import (
    GameOver,
    IllegalMove,
    NotYourTurn,
    create_game,
    get_game,
    replay_from_paths,
)
from checkers.engine import BLACK, WHITE, Board


def test_new_ai_game_white_to_move():
    s = create_game("ai", ai_depth=1, human_color=WHITE)
    st = s.state()
    assert st["turn"] == WHITE and st["move_count"] == 0
    assert len(st["legal_moves"]) == 7
    assert st["history"] == []
    assert get_game(s.id) is s


def test_human_move_gets_computer_reply():
    s = create_game("ai", ai_depth=1)  # the human plays white by default
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    s.ai_reply()
    st = s.state()
    assert st["move_count"] == 2 and len(st["history"]) == 2
    assert s.board.turn == WHITE


def test_computer_opens_when_human_is_black():
    s = create_game("ai", ai_depth=1, human_color=BLACK)
    assert s.state()["move_count"] == 1
    assert s.board.turn == BLACK


def test_illegal_and_wrong_turn_rejected():
    s = create_game("ai", ai_depth=1)
    with pytest.raises(IllegalMove):
        s.play((0, 0), (7, 7), WHITE)
    with pytest.raises(NotYourTurn):
        s.play((2, 1), (3, 0), BLACK)


def test_undo_restores_start_in_ai_mode():
    s = create_game("ai", ai_depth=1)
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    s.ai_reply()
    s.undo()
    assert s.state()["move_count"] == 0
    assert s.board.turn == WHITE


def test_undo_when_human_is_black_keeps_computer_opening():
    s = create_game("ai", ai_depth=1, human_color=BLACK)
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], BLACK)
    s.ai_reply()
    s.undo()
    assert s.state()["move_count"] == 1
    assert s.board.turn == BLACK


def test_human_vs_human_alternates_colours():
    s = create_game("human")
    m = s.state()["legal_moves"][0]["path"]
    s.play(m[0], m[-1], WHITE)
    assert s.board.turn == BLACK
    with pytest.raises(NotYourTurn):
        s.play((5, 0), (4, 1), WHITE)
    assert s.ai_reply() is None


def test_game_over_blocks_moves():
    s = create_game("human")
    s.board = Board.from_ascii(
        """
        ........
        ........
        ........
        ........
        ........
        ........
        ........
        ..b.....
        """
    )
    assert s.status == "black_wins"
    with pytest.raises(GameOver):
        s.play((7, 2), (6, 1), WHITE)
    assert s.state()["legal_moves"] == []


def test_replay_from_paths_matches_live_game():
    s = create_game("ai", ai_depth=1)
    for _ in range(3):
        m = s.state()["legal_moves"][0]["path"]
        s.play(m[0], m[-1], WHITE)
        s.ai_reply()
    paths = [[list(sq) for sq in mv.path] for mv in s.moves]
    assert replay_from_paths(paths) == s.replay_grids()
'@
Write-File "backend/tests/test_game_service.py" $content

$content = @'
import os

os.environ["DATABASE_URL"] = "sqlite:///:memory:"  # must be set before importing the app

import pytest  # noqa: E402

pytest.importorskip("fastapi")
pytest.importorskip("httpx")
pytest.importorskip("sqlalchemy")

from fastapi.testclient import TestClient  # noqa: E402
from starlette.websockets import WebSocketDisconnect  # noqa: E402

from app.main import app  # noqa: E402


@pytest.fixture()
def client():
    with TestClient(app) as c:  # runs the lifespan, which creates the tables
        yield c


def new_ai_game(client, **extra):
    r = client.post("/api/games", json={"mode": "ai", "ai_depth": 1, **extra})
    assert r.status_code == 200
    return r.json()


def test_health(client):
    assert client.get("/api/health").json() == {"status": "ok"}


def test_new_game_state(client):
    state = new_ai_game(client)
    assert state["turn"] == "white" and state["status"] == "ongoing"
    assert len(state["legal_moves"]) == 7
    assert len(state["grid"]) == 8 and all(len(row) == 8 for row in state["grid"])


def test_move_gets_computer_reply(client):
    state = new_ai_game(client)
    path = state["legal_moves"][0]["path"]
    r = client.post(
        f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]}
    )
    assert r.status_code == 200
    after = r.json()
    assert after["move_count"] == 2 and after["turn"] == "white" and len(after["history"]) == 2


def test_illegal_move_is_rejected(client):
    state = new_ai_game(client)
    r = client.post(f"/api/games/{state['id']}/move", json={"start": [0, 0], "end": [7, 7]})
    assert r.status_code == 400


def test_unknown_game_is_404(client):
    assert client.get("/api/games/nope").status_code == 404


def test_undo_returns_to_start(client):
    state = new_ai_game(client)
    path = state["legal_moves"][0]["path"]
    client.post(f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]})
    r = client.post(f"/api/games/{state['id']}/undo")
    assert r.status_code == 200 and r.json()["move_count"] == 0


def test_full_game_is_saved_rated_and_replayable(client):
    state = new_ai_game(client)
    for _ in range(400):
        if state["status"] != "ongoing":
            break
        path = state["legal_moves"][0]["path"]
        state = client.post(
            f"/api/games/{state['id']}/move", json={"start": path[0], "end": path[-1]}
        ).json()
    assert state["status"] != "ongoing"

    history = client.get("/api/history").json()
    assert any(g["id"] == state["id"] for g in history)
    names = {row["name"] for row in client.get("/api/leaderboard").json()}
    assert {"human", "minimax_1"} <= names

    replay = client.get(f"/api/games/{state['id']}/replay").json()
    assert replay["grids"][0][0] != "" and replay["grids"][-1] == state["grid"]


def test_online_game_over_websocket(client):
    game = client.post("/api/games", json={"mode": "human"}).json()
    gid = game["id"]
    with client.websocket_connect(f"/ws/{gid}?color=white") as white, client.websocket_connect(
        f"/ws/{gid}?color=black"
    ) as black:
        assert white.receive_json()["you"] == "white"
        assert black.receive_json()["you"] == "black"

        path = game["legal_moves"][0]["path"]
        white.send_json({"type": "move", "start": path[0], "end": path[-1]})  # white moves first
        assert white.receive_json()["state"]["turn"] == "black"
        assert black.receive_json()["state"]["turn"] == "black"

        white.send_json({"type": "move", "start": path[0], "end": path[-1]})  # not white's turn
        assert white.receive_json()["type"] == "error"


def test_websocket_rejects_unknown_game_and_taken_colour(client):
    with pytest.raises(WebSocketDisconnect):
        with client.websocket_connect("/ws/missing?color=black"):
            pass
    gid = client.post("/api/games", json={"mode": "human"}).json()["id"]
    with client.websocket_connect(f"/ws/{gid}?color=black"):
        with pytest.raises(WebSocketDisconnect):
            with client.websocket_connect(f"/ws/{gid}?color=black"):
                pass
'@
Write-File "backend/tests/test_api.py" $content

Write-Host ""
Write-Host "Done. Old versions are in $backup"
Write-Host "Next: run the backend tests, restart the backend, then press Ctrl+Shift+R in the browser."