/** Original sound effects synthesised with Web Audio (no recorded assets). */
export class Sfx {
  constructor() { this.ctx = null; this.master = null; this.crowd = null; }

  /** Must be called from a user gesture. */
  unlock() {
    if (this.ctx) { if (this.ctx.state === 'suspended') this.ctx.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    this.ctx = new AC();
    this.master = this.ctx.createGain(); this.master.gain.value = 0.7; this.master.connect(this.ctx.destination);
    const len = this.ctx.sampleRate * 2, buf = this.ctx.createBuffer(1, len, this.ctx.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    this.noise = buf;
    // crowd bed
    const src = this.ctx.createBufferSource(); src.buffer = buf; src.loop = true;
    const f = this.ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 700; f.Q.value = 0.6;
    this.crowd = this.ctx.createGain(); this.crowd.gain.value = 0.04;
    src.connect(f).connect(this.crowd).connect(this.master); src.start();
  }

  setCrowd(excite) { if (this.crowd) this.crowd.gain.setTargetAtTime(0.03 + excite * 0.12, this.ctx.currentTime, 0.2); }

  tone(freq, dur, type = 'sine', vol = 0.3, slide = 0, delay = 0) {
    if (!this.ctx) return;
    const t = this.ctx.currentTime + delay, o = this.ctx.createOscillator(), g = this.ctx.createGain();
    o.type = type; o.frequency.setValueAtTime(freq, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(20, freq * slide), t + dur);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    o.connect(g).connect(this.master); o.start(t); o.stop(t + dur + 0.02);
  }

  burst(dur, freq, q, vol, type = 'lowpass') {
    if (!this.ctx) return;
    const t = this.ctx.currentTime, s = this.ctx.createBufferSource(), f = this.ctx.createBiquadFilter(), g = this.ctx.createGain();
    s.buffer = this.noise; s.playbackRate.value = 0.8 + Math.random() * 0.4;
    f.type = type; f.frequency.value = freq; f.Q.value = q;
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    s.connect(f).connect(g).connect(this.master); s.start(t); s.stop(t + dur + 0.02);
  }

  punch(power) { this.burst(0.12 + power * 0.1, 900 + power * 600, 0.8, 0.5 + power * 0.4); this.tone(110 + power * 30, 0.15 + power * 0.15, 'sine', 0.5 + power * 0.3, 0.4); }
  whoosh() { this.burst(0.12, 2200, 1.4, 0.12, 'bandpass'); }
  block() { this.tone(520, 0.06, 'square', 0.08); this.burst(0.08, 600, 1, 0.3); }
  bell(n = 1) { for (let i = 0; i < n; i++) { this.tone(880, 1.2, 'sine', 0.25, 0, i * 0.28); this.tone(1320, 0.9, 'sine', 0.12, 0, i * 0.28); this.tone(2210, 0.5, 'sine', 0.06, 0, i * 0.28); } }
  /** Attack announcement sounds, one family per boxer. @param {number} dur wind-up in seconds */
  cue(kind, dur = 0.5) {
    if (kind === 'tick') this.tone(1500, 0.05, 'square', 0.07);
    else if (kind === 'breath') { this.burst(Math.min(dur, 0.7), 900, 0.6, 0.35, 'bandpass'); this.tone(4200, 0.12, 'sine', 0.025); }
    else if (kind === 'whirr') { for (let i = 0; i < 3; i++) setTimeout(() => this.burst(0.06, 1400 + i * 300, 2, 0.3, 'bandpass'), i * 70); }
    else if (kind === 'stamp') { this.tone(110, 0.12, 'square', 0.25, 0.5); this.burst(0.05, 2500, 1, 0.3, 'highpass'); }
    else if (kind === 'wind') { this.burst(Math.min(dur, 0.9), 600, 0.5, 0.3, 'lowpass'); this.tone(500, Math.min(dur, 0.9), 'sine', 0.03, 2); }
    else if (kind === 'heel') { this.burst(0.04, 3500, 2, 0.5, 'highpass'); this.burst(0.04, 3000, 2, 0.4, 'highpass'); this.tone(2200, 0.03, 'square', 0.05); }
    else if (kind === 'zap') { this.tone(1800, 0.08, 'sawtooth', 0.06, 0.3); this.burst(0.06, 4000, 1, 0.15, 'highpass'); }
    else if (kind === 'charge') this.tone(140, dur, 'sawtooth', 0.07, 8);
    else if (kind === 'glass') { this.tone(2600, 0.25, 'sine', 0.08); this.tone(3900, 0.18, 'sine', 0.04); }
    else if (kind === 'stomp') { this.tone(60, 0.2, 'sine', 0.6, 0.6); this.burst(0.15, 200, 0.7, 0.5); }
    else if (kind === 'blade') { this.burst(0.12, 5000, 3, 0.25, 'bandpass'); this.tone(3000, 0.12, 'triangle', 0.05, 1.3); }
    else if (kind === 'tock') { this.tone(700, 0.07, 'square', 0.09); this.tone(1050, 0.07, 'square', 0.05, 0, 0.07); }
    else if (kind === 'blink') {
      // a crackle as she vanishes, then a sharp zap when she reappears (the real signal)
      this.burst(0.08, 5000, 1, 0.12, 'highpass');
      const back = Math.max(0, dur * 0.6 * 1000);
      setTimeout(() => { this.tone(2400, 0.1, 'sawtooth', 0.09, 0.4); this.burst(0.07, 4500, 1.5, 0.3, 'bandpass'); }, back);
    }
    else if (kind === 'clank') { this.tone(420, 0.25, 'square', 0.08, 0.9); this.tone(630, 0.3, 'triangle', 0.08); this.burst(0.1, 3000, 4, 0.3, 'bandpass'); }
    else if (kind === 'hush') { this.burst(Math.min(dur, 0.5), 2500, 0.8, 0.18, 'highpass'); }
    else if (kind === 'gong') { this.tone(196, 0.9, 'sine', 0.18, 0.98); this.tone(293, 0.6, 'triangle', 0.06); }
    else if (kind === 'fermata') this.tone(330, 0.7, 'triangle', 0.12, 1.5);
  }
  counter() { this.tone(1200, 0.25, 'triangle', 0.2, 2); }
  count() { this.tone(240, 0.18, 'square', 0.1); }
  down() { this.tone(70, 0.6, 'sine', 0.7, 0.5); this.burst(0.5, 300, 0.5, 0.6); }
  cheer() { this.burst(1.2, 900, 0.4, 0.25, 'bandpass'); }
  menu() { this.tone(660, 0.06, 'square', 0.06); }

  onEvents(events, m) {
    if (!this.ctx) return;
    for (const e of events) {
      switch (e.type) {
        case 'punch': case 'move': this.whoosh(); break;
        case 'super': this.tone(200, 0.3, 'sawtooth', 0.1, 3); break;
        case 'hit':
          this.punch(e.by === 'opp' ? Math.min(1, e.dmg / 15) : e.super ? 1 : e.counter ? 0.8 : 0.3);
          if (e.counter) this.counter();
          break;
        case 'blocked': this.block(); break;
        case 'telegraph': {
          if (e.feint && m.def.feintsSilent) break; // only her real attacks make the heel click
          const mv = m.def.moves[e.move]; this.cue(mv?.sound ?? 'tick', m.opp.dur / 60); break;
        }
        case 'healBroken': case 'crash': this.cheer(); this.tone(300, 0.3, 'square', 0.08, 0.4); break;
        case 'bell': this.bell(e.start ? 1 : 3); break;
        case 'parried': this.tone(1400, 0.15, 'triangle', 0.15, 0.6); this.block(); break;
        case 'parryStance': this.tone(880, 0.4, 'sine', 0.06, 1.2); break;
        case 'armorBroken': this.tone(900, 0.4, 'square', 0.1, 0.3); this.burst(0.4, 4000, 1, 0.4, 'highpass'); this.cheer(); break;
        case 'drain': this.tone(900, 0.4, 'sawtooth', 0.08, 0.25); break;
        case 'lightsOut': this.tone(120, 0.5, 'sine', 0.3, 0.5); this.burst(0.3, 300, 0.6, 0.3); break;
        case 'lightsOn': this.tone(400, 0.2, 'sine', 0.1, 1.5); break;
        case 'knockdown': this.down(); this.cheer(); break;
        case 'count': this.count(); break;
        case 'getup': case 'matchEnd': this.cheer(); break;
      }
    }
  }
}
