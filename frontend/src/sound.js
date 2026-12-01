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
