import { Player } from './player.js';

/**
 * Online duel between two friends: two Players face each other, no AI and no randomness, so two
 * machines fed the same inputs stay in step frame for frame (lockstep netcode, see godot/net).
 * Indices 0 and 1 are the two boxers; every event carries who (the boxer it is about).
 * Phases: intro, fight, count, roundBreak, over.
 */
export class Duel {
  /**
   * @param {{tuning:object, supers?:number[]}} cfg supers: the super punch each boxer equipped
   */
  constructor({ tuning, supers = [1, 1] }) {
    const D = tuning.duel;
    // the duel's own timing: a readable wind-up on every punch
    this.t = { ...tuning, punch: { ...tuning.punch, startup: D.startup, recovery: D.recovery } };
    this.p = [new Player(this.t), new Player(this.t)];
    this.p.forEach((pl, i) => { pl.superLevel = supers[i] ?? 1; pl.blocks = 0; });
    this.round = 1;
    this.timeLeft = D.roundSeconds * 60;
    this.phase = 'intro'; this.pf = 0;
    this.freeze = 0; this.frame = 0;
    this.events = [{ type: 'intro', round: 1 }];
    this.roundKD = [0, 0];
    this.down = null; this.result = null;
    this.stats = [0, 1].map(() => ({ thrown: 0, landed: 0, counters: 0, blocked: 0, dodges: 0, kd: 0 }));
  }

  /** @returns {object[]} events since the last call */
  drainEvents() { const e = this.events; this.events = []; return e; }

  /** Advances one logic frame with both boxers' inputs. */
  step(inA = {}, inB = {}) {
    const ins = [inA, inB];
    this.frame++;
    if (this.phase === 'fight') this.p.forEach((pl, i) => pl.readInput(ins[i], this.freeze > 0));
    if (this.freeze > 0) { this.freeze--; return; }
    this.pf++;
    const T = this.t;
    switch (this.phase) {
      case 'intro':
        if (this.pf >= T.match.introFrames) { this.phase = 'fight'; this.pf = 0; this.events.push({ type: 'bell', start: true }); }
        break;
      case 'fight': this.fightStep(); break;
      case 'count': this.countStep(ins); break;
      case 'roundBreak':
        if (this.pf >= T.match.breakFrames) this.startRound(this.round + 1);
        break;
    }
  }

  fightStep() {
    const ev = this.events;
    if (--this.timeLeft <= 0) { this.endRound(); return; }
    // both boxers move on the same frame; their blows land in order 0 then 1
    const hits = this.p.map((pl, i) => {
      const n0 = ev.length;
      const imp = pl.tick(ev);
      // The activation counts the first blow. Count later blows only if actually thrown.
      if (imp?.blow > 0) this.stats[i].thrown++;
      for (let k = n0; k < ev.length; k++) {
        ev[k].who = i;
        if (ev[k].type === 'punch' || ev[k].type === 'super') this.stats[i].thrown++;
      }
      return imp;
    });
    for (let i = 0; i < 2; i++) if (hits[i] && this.phase === 'fight') this.resolve(i, hits[i]);
  }

  /** Boxer a's blow pu reaches boxer d. */
  resolve(a, pu) {
    const T = this.t, D = T.duel, A = this.p[a], d = 1 - a, B = this.p[d], ev = this.events;
    const lvl = pu.super ? T.super.levels[pu.level - 1] : null;
    let def = B.defense();
    if (def === 'block' && lvl?.guardBreak) def = null; // a super goes through the guard
    const avoided = def === 'dodgeL' || def === 'dodgeR' || (def === 'duck' && pu.high);
    if (avoided) {
      const perfect = def !== 'duck' && B.f - T.dodge.invulnFrom <= T.dodge.perfectWithin;
      if (perfect) B.riposte = T.counter.riposteFrames;
      B.addMeter(perfect ? T.meter.onPerfectDodge : T.meter.onDodge);
      this.stats[d].dodges++;
      ev.push({ type: 'dodge', who: d, by: a, kind: def, perfect });
      return;
    }
    if (def === 'block') {
      const base = pu.high ? T.punch.dmgHead : T.punch.dmgBody;
      B.health -= base * D.damageMult * T.block.damageMult;
      A.setState('recoil', T.punch.blockedRecoil); A.buffer = null;
      B.blocks++; this.stats[d].blocked++;
      ev.push({ type: 'blocked', who: d, by: a, high: pu.high, hand: pu.hand });
      this.freeze = T.hitstop.blocked;
      if (B.blocks >= D.guardCrush) {
        // the guard gives way after a few punches in a row
        B.blocks = 0; B.setState('hit', D.crushStun); B.buffer = null;
        ev.push({ type: 'guardCrush', who: d, by: a });
      }
      if (B.health <= 0) { B.health = 0; this.knockdown(d); }
      return;
    }
    const counter = B.committed && !pu.super;
    const riposte = !pu.super && A.riposte > 0;
    const fire = !pu.super && A.onFire;
    let mult = 1;
    if (counter) mult *= D.counterMult;
    if (riposte) { mult *= T.counter.riposteMult; A.riposte = 0; }
    if (def === 'duck') mult *= D.duckBodyMult;
    if (fire) mult *= T.fire.mult;
    const base = pu.super ? T.super.damage * lvl.mult / lvl.hits : pu.high ? T.punch.dmgHead : T.punch.dmgBody;
    const dmg = base * D.damageMult * mult;
    B.health -= dmg; B.blocks = 0;
    B.setState('hit', lvl?.stun && pu.blow === lvl.hits - 1 ? lvl.stun : T.hitstun); B.buffer = null;
    B.addMeter(-T.meter.lossOnHit);
    if (!pu.super) A.addMeter(counter ? T.meter.onCounter : T.meter.onHit);
    A.landed = true;
    this.stats[a].landed++; if (counter) this.stats[a].counters++;
    ev.push({ type: 'hit', who: d, by: a, dmg, counter, riposte, fire, super: pu.super, level: pu.level, blow: pu.blow, high: pu.high, hand: pu.hand });
    this.freeze = pu.super ? T.hitstop.super : counter ? T.hitstop.counter : T.hitstop.hit;
    if (B.health <= 0) { B.health = 0; this.knockdown(d); }
  }

  knockdown(who) {
    const T = this.t, ev = this.events, B = this.p[who];
    this.phase = 'count'; this.pf = 0;
    this.freeze = T.hitstop.knockdown;
    this.roundKD[who]++;
    this.stats[1 - who].kd++;
    const tko = this.roundKD[who] >= T.match.tkoKnockdowns;
    B.knockdowns++;
    B.setState('down'); B.buffer = null;
    const other = this.p[1 - who];
    other.setState('idle'); other.buffer = null;
    this.down = { who, count: 0, gauge: 0, need: T.getup.baseNeed + T.getup.needPerKnockdown * (B.knockdowns - 1), tko, healed: 0 };
    ev.push({ type: 'knockdown', who, tko });
  }

  countStep(ins) {
    const T = this.t, d = this.down, ev = this.events;
    const B = this.p[d.who], W = this.p[1 - d.who];
    B.f++; W.f++;
    if (d.tko && this.pf >= T.match.fallFrames + 60) { this.finish(1 - d.who, 'KO technique'); return; }
    if (this.pf > T.match.fallFrames && (this.pf - T.match.fallFrames) % 60 === 0) {
      d.count++;
      ev.push({ type: 'count', n: d.count, who: d.who });
    }
    const mash = (inp) => !!(inp.punchL || inp.punchR || inp.super);
    if (!d.tko) {
      // the boxer on the floor mashes to get up...
      if (mash(ins[d.who])) d.gauge += T.getup.mashPerPress;
      d.gauge = Math.max(0, d.gauge - T.getup.decayPerFrame);
      // ...while the other one mashes to win back a little health
      if (mash(ins[1 - d.who])) {
        const h = Math.min(T.recover.perPress, T.recover.maxPerDown - d.healed, T.player.health - W.health);
        if (h > 0) { W.health += h; d.healed += h; ev.push({ type: 'recover', who: 1 - d.who, amount: h, total: d.healed }); }
      }
      if (d.gauge >= d.need && this.pf > T.match.fallFrames) {
        const r = T.getup.restore[Math.min(B.knockdowns, T.getup.restore.length) - 1];
        B.health = T.player.health * r;
        B.resetState(); W.resetState();
        this.phase = 'fight'; this.down = null;
        ev.push({ type: 'getup', who: d.who });
        return;
      }
    }
    if (d.count >= 10) this.finish(1 - d.who, 'KO');
  }

  endRound() {
    const T = this.t, ev = this.events;
    ev.push({ type: 'bell', start: false });
    if (this.round >= T.match.rounds) { this.decide(); return; }
    this.phase = 'roundBreak'; this.pf = 0;
    for (const pl of this.p) pl.health = Math.min(T.player.health, pl.health + T.player.health * T.match.betweenRoundHeal);
    ev.push({ type: 'roundEnd', round: this.round });
  }

  startRound(n) {
    this.round = n; this.timeLeft = this.t.duel.roundSeconds * 60;
    this.roundKD = [0, 0];
    for (const pl of this.p) { pl.resetState(); pl.blocks = 0; }
    this.phase = 'intro'; this.pf = 0;
    this.events.push({ type: 'intro', round: n });
  }

  /** Points decision after the last round: blows landed, counters and knockdowns. */
  decide() {
    this.score = this.stats.map((s) => Math.round(s.landed + 2 * s.counters + 10 * s.kd));
    const w = this.score[0] === this.score[1] ? (this.p[0].health >= this.p[1].health ? 0 : 1) : this.score[0] > this.score[1] ? 0 : 1;
    this.finish(w, 'Décision');
  }

  finish(winner, method) {
    this.phase = 'over'; this.pf = 0;
    this.result = { winner, method, round: this.round };
    this.p[winner].setState('victory');
    if (this.p[1 - winner].state !== 'down') this.p[1 - winner].setState('ko');
    this.events.push({ type: 'matchEnd', ...this.result });
  }

  /** A short fingerprint of the state, compared between the two machines to catch a desync. */
  hash() {
    let h = this.frame;
    for (const pl of this.p) h = (h * 31 + Math.round(pl.health * 100) + pl.f * 7 + Math.floor(pl.meter * 3)) % 1000000007;
    return h;
  }
}
