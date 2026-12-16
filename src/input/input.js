/**
 * Keyboard and gamepad → abstract actions. Uses physical key codes, so the same keys work on
 * AZERTY and QWERTY. Presses are edges kept until the next collect(): none is lost between frames.
 */
const KEYS = {
  ArrowLeft: 'left', ArrowRight: 'right', ArrowDown: 'down', ArrowUp: 'up', Space: 'duck',
  KeyX: 'punchL', KeyC: 'punchR', KeyV: 'super', Escape: 'pause', KeyP: 'pause', Enter: 'confirm', KeyQ: 'quit', F1: 'debug',
};
/**
 * Standard gamepad layout (browser Gamepad API): 0 bottom, 1 right, 2 left, 3 top face button,
 * 4/5 shoulders, 6/7 triggers, 8 select, 9 start, 12-15 d-pad.
 */
const PAD = { 14: 'left', 15: 'right', 4: 'left', 5: 'right', 13: 'down', 12: 'up', 3: 'duck', 6: 'duck', 2: 'punchL', 0: 'punchR', 1: 'super', 7: 'super', 9: 'pause', 8: 'quit' };
/**
 * The same layout by button name, for the Android app: its activity reads the built-in controls
 * (AYN Odin and other handhelds) and calls window.__nativePad(name, down). See android/README.md.
 */
const NATIVE = { left: 'left', right: 'right', l1: 'left', r1: 'right', down: 'down', up: 'up', y: 'duck', l2: 'duck', x: 'punchL', a: 'punchR', b: 'super', r2: 'super', start: 'pause', select: 'quit' };
/** Extra menu meaning of some buttons: bottom confirms, right goes back. */
const MENU = { 0: 'confirm', 1: 'back', a: 'confirm', b: 'back' };

export class Input {
  constructor(target = window) {
    this.held = new Set(); this.pressed = new Set(); this.padPrev = new Set(); this.nativeHeld = new Set();
    /** True once the last input came from a gamepad: on-screen hints show buttons, not keys. */
    this.padMode = false;
    /** Called on every native press (the app uses it to start audio without a touch). */
    this.onNative = null;
    window.__nativePad = (name, down) => {
      const acts = [NATIVE[name], MENU[name]].filter(Boolean);
      for (const a of acts) {
        if (down) { if (!this.nativeHeld.has(a)) this.pressed.add(a); this.nativeHeld.add(a); }
        else this.nativeHeld.delete(a);
      }
      if (down) { this.padMode = true; this.onNative?.(); }
    };
    target.addEventListener('keydown', (e) => {
      const a = KEYS[e.code];
      if (!a) return;
      e.preventDefault();
      if (!e.repeat) this.pressed.add(a);
      this.padMode = false;
      this.held.add(a);
    });
    target.addEventListener('keyup', (e) => { const a = KEYS[e.code]; if (a) this.held.delete(a); });
    target.addEventListener('blur', () => { this.held.clear(); this.pressed.clear(); this.nativeHeld.clear(); });
  }

  pollPad() {
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    const now = new Set();
    for (const p of pads) {
      if (!p) continue;
      p.buttons.forEach((b, i) => { if (b.pressed) { if (PAD[i]) now.add(PAD[i]); if (MENU[i]) now.add(MENU[i]); } });
      if (p.axes[0] < -0.6) now.add('left'); if (p.axes[0] > 0.6) now.add('right');
      if (p.axes[1] > 0.6) now.add('down'); if (p.axes[1] < -0.6) now.add('up');
    }
    if (now.size) this.padMode = true;
    for (const a of now) if (!this.padPrev.has(a)) this.pressed.add(a);
    this.padHeld = now; this.padPrev = now;
  }

  /** No simulation step yet. Never replay pause/debug or lose the high punch modifier. */
  deferFight(inp) {
    for (const key of ['left', 'right', 'duck', 'punchL', 'punchR', 'super']) {
      if (inp[key]) this.pressed.add(key);
    }
    if (inp.up && (inp.punchL || inp.punchR || inp.super)) this.pressed.add('up');
  }

  /** @returns {object} this frame's actions; presses are cleared */
  collect() {
    this.pollPad();
    const h = (a) => this.held.has(a) || this.padHeld?.has(a) || this.nativeHeld.has(a);
    const p = (a) => this.pressed.has(a);
    const out = {
      left: p('left'), right: p('right'), duck: p('duck'), punchL: p('punchL'), punchR: p('punchR'), super: p('super'),
      down: h('down'), up: h('up') || p('up'), pause: p('pause'), confirm: p('confirm'), back: p('back'), quit: p('quit'), debug: p('debug'),
    };
    this.pressed.clear();
    return out;
  }
}
