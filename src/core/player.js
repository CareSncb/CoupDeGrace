/**
 * The player's fighter: a frame-based state machine with an input buffer.
 * States: idle, block, punch, super, dodge, duck, recoil (punch blocked), hit, down, ko, victory.
 */
export class Player {
  /** @param {object} tuning see data/tuning.js */
  constructor(tuning) {
    this.t = tuning;
    this.health = tuning.player.health;
    this.stamina = tuning.stamina.max;
    this.meter = 0;
    this.knockdowns = 0;
    this.resetState();
  }

  /** Clears the action state, keeps health, stamina and meter. */
  resetState() {
    this.state = 'idle'; this.f = 0; this.dur = 0;
    this.buffer = null; this.bufAge = 0;
    this.punch = null; this.landed = false;
    this.dodgeDir = 'L'; this.winded = 0; this.restFrames = 0; this.riposte = 0; this.chill = 0;
    this.blockHeld = false; this.upHeld = false;
  }

  setState(s, dur = 0) { this.state = s; this.f = 0; this.dur = dur; }

  /** @returns {number} full super charges available */
  get charges() { return Math.floor(this.meter / this.t.meter.perCharge); }

  /** @returns {boolean} the arrow is full: gloves on fire, punches hit harder */
  get onFire() { return this.meter >= this.t.meter.perCharge * this.t.meter.charges; }

  addMeter(n) { this.meter = Math.max(0, Math.min(this.t.meter.perCharge * this.t.meter.charges, this.meter + n)); }

  spendStamina(n, events) {
    this.stamina = Math.max(0, this.stamina - n);
    if (this.stamina === 0 && this.winded === 0) {
      this.winded = this.t.stamina.windedFrames;
      events.push({ type: 'winded' });
    }
  }

  /**
   * Records this frame's input. Pressed actions go to the buffer (the latest wins).
   * @param {{left?,right?,down?,up?,duck?,punchL?,punchR?,super?}} inp
   * @param {boolean} frozen during hit-stop the buffer does not age
   */
  readInput(inp, frozen = false) {
    this.blockHeld = !!inp.down; this.upHeld = !!inp.up;
    let a = null;
    if (inp.punchL) a = { type: 'punch', hand: 'L' };
    if (inp.punchR) a = { type: 'punch', hand: 'R' };
    if (inp.super) a = { type: 'super', hand: 'R' };
    if (inp.duck) a = { type: 'duck' };
    if (inp.left) a = { type: 'dodge', dir: 'L' };
    if (inp.right) a = { type: 'dodge', dir: 'R' };
    if (a) {
      if (a.type === 'punch' || a.type === 'super') a.high = this.upHeld;
      this.buffer = a; this.bufAge = 0;
    } else if (this.buffer && !frozen && ++this.bufAge > this.t.bufferFrames) this.buffer = null;
  }

  /** @returns {boolean} whether the buffered action can start now */
  canStart(a) {
    const T = this.t, s = this.state, f = this.f;
    const attack = a.type === 'punch' || a.type === 'super';
    if (attack && this.winded > 0) return false;
    if (a.type === 'super' && this.charges < 1) return false;
    if (s === 'idle' || s === 'block') return true;
    if (s === 'punch') {
      const rec = T.punch.startup + T.punch.active;
      if (f < rec || !this.landed) return false;
      return !attack || f >= rec + T.punch.chainFrom;
    }
    if (s === 'dodge') return attack && f >= T.dodge.punchCancelFrom;
    if (s === 'duck') return attack && f >= T.duck.invulnTo;
    return false;
  }

  start(a, events) {
    const T = this.t;
    if (a.type === 'punch') {
      this.setState('punch', T.punch.startup + T.punch.active + T.punch.recovery + (this.chill > 0 ? T.punch.chillRecovery : 0));
      this.punch = { hand: a.hand, high: a.high, super: false }; this.landed = false;
      events.push({ type: 'punch', hand: a.hand, high: a.high });
    } else if (a.type === 'super') {
      const level = Math.min(this.charges, T.super.levels.length);
      this.meter -= level * T.meter.perCharge;
      const hits = T.super.levels[level - 1].hits;
      this.setState('super', T.super.startup + (hits - 1) * T.super.spacing + T.super.active + T.super.recovery);
      this.punch = { hand: 'R', high: a.high, super: true, level }; this.landed = false;
      events.push({ type: 'super', high: a.high, level, name: T.super.levels[level - 1].name });
    } else if (a.type === 'dodge') {
      this.setState('dodge', T.dodge.total); this.dodgeDir = a.dir;
      events.push({ type: 'move', kind: 'dodge' + a.dir });
    } else if (a.type === 'duck') {
      this.setState('duck', T.duck.total);
      events.push({ type: 'move', kind: 'duck' });
    }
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
    if (this.winded > 0 && --this.winded === 0) this.stamina = Math.max(this.stamina, T.stamina.windedRefill);
    const resting = !['punch', 'super', 'recoil'].includes(this.state);
    this.restFrames = resting ? this.restFrames + 1 : 0;
    if (this.restFrames > T.stamina.regenDelay && this.winded === 0) {
      this.stamina = Math.min(T.stamina.max, this.stamina + T.stamina.regenPerFrame);
    }
    let impact = null;
    switch (this.state) {
      case 'punch': if (this.f === T.punch.startup) impact = this.punch; if (this.f >= this.dur) this.toIdle(); break;
      case 'super': {
        // each blow of the storm alternates hands
        const k = this.f - T.super.startup, hits = T.super.levels[this.punch.level - 1].hits;
        if (k >= 0 && k % T.super.spacing === 0 && k / T.super.spacing < hits) {
          const i = k / T.super.spacing;
          impact = { ...this.punch, hand: i % 2 ? 'L' : 'R', blow: i };
        }
        if (this.f >= this.dur) this.toIdle();
        break;
      }
      case 'dodge': case 'duck': case 'hit': case 'recoil': if (this.f >= this.dur) this.toIdle(); break;
      case 'block': if (!this.blockHeld) this.toIdle(); break;
      case 'idle': if (this.blockHeld) this.setState('block'); break;
    }
    if (this.buffer && this.canStart(this.buffer)) { this.start(this.buffer, events); this.buffer = null; }
    return impact;
  }

  /** @returns {string|null} the defense active this frame */
  defense() {
    const T = this.t;
    if (this.state === 'dodge' && this.f >= T.dodge.invulnFrom && this.f <= T.dodge.invulnTo) return 'dodge' + this.dodgeDir;
    if (this.state === 'duck' && this.f >= T.duck.invulnFrom && this.f <= T.duck.invulnTo) return 'duck';
    if (this.state === 'block' && this.f >= T.block.startup) return 'block';
    return null;
  }

  /** @returns {boolean} true when caught mid-attack (takes extra damage) */
  get committed() { return this.state === 'punch' || this.state === 'super' || this.state === 'recoil'; }
}
