/**
 * The player's fighter: a frame-based state machine with an input buffer.
 * States: idle, block, punch, super, dodge, duck, recoil (punch blocked), hit, down, ko, victory,
 * slip (the soap ring: a dodge that skidded out of control).
 */
export class Player {
  /** @param {object} tuning see data/tuning.js */
  constructor(tuning) {
    this.t = tuning; this.rhythmMode = false;
    this.health = tuning.player.health;
    this.meter = 0;
    /** The super punch equipped (1-based index in tuning.super.levels). */
    this.superLevel = 1;
    /** The element of the lit arrow (tuning.elements): feu, glace or foudre. */
    this.element = 'feu';
    this.knockdowns = 0;
    /** The soap ring: dodges the same way in a row, their side, frames since the last one. */
    this.soapRun = 0; this.soapDir = ''; this.soapGap = 0;
    this.resetState();
  }

  /** Refill between rounds and during the count. */
  resetPace() {
    this.stamina = this.t.stamina.max;
    this.winded = false; this.rest = 0; this.lastHigh = null;
  }

  resetState() {
    this.resetPace();
    this.state = 'idle'; this.f = 0; this.dur = 0;
    this.buffer = null; this.bufAge = 0;
    this.punch = null; this.landed = false;
    this.dodgeDir = 'L'; this.riposte = 0; this.chill = 0;
    this.blockHeld = false; this.upHeld = false;
    /** A paralysed arm (the final boss's arm lock): frames left and which hand. */
    this.lock = 0; this.lockHand = 'L';
  }

  setState(s, dur = 0) { this.state = s; this.f = 0; this.dur = dur; }

  /** @returns {number} full super charges available */
  get charges() { return Math.floor(this.meter / this.t.meter.perCharge); }

  /** @returns {boolean} the arrow is full: gloves on fire, punches hit harder */
  get onFire() { return this.meter >= this.t.meter.perCharge * this.t.meter.charges; }

  addMeter(n) { this.meter = Math.max(0, Math.min(this.t.meter.perCharge * this.t.meter.charges, this.meter + n)); }

  /**
   * Records this frame's input. Pressed actions go to the buffer (defense takes priority).
   * @param {{left?,right?,down?,up?,duck?,punchL?,punchR?,super?}} inp
   * @param {boolean} frozen during hit-stop the buffer does not age
   */
  readInput(inp, frozen = false) {
    this.blockHeld = !!inp.down; this.upHeld = !!inp.up;
    let a = null;
    if (inp.punchL) a = { type: 'punch', hand: 'L' };
    if (inp.punchR) a = { type: 'punch', hand: 'R' };
    if (a && this.lock > 0 && a.hand === this.lockHand) {
      // the paralysed arm does not answer; hammering its button shakes it free sooner
      this.lock = Math.max(1, this.lock - this.t.lock.shake); a = null;
    }
    if (inp.super && this.charges >= 1) a = { type: 'super', hand: 'R' };
    if (inp.duck) a = { type: 'duck' };
    if (inp.left) a = { type: 'dodge', dir: 'L' };
    if (inp.right) a = { type: 'dodge', dir: 'R' };
    // A follow-up punch cannot steal a queued escape during hit-stop or recovery.
    if (['duck', 'dodge'].includes(this.buffer?.type) && ['punch', 'super'].includes(a?.type)) a = null;
    if (a) {
      if (a.type === 'punch' || a.type === 'super') a.high = this.upHeld;
      this.buffer = a; this.bufAge = 0;
    } else if (this.buffer && !frozen && ++this.bufAge > this.t.bufferFrames) this.buffer = null;
  }

  /** Called by solo matches once per active step, after accepting an action. */
  pace(events) {
    const S = this.t.stamina;
    if (this.state === 'punch' && this.f === 0) {
      const cost = S.punch + (this.lastHigh === this.punch.high ? S.repeat : 0);
      this.lastHigh = this.punch.high;
      this.rest = S.delay;
      if (!this.winded && this.stamina < cost) {
        this.winded = true;
        events.push({ type: 'winded' });
      }
      this.punch.tired = this.winded;
      this.stamina = Math.max(0, this.stamina - cost);
    } else if (this.rest > 0) this.rest--;
    else {
      this.lastHigh = null;
      this.stamina = Math.min(S.max, this.stamina + S.regen);
      if (this.stamina >= S.recoverAt) this.winded = false;
    }
  }

  /** Earliest attack cancel after a confirmed evade; soap still lengthens the slide. */
  attackCancelFrame() {
    const T = this.t;
    if (this.state === 'dodge') return (this.rhythmMode && this.riposte > 0 ? Math.min(T.dodge.punchCancelFrom, T.counter.quickDodge) : T.dodge.punchCancelFrom) + (T.soapOn ? T.soap.slide : 0);
    if (this.state === 'duck') return this.rhythmMode && this.riposte > 0 ? Math.min(T.duck.invulnTo, T.counter.quickDuck) : T.duck.invulnTo;
    return this.state === 'slip' ? this.dur : 0;
  }

  /** @returns {boolean} whether the buffered action can start now */
  canStart(a) {
    const T = this.t, s = this.state, f = this.f;
    const attack = a.type === 'punch' || a.type === 'super';
    if (a.type === 'super' && this.charges < 1) return false;
    if (s === 'idle' || s === 'block') return true;
    if (s === 'punch') {
      const rec = T.punch.startup + T.punch.active;
      if (f < rec) return false;
      if (!attack) return true; // a dodge always cancels the recovery, landed or not
      return this.landed && f >= rec + T.punch.chainFrom;
    }
    if (s === 'dodge') return f >= (attack ? this.attackCancelFrame() : T.dodge.chainFrom + (T.soapOn ? T.soap.slide : 0));
    if (s === 'duck') return f >= (attack ? this.attackCancelFrame() : T.duck.chainFrom);
    if (s === 'recoil') return !attack && f >= T.punch.recoilDodgeFrom;
    return false;
  }

  start(a, events) {
    const T = this.t;
    if (a.type === 'punch') {
      this.setState('punch', T.punch.startup + T.punch.active + T.punch.recovery + (this.chill > 0 ? T.punch.chillRecovery : 0));
      this.punch = { hand: a.hand, high: a.high, super: false }; this.landed = false;
      events.push({ type: 'punch', hand: a.hand, high: a.high });
    } else if (a.type === 'super') {
      const level = Math.max(1, Math.min(this.superLevel, T.super.levels.length));
      const L = T.super.levels[level - 1];
      this.meter -= T.meter.perCharge; if (this.rhythmMode) this.riposte = 0;
      this.setState('super', (L.startup ?? T.super.startup) + (L.hits - 1) * (L.spacing ?? T.super.spacing) + T.super.active + T.super.recovery);
      this.punch = { hand: 'R', high: a.high, super: true, level }; this.landed = false;
      events.push({ type: 'super', high: a.high, level, id: L.id, name: L.name });
    } else if (a.type === 'dodge') {
      if (this.rhythmMode) this.riposte = 0;
      this.setState('dodge', T.dodge.total + (T.soapOn ? T.soap.slide : 0)); this.dodgeDir = a.dir;
      events.push({ type: 'move', kind: 'dodge' + a.dir });
      if (T.soapOn) this.soapDodge(a.dir, events);
    } else if (a.type === 'duck') {
      if (this.rhythmMode) this.riposte = 0;
      this.setState('duck', T.duck.total);
      events.push({ type: 'move', kind: 'duck' });
    }
  }

  /**
   * The soap ring: the same dodge again and again builds up speed. The second one in a row warns
   * ("ÇA GLISSE !"), the third skids: the attack is still avoided, but you flail for a while.
   */
  soapDodge(dir, events) {
    const S = this.t.soap;
    this.soapRun = dir === this.soapDir && this.soapGap <= S.window ? this.soapRun + 1 : 1;
    this.soapDir = dir; this.soapGap = 0;
    if (this.soapRun >= S.slipAt) {
      this.setState('slip', S.slipFrames); this.soapRun = 0;
      events.push({ type: 'slip', dir });
    } else events.push({ type: 'slide', dir, warn: this.soapRun === S.warnAt });
  }

  toIdle() { this.setState(this.blockHeld ? 'block' : 'idle'); }

  /**
   * Advances one frame.
   * @returns {object|null} the punch that reaches its impact frame this frame, if any
   */
  tick(events) {
    const T = this.t;
    this.f++;
    if (this.riposte > 0) this.riposte--;
    if (this.chill > 0) this.chill--;
    if (this.lock > 0) this.lock--;
    if (T.soapOn && this.state !== 'dodge' && this.state !== 'slip') this.soapGap++;
    let impact = null;
    switch (this.state) {
      case 'punch': if (this.f === T.punch.startup) impact = this.punch; if (this.f >= this.dur) this.toIdle(); break;
      case 'super': {
        // each blow of the storm alternates hands
        const L = T.super.levels[this.punch.level - 1], sp = L.spacing ?? T.super.spacing;
        const k = this.f - (L.startup ?? T.super.startup), hits = L.hits;
        if (k >= 0 && k % sp === 0 && k / sp < hits) {
          const i = k / sp;
          impact = { ...this.punch, hand: i % 2 ? 'L' : 'R', blow: i };
        }
        if (this.f >= this.dur) this.toIdle();
        break;
      }
      case 'dodge': case 'duck': case 'hit': case 'recoil': case 'slip': if (this.f >= this.dur) this.toIdle(); break;
      case 'block': if (!this.blockHeld) this.toIdle(); break;
      case 'idle': if (this.blockHeld) this.setState('block'); break;
    }
    if (this.buffer && this.canStart(this.buffer)) { this.start(this.buffer, events); this.buffer = null; }
    return impact;
  }

  /** @returns {string|null} the defense active this frame */
  defense() {
    const T = this.t;
    if ((this.state === 'dodge' || this.state === 'slip') && this.f >= T.dodge.invulnFrom && this.f <= T.dodge.invulnTo) return 'dodge' + this.dodgeDir;
    if (this.state === 'duck' && this.f >= T.duck.invulnFrom && this.f <= T.duck.invulnTo) return 'duck';
    if (this.state === 'block' && this.f >= T.block.startup) return 'block';
    return null;
  }

  /** @returns {boolean} true when caught mid-attack (takes extra damage) */
  get committed() { return this.state === 'punch' || this.state === 'super' || this.state === 'recoil'; }
}
