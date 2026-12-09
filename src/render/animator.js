/**
 * Turns combat state into poses, arcade style: strong key poses (anticipation → strike → recovery),
 * reached with snappy, slightly overshooting springs and shown "on twos" (each drawn pose is held for
 * two display frames) for the punchy look of hand-drawn sprites. Impacts squash the head and snap it
 * aside. The animator only reads the combat state.
 */

const CHANNELS = ['x', 'y', 'lean', 'twist', 'headX', 'headY', 'headRot', 'crouch', 'squash', 'squish', 'gLx', 'gLy', 'gLz', 'gRx', 'gRy', 'gRz'];
const G = [4200, 105];
const STIFF = { gLx: G, gLy: G, gLz: G, gRx: G, gRy: G, gRz: G, x: [3000, 95], y: [2400, 80], squish: [900, 14] };
const SOFT = [1500, 46];

/** Attack cue colours: white = blockable, red = dodge it, blue = charging (counter it!). */
const CUE_COLORS = { white: '#ffffff', red: '#ff3b30', blue: '#4fd8ff', steel: '#cfd8e6' };

const ease = (t) => t * t * (3 - 2 * t);
const easeOut = (t) => 1 - (1 - t) * (1 - t);
const clamp01 = (t) => Math.max(0, Math.min(1, t));
const lerp = (a, b, t) => a + (b - a) * t;

function basePose() {
  return { x: 0, y: 0, lean: 0, twist: 0, headX: 0, headY: 0, headRot: 0, crouch: 0, squash: 1, squish: 0, gLx: 60, gLy: -262, gLz: 1, gRx: -60, gRy: -262, gRz: 1 };
}

/** Opponent strike geometry per animation family. side = screen side of the striking glove (+1 right). */
const STRIKES = {
  jab: (s) => ({ wind: { gx: s * 92, gy: -300, gz: 0.8, twist: -s * 0.5, lean: -s * 0.05, crouch: 8 }, hit: { gx: s * 12, gy: -90, gz: 2.0, twist: s * 0.55, lean: 0.02 * s, crouch: -4 } }),
  hook: (s) => ({ wind: { gx: s * 235, gy: -250, gz: 0.85, twist: -s * 1.2, lean: -s * 0.16, crouch: 14 }, hit: { gx: -s * 50, gy: -96, gz: 1.9, twist: s * 0.9, lean: s * 0.1, crouch: 0 } }),
  body: (s) => ({ wind: { gx: s * 120, gy: -120, gz: 0.8, twist: -s * 0.6, lean: -s * 0.06, crouch: 34 }, hit: { gx: s * 6, gy: -24, gz: 1.75, twist: s * 0.5, lean: 0, crouch: 30 } }),
  overhead: (s) => ({ wind: { gx: s * 50, gy: -420, gz: 0.85, twist: -s * 0.35, lean: -s * 0.06, crouch: -24 }, hit: { gx: s * 6, gy: -60, gz: 2.1, twist: s * 0.3, lean: s * 0.08, crouch: 26 } }),
  charge: (s) => ({ wind: { gx: s * 40, gy: -190, gz: 0.85, twist: -s * 0.2, lean: 0, crouch: 50 }, hit: { gx: s * 14, gy: -100, gz: 2.3, twist: s * 0.2, lean: 0, crouch: -10 } }),
  dive: (s) => ({ wind: { gx: s * 70, gy: -330, gz: 0.9, twist: 0, lean: 0, crouch: -30 }, hit: { gx: s * 12, gy: -110, gz: 2.2, twist: s * 0.15, lean: 0, crouch: 30 } }),
  uppercut: (s) => ({ wind: { gx: s * 70, gy: -50, gz: 0.8, twist: -s * 0.7, lean: s * 0.16, crouch: 64 }, hit: { gx: s * 8, gy: -170, gz: 2.05, twist: s * 0.4, lean: -s * 0.05, crouch: -16 } }),
};

export class Animator {
  /** @param {'front'|'back'} view */
  /** @param {boolean} onTwos hold each drawn pose for two display frames */
  constructor(view, onTwos = false) {
    this.view = view; this.time = 0; this.flash = 0; this.onTwos = onTwos; this.tick = 0; this.held = null;
    const b = basePose();
    this.s = {}; for (const c of CHANNELS) this.s[c] = { v: b[c], vel: 0 };
    this.face = { eyes: 'open', mouth: 'flat', brow: 0, look: 0 };
  }

  /** Adds velocity to a channel (impacts). */
  impulse(ch, v) { this.s[ch].vel += v; }

  /** Integrates springs toward a target pose. */
  update(dt, target) {
    this.time += dt; this.flash = Math.max(0, this.flash - dt * 3);
    const n = 4, h = dt / n; // substeps keep stiff springs stable
    for (const c of CHANNELS) {
      const [k, d] = STIFF[c] ?? SOFT, ch = this.s[c];
      for (let i = 0; i < n; i++) { ch.vel += (k * (target[c] - ch.v) - d * ch.vel) * h; ch.v += ch.vel * h; }
    }
  }

  /** @returns {object} the pose to draw */
  pose() {
    this.tick++;
    if (this.onTwos && this.held && this.tick % 2 === 0) return { ...this.held, flash: this.flash, time: this.time, face: this.face };
    this.held = this.livePose();
    return this.held;
  }

  livePose() {
    const g = (c) => this.s[c].v, v = (c) => this.s[c].vel;
    return {
      x: g('x'), y: g('y'), lean: g('lean'), twist: g('twist'), headX: g('headX'), headY: g('headY'), headRot: g('headRot'),
      crouch: g('crouch'), squash: g('squash'), squish: g('squish'), flash: this.flash, time: this.time, face: this.face,
      gL: { x: g('gLx'), y: g('gLy'), z: Math.max(0.3, g('gLz')), vx: v('gLx'), vy: v('gLy') },
      gR: { x: g('gRx'), y: g('gRy'), z: Math.max(0.3, g('gRz')), vx: v('gRx'), vy: v('gRy') },
    };
  }
}

function setGlove(P, hand, gx, gy, gz) { P['g' + hand + 'x'] = gx; P['g' + hand + 'y'] = gy; P['g' + hand + 'z'] = gz; }

/**
 * Target pose of the opponent.
 * @param {import('../core/opponent-ai.js').Opponent} o
 * @returns {{target:object, face:object, glow:object|null, alpha:number}}
 */
export function opponentTarget(o, time, playerX) {
  const P = basePose();
  const face = { eyes: 'open', mouth: 'smirk', brow: 0, look: -playerX / 190 };
  let glow = null, alpha = 1;
  const breathe = Math.sin(time * 3.2) * 4;
  P.y = breathe; P.headY = breathe * 0.5;
  const beat = o.def.guard.period ? (o.clock % o.def.guard.period) / o.def.guard.period : 0;
  const guardPose = (zone) => {
    if (zone === 'low') { P.gLx = 62; P.gLy = -150; P.gRx = -62; P.gRy = -150; }
    else { P.gLx = 56; P.gLy = -266; P.gRx = -56; P.gRy = -266; }
  };
  const t = o.dur ? clamp01(o.f / o.dur) : 0;
  const move = o.move;
  const side = move?.hand === 'L' ? 1 : -1;
  const hand = move?.hand ?? 'L';
  const strike = move ? STRIKES[move.anim](side) : null;
  const applyStrike = (k, from) => {
    const S = strike[k];
    setGlove(P, hand, lerp(from.gx, S.gx, from.t), lerp(from.gy, S.gy, from.t), lerp(from.gz, S.gz, from.t));
    P.twist = lerp(0, S.twist, from.t); P.lean = lerp(0, S.lean, from.t); P.crouch = lerp(0, S.crouch, from.t);
  };
  switch (o.state) {
    case 'guard': case 'intro':
      guardPose(o.guardZone());
      P.headY += -Math.pow(1 - beat, 6) * 8; // nods on the beat
      break;
    case 'telegraph': case 'feint': {
      guardPose('high');
      const stoic = o.def.stoic;
      const k = ease(clamp01(t * 1.25)) * (stoic ? 0.4 : 1); // the stoic boxer barely shows his wind-up
      const from = { gx: P['g' + hand + 'x'], gy: P['g' + hand + 'y'], gz: 1, t: k };
      applyStrike('wind', from);
      if (move.anim === 'uppercut' && !stoic) { P['g' + hand + 'x'] += Math.sin(time * 70) * 4 * t; P.headX = Math.sin(time * 55) * 2 * t; }
      if (move.airborne) {
        // leaps, hangs, then dives: both gloves raised
        const up = t < 0.8 ? ease(clamp01(t * 2)) : 1 - (t - 0.8) / 0.2;
        P.y -= 45 * up; P.squash = 1 + 0.06 * up; P.crouch = -20 * up;
        const o2 = hand === 'L' ? 'R' : 'L'; setGlove(P, o2, -P['g' + hand + 'x'], P['g' + hand + 'y'], 0.9);
      }
      if (!stoic) { face.eyes = 'narrow'; face.mouth = 'grit'; face.brow = 1; }
      glow = move.cue === 'none' ? null : { side, color: CUE_COLORS[move.cue] ?? '#ffffff', amount: t };
      if (move.vanish && o.state === 'telegraph') {
        // gone in a flash, back at the last moment on the side of the striking glove
        const v = move.vanish, k2 = clamp01((t - v) / (1 - v));
        if (t < v) { alpha = t < 0.08 ? 1 - t / 0.08 : 0.06; glow = null; P.x = Math.sin(time * 40) * 30; }
        else { alpha = Math.min(1, 0.3 + k2 * 2); P.x = side * 70 * (1 - k2); glow.amount = 0.6 + 0.4 * k2; }
      }
      if (move.armored) glow = { side, color: CUE_COLORS.steel, amount: 0.4 + 0.6 * t }; // steel: punches will not stop it
      break;
    }
    case 'active': {
      guardPose('high');
      const S = strike.hit;
      setGlove(P, hand, S.gx, S.gy, S.gz); P.twist = S.twist; P.lean = S.lean; P.crouch = S.crouch;
      if (move.anim === 'charge' || move.airborne) { const o2 = hand === 'L' ? 'R' : 'L'; setGlove(P, o2, -S.gx, S.gy, S.gz); P.y += 30; }
      if (move.airborne) P.squash = 0.85;
      if (!o.def.stoic) { face.eyes = 'wide'; face.mouth = 'grit'; face.brow = 1; }
      glow = move.cue === 'none' ? null : { side, color: CUE_COLORS[move.cue] ?? '#ffffff', amount: 1 };
      break;
    }
    case 'recover': {
      const S = strike ? strike.hit : { gx: side * 60, gy: -150, twist: 0, lean: 0 }, k = easeOut(t);
      P.gLx = 82; P.gLy = -140; P.gRx = -82; P.gRy = -140;
      setGlove(P, hand, lerp(S.gx * 0.6, side * 90, k), lerp(S.gy, -150, k), lerp(1.3, 1, k));
      P.twist = lerp(S.twist * 0.7, 0, k); P.lean = S.lean * (1 - k) + 0.04; P.crouch = 10;
      face.eyes = 'wide'; face.mouth = 'open'; face.brow = -1;
      break;
    }
    case 'parry':
      // gloves crossed in front, glowing gold: do not punch into it
      P.gLx = -30; P.gLy = -205; P.gRx = 30; P.gRy = -205; P.gLz = 1.1; P.gRz = 1.1; P.crouch = 6;
      face.eyes = 'narrow'; face.mouth = 'smirk'; face.brow = 1;
      glow = { side: 0, color: '#ffd84a', amount: 0.55 + 0.35 * Math.sin(time * 9) };
      break;
    case 'taunt':
      P.gLx = 70 + Math.sin(time * 9) * 30; P.gLy = -330 + Math.cos(time * 18) * 12; P.gLz = 0.95;
      P.gRx = -66; P.gRy = -130; P.lean = Math.sin(time * 4.5) * 0.04; P.headRot = Math.sin(time * 4.5) * 0.08;
      face.eyes = 'closed'; face.mouth = Math.sin(time * 14) > 0 ? 'open' : 'smirk'; face.brow = -1;
      break;
    case 'hit':
      P.gLx = 78; P.gLy = -190; P.gRx = -78; P.gRy = -190; P.lean = -0.04;
      face.eyes = 'closed'; face.mouth = 'ouch'; face.brow = -1;
      break;
    case 'stunned':
      P.gLx = 76; P.gLy = -125; P.gRx = -76; P.gRy = -125;
      P.lean = Math.sin(time * 2.6) * 0.1; P.headRot = Math.sin(time * 2.6 + 0.6) * 0.16; P.x = Math.sin(time * 2.6) * 14;
      face.eyes = 'dizzy'; face.mouth = 'open'; face.brow = -1;
      break;
    case 'block': case 'cover':
      P.gLx = 26; P.gLy = -276; P.gRx = -26; P.gRy = -276; P.crouch = o.state === 'cover' ? 22 : 8;
      face.eyes = 'narrow'; face.mouth = 'grit'; face.brow = 1;
      break;
    case 'down': case 'ko': {
      const k = o.state === 'ko' ? 1 : ease(clamp01(o.f / 40));
      P.y = 55 * k; P.squash = 1 - 0.38 * k; P.lean = -0.3 * k; P.headRot = -0.35 * k;
      P.gLx = 130; P.gLy = -110; P.gRx = -120; P.gRy = -130;
      face.eyes = 'x'; face.mouth = 'open'; face.brow = -1;
      break;
    }
    case 'getup': {
      const k = 1 - ease(t);
      P.y = 55 * k; P.squash = 1 - 0.38 * k; P.lean = -0.3 * k;
      guardPose('high');
      face.eyes = 'narrow'; face.mouth = 'grit';
      break;
    }
    case 'victory':
      P.gLx = 70; P.gLy = -370 + Math.sin(time * 8) * 10; P.gRx = -70; P.gRy = -370 + Math.cos(time * 8) * 10;
      P.y = -Math.abs(Math.sin(time * 6)) * 10; face.eyes = 'closed'; face.mouth = 'grin';
      break;
  }
  return { target: P, face, glow, alpha };
}

/** Player screen-space targets for body/head punches, in the player's local units. */
const PUNCH_TARGET = { body: { y: -395, z: 0.8 }, head: { y: -555, z: 0.7 } };

/**
 * Target pose of the player (seen from behind).
 * @param {import('../core/player.js').Player} p
 */
export function playerTarget(p, T, time, matchPhase) {
  const P = basePose();
  const face = { eyes: 'open', mouth: 'flat', brow: 0, look: 0 };
  P.gLx = -62; P.gLy = -300; P.gRx = 62; P.gRy = -300;
  P.y = Math.sin(time * 3.6) * 4;
  const f = p.f;
  const env = (total, inF, outF) => clamp01(Math.min(f / inF, (total - f) / outF));
  switch (p.state) {
    case 'block':
      P.gLx = -26; P.gLy = -330; P.gRx = 26; P.gRy = -330; P.crouch = 10; P.y += 8;
      break;
    case 'punch': case 'super': {
      const sup = p.state === 'super';
      const su = sup ? T.super.startup : T.punch.startup, ac = sup ? T.super.active : T.punch.active;
      const hand = p.punch.hand, side = hand === 'L' ? -1 : 1;
      const tg = p.punch.high ? PUNCH_TARGET.head : PUNCH_TARGET.body;
      let k;
      if (f < su) k = sup ? -0.6 * (1 - f / su) + (f / su) * 0.2 : easeOut(f / su);
      else if (f < su + ac) k = 1;
      else k = 1 - easeOut(clamp01((f - su - ac) / (p.dur - su - ac)));
      if (sup && f < su) {
        const w = f / su;
        setGlove(P, hand, side * (62 + 70 * w), -300 + 110 * w, 1.1);
        P.twist = -side * 0.8 * w; P.lean = -side * 0.08 * w;
      } else {
        const kk = clamp01(k);
        setGlove(P, hand, lerp(side * 62, side * 8, kk), lerp(-300, tg.y, kk), lerp(1, tg.z * (sup ? 1.15 : 1), kk));
        P.twist = side * 0.55 * kk; P.lean = side * 0.06 * kk; P.y -= 45 * kk; P.x = side * -30 * kk;
      }
      break;
    }
    case 'dodge': {
      const e = ease(env(p.dur, 4, 7)), s = p.dodgeDir === 'L' ? -1 : 1;
      P.x = s * 200 * e; P.lean = s * 0.24 * e; P.headX = s * 10 * e; P.y += 12 * e;
      break;
    }
    case 'duck': {
      const e = ease(env(p.dur, 4, 7));
      P.y += 130 * e; P.crouch = 22 * e;
      P.gLx = -40; P.gLy = -320; P.gRx = 40; P.gRy = -320;
      break;
    }
    case 'hit':
      P.lean = Math.sin(f * 0.9) * 0.05; P.y += 18; P.gLx = -80; P.gLy = -260; P.gRx = 80; P.gRy = -260;
      break;
    case 'recoil':
      P.gLx = -96; P.gLy = -250; P.gRx = 96; P.gRy = -250; P.y += 14; P.x = Math.sin(f * 1.3) * 10 * (1 - f / p.dur);
      break;
    case 'down': case 'ko':
      P.y = 340 * ease(clamp01(f / 40)); P.lean = 0.2; P.gLx = -110; P.gLy = -200; P.gRx = 110; P.gRy = -200;
      break;
    case 'victory':
      P.gLx = -80; P.gLy = -440 + Math.sin(time * 8) * 12; P.gRx = 80; P.gRy = -440 + Math.cos(time * 8) * 12;
      P.y = -Math.abs(Math.sin(time * 6)) * 14;
      break;
  }
  if (p.winded > 0 && (p.state === 'idle' || p.state === 'block')) {
    P.gLy += 50; P.gRy += 50; P.lean += Math.sin(time * 3) * 0.05; P.y += 10;
  }
  if (matchPhase === 'roundBreak') { P.gLy = -240; P.gRy = -240; }
  return { target: P, face };
}
