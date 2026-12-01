# Applies the new wooden UI to the checkers frontend.
# Usage:  powershell -ExecutionPolicy Bypass -File apply_ui_update.ps1
# Optional: -Root "C:\path\to\CHECKERS"
param([string]$Root = "C:\Users\Himanshu Khureja\Desktop\CHECKERS")
$ErrorActionPreference = "Stop"

$src = Join-Path $Root "frontend\src"
if (-not (Test-Path $src)) {
  Write-Host "Cannot find $src"
  Write-Host 'Run again with:  -Root "C:\full\path\to\CHECKERS"'
  exit 1
}

$backup = Join-Path $Root "frontend\_ui_backup"
if (-not (Test-Path $backup)) {
  Copy-Item $src $backup -Recurse
  Write-Host "Old files backed up to $backup"
}

function Write-File($rel, $content) {
  $path = Join-Path $src $rel
  New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
  Set-Content -Encoding utf8 -Path $path -Value $content
  Write-Host "  wrote $rel"
}

$content = @'
import { useState } from "react";
import Splash from "./screens/Splash.jsx";
import Modes from "./screens/Modes.jsx";
import Game from "./screens/Game.jsx";
import { LeaderboardPage, ReplayPage } from "./screens/Pages.jsx";
import { isMuted, setMuted, sfx } from "./sound.js";

export default function App() {
  const [screen, setScreen] = useState("splash"); // splash | modes | game | replays | leaderboard
  const [config, setConfig] = useState(null);
  const [gameKey, setGameKey] = useState(0);
  const [muted, setMutedState] = useState(isMuted());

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

  return (
    <div className="app">
      <div className="stage">
        {screen === "splash" && <Splash onPlay={() => go("modes")} onNavigate={go} {...sound} />}
        {screen === "modes" && <Modes onBack={() => go("splash")} onStart={start} {...sound} />}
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
    </div>
  );
}
'@
Write-File "App.jsx" $content

$content = @'
:root {
  --ink: #2b1608;
  --cream: #f6e7c8;
  --gold: #f1c76a;
  --panel: #2a170b;
  --panel-2: #3b2212;
  --line: #6b4529;
  --sq-dark: #8a5a2f;
  --sq-light: #e9cc94;
  --frame: #4a2d18;
  --label: #e8cf9f;
  --board-size: min(92vw, 520px, calc(100vh - 280px));
  color-scheme: dark;
}

* { box-sizing: border-box; }
html, body, #root { min-height: 100%; }
body {
  margin: 0;
  color: var(--cream);
  font-family: "Trebuchet MS", "Segoe UI", system-ui, sans-serif;
  background: #0a0710;
}
button, input { font: inherit; color: inherit; }
button { cursor: pointer; }
button:disabled { opacity: 0.5; cursor: not-allowed; }

/* ---------- page shell: a centred "phone-shaped" stage ---------- */
.app {
  min-height: 100vh;
  display: flex;
  justify-content: center;
  background: radial-gradient(ellipse at 50% 20%, #2c1d3a 0%, #170f20 50%, #0a0710 100%);
}
.stage {
  position: relative;
  width: min(100vw, 560px);
  min-height: 100vh;
  overflow: hidden;
  box-shadow: 0 0 70px rgba(0, 0, 0, 0.85);
  background:
    radial-gradient(ellipse at 50% 38%, rgba(255, 170, 80, 0.2), transparent 62%),
    repeating-linear-gradient(100deg, rgba(0, 0, 0, 0.12) 0 3px, rgba(255, 255, 255, 0.02) 3px 9px, rgba(70, 25, 0, 0.14) 9px 15px),
    linear-gradient(180deg, #1b0d06 0%, #4b210d 45%, #35170a 100%);
}
.screen {
  position: relative;
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
  padding: 14px 12px 22px;
}

/* ---------- buttons ---------- */
.btn {
  padding: 11px 16px;
  border-radius: 10px;
  border: 1px solid var(--line);
  background: #4a2d18;
  font-weight: 700;
}
.btn:hover:not(:disabled) { border-color: var(--gold); }
.btn.gold {
  background: linear-gradient(#f8dc96, #d6a050);
  color: var(--ink);
  border-color: #f6d58b;
  box-shadow: 0 4px 0 #7a4c1e;
}
.btn.wide { width: 100%; }
.btn.left { text-align: left; font-weight: 600; }
.link { background: none; border: none; color: #d9c29a; text-decoration: underline; padding: 6px 8px; }
.link:hover { color: #fff; }

.icon-btn {
  width: 50px;
  height: 50px;
  display: grid;
  place-items: center;
  border-radius: 8px;
  border: 2px solid #f6d58b;
  color: var(--ink);
  background: linear-gradient(145deg, #eccf94, #c08a40);
  box-shadow: 0 4px 0 #7a4c1e, 0 8px 14px rgba(0, 0, 0, 0.4);
  transition: transform 0.1s;
}
.icon-btn:hover { transform: translateY(-2px); }
.icon-btn:active { transform: translateY(3px); box-shadow: 0 1px 0 #7a4c1e; }

/* ---------- start page ---------- */
.splash::before {
  content: "";
  position: absolute;
  inset: 0 0 auto 0;
  height: 46%;
  background: linear-gradient(#000 0%, rgba(0, 0, 0, 0.55) 55%, transparent 100%);
  pointer-events: none;
}
.splash > * { position: relative; }
.title {
  margin: 8px 0 0;
  font-family: "Palatino Linotype", Palatino, Georgia, serif;
  font-weight: 900;
  font-size: clamp(3rem, 15vw, 5.4rem);
  letter-spacing: 0.06em;
  text-transform: uppercase;
  line-height: 0.95;
  text-align: center;
  background: linear-gradient(180deg, #fff1c6 0%, #f1c76a 42%, #b8791f 100%);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
  filter: drop-shadow(0 3px 0 #5a360f) drop-shadow(0 10px 14px rgba(0, 0, 0, 0.6));
}
.subtitle {
  margin: 0;
  opacity: 0.85;
  letter-spacing: 0.22em;
  font-size: 0.78rem;
  text-transform: uppercase;
  text-align: center;
}

.hero { perspective: 1000px; margin: 6px 0 0; }
.hero-board {
  --hero: min(70vw, 380px, 40vh);
  width: var(--hero);
  height: var(--hero);
  display: grid;
  grid-template-columns: repeat(8, 1fr);
  border: 7px solid #d3a45a;
  border-radius: 6px;
  transform: rotateX(58deg) rotateZ(-34deg);
  box-shadow: -5px 9px 0 #7b4d22, -10px 18px 0 #4d2d12, -28px 46px 46px rgba(0, 0, 0, 0.7);
  animation: hero-float 6s ease-in-out infinite;
}
.hero-cell { display: flex; align-items: center; justify-content: center; }
.hero-cell.dark { background: #8a2f20; }
.hero-cell.light { background: #ecd08f; }
.hero-piece {
  width: 76%;
  height: 76%;
  border-radius: 50%;
  box-shadow: 0 4px 0 rgba(0, 0, 0, 0.55);
}
.hero-piece.black { background: repeating-radial-gradient(circle at 50% 50%, #2a2a2a 0 3px, #111 3px 6px); }
.hero-piece.white { background: repeating-radial-gradient(circle at 50% 50%, #f0cf86 0 3px, #c9993f 3px 6px); }
@keyframes hero-float {
  0%, 100% { transform: rotateX(58deg) rotateZ(-34deg) translateY(0); }
  50% { transform: rotateX(58deg) rotateZ(-34deg) translateY(-8px); }
}

.play-btn {
  width: 128px;
  height: 128px;
  margin-top: 14px;
  display: grid;
  place-items: center;
  border-radius: 14px;
  border: 3px solid #f6d58b;
  color: var(--ink);
  background: linear-gradient(145deg, #f3d28f, #d6a458 52%, #c08a40);
  box-shadow: 0 8px 0 #7a4c1e, 0 18px 30px rgba(0, 0, 0, 0.55), inset 0 0 0 5px rgba(120, 70, 20, 0.3);
  transition: transform 0.12s, box-shadow 0.12s;
}
.play-btn:hover { transform: translateY(-3px); }
.play-btn:active { transform: translateY(5px); box-shadow: 0 3px 0 #7a4c1e, 0 8px 14px rgba(0, 0, 0, 0.5); }
.links { display: flex; align-items: center; gap: 4px; margin-top: 6px; }
.sep { opacity: 0.4; }

/* ---------- mode selection ---------- */
.modes { gap: 22px; }
.heading {
  margin: 34px 0 0;
  text-align: center;
  text-transform: uppercase;
  font-size: clamp(1.9rem, 8vw, 2.7rem);
  font-weight: 800;
  letter-spacing: 0.04em;
  color: #fff;
  text-shadow: 0 3px 0 rgba(0, 0, 0, 0.5);
}
.tile {
  width: min(78vw, 320px);
  aspect-ratio: 1.3;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 8px;
  border-radius: 10px;
  border: 3px solid #f6d58b;
  color: var(--ink);
  background: linear-gradient(145deg, #ecd096, #d2a359 55%, #c28d45);
  box-shadow: 0 8px 0 #7a4c1e, 0 18px 28px rgba(0, 0, 0, 0.5), inset 0 0 0 4px rgba(255, 235, 190, 0.35);
  transition: transform 0.12s;
}
.tile:hover { transform: translateY(-3px); }
.tile:active { transform: translateY(4px); }
.tile .row { display: flex; align-items: center; gap: 6px; }
.tile .vs { font-size: 2.2rem; font-weight: 900; }
.tile small { font-weight: 800; letter-spacing: 0.12em; text-transform: uppercase; opacity: 0.7; }

/* ---------- HUD ---------- */
.hud-top {
  width: var(--board-size);
  min-width: 280px;
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 10px;
}
.hud-top.right { justify-content: flex-end; gap: 8px; }
.hud-buttons { display: flex; gap: 8px; }
.hud-bottom {
  position: relative;
  width: var(--board-size);
  min-width: 280px;
  display: flex;
  justify-content: flex-end;
  min-height: 70px;
}
.page-title { margin: 6px 0 0; font-family: Georgia, serif; font-size: 1.8rem; }

.timer {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 7px 14px 7px 10px;
  border-radius: 10px;
  border: 2px solid #5b3a20;
  color: #f6e7c8;
  background: linear-gradient(180deg, #24150c, #150c06);
  box-shadow: inset 0 0 12px rgba(0, 0, 0, 0.6);
  transition: border-color 0.25s, box-shadow 0.25s;
}
.timer.active {
  border-color: var(--gold);
  box-shadow: 0 0 0 2px rgba(241, 199, 106, 0.35), 0 0 22px rgba(241, 199, 106, 0.5), inset 0 0 12px rgba(0, 0, 0, 0.6);
}
.time-block { display: flex; flex-direction: column; line-height: 1.05; }
.time { font-size: 1.55rem; font-weight: 800; font-variant-numeric: tabular-nums; }
.time-block small { font-size: 0.62rem; letter-spacing: 0.14em; text-transform: uppercase; opacity: 0.65; }

.chip {
  display: inline-block;
  width: 26px;
  height: 26px;
  flex: none;
  border-radius: 50%;
  box-shadow: inset 0 -2px 3px rgba(0, 0, 0, 0.4), 0 2px 3px rgba(0, 0, 0, 0.5);
}
.chip.black { background: radial-gradient(circle at 35% 30%, #5b4636, #1d130c 70%); }
.chip.white { background: radial-gradient(circle at 35% 30%, #fff6e2, #d9c29a 75%); }

.plank {
  width: var(--board-size);
  min-width: 280px;
  min-height: 58px;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 8px 16px;
  text-align: center;
  font-size: 1.15rem;
  font-weight: 800;
  letter-spacing: 0.03em;
  color: #3a2212;
  text-shadow: 0 1px 0 rgba(255, 255, 255, 0.45);
  border-radius: 8px;
  border: 2px solid #b78243;
  background:
    repeating-linear-gradient(90deg, rgba(120, 70, 20, 0.1) 0 2px, transparent 2px 7px),
    linear-gradient(180deg, #f0d49b, #d6a85f);
  box-shadow: inset 0 2px 0 rgba(255, 255, 255, 0.4), 0 6px 14px rgba(0, 0, 0, 0.4);
}

.plaque {
  position: absolute;
  left: 0;
  top: 0;
  padding: 12px 22px;
  border-radius: 0 10px 10px 0;
  font-weight: 900;
  font-size: 1.15rem;
  line-height: 1.15;
  letter-spacing: 0.04em;
  text-align: center;
  color: #fff;
  text-shadow: 0 2px 0 rgba(60, 30, 5, 0.8);
  background:
    repeating-linear-gradient(90deg, rgba(120, 70, 20, 0.12) 0 2px, transparent 2px 7px),
    linear-gradient(180deg, #e2b469, #b98339);
  border: 2px solid #f0cf90;
  box-shadow: 0 8px 16px rgba(0, 0, 0, 0.5);
  transform: translateX(-130%);
  transition: transform 0.5s cubic-bezier(0.2, 0.9, 0.25, 1);
  pointer-events: none;
  z-index: 5;
}
.plaque.show { transform: translateX(-4px); }

/* ---------- overlays and modals ---------- */
.overlay {
  position: absolute;
  inset: 0;
  z-index: 20;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 16px;
  background: rgba(8, 4, 2, 0.74);
  animation: fade-in 0.25s ease;
}
.modal {
  width: min(92vw, 400px);
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 20px;
  border-radius: 14px;
  border: 2px solid #b78243;
  background: linear-gradient(180deg, var(--panel-2), var(--panel));
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.7);
  animation: pop-in 0.3s cubic-bezier(0.2, 0.9, 0.25, 1);
}
.modal h2, .modal h3 { margin: 0; text-align: center; font-family: Georgia, serif; }
.modal h2 { font-size: 2rem; color: #f6d58b; }
.modal.result { text-align: center; }
.row-buttons { display: flex; gap: 10px; justify-content: center; }
.row-buttons .btn { flex: 1; }
@keyframes fade-in { from { opacity: 0; } to { opacity: 1; } }
@keyframes pop-in { from { opacity: 0; transform: translateY(14px) scale(0.96); } to { opacity: 1; transform: none; } }

.field { display: flex; flex-direction: column; gap: 8px; }
.field-label { color: #c9b295; font-size: 0.78rem; text-transform: uppercase; letter-spacing: 0.1em; }
.choices { display: flex; gap: 8px; flex-wrap: wrap; }
.choice {
  flex: 1 1 0;
  min-width: 90px;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 10px 12px;
  border-radius: 10px;
  border: 2px solid var(--line);
  background: #3d2412;
  font-weight: 700;
  text-align: left;
}
.choice-text { display: flex; flex-direction: column; line-height: 1.2; }
.choice small { display: block; font-weight: 500; opacity: 0.65; font-size: 0.72rem; white-space: nowrap; }
.choices.levels { flex-wrap: nowrap; }
.choice.slim { min-width: 0; }
.choice.slim { justify-content: center; text-align: center; padding: 9px 4px; }
.choice.on { border-color: var(--gold); background: #6b4529; box-shadow: 0 0 0 2px rgba(241, 199, 106, 0.3); }
.divider { text-align: center; color: #c9b295; font-size: 0.82rem; }
.join { display: flex; gap: 8px; }
input {
  width: 100%;
  min-width: 0;
  padding: 10px 12px;
  border-radius: 10px;
  border: 1px solid var(--line);
  background: #1d1108;
}
input::placeholder { color: #a08a6a; }
.hint { margin: 0; color: #c9b295; font-size: 0.88rem; }
.hint.center { text-align: center; }
.error { color: #ffb4a0; font-size: 0.9rem; text-align: center; }

/* ---------- secondary pages ---------- */
.page .hud-top { width: min(92vw, 520px); }
.panel {
  width: min(92vw, 520px);
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding: 16px;
  border-radius: 14px;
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
  background-color: var(--frame);
  background-image:
    repeating-linear-gradient(90deg, rgba(255, 255, 255, 0.045) 0 3px, rgba(0, 0, 0, 0.09) 3px 8px),
    linear-gradient(135deg, #6b4226, #3d2413);
  border-radius: 12px;
  box-shadow: 0 16px 36px rgba(0, 0, 0, 0.6), inset 0 0 0 2px rgba(255, 220, 160, 0.14);
}
.files, .ranks {
  display: grid;
  align-items: center;
  justify-items: center;
  color: var(--label);
  font-weight: 700;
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
  border-radius: 12px;
  border: 2px dashed var(--line);
}

.square { position: relative; display: flex; align-items: center; justify-content: center; }
.square.dark {
  background-color: var(--sq-dark);
  background-image: repeating-linear-gradient(95deg, rgba(0, 0, 0, 0.08) 0 2px, rgba(255, 255, 255, 0.03) 2px 6px);
}
.square.light {
  background-color: var(--sq-light);
  background-image: repeating-linear-gradient(85deg, rgba(120, 80, 30, 0.07) 0 2px, rgba(255, 255, 255, 0.08) 2px 6px);
}
.square.selected { outline: 4px solid #ffd35c; outline-offset: -4px; }
.square.last::after { content: ""; position: absolute; inset: 0; background: rgba(255, 215, 90, 0.28); pointer-events: none; }
.square.movable { cursor: pointer; }
.square.movable:hover::before {
  content: "";
  position: absolute;
  inset: 0;
  background: rgba(255, 230, 150, 0.2);
  pointer-events: none;
}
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
  box-shadow: 0 4px 7px rgba(0, 0, 0, 0.55), inset 0 2px 3px rgba(255, 255, 255, 0.25), inset 0 -3px 5px rgba(0, 0, 0, 0.35);
  transition: transform 220ms ease, box-shadow 220ms ease;
}
.piece .ring { position: absolute; inset: 14%; border-radius: 50%; border: 2px solid rgba(255, 255, 255, 0.16); }
.piece.black { background: radial-gradient(circle at 35% 30%, #5b4636, #1d130c 70%); }
.piece.white { background: radial-gradient(circle at 35% 30%, #fff6e2, #d9c29a 75%); }
.piece.white .ring { border-color: rgba(90, 60, 30, 0.28); }
.crown { position: relative; font-size: clamp(14px, 4.6vw, 30px); line-height: 1; }
.piece.black .crown { color: #f2c14e; }
.piece.white .crown { color: #8a5a14; }

.piece-slot.moving .piece {
  transform: scale(1.14);
  box-shadow: 0 12px 16px rgba(0, 0, 0, 0.5), inset 0 2px 3px rgba(255, 255, 255, 0.25), inset 0 -3px 5px rgba(0, 0, 0, 0.35);
}
.piece-slot.lifted .piece {
  transform: translateY(-5%) scale(1.08);
  box-shadow: 0 10px 14px rgba(0, 0, 0, 0.5), inset 0 2px 3px rgba(255, 255, 255, 0.25), inset 0 -3px 5px rgba(0, 0, 0, 0.35);
}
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
  .piece-slot.crowned .piece, .piece-slot.crowned .crown, .hero-board, .square.must { animation: none; }
  .plaque { transition-duration: 1ms; }
}
'@
Write-File "styles.css" $content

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
Write-File "sound.js" $content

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
Write-File "hooks/useClocks.js" $content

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
  if (isMan && ((piece === "b" && er === 0) || (piece === "w" && er === 7))) {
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
            (p.kind === "b" && endRow === 0) || (p.kind === "w" && endRow === 7);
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
Write-File "components/Board.jsx" $content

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
Write-File "components/Square.jsx" $content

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
'@
Write-File "components/Icons.jsx" $content

$content = @'
import { ClockIcon, SpeakerIcon } from "./Icons.jsx";
import { formatTime } from "../hooks/useClocks.js";

export function IconButton({ label, onClick, children }) {
  return (
    <button className="icon-btn" aria-label={label} title={label} onClick={onClick}>
      {children}
    </button>
  );
}

export function SoundButton({ muted, onToggle }) {
  return (
    <IconButton label={muted ? "Turn sound on" : "Turn sound off"} onClick={onToggle}>
      <SpeakerIcon muted={muted} />
    </IconButton>
  );
}

// A player's clock: the side to move glows.
export function Timer({ colour, label, time, active }) {
  return (
    <div className={`timer ${active ? "active" : ""}`}>
      <ClockIcon />
      <div className="time-block">
        <span className="time">{formatTime(time)}</span>
        <small>{label}</small>
      </div>
      <span className={`chip ${colour}`} />
    </div>
  );
}
'@
Write-File "components/Hud.jsx" $content

$content = @'
// Decorative tilted board for the start page (pure CSS, no images).
export default function HeroBoard() {
  const cells = [];
  for (let r = 0; r < 8; r += 1) {
    for (let c = 0; c < 8; c += 1) {
      const dark = (r + c) % 2 === 1;
      const piece = dark && r < 3 ? "white" : dark && r > 4 ? "black" : null;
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
'@
Write-File "components/HeroBoard.jsx" $content

$content = @'
import HeroBoard from "../components/HeroBoard.jsx";
import { SoundButton } from "../components/Hud.jsx";
import { PlayIcon } from "../components/Icons.jsx";

export default function Splash({ onPlay, onNavigate, muted, onToggleSound }) {
  return (
    <div className="screen splash">
      <div className="hud-top right">
        <SoundButton muted={muted} onToggle={onToggleSound} />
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
Write-File "screens/Splash.jsx" $content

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
      {["black", "white"].map((c) => (
        <button
          key={c}
          className={`choice ${color === c ? "on" : ""}`}
          onClick={() => onChange(c)}
        >
          <span className={`chip ${c}`} />
          <span className="choice-text">
            <b>{c === "black" ? "Black" : "White"}</b>
            <small>{c === "black" ? "moves first" : "moves second"}</small>
          </span>
        </button>
      ))}
    </div>
  );
}

function SetupModal({ kind, onClose, onStart }) {
  const [color, setColor] = useState("black");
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

export default function Modes({ onBack, onStart, muted, onToggleSound }) {
  const [setup, setSetup] = useState(null); // null | "ai" | "online"
  return (
    <div className="screen modes">
      <div className="hud-top right">
        <SoundButton muted={muted} onToggle={onToggleSound} />
        <IconButton label="Back" onClick={onBack}>
          <CloseIcon />
        </IconButton>
      </div>

      <h2 className="heading">Choose game mode</h2>

      <button className="tile" style={{ "--tile-bg": "#dcb470" }} onClick={() => setSetup("online")}>
        <span className="row">
          <PersonIcon />
          <span className="vs">VS</span>
          <PersonIcon />
        </span>
        <small>Friend online</small>
      </button>

      <button className="tile" style={{ "--tile-bg": "#dcb470" }} onClick={() => setSetup("ai")}>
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
Write-File "screens/Modes.jsx" $content

$content = @'
import { useEffect, useRef, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton, SoundButton, Timer } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import { useClocks } from "../hooks/useClocks.js";
import { useGame } from "../hooks/useGame.js";
import { useWebSocket } from "../hooks/useWebSocket.js";
import { sfx } from "../sound.js";

function outcome(state, myColor) {
  if (state.status === "draw") return "It's a draw";
  const winner = state.status === "black_wins" ? "black" : "white";
  return winner === myColor ? "You won!" : "You lost";
}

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
  const opponent = me === "black" ? "white" : "black";
  const thinking = isAi && game.busy;
  const finished = !!state && state.status !== "ongoing";
  const interactive = !!state && !finished && state.turn === me && !thinking;
  const onMove = isAi ? game.move : socket.move;
  const times = useClocks(state);

  // The mandatory-jump plaque slides in at the start of a turn that must capture.
  const mustJump =
    interactive && state.legal_moves.length > 0 && state.legal_moves[0].captured.length > 0;
  const [plaque, setPlaque] = useState(false);
  const turnKey = state ? state.move_count : -1;
  useEffect(() => {
    if (!mustJump) {
      setPlaque(false);
      return undefined;
    }
    const show = setTimeout(() => setPlaque(true), 700);
    const hide = setTimeout(() => setPlaque(false), 3300);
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

  return (
    <div className="screen game">
      <div className="hud-top">
        <Timer
          colour={opponent}
          label={isAi ? "Computer" : "Opponent"}
          time={times[opponent]}
          active={!!state && !finished && state.turn === opponent}
        />
        <div className="hud-buttons">
          <SoundButton muted={muted} onToggle={onToggleSound} />
          <IconButton label="Leave game" onClick={leave}>
            <CloseIcon />
          </IconButton>
        </div>
      </div>

      <div className="plank">
        <span>{message}</span>
      </div>
      {!isAi && state && state.move_count === 0 && (
        <p className="hint center">Share this code with your friend so they can join.</p>
      )}

      {state ? (
        <Board
          grid={state.grid}
          legalMoves={state.legal_moves}
          lastMove={state.last_move}
          flipped={me === "white"}
          interactive={interactive}
          onMove={onMove}
        />
      ) : (
        <div className="placeholder" />
      )}
      {error && <div className="error">{error}</div>}

      <div className="hud-bottom">
        <div className={`plaque ${plaque ? "show" : ""}`}>
          MANDATORY
          <br />
          JUMP!
        </div>
        <Timer
          colour={me}
          label="You"
          time={times[me]}
          active={!!state && !finished && state.turn === me}
        />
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
Write-File "screens/Game.jsx" $content

$content = @'
import { useEffect, useState } from "react";
import Board from "../components/Board.jsx";
import { IconButton } from "../components/Hud.jsx";
import { CloseIcon } from "../components/Icons.jsx";
import * as api from "../api";

function PageHeader({ title, onBack }) {
  return (
    <div className="hud-top">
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
Write-File "screens/Pages.jsx" $content

Write-Host ""
Write-Host "Done. Keep the backend and npm run dev running, then press Ctrl+Shift+R in the browser."