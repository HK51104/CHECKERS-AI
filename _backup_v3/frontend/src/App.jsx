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
