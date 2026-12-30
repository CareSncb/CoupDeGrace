import { Rng } from './rng.js';

/**
 * Data-driven opponent. Its behaviour comes entirely from its definition (data/opponents/*.js):
 * phases chosen by health and knockdowns, weighted patterns of steps (wait, move, feint, taunt),
 * reactions to being hit or blocked. The engine never names a specific boxer.
 *
 * States: guard, telegraph, active, recover, feint, taunt, parry, hit, stunned, block, cover, down, getup, ko, victory.
 */
export class Opponent {
  /**
   * @param {object} def opponent definition
   * @param {import('./rng.js').Rng} rng
   * @param {object} diff difficulty multipliers
   */
  constructor(def, rng, diff) {
    this.def = def; this.rng = rng; this.diff = diff;
    this.health = def.health; this.knockdowns = 0;
    this.weakHits = 0; // weak-spot exploits since his last weak-spot knockdown
    this.crashed = false; // in the opening after a missed charge
    this.clock = 0; this.phase = 0;
    /** Player habits, for adaptive opponents (phase 5). */
    this.memory = { dodgeL: 0, dodgeR: 0, duck: 0, block: 0, lastZones: [], lastDodges: [], guardFrames: 0 };
    this.guardSeed = rng.s; this.healing = 0;
    /** Patterns since the last special one, and the moves thrown this fight (see next()). */
    this.sinceSpecial = 0; this.thrown = new Set();
    /** Frozen by ice punches (frames left: he moves slower), and angry (difficulty rageAt). */
    this.frost = 0; this.raged = false;
    /** Follow-up attacks thrown since the last pattern step (difficulty.followUp). */
    this.followUps = 0;
    this.resetForRound();
  }

  resetForRound() {
    this.queue = []; this.move = null; this.hitsInRow = 0;
    this.pendingRiposte = false; this.recoverFrames = 0; this.say = null;
    this.patternCursor = 0; this.sinceSpecial = 0; this.cleanEvade = false;
    this.dark = 0; this.darkTotal = 0; this.parryOpen = 0;
    this.setState('guard', 40);
  }

  setState(s, dur = 0) { this.state = s; this.f = 0; this.dur = dur; }

  get speed() { return this.def.phases[this.phase].speed * this.diff.oppSpeed * (this.raged ? this.diff.rageSpeed : 1); }

  get minTell() { return (this.def.readFrames ?? 15) + (this.diff.tellOffset ?? 0); }

  /** Scales a duration by the current speed. */
  frames(n) { return Math.max(2, Math.round(n / this.speed)); }

  /** @returns {'high'|'low'|'all'|'none'} the zone covered while guarding */
  guardZone() {
    const g = this.def.guard;
    if (g.mode === 'alternate') return Math.floor(this.clock / g.period) % 2 ? g.second : g.first;
    if (g.mode === 'random') {
      // Rendering may query any period without advancing the combat RNG.
      const idx = Math.floor(this.clock / g.period);
      return new Rng(this.guardSeed + 65537 + idx).next() < 0.5 ? g.first : g.second;
    }
    if (g.mode === 'adaptive') {
      // covers the zone the player aimed at most in their last three punches
      const z = this.memory.lastZones.slice(-3);
      if (!z.length) return g.first;
      const high = z.filter((x) => x === 'high').length;
      return high * 2 >= z.length ? 'high' : 'low';
    }
    return g.mode;
  }

  /** What a player punch meets this frame. */
  vulnerability() {
    switch (this.state) {
      case 'guard': return { guard: this.guardZone() };
      case 'telegraph': case 'feint': {
        if (this.move.airborne) return { guard: 'immune' }; // in the air: out of reach
        if (this.vanished) return { guard: 'immune' }; // vanished: nothing to hit
        if (this.move.armored) return { guard: 'none', armor: true }; // takes the blow and keeps coming
        const w = this.move.counterWindow ?? 0;
        return this.f < this.dur * w ? { guard: 'none', counter: true } : { guard: 'all' };
      }
      case 'active': case 'block': case 'cover': return { guard: 'all' };
      case 'recover': return { guard: 'none', open: true };
      case 'taunt': return { guard: 'none', open: true, taunt: true };
      case 'parry': return { guard: 'all', parry: true };
      // once the combo limit is reached he covers: no endless juggling
      case 'hit': return { guard: this.hitsInRow >= this.def.react.maxCombo ? 'all' : 'none' };
      case 'stunned': return { guard: 'none', stunned: true };
      default: return { guard: 'immune' };
    }
  }

  updatePhase() {
    const ratio = this.health / this.def.health;
    let p = 0;
    this.def.phases.forEach((ph, i) => {
      const w = ph.when || {};
      if ((w.healthBelow !== undefined && ratio < w.healthBelow) || (w.knockdownsAtLeast !== undefined && this.knockdowns >= w.knockdownsAtLeast)) p = i;
    });
    this.phase = p;
  }

  /** @returns {boolean} whether a pattern's `if` condition holds now */
  condition(c) {
    if (!c) return true;
    const last = this.memory.lastZones[this.memory.lastZones.length - 1];
    if (c.playerGuarding !== undefined && this.memory.guardFrames < c.playerGuarding) return false;
    if (c.lastPunch !== undefined && last !== c.lastPunch) return false;
    return true;
  }

  /** @returns {boolean} true while a vanishing move hides its first part of the wind-up */
  get vanished() {
    return this.state === 'telegraph' && !!this.move?.vanish && this.f < this.dur * this.move.vanish;
  }

  /** @returns {string[]} the ids of the moves his current phase uses (no chained second halves) */
  phaseMoves() {
    const ids = [];
    for (const p of this.def.phases[this.phase].patterns) for (const s of p.steps) if (s.move && !ids.includes(s.move)) ids.push(s.move);
    return ids;
  }

  /**
   * The hard levels read habits (difficulty.punish): when the player's last three dodges went the
   * same way and this move can be dodged that way, he may swap it for one of his moves that cannot.
   * @returns {object|null} the move to throw instead
   */
  punishHabit(m) {
    const P = this.diff.punish ?? 0, d = this.memory.lastDodges.slice(-3);
    if (!P || !m || d.length < 3 || d[0] !== d[1] || d[1] !== d[2] || !m.avoid.includes('dodge' + d[0])) return null;
    if (this.rng.next() >= P) return null;
    const ok = this.phaseMoves().map((id) => this.def.moves[id]).filter((x) => x && !x.avoid.includes('dodge' + d[0]) && x.avoid.length);
    if (!ok.length) return null;
    this.memory.lastDodges = []; // he only reads it once: change and he must read you again
    return ok[this.rng.int(0, ok.length - 1)];
  }

  /**
   * After an attack, the hard levels may throw one more straight away (difficulty.followUp): a
   * combination in another direction, with a shorter wind-up.
   * @returns {boolean} whether one was thrown
   */
  followUp(events) {
    const F = this.diff.followUp ?? 0;
    if (!F || this.cleanEvade || this.followUps >= 1 || this.queue.length || this.rng.next() >= F) return false;
    const ids = this.phaseMoves().filter((id) => id !== this.move.id && !this.def.moves[id].chain);
    if (!ids.length) return false;
    this.followUps++;
    const m = this.def.moves[ids[this.rng.int(0, ids.length - 1)]];
    this.startMove(m.id, events);
    this.state = 'telegraph'; this.dur = Math.max(this.minTell, Math.round(this.dur * 0.7));
    events.push({ type: 'combo' });
    return true;
  }

  /** States that ice slows down. */
  static SLOWED = ['guard', 'telegraph', 'active', 'recover', 'feint', 'block', 'cover', 'taunt'];

  /** @returns {boolean} whether a move is special: unblockable, armored, red-cued or a combination */
  static isSpecialMove(m) {
    return !m.blockable || !!m.armored || m.cue === 'red' || !!m.chain;
  }

  /** @returns {boolean} whether a pattern holds a special move or a trick */
  isSpecial(p) {
    return p.steps.some((s) => (s.move && Opponent.isSpecialMove(this.def.moves[s.move]))
      || !!s.predict || !!s.mirror || !!s.dark || !!s.parry);
  }

  /**
   * Runs the next pattern step. Every diff.specialEvery patterns at most, the pick is a special
   * one, preferring a special the player has not seen yet this fight.
   */
  next(events) {
    const previousPhase = this.phase;
    this.updatePhase();
    if (this.diff.learnable && previousPhase !== this.phase) {
      this.patternCursor = 0; this.sinceSpecial = 0; this.queue = [];
    }
    if (!this.raged && this.diff.rageAt && this.health < this.def.health * this.diff.rageAt) {
      this.raged = true; events.push({ type: 'rage' });
    }
    if (this.queue.length === 0) {
      const patterns = this.def.phases[this.phase].patterns;
      // In rehearsal difficulties, walk the authored patterns in order, wrapping around.
      // Conditional patterns remain conditional; special injection remains a hard-mode mechanic.
      if (this.diff.learnable) {
        let pick = null;
        for (let n = 0; n < patterns.length; n++) {
          const i = (this.patternCursor + n) % patterns.length;
          if (this.condition(patterns[i].if)) { pick = patterns[i]; this.patternCursor = (i + 1) % patterns.length; break; }
        }
        this.queue = (pick ?? patterns[0]).steps.slice();
      } else {
        const usable = patterns.filter((p) => this.condition(p.if));
        let pool = usable;
        if (this.sinceSpecial >= (this.diff.specialEvery ?? 3) - 1) {
          const special = usable.filter((p) => this.isSpecial(p));
          const fresh = special.filter((p) => p.steps.some((s) => s.move && !this.thrown.has(s.move)));
          if (fresh.length) pool = fresh; else if (special.length) pool = special;
        }
        const pick = this.rng.weighted(pool);
        this.sinceSpecial = this.isSpecial(pick) ? 0 : this.sinceSpecial + 1;
        this.queue = pick.steps.slice();
      }
    }
    const step = this.queue.shift();
    this.say = null; this.healing = 0; this.followUps = 0;
    if (step.wait !== undefined) {
      const j = this.diff.learnable ? 0 : (this.def.phases[this.phase].jitter ?? 0);
      this.setState('guard', this.frames(step.wait + (j ? this.rng.int(-j, j) : 0)));
    } else if (step.move) {
      let fm = this.def.moves[step.move], mid = step.move;
      const alt = this.punishHabit(fm);
      if (alt) { fm = alt; mid = alt.id; this.say = this.def.lines?.predict ?? 'JE T’AI VU VENIR !'; events.push({ type: 'readYou' }); }
      if (this.diff.feint && !step.real && fm && this.rng.next() < this.diff.feint) {
        // a fake first: half a wind-up, then the real one right after
        this.queue.unshift({ move: mid, real: true });
        this.move = fm;
        this.setState('feint', this.frames(Math.round(fm.telegraph * 0.45)));
        events.push({ type: 'telegraph', move: fm.id, cue: fm.cue, feint: true });
      } else { const keep = this.say; this.startMove(mid, events); if (alt) this.say = keep; }
    } else if (step.feint) {
      this.move = this.def.moves[step.feint];
      this.setState('feint', this.frames(step.at));
      events.push({ type: 'telegraph', move: this.move.id, cue: this.move.cue, feint: true });
    } else if (step.mirror) {
      // throws back the player's last punch: high → step.mirror.high, body → step.mirror.low
      const last = this.memory.lastZones[this.memory.lastZones.length - 1] ?? 'high';
      this.startMove(last === 'high' ? step.mirror.high : step.mirror.low, events);
    } else if (step.predict) {
      // punishes the player's habit: the side they dodged to most in their last three dodges
      const d = this.memory.lastDodges.slice(-3);
      const l = d.filter((x) => x === 'L').length;
      const fav = d.length === 0 ? (this.diff.learnable || this.rng.next() < 0.5 ? 'L' : 'R') : l * 2 >= d.length ? 'L' : 'R';
      this.startMove(step.predict[fav], events);
      this.say = step.say?.[fav] ?? null;
    } else if (step.parry) {
      // parry stance: a punch thrown into it is turned aside and answered at once
      this.move = null; this.parryOpen = step.open ?? 40;
      this.setState('parry', this.frames(step.parry)); this.say = step.say ?? null;
      events.push({ type: 'parryStance' });
    } else if (step.dark) {
      // the lights go out: only the gloves stay visible
      this.dark = this.darkTotal = step.dark;
      this.setState('guard', this.frames(step.pause ?? 24)); this.say = step.say ?? null;
      events.push({ type: 'lightsOut' });
    } else if (step.taunt) {
      this.setState('taunt', step.taunt); this.say = step.say ?? null;
      this.healing = step.heal ? (this.def.health * step.heal / 100) / step.taunt : 0;
      events.push({ type: 'taunt', say: this.say, heal: !!step.heal });
    }
  }

  startMove(id, events) {
    const m = this.def.moves[id];
    if (!m) throw new Error(`Unknown move "${id}" for ${this.def.id}`);
    this.move = m; this.hitsInRow = 0; this.cleanEvade = false; this.thrown.add(id);
    this.recoverFrames = Math.round(m.recovery * this.diff.recoveryMult);
    const j = this.diff.tellJitter ?? 0; // hard levels: no two wind-ups alike
    const tell = j ? m.telegraph * (1 + (this.rng.next() * 2 - 1) * j) : m.telegraph;
    this.setState('telegraph', Math.max(this.minTell, this.frames(tell)));
    events.push({ type: 'telegraph', move: m.id, cue: m.cue });
  }

  cover(events) {
    this.queue = [];
    this.setState('cover', this.def.react.coverFrames);
    events.push({ type: 'cover' });
  }

  /**
   * Advances one frame.
   * @returns {object|null} the move reaching its impact frame this frame
   */
  tick(events) {
    if (this.frost > 0) {
      // frozen: one frame in four stands still
      this.frost--;
      if (this.frost % 4 === 1 && Opponent.SLOWED.includes(this.state)) return null;
    }
    this.f++; this.clock++;
    if (this.dark > 0 && --this.dark === 0) events.push({ type: 'lightsOn' });
    let impact = null;
    switch (this.state) {
      case 'guard': if (this.f >= this.dur) this.next(events); break;
      case 'telegraph': if (this.f >= this.dur) { this.setState('active', this.move.active); impact = this.move; } break;
      case 'active':
        if (this.f >= this.dur) {
          // a chained move (boomerang) comes straight back
          if (this.move.chain) { const keep = this.say; this.startMove(this.move.chain, events); this.say = keep; }
          else if (!this.followUp(events)) this.setState('recover', this.recoverFrames);
        }
        break;
      case 'feint': if (this.f >= this.dur) { events.push({ type: 'feint', move: this.move.id }); this.setState('guard', 14); } break;
      case 'taunt':
        if (this.healing) this.health = Math.min(this.def.health, this.health + this.healing);
        if (this.f >= this.dur) { this.hitsInRow = 0; this.healing = 0; this.setState('guard', 8); }
        break;
      case 'recover': if (this.f >= this.dur) { this.hitsInRow = 0; this.crashed = false; this.setState('guard', 8); } break;
      case 'parry': if (this.f >= this.dur) { this.say = null; this.setState('recover', this.parryOpen); events.push({ type: 'parryEnd' }); } break;
      case 'hit':
        if (this.f >= this.dur) {
          if (this.hitsInRow >= this.def.react.maxCombo) this.cover(events);
          else this.setState('guard', 10);
        }
        break;
      case 'stunned': if (this.f >= this.dur) { this.hitsInRow = 0; this.setState('guard', 10); } break;
      case 'block':
        if (this.f >= this.dur) {
          if (this.pendingRiposte) { this.pendingRiposte = false; this.queue = []; this.startMove(this.def.react.riposte, events); }
          else this.setState('guard', 6);
        }
        break;
      case 'cover': if (this.f >= this.dur) { this.hitsInRow = 0; this.startMove(this.def.react.riposte, events); } break;
      case 'getup': if (this.f >= this.dur) { this.setState('guard', 30); events.push({ type: 'ready' }); } break;
    }
    return impact;
  }

  /**
   * Reaction to a player punch.
   * @param {'blocked'|'hit'|'counter'} result
   */
  onPunched(result, events) {
    const R = this.def.react;
    if (result === 'blocked') {
      if (this.state === 'guard') {
        this.setState('block', 10);
        this.pendingRiposte = this.rng.next() < R.counterOnBlock;
      }
      return;
    }
    this.queue = []; this.say = null; this.crashed = false;
    if (this.state === 'taunt' && this.healing) {
      // interrupted while recovering strength: long opening
      this.healing = 0; this.hitsInRow = 1;
      this.setState('stunned', R.stunFrames); events.push({ type: 'healBroken' });
      return;
    }
    if (result === 'counter') {
      this.hitsInRow = 1;
      if (this.move?.stunOnCounter) { this.setState('stunned', R.stunFrames); events.push({ type: 'stunned' }); }
      else this.setState('hit', R.hitstun + 6);
      return;
    }
    this.hitsInRow++;
    if (this.state === 'stunned') {
      if (this.hitsInRow >= R.maxCombo + R.stunBonusHits) this.cover(events);
      return;
    }
    this.setState('hit', R.hitstun);
  }

  /**
   * His weak spot was hit: dazed for a long flurry, or floored on the knockdownAt-th time.
   * @returns {boolean} true when he must go down now
   */
  exploitWeakSpot(ws, W, events) {
    this.weakHits++; this.queue = []; this.say = null; this.healing = 0; this.crashed = false;
    const down = this.weakHits >= W.knockdownAt;
    events.push({ type: 'weakSpot', label: ws.label, n: this.weakHits, of: W.knockdownAt, down });
    if (down) { this.weakHits = 0; return true; }
    this.hitsInRow = 1 - W.extraHits; // dazed: more hits land before he covers up
    this.setState('stunned', W.dazeFrames);
    return false;
  }

  /** A punch met the parry stance: he turns it aside and answers at once. */
  parried(events) {
    this.queue = [];
    this.startMove(this.def.react.parryRiposte ?? this.def.react.riposte, events);
    this.say = this.def.lines?.parry ?? null;
    events.push({ type: 'parried' });
  }

  /** A Coup de grâce cracked the armour of a wind-up: long opening. */
  armorBreak(events) {
    this.queue = []; this.say = null; this.hitsInRow = 1;
    this.setState('stunned', Math.round(this.def.react.stunFrames * 1.5));
    events.push({ type: 'armorBroken' });
  }

  knockDown() { this.patternCursor = 0; this.sinceSpecial = 0; this.crashed = false; this.dark = 0; this.knockdowns++; this.queue = []; this.move = null; this.say = null; this.setState('down'); }

  getUp(healthRatio) {
    this.health = this.def.health * healthRatio; this.hitsInRow = 0;
    this.setState('getup', 50);
  }
}
