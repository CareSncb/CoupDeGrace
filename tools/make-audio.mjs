// Synthesises every sound of the game: original music (epic brass, timpani, strings, drums) and
// sound effects, written as WAV files into godot/audio/. No recorded or third-party audio.
// Deterministic: the same files on every run. Run: node tools/make-audio.mjs
import { writeFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', 'godot', 'audio');
mkdirSync(join(ROOT, 'sfx'), { recursive: true });
mkdirSync(join(ROOT, 'music'), { recursive: true });

// ------------------------------------------------------------------ basics

let seed = 12345;
const rnd = () => { seed |= 0; seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const noise = () => rnd() * 2 - 1;
const mtof = (m) => 440 * Math.pow(2, (m - 69) / 12);
const TAU = Math.PI * 2;

/** Writes a 16-bit mono WAV; loop = [startSample, endSample] adds a 'smpl' loop chunk. */
function wav(path, buf, sr, loop = null) {
  let peak = 0;
  for (const v of buf) peak = Math.max(peak, Math.abs(v));
  const g = peak > 0 ? 0.89 / peak : 1;
  const n = buf.length, data = Buffer.alloc(n * 2);
  for (let i = 0; i < n; i++) data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, buf[i] * g)) * 32767), i * 2);
  const chunks = [];
  const fmt = Buffer.alloc(24);
  fmt.write('fmt ', 0); fmt.writeUInt32LE(16, 4); fmt.writeUInt16LE(1, 8); fmt.writeUInt16LE(1, 10);
  fmt.writeUInt32LE(sr, 12); fmt.writeUInt32LE(sr * 2, 16); fmt.writeUInt16LE(2, 20); fmt.writeUInt16LE(16, 22);
  chunks.push(fmt);
  const dh = Buffer.alloc(8); dh.write('data', 0); dh.writeUInt32LE(data.length, 4);
  chunks.push(dh, data);
  if (loop) {
    const s = Buffer.alloc(8 + 36 + 24);
    s.write('smpl', 0); s.writeUInt32LE(36 + 24, 4);
    s.writeUInt32LE(Math.round(1e9 / sr), 8 + 8); s.writeUInt32LE(60, 8 + 12); s.writeUInt32LE(1, 8 + 28);
    s.writeUInt32LE(0, 8 + 36); s.writeUInt32LE(0, 8 + 40); s.writeUInt32LE(loop[0], 8 + 44); s.writeUInt32LE(loop[1] - 1, 8 + 48);
    chunks.push(s);
  }
  const body = Buffer.concat(chunks);
  const head = Buffer.alloc(12); head.write('RIFF', 0); head.writeUInt32LE(4 + body.length, 4); head.write('WAVE', 8);
  writeFileSync(path, Buffer.concat([head, body]));
}

/** RBJ biquad. type: lp | hp | bp. Call set() to change it, then tick(x). */
class Biquad {
  constructor(sr, type, f, q = 0.707) { this.sr = sr; this.type = type; this.x1 = this.x2 = this.y1 = this.y2 = 0; this.set(f, q); }
  set(f, q = this.q) {
    this.q = q; f = Math.max(10, Math.min(f, this.sr * 0.45));
    const w = TAU * f / this.sr, c = Math.cos(w), s = Math.sin(w), a = s / (2 * q);
    let b0, b1, b2;
    if (this.type === 'lp') { b0 = (1 - c) / 2; b1 = 1 - c; b2 = b0; }
    else if (this.type === 'hp') { b0 = (1 + c) / 2; b1 = -(1 + c); b2 = b0; }
    else { b0 = a; b1 = 0; b2 = -a; }
    const a0 = 1 + a;
    this.b0 = b0 / a0; this.b1 = b1 / a0; this.b2 = b2 / a0; this.a1 = -2 * c / a0; this.a2 = (1 - a) / a0;
  }
  tick(x) {
    const y = this.b0 * x + this.b1 * this.x1 + this.b2 * this.x2 - this.a1 * this.y1 - this.a2 * this.y2;
    this.x2 = this.x1; this.x1 = x; this.y2 = this.y1; this.y1 = y; return y;
  }
}

/** Freeverb-style mono reverb, mixed in place. */
function reverb(buf, sr, { room = 0.82, damp = 0.25, wet = 0.25, pre = 0.02 } = {}) {
  const k = sr / 44100, combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map((d) => ({ b: new Float32Array(Math.round(d * k)), i: 0, f: 0 }));
  const aps = [556, 441, 341, 225].map((d) => ({ b: new Float32Array(Math.round(d * k)), i: 0 }));
  const pd = new Float32Array(Math.max(1, Math.round(pre * sr))); let pi = 0;
  for (let n = 0; n < buf.length; n++) {
    const x = pd[pi]; pd[pi] = buf[n]; pi = (pi + 1) % pd.length;
    let out = 0;
    for (const c of combs) { const y = c.b[c.i]; c.f = y * (1 - damp) + c.f * damp; c.b[c.i] = x * 0.015 + c.f * room; c.i = (c.i + 1) % c.b.length; out += y; }
    for (const a of aps) { const y = a.b[a.i]; a.b[a.i] = out + y * 0.5; a.i = (a.i + 1) % a.b.length; out = y - out; }
    buf[n] += out * wet;
  }
}

const softclip = (buf, drive = 1) => { for (let i = 0; i < buf.length; i++) buf[i] = Math.tanh(buf[i] * drive) / Math.tanh(drive); };

/** Linear envelope through [time, level] points. */
function envAt(pts, t) {
  if (t <= pts[0][0]) return pts[0][1];
  for (let i = 1; i < pts.length; i++) if (t < pts[i][0]) { const [t0, v0] = pts[i - 1], [t1, v1] = pts[i]; return v0 + (v1 - v0) * (t - t0) / (t1 - t0); }
  return pts[pts.length - 1][1];
}

/** Naive band-limited-enough saw (polyBLEP). */
function saw(ph, dt) {
  let v = 2 * ph - 1;
  if (ph < dt) { const t = ph / dt; v -= t + t - t * t - 1; } else if (ph > 1 - dt) { const t = (ph - 1) / dt; v -= t * t + t + t + 1; }
  return v;
}

const buffer = (sec, sr) => new Float32Array(Math.ceil(sec * sr));

// ------------------------------------------------------------------ instruments (add into buf)

function brass(buf, sr, t0, f, dur, vel = 0.8, { bright = 1, voices = 3 } = {}) {
  const n0 = Math.floor(t0 * sr), rel = 0.14, n = Math.floor((dur + rel) * sr);
  const lp = new Biquad(sr, 'lp', f * 2, 1.1); const ph = new Float64Array(voices);
  for (let v = 0; v < voices; v++) ph[v] = rnd();
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr;
    if (i % 32 === 0) {
      const open = t < 0.06 ? t / 0.06 : Math.max(0.55, 1 - (t - 0.06) * 0.8);
      lp.set(f * (1.5 + (3 + 4 * vel) * bright * open), 1.2);
    }
    const vib = 1 + (t > 0.25 ? 0.004 * Math.sin(TAU * 5.5 * t) * Math.min(1, (t - 0.25) * 3) : 0);
    let s = 0;
    for (let v = 0; v < voices; v++) { const det = 1 + (v - (voices - 1) / 2) * 0.0035; const dt = f * det * vib / sr; ph[v] = (ph[v] + dt) % 1; s += saw(ph[v], dt); }
    const a = t < 0.03 ? t / 0.03 : t < 0.13 ? 1 - (t - 0.03) * 2 : 0.8;
    const r = t > dur ? Math.max(0, 1 - (t - dur) / rel) : 1;
    buf[n0 + i] += lp.tick(s / voices) * a * r * vel * 0.5;
  }
}

function strings(buf, sr, t0, f, dur, vel = 0.5, { attack = 0.08, cutoff = 3200, voices = 5, release = 0.25 } = {}) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + release) * sr);
  const lp = new Biquad(sr, 'lp', cutoff, 0.7); const ph = new Float64Array(voices);
  for (let v = 0; v < voices; v++) ph[v] = rnd();
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; let s = 0;
    for (let v = 0; v < voices; v++) { const det = 1 + (v - (voices - 1) / 2) * 0.004 + 0.0015 * Math.sin(TAU * (4.8 + v * 0.3) * t); const dt = f * det / sr; ph[v] = (ph[v] + dt) % 1; s += saw(ph[v], dt); }
    const a = Math.min(1, t / attack), r = t > dur ? Math.max(0, 1 - (t - dur) / release) : 1;
    buf[n0 + i] += lp.tick(s / voices) * a * r * vel * 0.35;
  }
}

function choir(buf, sr, t0, f, dur, vel = 0.4) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + 0.5) * sr);
  const fs = [new Biquad(sr, 'bp', 700, 6), new Biquad(sr, 'bp', 1150, 7), new Biquad(sr, 'bp', 2700, 9)];
  const ph = [rnd(), rnd(), rnd()];
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; let s = 0;
    for (let v = 0; v < 3; v++) { const dt = f * (1 + (v - 1) * 0.005 + 0.003 * Math.sin(TAU * 5 * t + v)) / sr; ph[v] = (ph[v] + dt) % 1; s += saw(ph[v], dt); }
    const x = fs[0].tick(s) * 1.0 + fs[1].tick(s) * 0.6 + fs[2].tick(s) * 0.25;
    const a = Math.min(1, t / 0.25), r = t > dur ? Math.max(0, 1 - (t - dur) / 0.5) : 1;
    buf[n0 + i] += x * a * r * vel * 0.8;
  }
}

function bass(buf, sr, t0, f, dur, vel = 0.7) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + 0.05) * sr);
  const lp = new Biquad(sr, 'lp', 700, 1.4); let p1 = 0, p2 = 0;
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; if (i % 32 === 0) lp.set(300 + 1500 * Math.exp(-t * 18), 1.4);
    const dt = f / sr; p1 = (p1 + dt) % 1; p2 = (p2 + dt * 0.5) % 1;
    const s = saw(p1, dt) * 0.7 + Math.sin(TAU * p2) * 0.6;
    const a = Math.min(1, t / 0.005) * (t > dur ? Math.max(0, 1 - (t - dur) / 0.05) : 1) * (0.75 + 0.25 * Math.exp(-t * 8));
    buf[n0 + i] += lp.tick(s) * a * vel * 0.6;
  }
}

function piano(buf, sr, t0, f, dur, vel = 0.5) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + 1.2) * sr);
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; let s = 0;
    for (let h = 1; h <= 6; h++) s += Math.sin(TAU * f * h * (1 + 0.0004 * h * h) * t) / h * Math.exp(-t * (1.2 + h * 0.9));
    const r = t > dur ? Math.max(0, 1 - (t - dur) / 1.2) : 1;
    buf[n0 + i] += s * Math.min(1, t / 0.003) * r * vel * 0.45;
  }
}

function glock(buf, sr, t0, f, vel = 0.3) {
  const n0 = Math.floor(t0 * sr), n = Math.floor(1.6 * sr);
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr;
    buf[n0 + i] += (Math.sin(TAU * f * t) * Math.exp(-t * 2.5) + 0.4 * Math.sin(TAU * f * 2.76 * t) * Math.exp(-t * 6) + 0.2 * Math.sin(TAU * f * 5.4 * t) * Math.exp(-t * 10)) * vel * 0.5;
  }
}

function timpani(buf, sr, t0, f, vel = 0.8, decay = 1.3) {
  const n0 = Math.floor(t0 * sr), n = Math.floor(decay * 1.6 * sr), lp = new Biquad(sr, 'lp', 400, 0.8);
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr, bend = 1 + 0.25 * Math.exp(-t * 40);
    const s = Math.sin(TAU * f * bend * t) * Math.exp(-t / decay * 2.2) + 0.5 * Math.sin(TAU * f * 1.5 * bend * t) * Math.exp(-t * 3.5)
      + 0.3 * Math.sin(TAU * f * 1.99 * t) * Math.exp(-t * 5) + lp.tick(noise()) * Math.exp(-t * 30) * 1.2;
    buf[n0 + i] += s * vel * 0.8;
  }
}

function kick(buf, sr, t0, vel = 0.9) {
  const n0 = Math.floor(t0 * sr), n = Math.floor(0.4 * sr); let ph = 0;
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr, f = 45 + 110 * Math.exp(-t * 28); ph += f / sr;
    buf[n0 + i] += (Math.sin(TAU * ph) * Math.exp(-t * 7) + (t < 0.004 ? noise() * 0.5 : 0)) * vel;
  }
}

function snare(buf, sr, t0, vel = 0.7, tail = 1) {
  const n0 = Math.floor(t0 * sr), n = Math.floor(0.35 * sr), bp = new Biquad(sr, 'bp', 1900, 0.6), hp = new Biquad(sr, 'hp', 4000, 0.7);
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr, x = noise();
    const s = bp.tick(x) * Math.exp(-t * 14 / tail) * 1.4 + hp.tick(x) * Math.exp(-t * 22 / tail) * 0.5 + Math.sin(TAU * 190 * t) * Math.exp(-t * 30) * 0.8;
    buf[n0 + i] += s * vel * 0.7;
  }
}

function hat(buf, sr, t0, vel = 0.25, open = false) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((open ? 0.3 : 0.06) * sr), hp = new Biquad(sr, 'hp', 7500, 0.8);
  for (let i = 0; i < n && n0 + i < buf.length; i++) { const t = i / sr; buf[n0 + i] += hp.tick(noise()) * Math.exp(-t * (open ? 12 : 60)) * vel; }
}

function crash(buf, sr, t0, vel = 0.6, len = 2.2) {
  const n0 = Math.floor(t0 * sr), n = Math.floor(len * sr), hp = new Biquad(sr, 'hp', 4500, 0.6), bp = new Biquad(sr, 'bp', 6200, 2);
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr, x = noise();
    buf[n0 + i] += (hp.tick(x) * 0.8 + bp.tick(x) * 0.6) * Math.exp(-t * 2.4) * Math.min(1, t / 0.002) * vel;
  }
}

// ------------------------------------------------------------------ music

const CH = {
  Dm: [62, 65, 69], Bb: [58, 62, 65], C: [60, 64, 67], A: [57, 61, 64], F: [60, 65, 69], Gm: [58, 62, 67],
  D: [62, 66, 69], Acs: [61, 64, 69], Bm: [59, 62, 66], G: [59, 62, 67], Dfs: [62, 66, 69], Em: [59, 64, 67],
};
const BASS = { Dm: 38, Bb: 34, C: 36, A: 33, F: 41, Gm: 43, D: 38, Acs: 37, Bm: 35, G: 43, Dfs: 42, Em: 40 };

/** Folds the reverb tail past the loop end back onto the loop start, then cuts there. */
function closeLoop(buf, start, end) {
  for (let i = 0; end + i < buf.length; i++) buf[start + i] += buf[end + i];
  return buf.slice(0, end);
}

function fightTheme() {
  const sr = 32000, bpm = 132, B = 60 / bpm, BAR = 4 * B;
  const introBars = 4, loopBars = 16, total = (introBars + loopBars) * BAR;
  const mus = buffer(total + 4, sr), drums = buffer(total + 4, sr);
  const A = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Dm', 'Bb', 'A'], Bs = ['F', 'C', 'Bb', 'F', 'Gm', 'C', 'A', 'A'];
  const melA = [
    [[0, 74, 1.5], [1.5, 69, 0.5], [2, 74, 1], [3, 77, 1]], [[0, 76, 1.5], [1.5, 74, 0.5], [2, 72, 1], [3, 69, 1]],
    [[0, 70, 1.5], [1.5, 74, 0.5], [2, 77, 1], [3, 82, 1]], [[0, 81, 2], [2, 79, 1], [3, 76, 1]],
    [[0, 74, 0.5], [0.5, 74, 0.5], [1, 74, 0.5], [1.5, 77, 0.5], [2, 81, 2]], [[0, 79, 1], [1, 77, 1], [2, 76, 1], [3, 77, 1]],
    [[0, 74, 1.5], [1.5, 77, 0.5], [2, 82, 1], [3, 81, 1]], [[0, 81, 1], [1, 76, 1], [2, 73, 1], [3, 69, 1]],
  ];
  const melB = [
    [[0, 77, 3], [3, 81, 1]], [[0, 79, 2], [2, 76, 1], [3, 72, 1]], [[0, 74, 1.5], [1.5, 77, 0.5], [2, 82, 2]], [[0, 81, 3], [3, 77, 1]],
    [[0, 79, 1.5], [1.5, 81, 0.5], [2, 82, 1], [3, 86, 1]], [[0, 84, 2], [2, 76, 1], [3, 79, 1]], [[0, 81, 1], [1, 85, 1], [2, 88, 2]], [[0, 81, 4]],
  ];
  // intro: a timpani roll swelling under brass stabs, a rising line, a held dominant, snare roll
  for (let k = 0; k < 3 * 16; k++) { const t = k * B / 4; timpani(mus, sr, t, mtof(k % 2 ? 45 : 38), 0.15 + 0.5 * k / 48, 0.5); }
  for (const [bar, beat, len] of [[0, 0, 1], [1, 0, 0.5], [1, 1.5, 0.5], [1, 2.5, 1.5]])
    for (const n of [50, 53, 57, 62, 65]) brass(mus, sr, (bar * 4 + beat) * B, mtof(n), len * B, 0.9, { bright: 1.2 });
  [[0, 69], [1, 70], [2, 72], [3, 74]].forEach(([b, n]) => { brass(mus, sr, (8 + b) * B, mtof(n), B * 0.95, 0.95); brass(mus, sr, (8 + b) * B, mtof(n - 12), B * 0.95, 0.7); });
  for (const n of [57, 61, 64, 69]) brass(mus, sr, 12 * B, mtof(n), 3.6 * B, 0.95, { bright: 1.3 });
  strings(mus, sr, 12 * B, mtof(45), 4 * B, 0.6, { attack: 1.5 });
  for (let k = 0; k < 16; k++) snare(drums, sr, (12 + k / 4) * B, 0.15 + 0.6 * k / 16, 0.6);
  timpani(mus, sr, 12 * B, mtof(45), 0.9);
  // the loop: A (minor, driving) then B (the major lift)
  for (let bar = 0; bar < loopBars; bar++) {
    const sec = bar < 8 ? 'A' : 'B', ch = sec === 'A' ? A[bar] : Bs[bar - 8], tb = (introBars + bar) * BAR;
    const tones = CH[ch], root = BASS[ch];
    // strings ostinato in 16ths
    const pat = [tones[0], tones[0] + 12, tones[2], tones[0] + 12];
    for (let s = 0; s < 16; s++) strings(mus, sr, tb + s * B / 4, mtof(pat[s % 4]), B / 4 * 0.8, s % 4 === 0 ? 0.55 : 0.4, { attack: 0.005, release: 0.05, voices: 3, cutoff: 4200 });
    // bass in 8ths
    const bp = sec === 'A' ? [0, 0, 12, 0, 0, 12, 0, 7] : [0, 12, 0, 12, 0, 12, 7, 12];
    for (let s = 0; s < 8; s++) bass(mus, sr, tb + s * B / 2, mtof(root + bp[s]), B / 2 * 0.85, 0.75);
    // melody: trumpets in A, trumpets + horns an octave down + choir in B
    for (const [b, n, d] of (sec === 'A' ? melA[bar] : melB[bar - 8])) {
      brass(mus, sr, tb + b * B, mtof(n), d * B * 0.95, sec === 'A' ? 0.75 : 0.95, { bright: sec === 'A' ? 1 : 1.25 });
      if (sec === 'B') brass(mus, sr, tb + b * B, mtof(n - 12), d * B * 0.95, 0.6, { bright: 0.8 });
    }
    if (sec === 'B') for (const n of tones) choir(mus, sr, tb, mtof(n + 12), BAR, 0.3);
    else for (const n of tones) strings(mus, sr, tb, mtof(n - 12), BAR, 0.25, { attack: 0.3 });
    // brass stabs answering the melody on the offbeats in A
    if (sec === 'A' && bar % 2 === 1) for (const n of tones) brass(mus, sr, tb + 3.5 * B, mtof(n - 12), B * 0.4, 0.6);
    // drums
    const kicks = sec === 'A' ? [0, 1.5, 2] : [0, 1, 2, 3];
    for (const k of kicks) kick(drums, sr, tb + k * B, 0.9);
    for (const s of [1, 3]) snare(drums, sr, tb + s * B, 0.8);
    for (let h = 0; h < (sec === 'A' ? 8 : 16); h++) hat(drums, sr, tb + h * B / (sec === 'A' ? 2 : 4), h % 2 ? 0.12 : 0.2);
    if (bar === 0 || bar === 8) { crash(drums, sr, tb, 0.7); timpani(mus, sr, tb, mtof(root + 12), 0.9); }
    if (sec === 'B' && bar % 2 === 0) timpani(mus, sr, tb, mtof(root + 12), 0.6);
    if (bar === 7 || bar === 15) for (let k = 0; k < 8; k++) snare(drums, sr, tb + (2 + k / 4) * B, 0.3 + k * 0.07, 0.6);
  }
  reverb(mus, sr, { room: 0.84, wet: 0.32 });
  reverb(drums, sr, { room: 0.7, wet: 0.18 });
  for (let i = 0; i < mus.length; i++) mus[i] = mus[i] * 0.9 + drums[i] * 0.75;
  softclip(mus, 1.4);
  const start = Math.round(introBars * BAR * sr), end = Math.round(total * sr);
  return { buf: closeLoop(mus, start, end), sr, loop: [start, end] };
}

function titleTheme() {
  const sr = 32000, bpm = 84, B = 60 / bpm, BAR = 4 * B, bars = 16, total = bars * BAR;
  const mus = buffer(total + 4, sr), drums = buffer(total + 4, sr);
  const prog = ['D', 'Acs', 'Bm', 'G', 'Dfs', 'Em', 'G', 'A'];
  const mel = [
    [[0, 74, 2], [2, 73, 1], [3, 74, 1]], [[0, 76, 2], [2, 73, 2]], [[0, 71, 1.5], [1.5, 74, 0.5], [2, 78, 2]], [[0, 79, 3], [3, 78, 1]],
    [[0, 76, 1], [1, 74, 1], [2, 78, 2]], [[0, 76, 2], [2, 71, 2]], [[0, 74, 1], [1, 76, 1], [2, 79, 1], [3, 83, 1]], [[0, 81, 4]],
  ];
  for (let bar = 0; bar < bars; bar++) {
    const ch = prog[bar % 8], tones = CH[ch], root = BASS[ch], tb = bar * BAR, second = bar >= 8;
    // piano arpeggio in 8ths
    const arp = [root + 12, tones[0], tones[1], tones[2], tones[0] + 12, tones[2], tones[1], tones[0]];
    for (let s = 0; s < 8; s++) piano(mus, sr, tb + s * B / 2, mtof(arp[s]), B / 2, s === 0 ? 0.6 : 0.42);
    for (const n of tones) strings(mus, sr, tb, mtof(n - 12), BAR, second ? 0.35 : 0.22, { attack: 0.6, release: 0.6 });
    bass(mus, sr, tb, mtof(root), BAR * 0.95, 0.45);
    for (const [b, n, d] of mel[bar % 8]) {
      if (second) { brass(mus, sr, tb + b * B, mtof(n), d * B * 0.96, 0.7, { bright: 0.9 }); strings(mus, sr, tb + b * B, mtof(n + 12), d * B, 0.3, { attack: 0.1 }); }
      else strings(mus, sr, tb + b * B, mtof(n), d * B, 0.5, { attack: 0.12, voices: 4, cutoff: 2600 });
    }
    if (bar % 2 === 0) glock(mus, sr, tb, mtof(tones[2] + 24), 0.15);
    if (second) {
      // a marching snare and timpani: the training montage
      for (let k = 0; k < 16; k++) if (k % 4 !== 1) snare(drums, sr, tb + k * B / 4, k % 4 === 0 ? 0.45 : 0.22, 0.5);
      kick(drums, sr, tb, 0.6); kick(drums, sr, tb + 2 * B, 0.6);
      timpani(mus, sr, tb, mtof(root + 12), 0.5);
      if (bar === 8) crash(drums, sr, tb, 0.5);
    }
  }
  reverb(mus, sr, { room: 0.86, wet: 0.35 });
  reverb(drums, sr, { room: 0.7, wet: 0.2 });
  for (let i = 0; i < mus.length; i++) mus[i] = mus[i] + drums[i] * 0.6;
  softclip(mus, 1.2);
  const end = Math.round(total * sr);
  return { buf: closeLoop(mus, 0, end), sr, loop: [0, end] };
}

function victoryTheme() {
  const sr = 32000, B = 60 / 132, mus = buffer(9, sr);
  const line = [[0, 62, 1 / 3], [1 / 3, 62, 1 / 3], [2 / 3, 62, 1 / 3], [1, 66, 0.5], [1.5, 69, 0.5], [2, 74, 2], [4, 71, 0.5], [4.5, 73, 0.5], [5, 74, 0.5], [5.5, 76, 0.5], [6, 78, 0.5], [6.5, 76, 0.5], [7, 81, 1]];
  for (const [b, n, d] of line) { brass(mus, sr, b * B, mtof(n + 12), d * B * 0.95, 0.95, { bright: 1.3 }); brass(mus, sr, b * B, mtof(n), d * B * 0.95, 0.7); }
  for (const n of [62, 66, 69, 74, 78]) brass(mus, sr, 8 * B, mtof(n), 4 * B, 0.95, { bright: 1.3 });
  for (const n of [50, 57, 62]) strings(mus, sr, 2 * B, mtof(n), 10 * B, 0.5, { attack: 0.2 });
  timpani(mus, sr, 0, mtof(38), 0.9); timpani(mus, sr, 2 * B, mtof(45), 0.8);
  for (let k = 0; k < 24; k++) timpani(mus, sr, 8 * B + k * B / 6, mtof(k % 2 ? 45 : 38), 0.2 + 0.03 * k, 0.4);
  timpani(mus, sr, 12 * B, mtof(38), 1.0);
  crash(mus, sr, 2 * B, 0.6); crash(mus, sr, 8 * B, 0.7); crash(mus, sr, 12 * B, 0.8);
  for (let k = 0; k < 4; k++) snare(mus, sr, (4 + k) * B, 0.5);
  reverb(mus, sr, { room: 0.86, wet: 0.35 });
  softclip(mus, 1.3);
  return { buf: mus, sr };
}

function defeatTheme() {
  const sr = 32000, B = 60 / 66, mus = buffer(8.5, sr);
  for (const [b, n, d] of [[0, 69, 2], [2, 65, 2], [4, 64, 2], [6, 62, 2]]) brass(mus, sr, b * B, mtof(n - 12), d * B, 0.55, { bright: 0.5 });
  for (const [b, ch] of [[0, 'Dm'], [2, 'Bb'], [4, 'A'], [6, 'Dm']]) for (const n of CH[ch]) strings(mus, sr, b * B, mtof(n - 12), 2 * B, 0.35, { attack: 0.3, cutoff: 1800 });
  timpani(mus, sr, 6 * B, mtof(38), 0.6, 2);
  piano(mus, sr, 6 * B, mtof(50), 2 * B, 0.4);
  reverb(mus, sr, { room: 0.88, wet: 0.4 });
  return { buf: mus, sr };
}

// ------------------------------------------------------------------ fight themes by circuit

/** Distorted power chord (electric guitar): saws through a drive and a cabinet-like low-pass. */
function guitar(buf, sr, t0, fs, dur, vel = 0.6, { drive = 5, palm = false } = {}) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + 0.08) * sr);
  const lp = new Biquad(sr, 'lp', palm ? 1400 : 2600, 0.9), hp = new Biquad(sr, 'hp', 90, 0.7);
  const ph = fs.map(() => rnd());
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; let s = 0;
    fs.forEach((f, k) => { const dt = f * (1 + 0.002 * k) / sr; ph[k] = (ph[k] + dt) % 1; s += saw(ph[k], dt); });
    const a = Math.min(1, t / 0.004) * (palm ? Math.exp(-t * 14) : 0.85 + 0.15 * Math.exp(-t * 6)) * (t > dur ? Math.max(0, 1 - (t - dur) / 0.08) : 1);
    buf[n0 + i] += lp.tick(hp.tick(Math.tanh(s / fs.length * drive))) * a * vel * 0.32;
  }
}

/** Synth voice: square or saw, a resonant filter that opens then closes. */
function synth(buf, sr, t0, f, dur, vel = 0.5, { wave = 'square', cutoff = 2400, res = 3, decay = 6 } = {}) {
  const n0 = Math.floor(t0 * sr), n = Math.floor((dur + 0.06) * sr), lp = new Biquad(sr, 'lp', cutoff, res);
  let ph = rnd();
  for (let i = 0; i < n && n0 + i < buf.length; i++) {
    const t = i / sr; if (i % 32 === 0) lp.set(300 + cutoff * Math.exp(-t * decay), res);
    const dt = f / sr; ph = (ph + dt) % 1;
    const x = wave === 'square' ? (ph < 0.5 ? 1 : -1) * 0.7 : saw(ph, dt);
    const a = Math.min(1, t / 0.003) * (t > dur ? Math.max(0, 1 - (t - dur) / 0.06) : 1);
    buf[n0 + i] += lp.tick(x) * a * vel * 0.35;
  }
}

Object.assign(CH, { Am: [57, 60, 64], E: [56, 59, 64], Cm: [60, 63, 67], Ab: [56, 60, 63], Eb: [55, 58, 63], Fm: [56, 60, 65] });
Object.assign(BASS, { Am: 33, E: 40, Cm: 36, Ab: 32, Eb: 39, Fm: 41 });

/**
 * One fight loop in a given style: a two-bar intro, then 16 bars (A: the tune; B: the tune an
 * octave up with more drive). spec: bpm, prog (8 chords), mel (8 bars of [beat, midi, beats]),
 * lead, comp, bassPat, drums.
 */
function styledTheme(spec) {
  const sr = 32000, B = 60 / spec.bpm, BAR = 4 * B, introBars = 2, loopBars = 16, total = (introBars + loopBars) * BAR;
  const mus = buffer(total + 4, sr), drums = buffer(total + 4, sr);
  const lead = (t, n, d, v, big) => {
    switch (spec.lead) {
      case 'guitar': guitar(mus, sr, t, [mtof(n), mtof(n + 12)], d, v * 0.8, { drive: 3 }); break;
      case 'synth': synth(mus, sr, t, mtof(n), d, v, { wave: 'saw', cutoff: 3200, decay: 3 }); if (big) synth(mus, sr, t, mtof(n + 12), d, v * 0.5, { cutoff: 2600, decay: 3 }); break;
      case 'glock': glock(mus, sr, t, mtof(n + 12), v * 0.8); brass(mus, sr, t, mtof(n), d * 0.9, v * 0.6, { voices: 2 }); break;
      case 'strings': strings(mus, sr, t, mtof(n), d, v * 1.4, { attack: 0.02, voices: 4, cutoff: 3800 }); if (big) strings(mus, sr, t, mtof(n - 12), d, v, { attack: 0.02 }); break;
      default: brass(mus, sr, t, mtof(n), d * 0.95, v, { bright: big ? 1.25 : 1 }); if (big) brass(mus, sr, t, mtof(n - 12), d * 0.95, v * 0.6, { bright: 0.8 });
    }
  };
  // intro: chord hits and a drum fill
  const ch0 = CH[spec.prog[0]];
  for (const b of [0, 1.5, 3]) for (const n of ch0) lead(b * B, n, B * 0.4, 0.7, false);
  for (let k = 0; k < 8; k++) snare(drums, sr, (4 + k / 2) * B, 0.3 + k * 0.08, 0.6);
  crash(drums, sr, 0, 0.6);
  for (let bar = 0; bar < loopBars; bar++) {
    const second = bar >= 8, ch = spec.prog[bar % 8], tones = CH[ch], root = BASS[ch], tb = (introBars + bar) * BAR;
    // the tune
    for (const [b, n, d] of spec.mel[bar % 8]) lead(tb + b * B, second && spec.lead !== 'guitar' ? n + 12 : n, d * B, second ? 0.85 : 0.7, second);
    // comping
    switch (spec.comp) {
      case 'piano': for (const b of [0.5, 1.5, 2.5, 3.5]) for (const n of tones) piano(mus, sr, tb + b * B, mtof(n - 12), B * 0.3, 0.28); break;
      case 'guitar': for (let s = 0; s < 8; s++) guitar(mus, sr, tb + s * B / 2, [mtof(root + 12), mtof(root + 19), mtof(root + 24)], B / 2 * 0.9, second ? 0.55 : 0.45, { palm: s % 4 !== 0 }); break;
      case 'arp': for (let s = 0; s < 16; s++) synth(mus, sr, tb + s * B / 4, mtof([tones[0], tones[1], tones[2], tones[0] + 12][s % 4] + (second ? 12 : 0)), B / 4 * 0.8, 0.3, { cutoff: 1800, decay: 14 }); break;
      case 'tango': for (const b of [0, 2.5]) for (const n of tones) strings(mus, sr, tb + b * B, mtof(n), B * 0.35, 0.4, { attack: 0.005, release: 0.05, voices: 3 }); break;
      case 'oompah': for (const b of [1, 3]) for (const n of tones) brass(mus, sr, tb + b * B, mtof(n - 12), B * 0.35, 0.45, { voices: 2 }); break;
      case 'choir': for (const n of tones) choir(mus, sr, tb, mtof(n), BAR, second ? 0.4 : 0.3); for (let s = 0; s < 8; s++) strings(mus, sr, tb + s * B / 2, mtof(tones[s % 3] - 12), B / 2 * 0.8, 0.35, { attack: 0.005, release: 0.05, voices: 3 }); break;
    }
    // bass
    for (const [b, iv, d] of spec.bassPat) bass(mus, sr, tb + b * B, mtof(root + iv), d * B * 0.9, 0.75);
    // drums
    switch (spec.drums) {
      case 'swing':
        for (const b of [0, 2]) kick(drums, sr, tb + b * B, 0.7);
        for (const b of [1, 3]) snare(drums, sr, tb + b * B, 0.45, 0.7);
        for (let k = 0; k < 4; k++) { hat(drums, sr, tb + k * B, 0.18); hat(drums, sr, tb + (k + 2 / 3) * B, 0.12); }
        break;
      case 'latin':
        for (const b of [0, 0.75, 1, 2, 2.75, 3]) kick(drums, sr, tb + b * B, b % 2 === 0 ? 0.75 : 0.45);
        for (const b of [1.5, 3.5]) snare(drums, sr, tb + b * B, 0.4, 0.5);
        for (let k = 0; k < 16; k++) hat(drums, sr, tb + k * B / 4, k % 4 === 0 ? 0.2 : 0.09);
        break;
      case 'rock':
        for (const b of [0, 1.5, 2, 2.5]) kick(drums, sr, tb + b * B, 0.9);
        for (const b of [1, 3]) snare(drums, sr, tb + b * B, 0.85);
        for (let k = 0; k < 8; k++) hat(drums, sr, tb + k * B / 2, second ? 0.2 : 0.15, second && k % 2 === 1);
        if (bar % 4 === 0) crash(drums, sr, tb, 0.6);
        break;
      case 'four':
        for (let k = 0; k < 4; k++) { kick(drums, sr, tb + k * B, 0.95); hat(drums, sr, tb + (k + 0.5) * B, 0.22, true); }
        for (const b of [1, 3]) snare(drums, sr, tb + b * B, 0.55, 0.5);
        if (second) for (let k = 0; k < 16; k++) hat(drums, sr, tb + k * B / 4, 0.08);
        break;
      case 'gallop':
        for (const b of [0, 2]) kick(drums, sr, tb + b * B, 0.85);
        for (const b of [1, 3]) snare(drums, sr, tb + b * B, 0.7);
        for (let k = 0; k < 8; k++) hat(drums, sr, tb + k * B / 2, 0.16);
        if (bar % 4 === 3) for (let k = 0; k < 4; k++) snare(drums, sr, tb + (3 + k / 4) * B, 0.35 + k * 0.1, 0.6);
        break;
      case 'epic':
        for (let k = 0; k < 8; k++) timpani(mus, sr, tb + k * B / 2, mtof(root + (k % 2 ? 7 : 0)), k % 2 ? 0.35 : 0.55, 0.5);
        for (const b of [1, 3]) snare(drums, sr, tb + b * B, 0.6, 1.2);
        kick(drums, sr, tb, 0.9);
        if (bar % 4 === 0) crash(drums, sr, tb, 0.7, 3);
        break;
    }
    if (bar === 7 || bar === 15) for (let k = 0; k < 8; k++) snare(drums, sr, tb + (2 + k / 4) * B, 0.25 + k * 0.07, 0.6);
  }
  reverb(mus, sr, { room: 0.8, wet: spec.wet ?? 0.25 });
  reverb(drums, sr, { room: 0.65, wet: 0.14 });
  for (let i = 0; i < mus.length; i++) mus[i] = mus[i] * 0.95 + drums[i] * 0.7;
  softclip(mus, 1.4);
  const start = Math.round(introBars * BAR * sr), end = Math.round(total * sr);
  return { buf: closeLoop(mus, start, end), sr, loop: [start, end] };
}

const THEMES = {
  // Bronze: a swinging big-band brawl
  fight_bronze: () => styledTheme({ bpm: 126, prog: ['F', 'Dm', 'Gm', 'C', 'F', 'Bb', 'C', 'F'], lead: 'brass', comp: 'piano', drums: 'swing',
    bassPat: [[0, 0, 1], [1, 4, 1], [2, 7, 1], [3, 9, 1]],
    mel: [[[0, 72, 1], [1, 74, 0.5], [1.5, 77, 1], [2.5, 74, 0.5], [3, 72, 1]], [[0, 74, 1.5], [1.5, 77, 0.5], [2, 81, 2]], [[0, 79, 1], [1, 77, 0.5], [1.5, 74, 0.5], [2, 70, 2]], [[0, 72, 0.5], [0.5, 74, 0.5], [1, 76, 1], [2, 79, 2]],
      [[0, 72, 1], [1, 74, 0.5], [1.5, 77, 1], [2.5, 74, 0.5], [3, 72, 1]], [[0, 81, 1], [1, 79, 1], [2, 77, 1], [3, 74, 1]], [[0, 72, 1], [1, 76, 1], [2, 79, 1], [3, 82, 1]], [[0, 77, 3]]] }),
  // Argent: a tango with a habanera bass
  fight_argent: () => styledTheme({ bpm: 112, prog: ['Am', 'Am', 'Dm', 'E', 'Am', 'F', 'E', 'Am'], lead: 'strings', comp: 'tango', drums: 'latin',
    bassPat: [[0, 0, 0.75], [0.75, 0, 0.25], [1, 7, 0.5], [1.5, 0, 0.5], [2, 0, 0.75], [2.75, 0, 0.25], [3, 7, 0.5], [3.5, 12, 0.5]],
    mel: [[[0, 76, 1.5], [1.5, 77, 0.5], [2, 76, 0.5], [2.5, 74, 0.5], [3, 72, 1]], [[0, 71, 0.5], [0.5, 72, 0.5], [1, 74, 1], [2, 76, 2]], [[0, 77, 1.5], [1.5, 76, 0.5], [2, 74, 1], [3, 77, 1]], [[0, 80, 1.5], [1.5, 76, 0.5], [2, 74, 1], [3, 71, 1]],
      [[0, 81, 1.5], [1.5, 79, 0.5], [2, 77, 1], [3, 76, 1]], [[0, 77, 1], [1, 81, 1], [2, 84, 2]], [[0, 83, 1], [1, 80, 1], [2, 76, 1], [3, 74, 1]], [[0, 69, 3]]] }),
  // Or: hard rock, power chords and a guitar lead
  fight_or: () => styledTheme({ bpm: 146, prog: ['Em', 'C', 'G', 'D', 'Em', 'C', 'D', 'D'], lead: 'guitar', comp: 'guitar', drums: 'rock',
    bassPat: [[0, 0, 0.5], [0.5, 0, 0.5], [1, 0, 0.5], [1.5, 0, 0.5], [2, 0, 0.5], [2.5, 0, 0.5], [3, 12, 0.5], [3.5, 0, 0.5]],
    mel: [[[0, 76, 0.5], [0.5, 79, 0.5], [1, 81, 1], [2, 83, 1], [3, 81, 1]], [[0, 79, 1.5], [1.5, 76, 0.5], [2, 72, 2]], [[0, 74, 0.5], [0.5, 79, 0.5], [1, 83, 1.5], [2.5, 81, 0.5], [3, 79, 1]], [[0, 78, 2], [2, 74, 1], [3, 78, 1]],
      [[0, 76, 0.5], [0.5, 79, 0.5], [1, 83, 1], [2, 86, 1], [3, 83, 1]], [[0, 84, 1.5], [1.5, 83, 0.5], [2, 79, 2]], [[0, 81, 1], [1, 78, 1], [2, 74, 1], [3, 78, 1]], [[0, 78, 4]]], wet: 0.18 }),
  // Platine: electro, four on the floor
  fight_platine: () => styledTheme({ bpm: 128, prog: ['Cm', 'Ab', 'Eb', 'Bb', 'Cm', 'Ab', 'Eb', 'Bb'], lead: 'synth', comp: 'arp', drums: 'four',
    bassPat: [[0.5, 0, 0.4], [1.5, 0, 0.4], [2.5, 12, 0.4], [3.5, 0, 0.4]],
    mel: [[[0, 79, 1], [1, 75, 0.5], [1.5, 79, 0.5], [2, 84, 1], [3, 82, 1]], [[0, 80, 2], [2, 75, 1], [3, 77, 1]], [[0, 79, 1], [1, 82, 1], [2, 87, 1.5], [3.5, 86, 0.5]], [[0, 82, 4]],
      [[0, 84, 1], [1, 82, 0.5], [1.5, 79, 0.5], [2, 75, 1], [3, 79, 1]], [[0, 80, 1], [1, 84, 1], [2, 87, 2]], [[0, 86, 1], [1, 82, 1], [2, 79, 1], [3, 82, 1]], [[0, 79, 4]]], wet: 0.22 }),
  // Sauvage: a crazy circus gallop
  fight_sauvage: () => styledTheme({ bpm: 168, prog: ['G', 'G', 'C', 'D', 'G', 'Em', 'C', 'D'], lead: 'glock', comp: 'oompah', drums: 'gallop',
    bassPat: [[0, 0, 1], [2, 7, 1]],
    mel: [[[0, 74, 0.5], [0.5, 71, 0.5], [1, 67, 0.5], [1.5, 71, 0.5], [2, 74, 1], [3, 79, 1]], [[0, 78, 0.5], [0.5, 76, 0.5], [1, 74, 1], [2, 71, 2]], [[0, 72, 0.5], [0.5, 76, 0.5], [1, 79, 1], [2, 84, 1], [3, 79, 1]], [[0, 78, 1], [1, 74, 1], [2, 81, 2]],
      [[0, 74, 0.5], [0.5, 71, 0.5], [1, 67, 0.5], [1.5, 71, 0.5], [2, 74, 1], [3, 79, 1]], [[0, 79, 0.5], [0.5, 83, 0.5], [1, 86, 1], [2, 83, 1], [3, 79, 1]], [[0, 76, 1], [1, 79, 1], [2, 78, 1], [3, 74, 1]], [[0, 79, 2], [2, 67, 1], [3, 79, 1]]] }),
  // Fête Foraine: a fairground brass march with an oompah bass
  fight_foraine: () => styledTheme({ bpm: 152, prog: ['C', 'C', 'F', 'G', 'C', 'Am', 'Dm', 'G'], lead: 'brass', comp: 'oompah', drums: 'swing',
    bassPat: [[0, 0, 1], [2, 7, 1]],
    mel: [[[0, 72, 0.5], [0.5, 76, 0.5], [1, 79, 1], [2, 76, 0.5], [2.5, 79, 0.5], [3, 84, 1]], [[0, 83, 1], [1, 81, 0.5], [1.5, 79, 0.5], [2, 76, 2]], [[0, 77, 0.5], [0.5, 81, 0.5], [1, 84, 1], [2, 81, 1], [3, 77, 1]], [[0, 79, 1.5], [1.5, 77, 0.5], [2, 74, 2]],
      [[0, 72, 0.5], [0.5, 76, 0.5], [1, 79, 1], [2, 84, 1], [3, 88, 1]], [[0, 86, 1], [1, 84, 1], [2, 81, 2]], [[0, 77, 1], [1, 81, 1], [2, 84, 1], [3, 83, 1]], [[0, 79, 3]]] }),
  // Frisson: a creepy music box over a choir
  fight_frisson: () => styledTheme({ bpm: 124, prog: ['Dm', 'Dm', 'Gm', 'A', 'Dm', 'Bb', 'Gm', 'A'], lead: 'glock', comp: 'choir', drums: 'swing',
    bassPat: [[0, 0, 1], [1, 7, 1], [2, 0, 1], [3, 8, 1]],
    mel: [[[0, 74, 1], [1, 77, 1], [2, 81, 1], [3, 77, 1]], [[0, 76, 1], [1, 74, 0.5], [1.5, 73, 0.5], [2, 74, 2]], [[0, 79, 1], [1, 82, 1], [2, 86, 1], [3, 82, 1]], [[0, 81, 1.5], [1.5, 79, 0.5], [2, 76, 1], [3, 73, 1]],
      [[0, 74, 1], [1, 77, 1], [2, 81, 1], [3, 86, 1]], [[0, 84, 1], [1, 82, 1], [2, 77, 2]], [[0, 79, 1], [1, 77, 1], [2, 76, 1], [3, 74, 1]], [[0, 73, 2], [2, 69, 2]]], wet: 0.35 }),
  // À la Maison: a bouncy piano tune, four on the floor
  fight_maison: () => styledTheme({ bpm: 132, prog: ['G', 'Em', 'C', 'D', 'G', 'Em', 'Am', 'D'], lead: 'glock', comp: 'piano', drums: 'four',
    bassPat: [[0, 0, 0.5], [1, 7, 0.5], [2, 12, 0.5], [3, 7, 0.5]],
    mel: [[[0, 79, 0.5], [0.5, 81, 0.5], [1, 83, 1], [2, 79, 1], [3, 74, 1]], [[0, 76, 1], [1, 79, 1], [2, 83, 2]], [[0, 84, 0.5], [0.5, 83, 0.5], [1, 81, 1], [2, 79, 1], [3, 76, 1]], [[0, 78, 2], [2, 81, 2]],
      [[0, 79, 0.5], [0.5, 81, 0.5], [1, 83, 1], [2, 86, 1], [3, 83, 1]], [[0, 88, 1], [1, 86, 1], [2, 83, 2]], [[0, 84, 1], [1, 81, 1], [2, 78, 1], [3, 81, 1]], [[0, 79, 3]]] }),
  // Grande Aventure: a sweeping strings tune, the call of the open sea
  fight_aventure: () => styledTheme({ bpm: 140, prog: ['D', 'Bm', 'G', 'A', 'D', 'Bm', 'G', 'A'], lead: 'strings', comp: 'piano', drums: 'latin',
    bassPat: [[0, 0, 1], [1.5, 7, 0.5], [2, 12, 1], [3, 7, 1]],
    mel: [[[0, 74, 1], [1, 78, 0.5], [1.5, 81, 0.5], [2, 86, 2]], [[0, 83, 1], [1, 81, 1], [2, 78, 2]], [[0, 79, 0.5], [0.5, 81, 0.5], [1, 83, 1], [2, 86, 1], [3, 83, 1]], [[0, 81, 3], [3, 76, 1]],
      [[0, 74, 1], [1, 78, 0.5], [1.5, 81, 0.5], [2, 86, 1], [3, 88, 1]], [[0, 90, 1.5], [1.5, 88, 0.5], [2, 85, 2]], [[0, 86, 1], [1, 83, 1], [2, 79, 1], [3, 81, 1]], [[0, 78, 1], [1, 76, 1], [2, 74, 2]]], wet: 0.3 }),
  // Bizarre-Bizarre: a wobbly synth over an arpeggio, slightly off-kilter
  fight_bizarre: () => styledTheme({ bpm: 128, prog: ['Am', 'F', 'Bb', 'E', 'Am', 'F', 'D', 'E'], lead: 'synth', comp: 'arp', drums: 'four',
    bassPat: [[0, 0, 0.5], [0.5, 0, 0.5], [1.5, 12, 0.5], [2.5, 6, 0.5], [3, 7, 1]],
    mel: [[[0, 69, 0.5], [0.5, 72, 0.5], [1, 76, 0.5], [1.5, 75, 0.5], [2, 76, 2]], [[0, 77, 1], [1, 76, 0.5], [1.5, 72, 0.5], [2, 69, 2]], [[0, 70, 0.5], [0.5, 74, 0.5], [1, 77, 1], [2, 82, 1], [3, 81, 1]], [[0, 80, 2], [2, 76, 1], [3, 71, 1]],
      [[0, 81, 0.5], [0.5, 80, 0.5], [1, 81, 0.5], [1.5, 76, 0.5], [2, 72, 2]], [[0, 77, 1], [1, 81, 1], [2, 84, 2]], [[0, 86, 1], [1, 84, 0.5], [1.5, 81, 0.5], [2, 78, 2]], [[0, 80, 1], [1, 76, 1], [2, 71, 2]]] }),
  // the bosses (the Empress, the Old Lion, Rex): choir, timpani and low brass
  fight_boss: () => styledTheme({ bpm: 100, prog: ['Dm', 'Bb', 'Gm', 'A', 'Dm', 'Bb', 'C', 'A'], lead: 'brass', comp: 'choir', drums: 'epic',
    bassPat: [[0, 0, 0.5], [0.5, 0, 0.5], [1, 0, 0.5], [1.5, 0, 0.5], [2, 0, 0.5], [2.5, 0, 0.5], [3, 0, 0.5], [3.5, 0, 0.5]],
    mel: [[[0, 62, 2], [2, 65, 1], [3, 69, 1]], [[0, 70, 3], [3, 69, 1]], [[0, 67, 1.5], [1.5, 70, 0.5], [2, 74, 2]], [[0, 73, 4]],
      [[0, 74, 2], [2, 77, 1], [3, 81, 1]], [[0, 82, 3], [3, 81, 1]], [[0, 79, 1], [1, 77, 1], [2, 76, 1], [3, 72, 1]], [[0, 73, 2], [2, 69, 2]]], wet: 0.32 }),
};

// ------------------------------------------------------------------ sound effects

const SR = 22050;

/** A swept band of noise. */
function sweep(sec, { from = 800, to = 2500, q = 1.2, type = 'bp', attack = 0.3, vol = 1, shape = 1 } = {}) {
  const b = buffer(sec, SR), f = new Biquad(SR, type, from, q);
  for (let i = 0; i < b.length; i++) {
    const u = i / b.length; if (i % 16 === 0) f.set(from * Math.pow(to / from, u), q);
    const a = u < attack ? u / attack : Math.pow((1 - u) / (1 - attack), shape);
    b[i] = f.tick(noise()) * a * vol;
  }
  return b;
}

/** A tone with a pitch slide and an exponential decay. */
function tone(sec, f0, f1 = f0, { wave = 'sine', decay = 6, vol = 1, attack = 0.002 } = {}) {
  const b = buffer(sec, SR); let ph = 0;
  for (let i = 0; i < b.length; i++) {
    const t = i / SR, u = i / b.length, f = f0 * Math.pow(f1 / f0, u); ph = (ph + f / SR) % 1;
    const w = wave === 'sine' ? Math.sin(TAU * ph) : wave === 'square' ? (ph < 0.5 ? 0.7 : -0.7) : wave === 'tri' ? 1 - 4 * Math.abs(ph - 0.5) : saw(ph, f / SR);
    b[i] = w * Math.exp(-t * decay) * Math.min(1, t / attack) * vol;
  }
  return b;
}

const mix = (...parts) => {
  const len = Math.max(...parts.map(([b, at = 0]) => b.length + Math.floor(at * SR)));
  const out = new Float32Array(len);
  for (const [b, at = 0, g = 1] of parts) { const o = Math.floor(at * SR); for (let i = 0; i < b.length; i++) out[o + i] += b[i] * g; }
  return out;
};

/** Leather on flesh: a thump, a slap of filtered noise, a short crack. power 0..1. */
function punch(power, { slap = 1, low = 1 } = {}) {
  const sec = 0.25 + power * 0.35;
  const thump = tone(sec, 160 + power * 40, 45, { decay: 10 - power * 4, vol: 1.1 * low });
  const sl = sweep(0.09 + power * 0.08, { from: 2800 + power * 1500, to: 700, q: 0.7, attack: 0.02, vol: 1.1 * slap, shape: 2 });
  const crack = sweep(0.03, { from: 5000, to: 3000, type: 'hp', q: 0.7, attack: 0.01, vol: 0.7 * power });
  const b = mix([thump], [sl], [crack]);
  softclip(b, 1.5 + power * 2);
  return b;
}

/** A vowel from a buzzing source through formants (crowd voices, grunts). */
function voice(sec, f0s, f0e, formants, { breath = 0.2, jitter = 0.01, env = null } = {}) {
  const b = buffer(sec, SR), fs = formants.map(([f, q]) => new Biquad(SR, 'bp', f, q)); let ph = 0;
  for (let i = 0; i < b.length; i++) {
    const t = i / SR, u = i / b.length, f = (f0s + (f0e - f0s) * u) * (1 + jitter * Math.sin(TAU * 6 * t + rnd() * 0.2));
    ph = (ph + f / SR) % 1;
    const src = saw(ph, f / SR) * (1 - breath) + noise() * breath;
    let s = 0; fs.forEach((flt, k) => { s += flt.tick(src) * formants[k][2]; });
    b[i] = s * (env ? env(u, t) : Math.sin(Math.PI * u));
  }
  return b;
}
const VOW = { a: [[750, 6, 1], [1200, 7, 0.6], [2600, 9, 0.25]], o: [[450, 6, 1], [800, 7, 0.5], [2600, 9, 0.15]], u: [[320, 6, 1], [800, 8, 0.35], [2300, 9, 0.1]], e: [[400, 6, 1], [2000, 8, 0.5], [2700, 9, 0.3]], i: [[300, 6, 1], [2300, 9, 0.5], [3000, 9, 0.3]] };

/** Many people at once: voices spread in time and pitch. */
function crowdOf(sec, n, vowels, { pitch = [110, 260], glide = 1, swell = (u) => Math.sin(Math.PI * u), noiseVol = 0.4 } = {}) {
  const parts = [];
  for (let k = 0; k < n; k++) {
    const v = VOW[vowels[Math.floor(rnd() * vowels.length)]], f = pitch[0] + rnd() * (pitch[1] - pitch[0]), len = sec * (0.6 + rnd() * 0.4);
    parts.push([voice(len, f, f * glide * (0.9 + rnd() * 0.2), v, { breath: 0.35, jitter: 0.02 }), rnd() * (sec - len), 0.15 + rnd() * 0.1]);
  }
  parts.push([sweep(sec, { from: 600, to: 900, q: 0.4, attack: 0.3, vol: noiseVol })]);
  const b = mix(...parts);
  for (let i = 0; i < b.length; i++) b[i] *= swell(i / b.length);
  return b;
}

const SFX = {
  whoosh: () => sweep(0.16, { from: 600, to: 2400, q: 1.4, attack: 0.5, vol: 0.8 }),
  whoosh_big: () => sweep(0.3, { from: 300, to: 1800, q: 1.2, attack: 0.55, vol: 1 }),
  step: () => mix([sweep(0.08, { from: 900, to: 400, q: 0.8, attack: 0.1, vol: 0.6 })], [tone(0.08, 90, 60, { decay: 30, vol: 0.5 })]),
  fire_whoosh: () => mix([sweep(0.45, { from: 200, to: 3500, q: 0.6, attack: 0.25, vol: 1 })], [sweep(0.45, { from: 4000, to: 6000, type: 'hp', q: 0.5, attack: 0.1, vol: 0.3 })]),
  punch_face: () => punch(0.35),
  punch_body: () => punch(0.3, { slap: 0.6, low: 1.3 }),
  punch_heavy: () => punch(0.7),
  punch_hurt: () => punch(0.5, { slap: 0.8, low: 1.2 }),
  punch_counter: () => mix([punch(0.85)], [tone(0.6, 1400, 2200, { wave: 'tri', decay: 5, vol: 0.35 }), 0.02]),
  punch_fire: () => mix([punch(0.75)], [sweep(0.5, { from: 300, to: 2500, q: 0.5, attack: 0.05, vol: 0.8 }), 0.01], [sweep(0.35, { from: 5000, to: 7000, type: 'hp', attack: 0.05, vol: 0.35, shape: 1.5 }), 0.02]),
  super_hit: () => { const b = mix([punch(1)], [tone(1.6, 70, 30, { decay: 2.2, vol: 1.2 })], [sweep(1.2, { from: 3000, to: 200, q: 0.5, attack: 0.02, vol: 0.9, shape: 2 })], [punch(0.9), 0.1, 0.8], [punch(0.95), 0.2, 0.9]); reverb(b, SR, { room: 0.8, wet: 0.35 }); softclip(b, 2); return b; },
  super_cutin: () => {
    // a brass swell rising, a gong, a whoosh of fire: plays under the cut-in
    const b = buffer(1.6, SR);
    for (const n of [50, 57, 62, 65, 69]) brass(b, SR, 0.05, mtof(n), 0.9, 0.9, { bright: 1.4 });
    const g = tone(1.5, 98, 96, { decay: 2, vol: 0.9 });
    const out = mix([b], [g, 0.3], [tone(1.2, 147, 146, { decay: 3, vol: 0.4 }), 0.3], [sweep(0.8, { from: 150, to: 4000, q: 0.5, attack: 0.7, vol: 0.9 }), 0.4], [sweep(0.06, { from: 6000, to: 3000, type: 'hp', vol: 1 }), 0]);
    reverb(out, SR, { room: 0.85, wet: 0.4 }); softclip(out, 1.6); return out;
  },
  clank: () => mix([tone(0.4, 420, 400, { wave: 'square', decay: 9, vol: 0.4 })], [tone(0.5, 633, 630, { wave: 'tri', decay: 7, vol: 0.4 })], [sweep(0.08, { from: 4000, to: 2500, q: 3, vol: 0.6 })]),
  block: () => mix([punch(0.25, { slap: 0.5, low: 0.8 })], [tone(0.07, 520, 480, { wave: 'square', decay: 40, vol: 0.2 })]),
  parry: () => mix([tone(0.4, 1400, 900, { wave: 'tri', decay: 8, vol: 0.5 })], [punch(0.3, { slap: 0.6 })]),
  perfect: () => mix([tone(0.5, 1568, 1568, { decay: 6, vol: 0.4 })], [tone(0.5, 2349, 2349, { decay: 6, vol: 0.3 }), 0.06]),
  weak_spot: () => mix([tone(0.6, 880, 880, { wave: 'tri', decay: 5, vol: 0.4 })], [tone(0.6, 1320, 1320, { wave: 'tri', decay: 5, vol: 0.35 }), 0.08], [tone(0.6, 1760, 1760, { wave: 'tri', decay: 5, vol: 0.3 }), 0.16]),
  dizzy: () => { const b = buffer(0.9, SR); for (let i = 0; i < b.length; i++) { const t = i / SR; b[i] = Math.sin(TAU * (1800 + 400 * Math.sin(TAU * 7 * t)) * t) * 0.25 * Math.exp(-t * 2.5); } return b; },
  grunt: () => voice(0.22, 140, 95, VOW.u, { breath: 0.4, env: (u) => Math.min(1, u * 12) * (1 - u) }),
  pant: () => mix([voice(0.25, 120, 110, VOW.a, { breath: 0.85 })], [voice(0.25, 120, 110, VOW.e, { breath: 0.85 }), 0.35]),
  glass_break: () => { const parts = [[sweep(0.5, { from: 7000, to: 3000, type: 'hp', q: 0.6, attack: 0.01, vol: 0.8, shape: 2 })]]; for (let k = 0; k < 9; k++) parts.push([tone(0.3, 2500 + rnd() * 3000, 2400 + rnd() * 2000, { decay: 12, vol: 0.25 }), rnd() * 0.2]); return mix(...parts); },
  drain: () => tone(0.5, 900, 220, { wave: 'saw', decay: 3, vol: 0.4 }),
  lights_out: () => mix([tone(0.6, 120, 60, { decay: 4, vol: 0.8 })], [sweep(0.4, { from: 600, to: 150, q: 0.6, vol: 0.6 })], [tone(0.05, 3000, 2000, { wave: 'square', decay: 40, vol: 0.2 })]),
  lights_on: () => mix([tone(0.3, 300, 700, { decay: 5, vol: 0.5 })], [tone(0.05, 4000, 4000, { wave: 'square', decay: 50, vol: 0.2 })]),
  knockdown: () => { const b = mix([tone(0.9, 80, 35, { decay: 4, vol: 1.3 })], [sweep(0.6, { from: 500, to: 120, q: 0.6, attack: 0.01, vol: 1, shape: 2 })], [punch(0.6, { slap: 0.4, low: 1.5 }), 0.03]); reverb(b, SR, { room: 0.75, wet: 0.3 }); softclip(b, 2); return b; },
  count: () => mix([tone(0.15, 330, 320, { wave: 'square', decay: 25, vol: 0.35 })], [sweep(0.03, { from: 3000, to: 2000, vol: 0.4 })]),
  bell: () => { const b = mix([tone(1.6, 1046, 1046, { decay: 2.2, vol: 0.5 })], [tone(1.2, 2620, 2620, { decay: 3.5, vol: 0.25 })], [tone(0.8, 4180, 4180, { decay: 6, vol: 0.12 })], [tone(0.02, 3000, 3000, { wave: 'square', decay: 80, vol: 0.4 })]); reverb(b, SR, { room: 0.7, wet: 0.2 }); return b; },
  bell3: () => { const one = SFX.bell(); return mix([one], [one, 0.28], [one, 0.56]); },
  heal: () => mix([tone(0.4, 1046, 1568, { wave: 'tri', decay: 6, vol: 0.4 })], [tone(0.4, 1568, 2093, { decay: 7, vol: 0.25 }), 0.05]),
  whistle: () => { const b = buffer(0.5, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, f = 2900 + 120 * Math.sin(TAU * 32 * t); ph = (ph + f / SR) % 1; b[i] = (Math.sin(TAU * ph) * 0.6 + noise() * 0.12) * Math.min(1, t / 0.02) * (t > 0.4 ? (0.5 - t) / 0.1 : 1); } return b; },
  crowd_roar: () => crowdOf(2.2, 46, ['a', 'o', 'e'], { pitch: [120, 320], glide: 1.15, swell: (u) => Math.min(1, u * 6) * Math.pow(1 - u, 0.8), noiseVol: 0.7 }),
  crowd_cheer: () => crowdOf(1.6, 36, ['a', 'e', 'i'], { pitch: [160, 360], glide: 1.1, noiseVol: 0.5 }),
  crowd_ooh: () => crowdOf(1.3, 36, ['u', 'o'], { pitch: [120, 260], glide: 0.8, swell: (u) => Math.min(1, u * 4) * (1 - u), noiseVol: 0.2 }),
  crowd_laugh: () => { const parts = []; for (let k = 0; k < 14; k++) { const f = 140 + rnd() * 200, at = rnd() * 0.5; for (let h = 0; h < 4; h++) parts.push([voice(0.11, f * (1 - h * 0.04), f * 0.95, VOW.a, { breath: 0.4 }), at + h * 0.16, 0.2]); } return mix(...parts); },
  crowd: () => {
    // a loopable murmur bed (the fight sets its loudness)
    const sec = 7, bed = crowdOf(sec + 1, 70, ['a', 'o', 'e', 'u', 'i'], { pitch: [100, 280], swell: () => 1, noiseVol: 0.9 });
    const n = Math.floor(sec * SR), x = Math.floor(1 * SR), out = new Float32Array(n);
    for (let i = 0; i < n; i++) out[i] = bed[i];
    for (let i = 0; i < x; i++) { const u = i / x; out[i] = bed[i] * u + bed[n + i] * (1 - u); }
    return out;
  },
  menu_move: () => tone(0.06, 880, 990, { wave: 'square', decay: 40, vol: 0.25 }),
  menu_select: () => mix([tone(0.2, 660, 660, { wave: 'square', decay: 15, vol: 0.25 })], [tone(0.3, 990, 990, { wave: 'square', decay: 12, vol: 0.25 }), 0.07]),
  type: () => tone(0.03, 1200, 1100, { wave: 'square', decay: 80, vol: 0.12 }),
  page: () => sweep(0.12, { from: 2000, to: 5000, q: 0.8, attack: 0.3, vol: 0.4 }),
  coin: () => mix([tone(0.12, 1976, 1976, { wave: 'square', decay: 20, vol: 0.22 })], [tone(0.5, 2637, 2637, { wave: 'square', decay: 8, vol: 0.22 }), 0.08]),
  unlock: () => { const b = buffer(1.4, SR); [[0, 74], [0.1, 78], [0.2, 81], [0.3, 86]].forEach(([t, n]) => brass(b, SR, t, mtof(n), t === 0.3 ? 0.8 : 0.12, 0.8, { bright: 1.3 })); const out = mix([b], [tone(1, 2093, 2093, { decay: 4, vol: 0.2 }), 0.3]); reverb(out, SR, { room: 0.8, wet: 0.3 }); return out; },
};

// comic sounds for the wacky incidents
const slide = (f0, f1, sec, vol = 0.5) => { const b = buffer(sec, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const u = i / b.length, f = f0 + (f1 - f0) * (u * u * (3 - 2 * u)); ph = (ph + f / SR) % 1; b[i] = Math.sin(TAU * ph) * vol * Math.min(1, u * 20) * Math.min(1, (1 - u) * 10) + noise() * 0.03; } return b; };
const boing = () => { const b = buffer(0.6, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, f = 180 + 260 * Math.exp(-t * 6) * (1 + 0.3 * Math.sin(TAU * 18 * t)); ph = (ph + f / SR) % 1; b[i] = Math.sin(TAU * ph) * Math.exp(-t * 4) * 0.7; } return b; };
const honk = (f = 330) => { const b = voice(0.35, f, f * 0.97, [[500, 3, 1], [1500, 4, 0.7], [3000, 5, 0.3]], { breath: 0.05 }); return b; };
const ring = () => { const b = buffer(1.0, SR); for (let i = 0; i < b.length; i++) { const t = i / SR, on = Math.floor(t / 0.05) % 2 === 0 && t % 0.5 < 0.4; b[i] = on ? (Math.sin(TAU * 1300 * t) + Math.sin(TAU * 1700 * t)) * 0.25 : 0; } return b; };
const squeak = () => mix([slide(1400, 2200, 0.12, 0.4)], [slide(2200, 1300, 0.15, 0.4), 0.13]);
const pop = () => mix([tone(0.12, 900, 200, { decay: 20, vol: 0.7 })], [sweep(0.05, { from: 3000, to: 1000, vol: 0.6 })]);
const sneeze = () => mix([voice(0.35, 220, 330, VOW.a, { breath: 0.6, env: (u) => u })], [sweep(0.25, { from: 3500, to: 1500, q: 0.6, attack: 0.05, vol: 1, shape: 2 }), 0.35], [voice(0.2, 300, 200, VOW.u, { breath: 0.5 }), 0.4]);
const camera = () => mix([sweep(0.05, { from: 6000, to: 4000, type: 'hp', vol: 0.8 })], [tone(0.25, 3000, 3000, { decay: 15, vol: 0.2 }), 0.05], [sweep(0.2, { from: 1500, to: 4000, q: 2, vol: 0.4 }), 0.06]);
const zap = () => { const b = buffer(0.5, SR); for (let i = 0; i < b.length; i++) { const t = i / SR; b[i] = (rnd() < 0.3 ? noise() : 0) * 0.7 * Math.exp(-t * 5) + Math.sin(TAU * 120 * t) * (Math.sin(TAU * 60 * t) > 0 ? 0.3 : -0.3) * Math.exp(-t * 4); } return b; };
const fanfare = () => { const b = buffer(1.4, SR); [[0, 72], [0.15, 76], [0.3, 79], [0.45, 84]].forEach(([t, n]) => brass(b, SR, t, mtof(n), 0.13, 0.6, { voices: 2 })); return b; };
const GAGS = {
  short: () => mix([slide(900, 250, 0.6)], [boing(), 0.55]), sneeze, phone: ring, mum: () => mix([voice(0.5, 380, 520, VOW.u, { breath: 0.2 })], [voice(0.4, 420, 300, VOW.u, { breath: 0.2 }), 0.5]),
  pigeon: () => { const parts = []; for (let k = 0; k < 3; k++) parts.push([voice(0.18, 500, 420, VOW.u, { breath: 0.3, jitter: 0.08 }), k * 0.22, 0.8]); return mix(...parts); },
  duck: squeak, mascot: () => mix([honk(220)], [honk(260), 0.4], [boing(), 0.8]), ball: () => mix([boing()], [boing(), 0.45, 0.6]),
  banana: () => mix([slide(400, 1600, 0.35)], [punch(0.4, { slap: 0.4, low: 1.4 }), 0.4]), lace: () => mix([slide(700, 300, 0.4)], [pop(), 0.45]),
  tick: () => mix(...Array.from({ length: 6 }, (_, k) => [tone(0.05, 1500, 1500, { wave: 'square', decay: 50, vol: 0.3 }), k * 0.15])),
  selfie: camera, croissant: () => mix([pop()], [voice(0.4, 180, 160, VOW.o, { breath: 0.5 }), 0.15]), mariachi: fanfare, shock: zap,
  mirror: () => mix([tone(0.8, 2637, 2637, { decay: 4, vol: 0.3 })], [tone(0.8, 3951, 3951, { decay: 5, vol: 0.2 }), 0.08]), red: () => mix([honk(180)], [honk(150), 0.3]),
  bow: () => mix([slide(500, 200, 0.5, 0.3)], [voice(0.3, 160, 140, VOW.o, { breath: 0.4 }), 0.2]), boomerang: () => mix([sweep(0.8, { from: 500, to: 2500, q: 3, attack: 0.5, vol: 0.8 })], [punch(0.4), 0.8]),
  paper: () => mix(...Array.from({ length: 5 }, (_, k) => [sweep(0.08, { from: 3000, to: 5000, q: 0.8, vol: 0.5 }), k * 0.09])), lights: () => SFX.lights_out(),
  crown: () => mix([tone(0.6, 1760, 1760, { decay: 5, vol: 0.3 })], [boing(), 0.1]),
  bubble: () => mix([slide(300, 900, 0.9, 0.35)], [pop(), 0.95], [pop(), 1.0]),
  hiccup: () => mix(...Array.from({ length: 3 }, (_, k) => [voice(0.12, 420 + k * 40, 600, VOW.i, { breath: 0.3 }), k * 0.4])),
  disco: () => { const b = buffer(2.2, SR); for (const [t, n] of [[0, 72], [0.25, 76], [0.5, 79], [0.75, 76], [1, 74], [1.25, 77], [1.5, 81], [1.75, 77]]) brass(b, SR, t, mtof(n), 0.2, 0.5, { voices: 2 }); for (let k = 0; k < 9; k++) kick(b, SR, k * 0.25, 0.6); return b; },
  cat: () => mix([voice(0.55, 520, 700, VOW.i, { breath: 0.25, env: (u) => Math.sin(Math.PI * u) })], [voice(0.4, 700, 450, VOW.a, { breath: 0.25 }), 0.4]),
  cake: () => { const b = buffer(2.0, SR); [[0, 67], [0.2, 67], [0.4, 69], [0.7, 67], [1.0, 72], [1.3, 71]].forEach(([t, n]) => brass(b, SR, t, mtof(n), 0.18, 0.5, { voices: 2 })); return b; },
  fly: () => { const b = buffer(1.0, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, f = 220 + 40 * Math.sin(TAU * 7 * t); ph = (ph + f / SR) % 1; b[i] = (ph < 0.5 ? 0.25 : -0.25) * Math.sin(Math.PI * t); } return b; },
  pouch: () => mix(...Array.from({ length: 5 }, (_, k) => [pop(), k * 0.12])),
  roller: () => mix([sweep(0.9, { from: 1200, to: 400, q: 2, attack: 0.1, vol: 0.6 })], [punch(0.3), 0.8]),
  sock: () => mix([honk(140)], [slide(500, 150, 0.6, 0.3), 0.3]),
  egg: () => mix([punch(0.2, { slap: 1.5, low: 0.2 })], [punch(0.2, { slap: 1.5, low: 0.2 }), 0.3], [squeak(), 0.7]),
  squirt: () => mix([honk(330)], [sweep(0.9, { from: 2500, to: 5000, type: 'hp', q: 0.6, attack: 0.1, vol: 0.6 }), 0.2]),
  rabbit: () => mix([sweep(0.4, { from: 300, to: 3000, q: 0.5, attack: 0.05, vol: 0.6 })], [fanfare(), 0.2]),
  box: () => mix(...Array.from({ length: 4 }, (_, k) => [tone(0.08, 500 + k * 40, 480, { wave: 'tri', decay: 30, vol: 0.25 }), k * 0.3])),
  sauce: () => mix(...Array.from({ length: 6 }, (_, k) => [pop(), k * 0.08])),
  sheet: () => mix([voice(0.9, 300, 200, VOW.u, { breath: 0.5, env: (u) => Math.sin(Math.PI * u) })], [sweep(0.8, { from: 600, to: 2000, q: 0.6, attack: 0.5, vol: 0.4 }), 0.3]),
  unravel: () => mix([sweep(1.2, { from: 2000, to: 500, q: 2, attack: 0.1, vol: 0.5 })], [boing(), 1.0]),
  garlic: () => mix([voice(0.5, 220, 140, VOW.e, { breath: 0.5 })], [honk(150), 0.4]),
  squeak: () => mix(...Array.from({ length: 3 }, (_, k) => [slide(900 + k * 200, 1400, 0.25, 0.35), k * 0.3])),
  souffle: () => mix([slide(300, 900, 0.8, 0.3)], [slide(900, 150, 0.7, 0.35), 1.0]),
  vacuum: () => mix([sweep(1.6, { from: 200, to: 1400, q: 0.7, attack: 0.3, vol: 0.7 })], [pop(), 1.5]),
  photos: () => mix(...Array.from({ length: 4 }, (_, k) => [camera(), k * 0.35])),
  parrot: () => mix([voice(0.25, 900, 1100, VOW.a, { breath: 0.4, jitter: 0.06 })], [voice(0.3, 1000, 800, VOW.o, { breath: 0.4, jitter: 0.06 }), 0.3], [voice(0.25, 1100, 900, VOW.e, { breath: 0.4, jitter: 0.06 }), 0.7]),
  octopus: () => mix(...Array.from({ length: 4 }, (_, k) => [slide(300 - k * 30, 120, 0.25, 0.4), k * 0.2]), [punch(0.3, { slap: 1.2, low: 0.4 }), 0.05]),
  avalanche: () => mix([sweep(1.8, { from: 150, to: 600, type: 'lp', q: 0.7, attack: 0.2, vol: 1 })], [punch(0.6, { low: 2 }), 0.3], [punch(0.5, { low: 2 }), 0.9]),
  alien: () => mix(...Array.from({ length: 5 }, (_, k) => [tone(0.12, 600 + (k % 2) * 500, 900 + (k % 2) * 400, { wave: 'square', decay: 10, vol: 0.25 }), k * 0.16])),
  explosion: () => mix([punch(1, { low: 2.5, slap: 0.6 })], [sweep(1.2, { from: 2000, to: 200, q: 0.5, attack: 0.02, vol: 0.9 }), 0.02]),
  bass: () => { const b = buffer(2.0, SR); for (let k = 0; k < 8; k++) kick(b, SR, k * 0.25, 1); return b; },
  swarm: () => { const b = buffer(1.6, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, f = 240 + 30 * Math.sin(TAU * 11 * t) + 20 * Math.sin(TAU * 3 * t); ph = (ph + f / SR) % 1; b[i] = (ph < 0.5 ? 0.22 : -0.22) * Math.sin(Math.PI * t / 1.6); } return b; },
  stuffing: () => mix(...Array.from({ length: 5 }, (_, k) => [sweep(0.15, { from: 800, to: 400, q: 0.5, vol: 0.5 }), k * 0.15])),
  yellowcard: () => mix([tone(0.25, 2800, 2800, { wave: 'square', decay: 2, vol: 0.25 })], [tone(0.5, 2800, 2600, { wave: 'square', decay: 2, vol: 0.25 }), 0.35], [honk(160), 0.9]),
  lullaby: () => { const b = buffer(2.2, SR); [[0, 79], [0.4, 76], [0.8, 79], [1.2, 76], [1.6, 72]].forEach(([t, n]) => brass(b, SR, t, mtof(n), 0.35, 0.35, { voices: 1 })); return b; },
};

// the boxers' attack cues (one family per boxer)
const CUES = {
  tick: () => tone(0.05, 1500, 1500, { wave: 'square', decay: 50, vol: 0.3 }), tock: () => mix([tone(0.07, 700, 700, { wave: 'square', decay: 40, vol: 0.35 })], [tone(0.07, 1050, 1050, { wave: 'square', decay: 40, vol: 0.2 }), 0.07]),
  breath: () => mix([sweep(0.5, { from: 700, to: 1100, q: 0.6, attack: 0.5, vol: 0.8 })], [tone(0.12, 4200, 4200, { vol: 0.08 })]),
  whirr: () => mix(...[0, 1, 2].map((k) => [sweep(0.06, { from: 1400 + k * 300, to: 1600 + k * 300, q: 2, vol: 0.8 }), k * 0.07])),
  stamp: () => mix([tone(0.12, 110, 55, { wave: 'square', decay: 15, vol: 0.6 })], [sweep(0.05, { from: 2500, to: 2500, type: 'hp', vol: 0.5 })]),
  wind: () => sweep(0.8, { from: 600, to: 300, type: 'lp', q: 0.5, attack: 0.4, vol: 0.8 }),
  heel: () => mix([sweep(0.04, { from: 3500, to: 3500, type: 'hp', q: 2, vol: 0.9 })], [sweep(0.04, { from: 3000, to: 3000, type: 'hp', q: 2, vol: 0.7 }), 0.06]),
  zap: () => mix([tone(0.08, 1800, 540, { wave: 'saw', decay: 10, vol: 0.3 })], [sweep(0.06, { from: 4000, to: 4000, type: 'hp', vol: 0.4 })]),
  charge: () => tone(0.6, 140, 1120, { wave: 'saw', decay: 0.5, vol: 0.3 }),
  glass: () => mix([tone(0.25, 2600, 2600, { decay: 10, vol: 0.35 })], [tone(0.18, 3900, 3900, { decay: 14, vol: 0.2 })]),
  stomp: () => mix([tone(0.25, 60, 36, { decay: 8, vol: 1 })], [sweep(0.15, { from: 200, to: 120, q: 0.7, vol: 0.7 })]),
  blade: () => mix([sweep(0.14, { from: 4000, to: 6000, q: 3, vol: 0.6 })], [tone(0.12, 3000, 3900, { wave: 'tri', decay: 10, vol: 0.2 })]),
  blink: () => mix([sweep(0.08, { from: 5000, to: 5000, type: 'hp', vol: 0.4 })], [tone(0.1, 2400, 960, { wave: 'saw', decay: 12, vol: 0.3 }), 0.3]),
  clank: () => SFX.clank(), hush: () => sweep(0.5, { from: 2500, to: 3000, type: 'hp', q: 0.8, attack: 0.3, vol: 0.5 }),
  gong: () => mix([tone(0.9, 196, 192, { decay: 3, vol: 0.6 })], [tone(0.6, 293, 293, { wave: 'tri', decay: 5, vol: 0.2 })]),
  fermata: () => tone(0.7, 330, 495, { wave: 'tri', decay: 2, vol: 0.4 }),
  honk: () => honk(300), boing: () => boing(),
  pouf: () => mix([sweep(0.4, { from: 300, to: 3000, q: 0.5, attack: 0.05, vol: 0.7, shape: 2 })], [tone(0.3, 1800, 2400, { wave: 'tri', decay: 8, vol: 0.2 }), 0.05]),
};

// 2.0: the elements, the final boss's arm lock, the soap ring, the KO finishes and voices.
// Made last, from their own seed, so the files above never change when these are tuned.
const NEW = {
  punch_ice: () => mix([punch(0.6)], [tone(0.5, 2600, 3400, { decay: 7, vol: 0.25 }), 0.01], [sweep(0.3, { from: 6000, to: 4000, type: 'hp', q: 0.6, attack: 0.02, vol: 0.4, shape: 2 }), 0.02]),
  punch_zap: () => mix([punch(0.6)], [CUES.zap(), 0.0, 1.2], [GAGS.shock(), 0.03, 0.6]),
  ice_freeze: () => { const parts = [[sweep(0.7, { from: 3000, to: 7000, type: 'hp', q: 0.7, attack: 0.1, vol: 0.5 })]]; for (let k = 0; k < 12; k++) parts.push([tone(0.08, 3000 + rnd() * 3000, 2800, { decay: 30, vol: 0.18 }), k * 0.05]); parts.push([tone(0.9, 1568, 1580, { decay: 4, vol: 0.18 }), 0.2]); return mix(...parts); },
  ice_shatter: () => mix([SFX.glass_break()], [punch(0.7, { slap: 0.5 })], [tone(1.0, 2093, 2093, { decay: 3, vol: 0.15 }), 0.1]),
  zap_shock: () => { const b = buffer(0.8, SR); for (let i = 0; i < b.length; i++) { const t = i / SR, buzz = Math.sign(Math.sin(TAU * 110 * t)) * 0.25 + (rnd() < 0.35 ? noise() * 0.5 : 0); b[i] = buzz * (0.6 + 0.4 * Math.sin(TAU * 13 * t)) * Math.exp(-t * 2.5); } return b; },
  arm_lock: () => mix([SFX.whistle()], [punch(0.4, { slap: 0.3, low: 1.4 }), 0.42], [slide(500, 200, 0.35, 0.35), 0.48], [voice(0.4, 300, 420, VOW.a, { breath: 0.3 }), 0.5, 0.7]),
  arm_shake: () => mix([sweep(0.1, { from: 700, to: 1400, q: 1.5, attack: 0.2, vol: 0.5 })], [tone(0.08, 400, 300, { wave: 'tri', decay: 30, vol: 0.2 })]),
  arm_free: () => mix([pop()], [tone(0.5, 1046, 1568, { wave: 'tri', decay: 5, vol: 0.35 }), 0.05], [tone(0.4, 2093, 2093, { decay: 7, vol: 0.2 }), 0.15]),
  slip: () => mix([slide(800, 2600, 0.3, 0.35)], [squeak(), 0.05, 0.7], [sweep(0.4, { from: 1500, to: 600, q: 0.8, attack: 0.2, vol: 0.4 }), 0.1]),
  slide_long: () => mix([sweep(0.9, { from: 2400, to: 900, q: 2, attack: 0.1, vol: 0.45 })], [slide(1600, 900, 0.8, 0.15)]),
  splash: () => mix(...Array.from({ length: 6 }, (_, k) => [pop(), k * 0.04, 0.5]), [sweep(0.5, { from: 3000, to: 900, q: 0.5, attack: 0.02, vol: 0.6, shape: 2 })]),
  windmill: () => mix(...Array.from({ length: 4 }, (_, k) => [sweep(0.12, { from: 500, to: 1500, q: 1.2, attack: 0.5, vol: 0.6 }), k * 0.11])),
  rage: () => mix([voice(0.7, 110, 85, VOW.a, { breath: 0.55, jitter: 0.05 })], [tone(0.7, 60, 50, { decay: 2, vol: 0.5 })]),
  finish_launch: () => mix([punch(1)], [slide(400, 2400, 1.1, 0.3), 0.1], [tone(0.4, 3000, 3000, { decay: 8, vol: 0.2 }), 1.1]),
  finish_flatten: () => mix([punch(0.9, { low: 2 })], [slide(600, 120, 0.5, 0.35), 0.05], [honk(120), 0.4]),
  finish_wall: () => mix([sweep(0.4, { from: 300, to: 2500, q: 0.6, attack: 0.7, vol: 0.7 })], [punch(1, { low: 2.2 }), 0.4], [SFX.clank(), 0.45, 0.6], [boing(), 0.6, 0.6]),
  spin_whirl: () => { const b = buffer(1.6, SR); let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, u = t / 1.6, f = 300 + 1500 * u * u; ph = (ph + f / SR) % 1; b[i] = (Math.sin(TAU * ph) * 0.2 + noise() * 0.15) * Math.sin(TAU * (3 + 14 * u) * t) * Math.sin(Math.PI * u); } return b; },
  voice_win: () => mix([voice(0.25, 220, 330, VOW.u, { breath: 0.2 })], [voice(0.5, 330, 300, VOW.a, { breath: 0.2 }), 0.2]),
  voice_lose: () => voice(0.9, 260, 140, VOW.o, { breath: 0.35, env: (u) => Math.min(1, u * 8) * (1 - u) }),
  voice_oops: () => mix([voice(0.2, 400, 520, VOW.o, { breath: 0.3 })], [voice(0.3, 520, 300, VOW.a, { breath: 0.3 }), 0.2]),
  voice_effort: () => voice(0.3, 180, 120, VOW.a, { breath: 0.45, env: (u) => Math.min(1, u * 10) * (1 - u) }),
  super_ice: () => mix([SFX.super_cutin()], [NEW.ice_freeze(), 0.4]),
  super_zap: () => mix([SFX.super_cutin()], [NEW.zap_shock(), 0.35]),
  cue_whistle: () => SFX.whistle(),
};

const NEW_ONLY = process.argv.includes('--sfx'); // only the 2.0 sounds (the rest is unchanged)
if (!NEW_ONLY) for (const [id, f] of Object.entries(SFX)) wav(join(ROOT, 'sfx', `${id}.wav`), f(), SR, id === 'crowd' ? [0, f === SFX.crowd ? Math.floor(7 * SR) : 0] : null);
if (!NEW_ONLY) for (const [id, f] of Object.entries(GAGS)) wav(join(ROOT, 'sfx', `gag_${id}.wav`), f(), SR);
if (!NEW_ONLY) for (const [id, f] of Object.entries(CUES)) wav(join(ROOT, 'sfx', `cue_${id}.wav`), f(), SR);
seed = 20261210;
for (const [id, f] of Object.entries(NEW)) wav(join(ROOT, 'sfx', `${id}.wav`), f(), SR);
if (process.argv.includes('--sfx')) { console.log(`sfx only: ${Object.keys(NEW).length} new`); process.exit(0); }
const ONLY = process.argv.includes('--themes'); // only the circuit themes (the rest is unchanged)
for (const [id, f] of Object.entries(ONLY ? THEMES : { fight: fightTheme, title: titleTheme, victory: victoryTheme, defeat: defeatTheme, ...THEMES })) {
  const t0 = Date.now(), m = f();
  wav(join(ROOT, 'music', `${id}.wav`), m.buf, m.sr, m.loop ?? null);
  console.log(`music/${id}.wav ${(m.buf.length / m.sr).toFixed(1)} s (${Date.now() - t0} ms)`);
}
console.log(`sfx: ${Object.keys(SFX).length + Object.keys(GAGS).length + Object.keys(CUES).length + Object.keys(NEW).length} files`);
