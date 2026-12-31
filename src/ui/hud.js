/**
 * Fight HUD: health, stamina, super meter, clock, round, combo, popups, speech, count, intros.
 */
/** On-screen control hints: keyboard keys, or gamepad buttons once a pad is used. */
export const HINTS = { pad: false };
/** @returns {string} the keyboard or the gamepad wording */
export const hint = (keys, pad) => (HINTS.pad ? pad : keys);

export const FONT = "'Trebuchet MS', 'Segoe UI', system-ui, sans-serif";
export const arcadeText = () => typeof location === 'undefined' || !new URLSearchParams(location.search).has('vector');

export function text(ctx, s, x, y, size, color, align = 'center', weight = 800, outline = 6) {
  ctx.font = arcadeText() ? `${size}px "Grace Arcade", monospace` : `italic ${weight} ${size}px ${FONT}`;
  ctx.textAlign = align; ctx.textBaseline = 'middle';
  if (outline) { ctx.lineWidth = outline; ctx.strokeStyle = '#0b0712'; ctx.lineJoin = arcadeText() ? 'miter' : 'round'; ctx.strokeText(s, x, y); }
  ctx.fillStyle = color; ctx.fillText(s, x, y);
}

function bar(ctx, x, y, w, h, ratio, ghost, color, flip) {
  ctx.save();
  ctx.fillStyle = '#0b0712';
  if (arcadeText()) { ctx.fillRect(x-5,y-5,w+10,h+10); ctx.fillStyle='#b9c9bf'; ctx.fillRect(x-3,y-3,w+6,h+6); }
  else { ctx.beginPath(); ctx.roundRect(x - 4, y - 4, w + 8, h + 8, 6); ctx.fill(); }
  ctx.fillStyle = '#2b2236'; ctx.fillRect(x, y, w, h);
  const draw = (r, c) => { const ww = w * Math.max(0, Math.min(1, r)); ctx.fillStyle = c; ctx.fillRect(flip ? x + w - ww : x, y, ww, h); };
  draw(ghost, '#f3f0e8');
  draw(ratio, color);
  ctx.fillStyle = 'rgba(255,255,255,0.25)'; ctx.fillRect(x, y, w, h * 0.28);
  if (arcadeText()) { ctx.fillStyle='rgba(0,0,0,0.2)'; ctx.fillRect(x,y+h-5,w,5); }
  ctx.strokeStyle = 'rgba(0,0,0,0.35)'; ctx.lineWidth = 2;
  for (let i = 1; i < 10; i++) { ctx.beginPath(); ctx.moveTo(x + (w * i) / 10, y); ctx.lineTo(x + (w * i) / 10, y + h); ctx.stroke(); }
  ctx.restore();
}

// The same information as the sound cue, including deliberately silent feints.
export function attackHint(m) {
  const { state, move } = m.opp;
  if (m.phase === 'fight' && state === 'recover' && m.player.riposte > 0) return 'RIPOSTE !';
  if (m.phase !== 'fight' || !move || !['telegraph', 'feint'].includes(state)) return '';
  if (state === 'feint' && m.def.feintsSilent) return '';
  if (move.blockable) return 'GARDE';
  const left = move.avoid.includes('dodgeL'), right = move.avoid.includes('dodgeR');
  if (!left && !right) return 'BAISSE-TOI';
  if (!m.diff.coach && move.cue !== 'none') return 'ESQUIVE';
  return left && right ? 'GAUCHE OU DROITE' : left ? 'GAUCHE' : 'DROITE';
}

export class Hud {
  constructor() { this.popups = []; this.ghostP = 1; this.ghostO = 1; this.banner = null; this.countShow = null; }

  popup(s, color, size = 44, y = 300) { this.popups.push({ s, color, size, y, life: 1 }); }

  onEvents(events, m) {
    for (const e of events) {
      switch (e.type) {
        case 'hit':
          if (e.by === 'player' && e.counter) this.popup(m.opp.move?.counterMult >= 3 ? 'COURT-CIRCUIT !' : 'CONTRE !', '#7ef9ff', 64, 270);
          else if (e.by === 'player' && e.super) { if (!e.blow) this.popup(m.t.super.levels[e.level - 1].name + ' !', '#ff7be0', 60, 270); }
          else if (e.by === 'player' && e.armor) this.popup('BLINDÉ', '#cfd8e6', 30, 340);
          else if (e.by === 'player' && e.riposte) this.popup('RIPOSTE !', '#9dffe0', 50, 300);
          else if (e.by === 'player' && e.combo >= 3) this.popup(`${e.combo} COUPS`, '#ffe27a', 40, 330);
          break;
        case 'dodge': this.popup(e.perfect ? 'ESQUIVE PARFAITE' : 'ESQUIVE', e.perfect ? '#9dffe0' : '#d8f5ff', e.perfect ? 40 : 30, 600); break;
        case 'blocked': if (e.by === 'opp') this.popup('BLOQUÉ', '#ffffff', 30, 420); break;
        case 'winded': this.popup('ESSOUFFLÉ !', '#ffb347', 40, 600); break;
        case 'feint': this.popup('FEINTE', '#ffd0a0', 28, 120); break;
        case 'healBroken': this.popup(m.def.lines?.healBroken ?? 'INTERROMPU !', '#ffe27a', 54, 260); break;
        case 'early': this.popup('TROP TÔT !', '#ff9a6a', 44, 600); break;
        case 'chill': this.popup('GELÉ !', '#bfefff', 50, 600); break;
        case 'parried': this.popup('PARÉ !', '#ffd84a', 54, 600); break;
        case 'parryEnd': this.popup('OUVERTE !', '#ffe27a', 40, 260); break;
        case 'armorBroken': this.popup('BLINDAGE BRISÉ !', '#ffffff', 58, 260); break;
        case 'drain': this.popup('JAUGE VOLÉE !', '#c8a8ff', 46, 640); break;
        case 'lightsOut': this.popup('NOIR COMPLET', '#7df9c8', 40, 400); break;
        case 'crash': this.popup(e.say ?? 'OUVERT !', '#ffe27a', 54, 260); break;
        case 'intro': this.banner = { s: `ROUND ${e.round}`, life: 1.6, color: '#ffe27a' }; break;
        case 'bell': if (e.start) this.banner = { s: 'BOXE !', life: 0.9, color: '#ffffff' }; break;
        case 'knockdown': this.banner = { s: e.tko ? 'K.O. TECHNIQUE !' : 'AU TAPIS !', life: 1.6, color: '#ff5a4a' }; break;
        case 'count': this.countShow = { n: e.n, life: 1 }; break;
        case 'getup': this.countShow = null; this.banner = { s: 'IL SE RELÈVE…', life: 1.2, color: '#ffffff' }; if (e.who === 'player') this.banner.s = 'DEBOUT !'; break;
        case 'roundEnd': this.banner = { s: `FIN DU ROUND ${e.round}`, life: 3, color: '#ffffff' }; break;
        case 'matchEnd': this.banner = { s: e.winner === 'player' ? (e.method === 'Décision' ? 'VICTOIRE AUX POINTS' : 'K.O. !') : 'DÉFAITE', life: 99, color: e.winner === 'player' ? '#ffe27a' : '#ff5a4a' }; this.countShow = null; break;
      }
    }
  }

  update(dt, m) {
    for (const p of this.popups) { p.life -= dt * 1.1; p.y -= dt * 30; }
    this.popups = this.popups.filter((p) => p.life > 0);
    if (this.banner) { this.banner.life -= dt; if (this.banner.life <= 0) this.banner = null; }
    if (this.countShow) this.countShow.life = Math.max(0, this.countShow.life - dt * 1.2);
    const pr = m.player.health / m.t.player.health, or = m.opp.health / m.def.health;
    this.ghostP = Math.max(pr, this.ghostP - dt * 0.35); this.ghostO = Math.max(or, this.ghostO - dt * 0.35);
    if (pr > this.ghostP) this.ghostP = pr; if (or > this.ghostO) this.ghostO = or;
  }

  /** @param {CanvasRenderingContext2D} ctx */
  draw(ctx, m, playerName) {
    const p = m.player, T = m.t;
    // top bars
    text(ctx, playerName.toUpperCase(), 60, 34, 26, '#9dffe0', 'left');
    bar(ctx, 60, 54, 440, 26, p.health / T.player.health, this.ghostP, '#2fd6a8', false);
    text(ctx, `${m.def.nickname.toUpperCase()}`, 1220, 34, 26, '#ffb2a8', 'right');
    bar(ctx, 780, 54, 440, 26, m.opp.health / m.def.health, this.ghostO, '#ff5a4a', true);
    for (let i = 0; i < m.opp.knockdowns; i++) { ctx.fillStyle = '#ffe27a'; ctx.beginPath(); ctx.arc(1210 - i * 22, 98, 7, 0, Math.PI * 2); ctx.fill(); }
    for (let i = 0; i < p.knockdowns; i++) { ctx.fillStyle = '#ffe27a'; ctx.beginPath(); ctx.arc(70 + i * 22, 98, 7, 0, Math.PI * 2); ctx.fill(); }
    // stamina
    const st = p.stamina / T.stamina.max;
    ctx.fillStyle = '#0b0712'; ctx.fillRect(58, 88 + 6, 244, 12);
    ctx.fillStyle = p.winded ? (Math.floor(m.frame / 6) % 2 ? '#ff6a3a' : '#7a2a1a') : st < 0.3 ? '#ffb347' : '#f2e6a0';
    ctx.fillRect(60, 96, 240 * st, 8);
    text(ctx, 'ENDURANCE', 310, 100, 16, '#f2e6a0', 'left', 700, 3);
    // clock
    const sec = Math.max(0, Math.ceil(m.timeLeft / 60));
    // compact and see-through: tall boxers and leaps stay readable behind it
    ctx.fillStyle = 'rgba(11,7,18,0.45)'; ctx.beginPath(); ctx.roundRect(588, 6, 104, 56, 10); ctx.fill();
    text(ctx, `${Math.floor(sec / 60)}:${String(sec % 60).padStart(2, '0')}`, 640, 28, 30, sec <= 10 ? '#ff5a4a' : '#ffffff', 'center', 800, 4);
    text(ctx, `ROUND ${m.round}/${T.match.rounds}`, 640, 52, 15, '#ffe27a', 'center', 700, 3);
    // super meter
    const per = T.meter.perCharge;
    for (let i = 0; i < T.meter.charges; i++) {
      const fill = Math.max(0, Math.min(1, (p.meter - i * per) / per));
      const x = 40 + i * 84, y = 676;
      ctx.fillStyle = '#0b0712'; ctx.beginPath(); ctx.roundRect(x - 4, y - 4, 76, 24, 8); ctx.fill();
      ctx.fillStyle = '#2b2236'; ctx.fillRect(x, y, 68, 16);
      const full = fill >= 1;
      ctx.fillStyle = full ? `hsl(${300 + Math.sin(m.frame * 0.2) * 20},100%,65%)` : '#a05cff';
      ctx.fillRect(x, y, 68 * fill, 16);
    }
    text(ctx, p.charges > 0 ? `${T.super.levels[Math.min(p.charges, 3) - 1].name} — V` : 'JAUGE DE GRÂCE', 40, 652, 19, p.charges > 0 ? '#ff9bf0' : '#bfb4d6', 'left', 800, 4);
    const signal = attackHint(m);
    if (signal) text(ctx, signal, 795, 118, 24, signal === 'RIPOSTE !' ? '#9dffe0' : '#ffffff', 'left');
    // speech
    if (m.opp.say) {
      ctx.fillStyle = '#fffdf6'; ctx.strokeStyle = '#0b0712'; ctx.lineWidth = 4;
      ctx.font = `800 22px ${FONT}`;
      const w = Math.min(380, Math.max(200, ctx.measureText(m.opp.say).width + 44)), sz = w >= 380 ? 19 : 22;
      ctx.beginPath(); ctx.roundRect(880, 150, w, 64, 18); ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(900, 206); ctx.lineTo(820, 190); ctx.lineTo(930, 210); ctx.fill();
      text(ctx, m.opp.say, 880 + w / 2, 182, sz, '#1a1020', 'center', 800, 0);
    }
    // popups
    for (const pp of this.popups) { ctx.globalAlpha = Math.min(1, pp.life * 2); text(ctx, pp.s, 640, pp.y, pp.size, pp.color); }
    ctx.globalAlpha = 1;
    // count & getup gauge
    if (m.phase === 'count' && m.down) {
      if (this.countShow) {
        const s = 1 + (1 - this.countShow.life) * 0.2;
        ctx.save(); ctx.translate(640, 330); ctx.scale(s, s);
        text(ctx, String(this.countShow.n), 0, 0, 150, '#ffffff', 'center', 900, 10); ctx.restore();
      }
      if (m.down.who === 'player' && !m.down.tko) {
        text(ctx, hint('RELÈVE-TOI ! MARTÈLE X / C', 'RELÈVE-TOI ! MARTÈLE A / X'), 640, 500, 34, '#ffe27a');
        const r = Math.min(1, m.down.gauge / m.down.need);
        ctx.fillStyle = '#0b0712'; ctx.fillRect(436, 530, 408, 26);
        ctx.fillStyle = '#2fd6a8'; ctx.fillRect(440, 534, 400 * r, 18);
      }
    }
    if (this.banner) {
      const k = Math.min(1, this.banner.life * 3);
      ctx.globalAlpha = k;
      text(ctx, this.banner.s, 640, 330, 92, this.banner.color, 'center', 900, 12);
      ctx.globalAlpha = 1;
    }
  }
}
