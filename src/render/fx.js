/**
 * Impact effects: bursts, shock rings, sparks, sweat, speed lines, screen shake and flashes.
 * Effects stay short and are drawn semi-transparent so they never hide the opponent's cues.
 */
export class Fx {
  constructor(rand = Math.random) {
    this.rand = rand; this.parts = []; this.trauma = 0; this.flash = 0; this.flashColor = '255,255,255';
    this.vignette = 0; this.speed = 0;
  }

  /** @param {number} power 0..1 */
  impact(x, y, power, color = '#ffe27a') {
    this.parts.push({ k: 'burst', x, y, life: 1, max: 0.22 + power * 0.18, r: 40 + power * 70, color, rot: this.rand() * 6 });
    this.parts.push({ k: 'ring', x, y, life: 1, max: 0.3, r: 30 + power * 120 });
    const n = 8 + Math.round(power * 14);
    for (let i = 0; i < n; i++) {
      const a = this.rand() * Math.PI * 2, v = 300 + this.rand() * 700 * (0.5 + power);
      this.parts.push({ k: 'spark', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: 1, max: 0.25 + this.rand() * 0.2, color });
    }
    for (let i = 0; i < 4 + power * 6; i++) {
      const a = -Math.PI / 2 + (this.rand() - 0.5) * 2.4, v = 150 + this.rand() * 300;
      this.parts.push({ k: 'drop', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: 1, max: 0.6 + this.rand() * 0.3 });
    }
    this.shake(0.25 + power * 0.55);
  }

  shake(t) { this.trauma = Math.min(1, this.trauma + t); }
  flashScreen(a, color = '255,255,255') { this.flash = Math.max(this.flash, a); this.flashColor = color; }

  update(dt) {
    this.trauma = Math.max(0, this.trauma - dt * 2.2);
    this.flash = Math.max(0, this.flash - dt * 4);
    this.vignette = Math.max(0, this.vignette - dt * 1.6);
    this.speed = Math.max(0, this.speed - dt * 2.5);
    for (const p of this.parts) {
      p.life -= dt / p.max;
      if (p.vx !== undefined) { p.x += p.vx * dt; p.y += p.vy * dt; p.vy += (p.k === 'drop' ? 1400 : 0) * dt; p.vx *= 0.9; if (p.k === 'spark') p.vy *= 0.9; }
    }
    this.parts = this.parts.filter((p) => p.life > 0);
  }

  /** @returns {{x:number,y:number}} camera offset for this frame */
  cameraShake(time) {
    const s = this.trauma * this.trauma * 22;
    return { x: Math.sin(time * 91) * s, y: Math.cos(time * 77) * s };
  }

  /** @param {CanvasRenderingContext2D} ctx */
  draw(ctx) {
    ctx.save();
    for (const p of this.parts) {
      const t = 1 - p.life;
      if (p.k === 'burst') {
        ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.rot);
        ctx.globalAlpha = Math.min(1, p.life * 1.6) * 0.9;
        const r = p.r * (0.5 + t * 0.7);
        ctx.beginPath();
        for (let i = 0; i < 16; i++) { const rr = i % 2 ? r * 0.42 : r; const a = (i / 16) * Math.PI * 2; ctx.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); }
        ctx.closePath(); ctx.fillStyle = p.color; ctx.fill();
        ctx.lineWidth = 4; ctx.strokeStyle = '#fff'; ctx.stroke();
        ctx.restore();
      } else if (p.k === 'ring') {
        ctx.globalAlpha = p.life * 0.7; ctx.lineWidth = 6 * p.life; ctx.strokeStyle = '#fff';
        ctx.beginPath(); ctx.arc(p.x, p.y, p.r * t + 10, 0, Math.PI * 2); ctx.stroke();
      } else if (p.k === 'spark') {
        ctx.globalAlpha = p.life; ctx.strokeStyle = p.color; ctx.lineWidth = 4; ctx.lineCap = 'round';
        ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(p.x - p.vx * 0.03, p.y - p.vy * 0.03); ctx.stroke();
      } else if (p.k === 'drop') {
        ctx.globalAlpha = p.life * 0.8; ctx.fillStyle = '#cfeaff';
        ctx.beginPath(); ctx.arc(p.x, p.y, 4, 0, Math.PI * 2); ctx.fill();
      }
    }
    ctx.restore();
  }

  /** Full-screen layers: speed lines, red vignette, flash. */
  drawOverlay(ctx, time) {
    if (this.speed > 0) {
      ctx.save(); ctx.globalAlpha = Math.min(0.55, this.speed); ctx.strokeStyle = '#fff'; ctx.lineWidth = 3;
      for (let i = 0; i < 48; i++) {
        const a = (i / 48) * Math.PI * 2 + Math.sin(time * 40 + i) * 0.02, r1 = 380 + ((i * 53) % 90), r2 = 900;
        ctx.beginPath(); ctx.moveTo(640 + Math.cos(a) * r1, 320 + Math.sin(a) * r1); ctx.lineTo(640 + Math.cos(a) * r2, 320 + Math.sin(a) * r2); ctx.stroke();
      }
      ctx.restore();
    }
    if (this.vignette > 0) {
      const g = ctx.createRadialGradient(640, 360, 250, 640, 360, 760);
      g.addColorStop(0, 'rgba(200,0,0,0)'); g.addColorStop(1, `rgba(200,0,20,${this.vignette * 0.55})`);
      ctx.fillStyle = g; ctx.fillRect(0, 0, 1280, 720);
    }
    if (this.flash > 0) { ctx.fillStyle = `rgba(${this.flashColor},${this.flash * 0.35})`; ctx.fillRect(0, 0, 1280, 720); }
  }
}
