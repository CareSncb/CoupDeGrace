import { circuitUnlocked, requiredCircuit, opponentUnlocked } from '../data/roster.js';
import { text, hint } from './hud.js';
import { drawBoxer } from '../render/rig.js';

/** Title, opponent card, result and pause screens (canvas-drawn, keyboard/gamepad driven). */

function backdrop(ctx, t, hue = 260) {
  const g = ctx.createLinearGradient(0, 0, 1280, 720);
  g.addColorStop(0, `hsl(${hue},45%,10%)`); g.addColorStop(1, `hsl(${hue + 40},55%,6%)`);
  ctx.fillStyle = g; ctx.fillRect(0, 0, 1280, 720);
  ctx.save(); ctx.globalAlpha = 0.08; ctx.strokeStyle = '#fff'; ctx.lineWidth = 40;
  for (let i = -4; i < 14; i++) { const x = i * 140 + ((t * 40) % 140); ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x - 300, 720); ctx.stroke(); }
  ctx.restore();
}

function idlePose(t, face) {
  const b = Math.sin(t * 3) * 4;
  return { x: 0, y: b, lean: 0, twist: Math.sin(t * 1.5) * 0.1, headX: 0, headY: b * 0.4, headRot: 0, crouch: 0, squash: 1, flash: 0, time: t,
    face, gL: { x: 96, y: -190, z: 1 }, gR: { x: -96, y: -190, z: 1 } };
}

export function drawTitle(ctx, t, s) {
  backdrop(ctx, t);
  const pulse = 1 + Math.sin(t * 3) * 0.02;
  ctx.save(); ctx.translate(640, 220); ctx.scale(pulse, pulse); ctx.rotate(-0.05);
  text(ctx, 'COUP DE GRÂCE', 0, 0, 120, '#ffe27a', 'center', 900, 16);
  ctx.restore();
  text(ctx, 'BOXE ARCADE', 640, 320, 34, '#ff7be0', 'center', 800, 6);
  text(ctx, 'Difficulté', 640, 420, 28, '#ffffff');
  s.diffs.forEach((d, i) => {
    const sel = i === s.diffIndex;
    text(ctx, (sel ? '◀ ' : '') + d.label + (sel ? ' ▶' : ''), 640 + (i - (s.diffs.length - 1) / 2) * 260, 470, sel ? 38 : 28, sel ? '#9dffe0' : '#8a7fa6');
  });
  if (Math.floor(t * 2) % 2 === 0) text(ctx, hint('ENTRÉE pour commencer', 'A pour commencer'), 640, 580, 34, '#ffffff');
  text(ctx, hint('← → esquive · ↓ garde · Espace se baisser · X / C poings (↑ = visage) · V coup de grâce · Échap pause',
    '◀ ▶ ou L1 R1 esquive · ▼ garde · Y ou L2 se baisser · X / A poings (▲ = visage) · B ou R2 coup de grâce · START pause'), 640, 680, 18, '#bfb4d6', 'center', 600, 3);
}

/** Keep the four existing card slots and move the window with the selection. */
export function cardPosition(index, selected, total) {
  const count = Math.min(4, total);
  const first = Math.max(0, Math.min(selected - 1, total - count));
  if (index < first || index >= first + count) return null;
  return 640 + (index - first - (count - 1) / 2) * 310;
}

export function drawCircuits(ctx, t, circuits, sel, beaten) {
  backdrop(ctx, t, 220);
  text(ctx, 'CHOISIS TON CIRCUIT', 640, 90, 60, '#ffe27a', 'center', 900, 10);
  circuits.forEach((c, i) => {
    const x = cardPosition(i, sel, circuits.length), y = 360, on = i === sel;
    if (x === null) return;
    const open = circuitUnlocked(i, beaten);
    const built = c.opponents.length > 0;
    const done = built && c.opponents.filter((o) => beaten[o.id]).length;
    ctx.save(); ctx.translate(x, y + (on ? Math.sin(t * 4) * 6 : 0)); ctx.scale(on ? 1.08 : 1, on ? 1.08 : 1);
    ctx.fillStyle = open && built ? c.color : '#3a3346'; ctx.strokeStyle = on ? '#ffffff' : '#100a12'; ctx.lineWidth = on ? 8 : 5;
    ctx.beginPath(); ctx.roundRect(-130, -170, 260, 340, 22); ctx.fill(); ctx.stroke();
    ctx.fillStyle = 'rgba(0,0,0,0.25)'; ctx.beginPath(); ctx.roundRect(-110, -60, 220, 200, 14); ctx.fill();
    const label = c.name.replace('Circuit ', '').toUpperCase();
    text(ctx, label, 0, -110, Math.min(40, 340 / label.length), '#100a12', 'center', 900, 0);
    if (!built) { text(ctx, 'BIENTÔT', 0, 20, 34, '#bfb4d6'); text(ctx, `${c.upcoming?.length ?? 4} boxeurs`, 0, 70, 22, '#8a7fa6', 'center', 700, 3); }
    else if (!open) { text(ctx, '🔒', 0, 20, 60, '#ffffff'); text(ctx, 'Termine d’abord', 0, 80, 20, '#bfb4d6', 'center', 700, 3); text(ctx, requiredCircuit(i).name, 0, 106, 18, '#bfb4d6', 'center', 700, 3); }
    else {
      text(ctx, `${done} / ${c.opponents.length}`, 0, 20, 54, '#ffffff');
      text(ctx, done === c.opponents.length ? 'CEINTURE !' : 'victoires', 0, 80, 24, done === c.opponents.length ? '#ffe27a' : '#e8e0f5', 'center', 800, 4);
    }
    ctx.restore();
  });
  text(ctx, (sel + 1) + ' / ' + circuits.length, 640, 590, 23, '#ffffff');
  text(ctx, hint('← → choisir · ENTRÉE valider · ÉCHAP retour', '◀ ▶ choisir · A valider · B retour'), 640, 660, 24, '#bfb4d6', 'center', 600, 3);
}

/** Opponent choice inside a circuit; a boxer not yet reached is a dark silhouette. */
export function drawSelect(ctx, t, circuits, ci, sel, save) {
  const c = circuits[ci];
  backdrop(ctx, t, 300);
  text(ctx, c.name.toUpperCase() + (c.opponents.length > 4 ? ' · ' + (sel + 1) + '/' + c.opponents.length : ''), 640, 70, 50, c.color, 'center', 900, 10);
  c.opponents.forEach((o, i) => {
    const x = cardPosition(i, sel, c.opponents.length), on = i === sel;
    if (x === null) return;
    const open = opponentUnlocked(ci, i, save.beaten);
    ctx.save(); ctx.translate(x, 0);
    ctx.fillStyle = on ? 'rgba(255,255,255,0.12)' : 'rgba(0,0,0,0.25)'; ctx.strokeStyle = on ? '#ffffff' : 'rgba(255,255,255,0.15)'; ctx.lineWidth = 4;
    ctx.beginPath(); ctx.roundRect(-140, 110, 280, 480, 20); ctx.fill(); ctx.stroke();
    ctx.save(); ctx.beginPath(); ctx.roundRect(-140, 110, 280, 480, 20); ctx.clip();
    ctx.translate(0, 500 + (on ? Math.sin(t * 4) * 4 : 0)); ctx.scale(0.62, 0.62);
    if (!open) ctx.filter = 'brightness(0)';
    drawBoxer(ctx, idlePose(t + i, { eyes: 'narrow', mouth: 'smirk', brow: 0.5, look: 0 }), o.look, { view: 'front', sx: 0, sy: 0, scale: 1 });
    ctx.restore();
    if (open) {
      text(ctx, `« ${o.nickname} »`, 0, 470, 30, '#ffe27a', 'center', 900, 6);
      text(ctx, o.name, 0, 506, 20, '#ffffff', 'center', 700, 4);
      if (save.beaten[o.id]) text(ctx, save.best[o.id] ? `✔ ${save.best[o.id].seconds} s` : '✔ battu', 0, 548, 22, '#9dffe0', 'center', 800, 4);
      if (o.champion) text(ctx, 'CHAMPION', 0, 140, 22, '#ffe27a', 'center', 900, 4);
    } else text(ctx, '?', 0, 480, 60, '#8a7fa6');
    ctx.restore();
  });
  const o = c.opponents[sel], open = opponentUnlocked(ci, sel, save.beaten);
  if (open) text(ctx, `Point faible : ${o.weaknessText.split(':')[0].split('.')[0]}…`, 640, 630, 20, '#e8e0f5', 'center', 600, 3);
  text(ctx, open ? hint('← → choisir · ENTRÉE combattre · ÉCHAP retour', '◀ ▶ choisir · A combattre · B retour') : 'Bats d’abord l’adversaire précédent', 640, 680, 22, '#bfb4d6', 'center', 600, 3);
}

export function drawVersus(ctx, t, def, best, circuit, index) {
  backdrop(ctx, t, 340);
  ctx.save(); ctx.translate(360, 520); ctx.scale(1.25, 1.25);
  drawBoxer(ctx, idlePose(t, { eyes: 'narrow', mouth: 'smirk', brow: 0.5, look: 0.5 }), def.look, { view: 'front', sx: 0, sy: 0, scale: 1 });
  ctx.restore();
  text(ctx, `${circuit.name.toUpperCase()} · ADVERSAIRE ${index + 1}${def.champion ? ' · CHAMPION' : ''}`, 980, 110, 24, '#ffb2a8');
  text(ctx, `« ${def.nickname.toUpperCase()} »`, 980, 180, 72, '#ffe27a', 'center', 900, 12);
  text(ctx, def.name, 980, 250, 40, '#ffffff');
  text(ctx, `${def.origin} · ${def.record}`, 980, 298, 24, '#bfb4d6', 'center', 700, 4);
  ctx.font = `italic 600 22px 'Trebuchet MS', sans-serif`; ctx.fillStyle = '#e8e0f5'; ctx.textAlign = 'center';
  wrap(ctx, def.bio, 980, 360, 520, 30);
  text(ctx, `“${def.quote}”`, 980, 470, 26, '#9dffe0', 'center', 700, 4);
  ctx.font = `600 19px 'Trebuchet MS', sans-serif`; ctx.fillStyle = '#ffd0a0'; wrap(ctx, '💡 ' + def.weaknessText, 980, 515, 540, 26);
  if (best) text(ctx, `Ton record : ${best.seconds} s (${best.method})`, 980, 590, 22, '#ffe27a', 'center', 700, 4);
  if (Math.floor(t * 2) % 2 === 0) text(ctx, hint('ENTRÉE : au combat !', 'A : au combat !'), 980, 660, 34, '#ffffff');
}

function wrap(ctx, s, x, y, w, lh) {
  const words = s.split(' '); let line = '', yy = y;
  for (const wd of words) {
    const test = line ? line + ' ' + wd : wd;
    if (ctx.measureText(test).width > w) { ctx.fillText(line, x, yy); line = wd; yy += lh; } else line = test;
  }
  ctx.fillText(line, x, yy);
}

export function drawResult(ctx, t, m) {
  ctx.fillStyle = 'rgba(8,5,16,0.82)'; ctx.fillRect(0, 0, 1280, 720);
  const r = m.result, s = m.stats, win = r.winner === 'player';
  text(ctx, win ? 'VICTOIRE' : 'DÉFAITE', 640, 110, 100, win ? '#ffe27a' : '#ff5a4a', 'center', 900, 14);
  text(ctx, `${r.method} · round ${r.round} · ${r.seconds} s`, 640, 190, 30, '#ffffff');
  if (m.score) text(ctx, `Points : ${m.score.player} – ${m.score.opp}`, 640, 228, 24, '#bfb4d6');
  const acc = s.thrown ? Math.round((s.landed / s.thrown) * 100) : 0;
  const rows = [
    ['Coups portés / lancés', `${s.landed} / ${s.thrown} (${acc} %)`], ['Contres (ripostes)', `${s.counters} (${s.ripostes})`], ['Coups de grâce', s.supers],
    ['Esquives (parfaites)', `${s.dodges} (${s.perfectDodges})`], ['Coups bloqués par lui', s.blocked], ['Coups reçus', s.taken],
    ['Meilleur enchaînement', s.maxCombo], ['Knock-downs infligés / subis', `${s.kdInflicted} / ${s.kdSuffered}`],
  ];
  rows.forEach(([k, v], i) => {
    text(ctx, k, 600, 290 + i * 42, 26, '#bfb4d6', 'right', 700, 4);
    text(ctx, String(v), 640, 290 + i * 42, 28, '#ffffff', 'left', 800, 4);
  });
  if (Math.floor(t * 2) % 2 === 0) text(ctx, win ? hint('ENTRÉE : continuer · ÉCHAP : menu', 'A : continuer · B : menu') : hint('ENTRÉE : revanche · ÉCHAP : menu', 'A : revanche · B : menu'), 640, 660, 30, '#9dffe0');
}

export function drawPause(ctx) {
  ctx.fillStyle = 'rgba(8,5,16,0.7)'; ctx.fillRect(0, 0, 1280, 720);
  text(ctx, 'PAUSE', 640, 300, 100, '#ffffff', 'center', 900, 12);
  text(ctx, hint('Échap : reprendre · Q : abandonner', 'START : reprendre · SELECT : abandonner'), 640, 400, 30, '#bfb4d6');
}
