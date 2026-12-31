import { Rng } from './rng.js';
import { Player } from './player.js';
import { Opponent } from './opponent-ai.js';
import { resolveAttackOnPlayer, resolvePunchOnOpponent, isWeakSpot } from './hit-resolve.js';

/**
 * One fight: clock, damage, meter, knockdowns, rounds, decision and statistics.
 * Call step(input) 60 times per second; read drainEvents() for sound and visuals.
 * Phases: intro, fight, count, roundBreak, over.
 */
export class Match {
  /**
   * @param {{tuning:object, opponent:object, difficulty:object, seed?:number}} cfg
   */
  constructor({ tuning, opponent, difficulty, seed = 1, superLevel = 1, element = 'feu' }) {
    // the hard levels give him more health (difficulty.oppHealth)
    if (difficulty.oppHealth && difficulty.oppHealth !== 1) opponent = { ...opponent, health: Math.round(opponent.health * difficulty.oppHealth) };
    this.t = tuning; this.diff = difficulty; this.def = opponent;
    this.rng = new Rng(seed);
    this.gagRng = new Rng(seed + 7919); // its own stream: incidents never change the opponent's choices
    this.koRng = new Rng(seed + 104729); // whether a knockdown is the last one
    this.elemRng = new Rng(seed + 1299709); // the lightning's shocks
    this.soapRng = new Rng(seed + 15485863); // the soap ring: whether he falls
    this.gag = null; this.gagAt = -1; this.roundFrames = 0;
    this.player = new Player(tuning); this.player.rhythmMode = true;
    this.player.superLevel = superLevel;
    this.player.element = element;
    this.opp = new Opponent(opponent, this.rng, difficulty);
    this.round = 1;
    this.timeLeft = tuning.match.roundSeconds * 60;
    this.phase = 'intro'; this.pf = 0;
    this.freeze = 0; this.slow = 0;
    this.events = [];
    this.roundKD = { player: 0, opp: 0 };
    this.down = null; this.result = null; this.frame = 0;
    this.pendingSeconds = 0; this.comboClock = 0;
    this.stats = {
      thrown: 0, landed: 0, blocked: 0, counters: 0, supers: 0, dodges: 0, perfectDodges: 0,
      taken: 0, guarded: 0, ripostes: 0, combo: 0, maxCombo: 0, kdInflicted: 0, kdSuffered: 0, damageDealt: 0, frames: 0,
    };
    this.events.push({ type: 'intro', round: 1 });
    this.planGag();
  }

  /** Picks whether and when this round has a wacky incident. */
  planGag() {
    const G = this.t.gags, r = this.gagRng;
    const yes = r.next() < G.chance;
    const at = r.int(G.minFrame, G.maxFrame);
    this.gagAt = yes ? at : -1; this.roundFrames = 0;
  }

  /** Fires the round's incident when both boxers are neutral. */
  maybeGag() {
    const p = this.player, o = this.opp;
    if (this.gagAt < 0 || this.roundFrames < this.gagAt) return false;
    if (!(o.state === 'guard' || o.state === 'idle') || !(p.state === 'idle' || p.state === 'block')) return false;
    const pool = this.t.gags.list.map(g => ({ ...g, w: 1 }));
    if (this.def.gag) pool.push({ ...this.def.gag, w: 3 });
    const g = this.gagRng.weighted(pool);
    this.gagAt = -1;
    this.events.push({ type: 'gag', id: g.id, kind: g.kind, frames: g.frames, text: g.text });
    if (g.kind === 'opp') o.setState('stunned', g.frames);
    else if (g.kind === 'player') { p.setState('hit', g.frames); o.setState('guard', g.frames); }
    else { this.phase = 'gag'; this.pf = 0; this.gag = g; p.resetState(); o.setState('guard', 30); }
    return true;
  }

  /** @returns {object} the player's element (tuning.elements), fire when unknown */
  element() {
    const E = this.t.elements ?? [];
    return E.find((e) => e.id === this.player.element) ?? E[0] ?? { id: 'feu', mult: this.t.fire.mult };
  }

  /** @returns {object[]} events since the last call */
  drainEvents() { const e = this.events; this.events = []; return e; }

  /** @returns {number} speed the main loop should run logic at (slow motion) */
  get timeScale() { return this.slow > 0 ? this.t.slowmo.scale : 1; }

  /** Web display clock. Charge each step at its own speed, including transitions into slow motion. */
  advance(seconds, inp, onStep) {
    this.pendingSeconds += seconds;
    let steps = 0;
    while (true) {
      const interval = 1 / (this.t.fps * this.timeScale);
      // One nanosecond absorbs rounding at exact refresh boundaries.
      if (this.pendingSeconds + 1e-9 < interval) return steps;
      this.pendingSeconds = Math.max(0, this.pendingSeconds - interval);
      this.step(steps === 0 ? inp : { down: inp.down, up: inp.up });
      steps++;
      onStep(this.drainEvents());
    }
  }

  /** Advances one logic frame. */
  step(inp = {}) {
    this.frame++;
    if (this.phase === 'fight') this.player.readInput(inp, this.freeze > 0);
    if (this.freeze > 0) { this.freeze--; return; }
    if (this.slow > 0) this.slow--;
    this.pf++;
    switch (this.phase) {
      case 'intro':
        if (this.pf >= this.t.match.introFrames) { this.phase = 'fight'; this.pf = 0; this.events.push({ type: 'bell', start: true }); }
        break;
      case 'fight': this.fightStep(); break;
      case 'count': this.countStep(inp); break;
      case 'gag':
        if (this.pf >= this.gag.frames) { this.phase = 'fight'; this.gag = null; this.events.push({ type: 'gagEnd' }); }
        break;
      case 'roundBreak':
        if (this.pf >= this.t.match.breakFrames) this.startRound(this.round + 1);
        break;
    }
  }

  fightStep() {
    const p = this.player, o = this.opp, ev = this.events;
    this.stats.frames++;
    if (this.comboClock > 0 && --this.comboClock === 0) this.stats.combo = 0;
    if (--this.timeLeft <= 0) { this.endRound(); return; }
    this.roundFrames++;
    if (this.maybeGag() && this.phase !== 'fight') return;
    const n0 = ev.length;
    const punch = p.tick(ev);
    // The activation counts the first blow. Count later blows only if actually thrown.
    if (punch?.blow > 0) this.stats.thrown++;
    p.pace(ev);
    for (let i = n0; i < ev.length; i++) {
      if (ev[i].type === 'punch' || ev[i].type === 'super') this.stats.thrown++;
      if (ev[i].type === 'super') this.stats.supers++;
    }
    o.memory.guardFrames = p.state === 'block' ? o.memory.guardFrames + 1 : 0;
    if ((p.state === 'dodge' || p.state === 'slip') && p.f === 0) {
      o.memory['dodge' + p.dodgeDir]++;
      o.memory.lastDodges.push(p.dodgeDir); if (o.memory.lastDodges.length > 6) o.memory.lastDodges.shift();
    }
    if (p.state === 'duck' && p.f === 0) o.memory.duck++;
    if (punch) this.resolvePunch(punch);
    if (this.phase !== 'fight') return;
    const attack = o.tick(ev);
    // A chain after a forced hit must leave time for a buffered defense to become active.
    if (o.state === 'telegraph' && o.f === 0 && p.state === 'hit') {
      const { dodge, duck, block } = this.t;
      o.dur = Math.max(o.dur, p.dur - p.f + Math.max(dodge.invulnFrom, duck.invulnFrom, block.startup));
    }
    if (attack) this.resolveAttack(attack);
  }

  resolvePunch(pu) {
    const T = this.t, p = this.player, o = this.opp, s = this.stats, ev = this.events;
    const lvl = pu.super ? T.super.levels[pu.level - 1] : null;
    const v = o.vulnerability();
    if (lvl?.guardBreak && v.guard !== 'immune') { v.guard = 'none'; v.parry = false; } // a charged Coup de grâce goes through the guard
    if (!pu.super) { o.memory.lastZones.push(pu.high ? 'high' : 'low'); if (o.memory.lastZones.length > 6) o.memory.lastZones.shift(); }
    if (v.parry) {
      // thrown into a parry stance: turned aside, and the answer comes at once
      p.setState('recoil', T.punch.blockedRecoil);
      if (!['duck', 'dodge'].includes(p.buffer?.type)) p.buffer = null;
      s.combo = 0; p.riposte = 0;
      o.parried(ev);
      this.freeze = T.hitstop.counter;
      return;
    }
    const r = resolvePunchOnOpponent(pu, v);
    if (r.result === 'whiff') { s.combo = 0; p.riposte = 0; ev.push({ type: 'whiff' }); return; }
    if (r.result === 'blocked') {
      p.setState('recoil', T.punch.blockedRecoil);
      if (!['duck', 'dodge'].includes(p.buffer?.type)) p.buffer = null;
      s.blocked++; s.combo = 0; p.riposte = 0;
      o.onPunched('blocked', ev);
      ev.push({ type: 'blocked', by: 'opp', hand: pu.hand, high: pu.high, super: pu.super });
      this.freeze = T.hitstop.blocked;
      return;
    }
    const counter = r.result === 'counter';
    const zone = pu.high ? this.def.weakness.head : this.def.weakness.body;
    const base = pu.super ? T.super.damage * lvl.mult / lvl.hits : pu.high ? T.punch.dmgHead : T.punch.dmgBody;
    const riposte = !pu.super && p.riposte > 0;
    const fire = !pu.super && p.onFire;
    const el = fire ? this.element() : null;
    if (riposte) p.riposte = 0;
    const counterMult = counter ? (o.move?.counterMult ?? T.counter.mult) : 1;
    const armorMult = v.armor && !pu.super ? T.armor.chipMult : 1; // an armoured wind-up only takes a scratch
    const ws = this.def.weakSpot;
    const weak = ws ? isWeakSpot(ws, pu, o, counter, v) : false;
    const dmg = base * (pu.tired ? T.stamina.tiredMult : 1) * r.mult * counterMult * (weak ? 1 : armorMult) * (riposte ? T.counter.riposteMult : 1) * (fire ? el.mult : 1) * zone * (weak ? T.weakSpot.mult : 1) * this.diff.playerDamage;
    o.health -= dmg; p.landed = true;
    if (!pu.super && !pu.tired) p.addMeter(counter ? T.meter.onCounter : T.meter.onHit);
    if (weak) p.addMeter(T.weakSpot.meter);
    s.landed++; s.damageDealt += dmg; this.comboClock = T.counter.comboGap; s.combo++; s.maxCombo = Math.max(s.maxCombo, s.combo);
    if (counter) s.counters++;
    if (riposte) s.ripostes++;
    ev.push({ type: 'hit', by: 'player', dmg, counter, riposte, armor: !!v.armor && !pu.super, super: pu.super, level: pu.level, blow: pu.blow, high: pu.high, hand: pu.hand, combo: s.combo, weak, fire });
    this.freeze = pu.super ? Math.min(T.hitstop.super, (pu.blow ?? 0) < lvl.hits - 1 ? 4 : 8) : counter || weak ? T.hitstop.counter : T.hitstop.hit;
    if (o.health <= 0) { o.health = 0; this.knockdown('opp', { super: !!pu.super, counter, finish: lvl?.finish ?? (pu.super ? 'spin' : el?.finish ?? '') }); return; }
    if (weak) {
      // the third exploit floors him at once; he gets up with no more health than he had
      const ratio = o.health / this.def.health;
      if (o.exploitWeakSpot(ws, T.weakSpot, ev)) { this.knockdown('opp'); this.down.restore = Math.min(this.down.restore, ratio); }
      return;
    }
    if (v.armor) { if (pu.super) o.armorBreak(ev); return; } // only a Coup de grâce stops him
    // A tired jab still scores, but cannot pin the AI in hit-stun. Reward precise ripostes.
    if (pu.tired && !riposte) return;
    o.onPunched(counter ? 'counter' : 'hit', ev);
    if (el?.frost) { o.frost = el.frost; ev.push({ type: 'frost' }); } // ice: he slows down
    if (el?.shock && this.elemRng.next() < el.shock) { // lightning: sometimes it jolts him
      o.queue = []; o.setState('stunned', el.shockFrames); ev.push({ type: 'shock' });
    }
    // some supers leave him dazed after their last blow
    if (lvl?.stun && pu.blow === lvl.hits - 1 && this.phase === 'fight' && o.state !== 'down') o.setState('stunned', lvl.stun);
  }

  resolveAttack(m) {
    const T = this.t, p = this.player, o = this.opp, s = this.stats, ev = this.events;
    const defense = p.defense();
    const r = resolveAttackOnPlayer(m, defense);
    const dmg = m.damage * this.diff.oppDamage;
    // dodged too soon: some moves follow you; on the hard levels every move does (difficulty.dodgeWindow)
    const dw = Math.min(m.dodgeWindow || Infinity, this.diff.dodgeWindow || Infinity);
    const from = defense === 'duck' ? T.duck.invulnFrom : T.dodge.invulnFrom;
    if (r.result === 'avoided' && dw < Infinity && (defense !== 'duck' || this.diff.dodgeWindow) && p.f - from > dw) {
      r.result = 'hit'; r.mult = 1; ev.push({ type: 'early' }); // dodged too soon: he followed
    }
    // A previous opening cannot be carried across another incoming attack.
    p.riposte = 0;
    s.combo = 0;
    if (r.result === 'avoided') {
      const perfect = p.state !== 'slip' && p.f - from <= T.dodge.perfectWithin;
      // Preserve authored multi-hit strings: only the last blow grants the fast punish.
      o.cleanEvade = perfect && !m.chain;
      if (o.cleanEvade) p.riposte = T.counter.riposteFrames;
      if (m.whiffOpen) { o.recoverFrames = m.whiffOpen; o.crashed = true; ev.push({ type: 'crash', say: m.whiffSay }); }
      p.addMeter(perfect ? T.meter.onPerfectDodge : T.meter.onDodge);
      if (perfect) { o.recoverFrames += T.counter.perfectDodgeOpening; s.perfectDodges++; }
      // Leave enough time for a legal counter from the actual defensive animation.
      // An authored next strike still takes precedence; a perfect evade also suppresses
      // an unscripted hard-mode follow-up.
      if (!m.chain) {
        const toPunch = Math.max(0, p.attackCancelFrame() - p.f);
        const guaranteed = Math.max(0, toPunch + T.punch.startup + (this.diff.punishWindow ?? 13) - m.active);
        o.recoverFrames = Math.max(o.recoverFrames, guaranteed);
      }
      if (T.soapOn) {
        // the soap ring: his whiff slides him past you, sometimes onto his backside
        const fall = this.soapRng.next() < T.soap.oppFall;
        o.recoverFrames += T.soap.oppSlide + (fall ? T.soap.oppFallFrames : 0);
        ev.push({ type: fall ? 'oppSlip' : 'oppSlide', dir: m.hand });
      }
      s.dodges++;
      ev.push({ type: 'dodge', kind: defense, perfect, move: m.id });
      return;
    }
    if (r.result === 'blocked') {
      p.health -= dmg * T.block.damageMult;
      o.recoverFrames = Math.round(o.recoverFrames * 0.5);
      s.guarded++;
      ev.push({ type: 'blocked', by: 'player', move: m.id });
      this.freeze = T.hitstop.blocked;
      if (p.health <= 0) { p.health = 0; this.knockdown('player'); }
      return;
    }
    const mult = r.mult * (p.committed ? 1.25 : 1);
    p.health -= dmg * mult;
    p.addMeter(-T.meter.lossOnHit);
    // a charging super with armor (tuning.super.levels[].armor) takes the blow and keeps going
    const armored = p.state === 'super' && T.super.levels[p.punch.level - 1].armor;
    if (armored) ev.push({ type: 'armor' });
    else { p.setState('hit', T.hitstun); p.buffer = null; }
    if (m.chill) { p.chill = m.chill; ev.push({ type: 'chill' }); } // frozen gloves: slower punches for a while
    if (m.drain && p.meter > 0) { p.addMeter(-m.drain); ev.push({ type: 'drain' }); } // steals the super meter
    if (m.lockArm) { // the final boss's arm lock: the arm on that side goes dead for a while
      p.lock = m.lockArm; p.lockHand = m.hand === 'L' ? 'R' : 'L';
      ev.push({ type: 'armLock', hand: p.lockHand, frames: m.lockArm });
    }
    o.recoverFrames = m.recoveryOnHit ?? Math.round(m.recovery * 0.5);
    s.taken++; s.combo = 0;
    ev.push({ type: 'hit', by: 'opp', dmg: dmg * mult, move: m.id, hand: m.hand });
    this.freeze = T.hitstop.playerHit;
    if (p.health <= 0) { p.health = 0; this.knockdown('player'); }
  }

  /** @param {{super?:boolean, counter?:boolean}} cause the blow that floored him */
  knockdown(who, cause = {}) {
    const T = this.t, ev = this.events;
    this.phase = 'count'; this.pf = 0; this.stats.combo = 0; this.comboClock = 0; this.player.riposte = 0;
    this.freeze = T.hitstop.knockdown; this.slow = T.slowmo.knockdownFrames;
    this.roundKD[who]++;
    const tko = this.roundKD[who] >= T.match.tkoKnockdowns;
    if (who === 'opp') {
      this.opp.knockDown(); this.stats.kdInflicted++;
      const n = this.opp.knockdowns, g = this.def.getup;
      const K = T.oneCountKO;
      const chance = K.base + (cause.super ? K.super : 0) + (cause.counter ? K.counter : 0) + K.perKnockdown * (n - 1);
      // this time he stays down for the ten (never on the hard levels' first knockdowns)
      // champions resist (def.tough): less likely to stay down, and one more safe knockdown on the hard levels
      const tough = this.def.tough ?? 0, safe = (this.diff.safeDowns ?? 0) + (this.diff.safeDowns ? tough : 0);
      const out = !tko && n > safe && this.koRng.next() < chance * (this.diff.koMult ?? 1) * Math.max(0, 1 - 0.35 * tough);
      const at = n <= g.counts.length && !out ? g.counts[n - 1] - this.diff.getupBonus : 99;
      // a finish (a super's, or a lit punch's element) plays before he lies still
      const spin = !!cause.finish;
      this.down = { who, count: 0, getupAt: tko ? 99 : at, restore: g.restore[Math.min(n, g.restore.length) - 1], tko, healed: 0, spin, finish: spin ? cause.finish : '', fall: T.match.fallFrames + (spin ? T.match.spinFrames : 0) };
      this.player.setState('idle'); this.player.buffer = null;
      this.player.resetPace();
    } else {
      this.player.knockdowns++; this.stats.kdSuffered++;
      this.player.setState('down'); this.player.buffer = null;
      const n = this.player.knockdowns;
      this.down = { who, count: 0, gauge: 0, need: T.getup.baseNeed + T.getup.needPerKnockdown * (n - 1), tko, spin: false, finish: '', fall: T.match.fallFrames };
      this.opp.queue = []; this.opp.setState('guard', 9999);
    }
    ev.push({ type: 'knockdown', who, tko, spin: this.down.spin, finish: this.down.finish });
  }

  countStep(inp) {
    const T = this.t, d = this.down, ev = this.events;
    this.opp.f++; this.player.f++; // the fighter on the floor keeps animating
    if (d.tko && this.pf >= d.fall + 60) {
      this.finish(d.who === 'opp' ? 'player' : 'opp', 'KO technique');
      return;
    }
    if (this.pf > d.fall && (this.pf - d.fall) % 60 === 0) {
      d.count++;
      ev.push({ type: 'count', n: d.count, who: d.who });
    }
    if (d.who === 'player' && !d.tko) {
      if (inp.punchL || inp.punchR || inp.super) d.gauge += T.getup.mashPerPress;
      d.gauge = Math.max(0, d.gauge - T.getup.decayPerFrame);
      if (d.gauge >= d.need && this.pf > d.fall) {
        const r = T.getup.restore[Math.min(this.player.knockdowns, T.getup.restore.length) - 1];
        this.player.health = T.player.health * r;
        this.player.resetState();
        this.opp.setState('guard', 50);
        this.phase = 'fight'; this.down = null;
        ev.push({ type: 'getup', who: 'player' });
        return;
      }
    }
    if (d.who === 'opp' && !d.tko && (inp.punchL || inp.punchR || inp.super)) {
      // catch your breath: mashing while he is down heals a little
      const room = Math.min(T.recover.maxPerDown - d.healed, T.player.health - this.player.health);
      const h = Math.min(T.recover.perPress, room);
      if (h > 0) {
        this.player.health += h; d.healed += h;
        ev.push({ type: 'recover', amount: h, total: d.healed });
      }
    }
    if (d.who === 'opp' && d.count >= d.getupAt) {
      this.opp.getUp(d.restore);
      this.phase = 'fight'; this.down = null;
      ev.push({ type: 'getup', who: 'opp' });
      return;
    }
    if (d.count >= 10) this.finish(d.who === 'opp' ? 'player' : 'opp', 'KO');
  }

  endRound() {
    const T = this.t, ev = this.events;
    ev.push({ type: 'bell', start: false });
    if (this.round >= T.match.rounds) { this.decide(); return; }
    this.phase = 'roundBreak'; this.pf = 0;
    this.player.health = Math.min(T.player.health, this.player.health + T.player.health * T.match.betweenRoundHeal);
    this.opp.health = Math.min(this.def.health, this.opp.health + this.def.health * T.match.betweenRoundHeal);
    ev.push({ type: 'roundEnd', round: this.round });
  }

  startRound(n) {
    this.stats.combo = 0; this.comboClock = 0;
    this.round = n; this.timeLeft = this.t.match.roundSeconds * 60;
    this.roundKD = { player: 0, opp: 0 };
    this.player.resetState();
    this.opp.resetForRound();
    this.phase = 'intro'; this.pf = 0;
    this.gag = null; this.planGag();
    this.events.push({ type: 'intro', round: n });
  }

  /** Points decision at the end of the last round. */
  decide() {
    const s = this.stats;
    const mine = s.landed + 2 * s.counters + 10 * s.kdInflicted;
    const theirs = 2 * s.taken + s.guarded * 0.5 + 10 * s.kdSuffered;
    this.score = { player: Math.round(mine), opp: Math.round(theirs) };
    this.finish(mine >= theirs ? 'player' : 'opp', 'Décision');
  }

  finish(winner, method) {
    this.phase = 'over'; this.pf = 0;
    this.result = { winner, method, round: this.round, seconds: Math.round(this.stats.frames / 60) };
    if (winner === 'player') { this.opp.setState('ko'); this.player.setState('victory'); }
    else { this.opp.setState('victory'); if (this.player.state !== 'down') this.player.setState('ko'); }
    this.events.push({ type: 'matchEnd', ...this.result });
  }
}
