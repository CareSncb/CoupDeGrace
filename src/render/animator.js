/**
 * Turns combat state into poses, arcade style: strong key poses (anticipation → strike → recovery),
 * reached with snappy, slightly overshooting springs and shown "on twos" (each drawn pose is held for
 * two display frames) for the punchy look of hand-drawn sprites. Impacts squash the head and snap it
 * aside. The animator only reads the combat state.
 */

const CHANNELS = ['x', 'y', 'lean', 'twist', 'headX', 'headY', 'headRot', 'crouch', 'squash', 'squish', 'gLx', 'gLy', 'gLz', 'gRx', 'gRy', 'gRz', 'kick', 'kickH'];
const G = [4200, 105];
const STIFF = { gLx: G, gLy: G, gLz: G, gRx: G, gRy: G, gRz: G, x: [3000, 95], y: [2400, 80], squish: [900, 14] };
const SOFT = [1500, 46];

/** Attack cue colours: white = blockable, red = dodge it, blue = charging (counter it!). */
const CUE_COLORS = { white: '#ffffff', red: '#ff3b30', blue: '#4fd8ff', steel: '#cfd8e6' };

const ease = (t) => t * t * (3 - 2 * t);
const easeOut = (t) => 1 - (1 - t) * (1 - t);
const snap = (t) => 1 - (1 - clamp01(t)) ** 3;
const clamp01 = (t) => Math.max(0, Math.min(1, t));
const lerp = (a, b, t) => a + (b - a) * t;

function basePose() {
  return { x: 0, y: 0, lean: 0, twist: 0, headX: 0, headY: 0, headRot: 0, crouch: 0, squash: 1, squish: 0, gLx: 60, gLy: -262, gLz: 1, gRx: -60, gRy: -262, gRz: 1, kick: 0, kickH: 0 };
}

/** Opponent strike geometry per animation family. side = screen side of the striking glove (+1 right). */
const STRIKES = {
  jab: (s) => ({ wind: { gx: s * 92, gy: -300, gz: 0.8, twist: -s * 0.5, lean: -s * 0.05, crouch: 8 }, hit: { gx: s * 12, gy: -90, gz: 2.0, twist: s * 0.55, lean: 0.02 * s, crouch: -4 } }),
  hook: (s) => ({ wind: { gx: s * 235, gy: -250, gz: 0.85, twist: -s * 1.2, lean: -s * 0.16, crouch: 14 }, hit: { gx: -s * 50, gy: -96, gz: 1.9, twist: s * 0.9, lean: s * 0.1, crouch: 0 } }),
  body: (s) => ({ wind: { gx: s * 120, gy: -120, gz: 0.8, twist: -s * 0.6, lean: -s * 0.06, crouch: 34 }, hit: { gx: s * 6, gy: -24, gz: 1.75, twist: s * 0.5, lean: 0, crouch: 30 } }),
  overhead: (s) => ({ wind: { gx: s * 50, gy: -420, gz: 0.85, twist: -s * 0.35, lean: -s * 0.06, crouch: -24 }, hit: { gx: s * 6, gy: -60, gz: 2.1, twist: s * 0.3, lean: s * 0.08, crouch: 26 } }),
  charge: (s) => ({ wind: { gx: s * 40, gy: -190, gz: 0.85, twist: -s * 0.2, lean: 0, crouch: 50 }, hit: { gx: s * 14, gy: -100, gz: 2.3, twist: s * 0.2, lean: 0, crouch: -10 } }),
  dive: (s) => ({ wind: { gx: s * 70, gy: -330, gz: 0.9, twist: 0, lean: 0, crouch: -30 }, hit: { gx: s * 12, gy: -110, gz: 2.2, twist: s * 0.15, lean: 0, crouch: 30 } }),
  grab: (s) => ({ wind: { gx: s * 265, gy: -250, gz: 0.8, twist: -s * 0.3, lean: -0.07, crouch: -12 }, hit: { gx: s * 25, gy: -80, gz: 2.1, twist: s * 0.55, lean: 0.12, crouch: 20 } }),
  throw: (s) => ({ wind: { gx: s * 180, gy: -390, gz: 0.75, twist: -s * 0.9, lean: -s * 0.12, crouch: 6 }, hit: { gx: s * 12, gy: -230, gz: 1.65, twist: s * 0.88, lean: s * 0.12, crouch: 8 } }),
  kick: (s) => ({ wind: { gx: s * 125, gy: -230, gz: 0.9, twist: -s * 0.25, lean: -s * 0.12, crouch: -12 }, hit: { gx: s * 165, gy: -270, gz: 1, twist: s * 0.18, lean: -s * 0.18, crouch: -18 } }),
  highkick: (s) => ({ wind: { gx: s * 140, gy: -245, gz: 0.9, twist: -s * 0.35, lean: -s * 0.2, crouch: -20 }, hit: { gx: s * 180, gy: -255, gz: 1, twist: s * 0.2, lean: -s * 0.26, crouch: -22 } }),
  uppercut: (s) => ({ wind: { gx: s * 70, gy: -50, gz: 0.8, twist: -s * 0.7, lean: s * 0.16, crouch: 64 }, hit: { gx: s * 8, gy: -170, gz: 2.05, twist: s * 0.4, lean: -s * 0.05, crouch: -16 } }),
};

export class Animator {
  /** @param {'front'|'back'} view */
  /** @param {boolean} onTwos hold each drawn pose for two display frames */
  constructor(view, onTwos = false) {
    this.view = view; this.time = 0; this.flash = 0; this.onTwos = onTwos; this.tick = 0; this.held = null; this.arcadeKey = null; this.direct = false;
    const b = basePose();
    this.s = {}; for (const c of CHANNELS) this.s[c] = { v: b[c], vel: 0 };
    this.face = { eyes: 'open', mouth: 'flat', brow: 0, look: 0 };
  }

  /** Adds velocity to a channel (impacts). */
  impulse(ch, v) { this.s[ch].vel += v; }

  /** Integrates springs toward a target pose. */
  update(dt, target, arcade = null) {
    this.time += dt; this.flash = Math.max(0, this.flash - dt * 3);
    this.direct = !!arcade?.direct;
    if (this.direct) {
      // Simulation frames, not display calls: new impact poses must survive hit-stop.
      const bucket = arcade.exact ? arcade.frame : Math.floor(arcade.frame / 2) * 2;
      const key = `${arcade.id}:${arcade.exact ? 'exact' : 'held'}:${bucket}`;
      if (key !== this.arcadeKey) {
        this.arcadeKey = key;
        for (const c of CHANNELS) {
          const ch = this.s[c], goal = target[c];
          ch.vel = /g[LR][xy]/.test(c) ? Math.max(-4500, Math.min(4500, (goal - ch.v) * 60)) : 0;
          ch.v = goal;
        }
      }
      return;
    }
    this.arcadeKey = null;
    const n = 4, h = dt / n; // substeps keep stiff springs stable
    for (const c of CHANNELS) {
      const [k, d] = STIFF[c] ?? SOFT, ch = this.s[c];
      for (let i = 0; i < n; i++) { ch.vel += (k * (target[c] - ch.v) - d * ch.vel) * h; ch.v += ch.vel * h; }
    }
  }

  /** @returns {object} the pose to draw */
  pose() {
    this.tick++;
    if (!this.direct && this.onTwos && this.held && this.tick % 2 === 0) return { ...this.held, flash: this.flash, time: this.time, face: this.face };
    this.held = this.livePose();
    return this.held;
  }

  livePose() {
    const g = (c) => this.s[c].v, v = (c) => this.s[c].vel;
    return {
      x: g('x'), y: g('y'), lean: g('lean'), twist: g('twist'), headX: g('headX'), headY: g('headY'), headRot: g('headRot'),
      crouch: g('crouch'), squash: g('squash'), squish: g('squish'), kick: g('kick'), kickH: g('kickH'), flash: this.flash, time: this.time, face: this.face,
      gL: { x: g('gLx'), y: g('gLy'), z: Math.max(0.3, g('gLz')), vx: v('gLx'), vy: v('gLy') },
      gR: { x: g('gRx'), y: g('gRy'), z: Math.max(0.3, g('gRz')), vx: v('gRx'), vy: v('gRy') },
    };
  }
}

export function defenseEnvelope(frame, duration, from, to) {
  if (frame < from) return snap(frame / Math.max(1, from));
  if (frame <= to) return 1;
  return 1 - ease(clamp01((frame - to) / Math.max(1, duration - to)));
}
function framePose(state, frame, exact = false, id = state) {
  return { id, frame, exact, direct: !['guard', 'intro', 'idle', 'taunt', 'stunned', 'victory'].includes(state) };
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
    else if (zone === 'all') { P.gLx = 24; P.gLy = -275; P.gRx = -24; P.gRy = -275; P.gLz = P.gRz = 1.1; P.crouch = 14; }
    else if (zone === 'none') { P.gLx = 108; P.gLy = -115; P.gRx = -108; P.gRy = -115; P.gLz = P.gRz = 0.9; }
    else { P.gLx = 56; P.gLy = -266; P.gRx = -56; P.gRy = -266; }
  };
  const t = o.dur ? clamp01(o.f / o.dur) : 0;
  const move = o.move;
  const side = move?.hand === 'L' ? 1 : -1;
  const hand = move?.hand ?? 'L';
  const strike = move ? (STRIKES[move.anim] ?? STRIKES.jab)(side) : null;
  const kick = move?.anim === 'kick' || move?.anim === 'highkick';
  const both = move?.anim === 'grab' || move?.anim === 'charge' || move?.airborne;
  const other = hand === 'L' ? 'R' : 'L';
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
      const release = move.thrown && o.state === 'telegraph' ? clamp01(1 - move.thrown.flight / move.telegraph) : 1;
      const phase = release > 0 ? t / release : 1;
      const k = snap(phase / 0.52) * (stoic ? 0.4 : 1); // the stoic boxer barely shows his wind-up
      const from = { gx: P['g' + hand + 'x'], gy: P['g' + hand + 'y'], gz: 1, t: k };
      applyStrike('wind', from);
      if (both) setGlove(P, other, -P['g' + hand + 'x'], P['g' + hand + 'y'], P['g' + hand + 'z']);
      if (kick) { P.kick = side * 0.44 * k; P.kickH = move.anim === 'highkick' ? 0.7 : 0; }
      if (move.thrown && t >= release) {
        const S = strike.hit; setGlove(P, hand, S.gx, S.gy, S.gz); P.twist = S.twist; P.lean = S.lean;
      }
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
        else { alpha = Math.min(1, 0.3 + k2 * 2); P.x = side * 70 * (1 - k2); if (glow) glow.amount = 0.6 + 0.4 * k2; }
      }
      if (move.armored) glow = { side, color: CUE_COLORS.steel, amount: 0.4 + 0.6 * t };
      if (move.thrown && t >= release) glow = null;
      if (kick && glow) glow.foot = true; // steel: punches will not stop it
      break;
    }
    case 'active': {
      guardPose('high');
      const S = strike.hit;
      setGlove(P, hand, S.gx, S.gy, S.gz); P.twist = S.twist; P.lean = S.lean; P.crouch = S.crouch;
      if (both) { setGlove(P, other, -S.gx, S.gy, S.gz); P.y += 30; }
      if (kick) { P.kick = side; P.kickH = move.anim === 'highkick' ? 1 : 0; }
      if (move.airborne) P.squash = 0.85;
      if (move.anim === 'hook') P['g' + hand + 'x'] -= side * 38 * easeOut(t);
      if (!o.def.stoic) { face.eyes = 'wide'; face.mouth = 'grit'; face.brow = 1; }
      glow = move.cue === 'none' ? null : { side, color: CUE_COLORS[move.cue] ?? '#ffffff', amount: 1, foot: kick };
      break;
    }
    case 'recover': {
      const S = strike ? strike.hit : { gx: side * 60, gy: -150, twist: 0, lean: 0 }, k = snap((o.f + 1) / 3);
      guardPose('none');
      if (kick) { P.kick = side * (1 - k); P.kickH = move.anim === 'highkick' ? 1 : 0; }
      setGlove(P, hand, lerp(S.gx * 0.6, side * 90, k), lerp(S.gy, -150, k), lerp(1.3, 1, k));
      P.twist = lerp(S.twist * 0.7, 0, k); P.lean = S.lean * (1 - k) + 0.04; P.crouch = 16;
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
  return { target: P, face, glow, alpha, arcade: framePose(o.state, o.f,
    ['active', 'hit', 'block', 'cover', 'parry'].includes(o.state) || (o.state === 'telegraph' && o.f >= o.dur - 3),
    `${o.state}:${move?.id ?? ''}`) };
}

/** Player screen-space targets for body/head punches, in the player's local units. */
const PUNCH_TARGET = { body: { y: -395, z: 0.8 }, head: { y: -555, z: 0.7 } };

/**
 * Target pose of the player (seen from behind).
 * @param {import('../core/player.js').Player} p
 */
export function playerTarget(p, T, time, matchPhase, hit = null) {
  const P = basePose();
  const face = { eyes: 'open', mouth: 'flat', brow: 0, look: 0 };
  P.gLx = -62; P.gLy = -300; P.gRx = 62; P.gRy = -300;
  P.y = Math.sin(time * 3.6) * 4;
  const f = p.f;
  let animId = p.state;
  switch (p.state) {
    case 'block': {
      const guard = snap(f / Math.max(1, T.block.startup));
      P.gLx = lerp(-62,-26,guard); P.gLy = lerp(-300,-350,guard); P.gRx = -P.gLx; P.gRy = P.gLy; P.crouch = 12 * guard; P.y += 8 * guard;
      break;
    }
    case 'punch': case 'super': {
      const sup = p.state === 'super';
      const L = sup ? T.super.levels[p.punch.level - 1] : null;
      const su = sup ? L.startup ?? T.super.startup : T.punch.startup, ac = sup ? T.super.active : T.punch.active;
      let hand = p.punch.hand, local = f, blow = 0;
      if (sup) {
        const sp = L.spacing ?? T.super.spacing, k = f - su;
        if (k >= 0) {
          blow = Math.min(L.hits - 1, Math.floor(k / sp));
          const since = k - blow * sp, prep = Math.min(su, Math.max(1, sp - ac));
          if (blow < L.hits - 1 && since >= sp - prep) { blow++; local = su - (sp - since); }
          else local = su + since;
        }
        hand = blow % 2 === 0 ? 'R' : 'L';
      }
      animId += `:${hand}:${blow}`;
      const side = hand === 'L' ? -1 : 1, high = p.punch.high;
      const tg = high ? PUNCH_TARGET.head : PUNCH_TARGET.body;
      const heavy = sup ? 1.2 : 1;
      const cock = local < su ? (local <= su * 0.45 ? snap(local / (su * 0.45)) : 1 - ease(clamp01((local - su * 0.45) / (su * 0.55)))) : 0;
      const release = local < su ? ease(clamp01((local - su * 0.45) / (su * 0.55))) :
        local < su + ac ? 1 : 1 - snap((local - su - ac) / Math.max(1, sup ? T.super.recovery : p.dur - su - ac));
      const reach = high ? -18 : -42;
      const windX = high ? 44 : 88;
      setGlove(P, hand, side * (62 + windX * cock + (reach - 62) * release), -300 + (high ? 22 : 52) * cock + (tg.y - 20 - (-300)) * release, lerp(1, tg.z, release) + 0.12 * cock);
      P.twist = side * (0.72 * release - 0.44 * cock) * heavy;
      P.lean = side * (0.10 * release - 0.06 * cock) * heavy;
      P.y -= (high ? 48 : 25) * release * heavy; P.y += 16 * cock;
      P.x = side * (20 * cock - 32 * release); P.crouch = high ? -5 * release : 18 * release + 12 * cock;
      const off = hand === 'L' ? 'R' : 'L';
      setGlove(P, off, -side * (62 + 20 * release), -300 - 16 * cock, 1);
      if (sup && ['marteau', 'meteore', 'phare'].includes(L.id)) {
        P.y += (L.id === 'meteore' ? -90 : 25) * cock;
        P.crouch += (L.id === 'phare' ? 46 : -22) * cock;
        setGlove(P, off, -P['g' + hand + 'x'], P['g' + hand + 'y'], P['g' + hand + 'z']);
      }
      break;
    }
    case 'dodge': {
      const e = defenseEnvelope(f, p.dur, T.dodge.invulnFrom, T.dodge.invulnTo), s = p.dodgeDir === 'L' ? -1 : 1;
      animId += ':' + p.dodgeDir; P.x = s * 215 * e; P.lean = s * 0.30 * e; P.headX = s * 24 * e; P.y += 22 * e; P.crouch = 18 * e;
      P.gLx += s * 28 * e; P.gRx += s * 28 * e;
      if (T.soapOn) { const slide=Math.sin(Math.PI * clamp01(f / Math.max(1,p.dur)*1.2)); P.x += s*95*slide; P.gLx-=40*slide; P.gRx+=40*slide; P.lean+=s*0.08*slide; }
      break;
    }
    case 'slip': {
      const s=p.dodgeDir==='L'?-1:1, u=clamp01(f/Math.max(1,p.dur)), skid=Math.sin(Math.PI*u);
      P.x=s*330*skid; P.y+=45*skid; P.lean=s*0.42*skid; P.crouch=24*skid;
      P.gLx-=115*skid; P.gRx+=115*skid; P.gLy+=65*Math.sin(f*0.8)*skid; P.gRy+=65*Math.cos(f*0.8)*skid;
      break;
    }
    case 'duck': {
      const e = defenseEnvelope(f, p.dur, T.duck.invulnFrom, T.duck.invulnTo);
      P.y += 160 * e; P.crouch = 38 * e; P.squash = 1 - 0.08 * e;
      P.gLx = lerp(-62,-40,e); P.gLy = lerp(-300,-320,e); P.gRx = -P.gLx; P.gRy = P.gLy;
      break;
    }
    case 'hit': {
      const w = 1 - snap((f / Math.max(1,p.dur) - 0.44) / 0.56);
      const dir = hit?.dir ?? 1; animId += ':' + (hit?.serial ?? 0);
      if (hit?.kind === 'body') { P.crouch = 54*w; P.squash = 1 - 0.14*w; P.y += 35*w; P.headY = 18*w; P.gLy += 85*w; P.gRy += 85*w; }
      else { P.lean = dir*0.15*w; P.x = dir*42*w; P.headX = dir*35*w; P.headRot = dir*0.3*w; P.y += (hit?.kind === 'jaw' ? -28 : 22)*w; P.gLx -= 55*w; P.gRx += 55*w; P.gLy += 45*w; P.gRy += 45*w; }
      break;
    }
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
  if (p.winded && p.state === 'idle') {
    P.gLy += 50; P.gRy += 50; P.lean += Math.sin(time * 3) * 0.05; P.y += 10;
  }
  if (matchPhase === 'count' && !['down','ko'].includes(p.state)) { P.x=-255; P.gLy=P.gRy=-240; }
  if (matchPhase === 'roundBreak') { P.gLy = -240; P.gRy = -240; }
  if (p.lock > 0 && !['down','ko','victory'].includes(p.state)) {
    const hand = p.lockHand, side = hand === 'L' ? -1 : 1, k = clamp01(p.lock / 40);
    P['g'+hand+'x'] += side*110*k; P['g'+hand+'y'] += 150*k; P.lean += side*0.08*k;
  }
  return { target: P, face, arcade: framePose(p.state, f,
    ['punch','super','dodge','duck','block','hit','recoil'].includes(p.state), animId) };
}
