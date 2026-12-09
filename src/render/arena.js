/**
 * The venue: dark hall, animated crowd, spotlights, far ropes and the canvas.
 * Excitement (0..1) drives how much the crowd moves and how often flashes go off.
 */
export class Arena {
  /** @param {() => number} rand non-gameplay random (visual only) */
  constructor(rand = Math.random) {
    this.rand = rand; this.excite = 0.2; this.flashes = [];
    const palette = ['#e2574c', '#f2c14e', '#5fb3d9', '#8e6bd6', '#e98ab0', '#6cc49a', '#f08a4b', '#d8d2c4'];
    this.crowd = [];
    for (let row = 0; row < 5; row++) {
      const y = 150 + row * 44, n = 26 + row * 2, sc = 0.75 + row * 0.12;
      for (let i = 0; i < n; i++) {
        this.crowd.push({
          x: (i + (row % 2) * 0.5) / n * 1360 - 40 + (rand() - 0.5) * 12, y, sc, row,
          c: palette[Math.floor(rand() * palette.length)], skin: ['#f1c7a5', '#d39a73', '#a56b48', '#6e4630'][Math.floor(rand() * 4)],
          ph: rand() * Math.PI * 2, sp: 4 + rand() * 4, arms: rand() < 0.3,
        });
      }
    }
  }

  cheer(amount) { this.excite = Math.min(1, this.excite + amount); }

  update(dt) {
    this.excite = Math.max(0.15, this.excite - dt * 0.12);
    if (this.rand() < this.excite * dt * 14) this.flashes.push({ x: this.rand() * 1280, y: 140 + this.rand() * 200, life: 1 });
    for (const f of this.flashes) f.life -= dt * 6;
    this.flashes = this.flashes.filter((f) => f.life > 0);
  }

  /** @param {CanvasRenderingContext2D} ctx */
  draw(ctx, time, camX) {
    const W = 1280, H = 720;
    const bg = ctx.createLinearGradient(0, 0, 0, H);
    bg.addColorStop(0, '#07060d'); bg.addColorStop(0.45, '#1a1230'); bg.addColorStop(1, '#0b0814');
    ctx.fillStyle = bg; ctx.fillRect(0, 0, W, H);

    // crowd (parallax: further rows move less)
    ctx.save();
    for (const p of this.crowd) {
      const px = p.x + camX * (0.25 + p.row * 0.06);
      const bob = Math.max(0, Math.sin(time * p.sp + p.ph)) * 10 * this.excite * p.sc;
      const y = p.y - bob, s = p.sc;
      ctx.globalAlpha = 0.35 + p.row * 0.11;
      ctx.fillStyle = p.c;
      ctx.beginPath(); ctx.roundRect(px - 18 * s, y, 36 * s, 50 * s, 12 * s); ctx.fill();
      ctx.fillStyle = p.skin;
      ctx.beginPath(); ctx.arc(px, y - 10 * s, 12 * s, 0, Math.PI * 2); ctx.fill();
      if (p.arms && this.excite > 0.45) {
        ctx.strokeStyle = p.skin; ctx.lineWidth = 5 * s; ctx.lineCap = 'round';
        ctx.beginPath(); ctx.moveTo(px - 14 * s, y + 6 * s); ctx.lineTo(px - 22 * s, y - 30 * s - bob);
        ctx.moveTo(px + 14 * s, y + 6 * s); ctx.lineTo(px + 22 * s, y - 30 * s - bob); ctx.stroke();
      }
    }
    ctx.globalAlpha = 1;
    for (const f of this.flashes) {
      const g = ctx.createRadialGradient(f.x, f.y, 0, f.x, f.y, 26);
      g.addColorStop(0, `rgba(255,255,255,${f.life})`); g.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.fillStyle = g; ctx.fillRect(f.x - 26, f.y - 26, 52, 52);
    }
    ctx.restore();

    // canvas floor
    const fx = camX * 0.6;
    ctx.beginPath(); ctx.moveTo(140 + fx, 395); ctx.lineTo(1140 + fx, 395); ctx.lineTo(1500, 720); ctx.lineTo(-220, 720); ctx.closePath();
    const fl = ctx.createLinearGradient(0, 395, 0, 720);
    fl.addColorStop(0, '#2c4f6e'); fl.addColorStop(1, '#16283c');
    ctx.fillStyle = fl; ctx.fill();
    // floor emblem
    ctx.save(); ctx.translate(640 + fx * 1.2, 560); ctx.scale(1, 0.28);
    ctx.strokeStyle = 'rgba(240,200,90,0.35)'; ctx.lineWidth = 10;
    ctx.beginPath(); ctx.arc(0, 0, 250, 0, Math.PI * 2); ctx.stroke();
    ctx.lineWidth = 4; ctx.beginPath(); ctx.arc(0, 0, 210, 0, Math.PI * 2); ctx.stroke();
    ctx.restore();

    // far posts and ropes
    const ropes = ['#e9e4d8', '#e23b5a', '#e9e4d8'];
    for (const s of [-1, 1]) {
      const x = 640 + s * 520 + fx;
      ctx.fillStyle = '#c9cfd6'; ctx.fillRect(x - 9, 250, 18, 150);
      ctx.fillStyle = s < 0 ? '#c8302f' : '#2a62c9'; ctx.fillRect(x - 13, 262, 26, 112);
    }
    ropes.forEach((c, i) => {
      const y = 280 + i * 38;
      ctx.strokeStyle = c; ctx.lineWidth = 6;
      ctx.beginPath(); ctx.moveTo(120 + fx, y); ctx.quadraticCurveTo(640 + fx, y + 6, 1160 + fx, y); ctx.stroke();
    });

    // spotlights (additive)
    ctx.save(); ctx.globalCompositeOperation = 'lighter';
    for (const [x, c] of [[640, 'rgba(255,236,200,0.16)'], [320, 'rgba(110,160,255,0.07)'], [960, 'rgba(255,110,170,0.07)']]) {
      const sway = Math.sin(time * 0.4 + x) * 30;
      const g = ctx.createLinearGradient(0, 0, 0, 640);
      g.addColorStop(0, c); g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x - 30 + sway * 0.2, 0); ctx.lineTo(x + 30 + sway * 0.2, 0); ctx.lineTo(x + 330 + sway, 640); ctx.lineTo(x - 330 + sway, 640); ctx.closePath(); ctx.fill();
    }
    ctx.restore();
  }

  /** Soft shadow under a fighter. */
  shadow(ctx, x, y, w) {
    const g = ctx.createRadialGradient(x, y, 0, x, y, w);
    g.addColorStop(0, 'rgba(0,0,0,0.45)'); g.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.save(); ctx.translate(x, y); ctx.scale(1, 0.22); ctx.translate(-x, -y);
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, w, 0, Math.PI * 2); ctx.fill(); ctx.restore();
  }
}
