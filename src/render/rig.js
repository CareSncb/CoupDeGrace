/**
 * Procedural cel-shaded boxer, arcade style: flat colours, one hard shadow tone, white glints,
 * thick ink outlines, a big expressive head. No sprites: everything is drawn from a pose.
 * Coordinates: origin at the waist, y up is negative. view 'front' (opponent) or 'back' (player).
 */

const INK = '#100a12';
const LINE = 5;

/** Two-bone IK. @returns {{x:number,y:number}} elbow position */
function solveElbow(sx, sy, gx, gy, a, b, bendSign) {
  const dx = gx - sx, dy = gy - sy;
  const d = Math.min(Math.hypot(dx, dy), a + b - 0.01);
  const ang = Math.atan2(dy, dx);
  const cos = (a * a + d * d - b * b) / (2 * a * d || 1);
  const off = Math.acos(Math.max(-1, Math.min(1, cos))) * bendSign;
  return { x: sx + Math.cos(ang + off) * a, y: sy + Math.sin(ang + off) * a };
}

export function lighten(hex, k) { return mix(hex, '#ffffff', k); }
export function darken(hex, k) { return mix(hex, '#000000', k); }
function mix(a, b, k) {
  const pa = parseInt(a.slice(1), 16), pb = parseInt(b.slice(1), 16);
  const c = (s) => Math.round(((pa >> s) & 255) * (1 - k) + ((pb >> s) & 255) * k);
  return `rgb(${c(16)},${c(8)},${c(0)})`;
}

/**
 * Cel fill: base colour, a hard shadow crescent away from the key light (upper left), ink outline.
 * @param {() => void} path builds the current path
 */
function cel(ctx, path, base, shade, sx = 9, sy = 7, outline = LINE) {
  path(); ctx.fillStyle = shade; ctx.fill();
  ctx.save(); path(); ctx.clip();
  ctx.translate(-sx, -sy); path(); ctx.fillStyle = base; ctx.fill();
  ctx.restore();
  // A clipped, stepped interior highlight makes limbs and gloves read as small raster volumes.
  if (Math.abs(sx)+Math.abs(sy) > 3) {
    ctx.save(); path(); ctx.clip();
    ctx.translate(-sx*2.7,-sy*2.7); path();
    ctx.fillStyle = 'rgba(255,244,218,0.14)'; ctx.fill();
    ctx.restore();
  }
  if (outline) { path(); ctx.lineWidth = outline; ctx.strokeStyle = INK; ctx.stroke(); }
}

function limbPath(ctx, x1, y1, x2, y2, w1, w2) {
  const ang = Math.atan2(y2 - y1, x2 - x1), nx = -Math.sin(ang), ny = Math.cos(ang);
  ctx.beginPath();
  ctx.moveTo(x1 + nx * w1, y1 + ny * w1);
  ctx.lineTo(x2 + nx * w2, y2 + ny * w2);
  ctx.arc(x2, y2, w2, ang + Math.PI / 2, ang - Math.PI / 2, true);
  ctx.lineTo(x1 - nx * w1, y1 - ny * w1);
  ctx.arc(x1, y1, w1, ang - Math.PI / 2, ang + Math.PI / 2, true);
  ctx.closePath();
}

function limb(ctx, x1, y1, x2, y2, w1, w2, look) {
  cel(ctx, () => limbPath(ctx, x1, y1, x2, y2, w1, w2), look.skin, look.skinShade, 6, 4);
}

function glovePath(ctx, x, y, r) { ctx.beginPath(); ctx.ellipse(x, y, r * 1.04, r * 1.12, 0, 0, Math.PI * 2); }

function glove(ctx, G, look, glow, back) {
  const { x, y, z } = G, r = 32 * z;
  if (glow) {
    ctx.save();
    const halo = ctx.createRadialGradient(x, y, r * 0.8, x, y, r * (2.2 + glow.amount));
    halo.addColorStop(0, glow.color); halo.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.globalAlpha = 0.35 + 0.5 * glow.amount;
    ctx.fillStyle = halo; ctx.beginPath(); ctx.arc(x, y, r * (2.2 + glow.amount), 0, Math.PI * 2); ctx.fill();
    ctx.globalAlpha = 0.6 + 0.4 * glow.amount;
    ctx.strokeStyle = glow.color; ctx.lineWidth = 6;
    ctx.beginPath(); ctx.arc(x, y, r * (1.25 + (1 - glow.amount) * 1.4), 0, Math.PI * 2); ctx.stroke();
    ctx.restore();
  }
  // smear: ghost gloves trailing behind a fast glove
  const sp = Math.hypot(G.vx, G.vy);
  if (sp > 1500) {
    ctx.save();
    for (let i = 2; i >= 1; i--) {
      ctx.globalAlpha = 0.16 / i;
      glovePath(ctx, x - G.vx * 0.008 * i, y - G.vy * 0.008 * i, r * (1 - 0.08 * i));
      ctx.fillStyle = look.gloves; ctx.fill();
    }
    ctx.restore();
  }
  cel(ctx, () => glovePath(ctx, x, y, r), look.gloves, darken(look.gloves, 0.4), r * 0.28, r * 0.22);
  // thumb
  const tx = x + (back ? -0.62 : 0.62) * r;
  cel(ctx, () => { ctx.beginPath(); ctx.ellipse(tx, y - r * 0.02, r * 0.3, r * 0.52, back ? -0.3 : 0.3, 0, Math.PI * 2); }, look.gloves, darken(look.gloves, 0.4), r * 0.1, r * 0.1, LINE - 1);
  // cuff with lace
  cel(ctx, () => { ctx.beginPath(); ctx.roundRect(x - r * 0.64, y + r * 0.74, r * 1.28, r * 0.46, r * 0.12); }, look.gloveTrim, darken(look.gloveTrim, 0.3), 4, 3, LINE - 1);
  // glint
  ctx.fillStyle = '#ffffff';
  ctx.beginPath(); ctx.ellipse(x - r * 0.38, y - r * 0.5, r * 0.26, r * 0.12, -0.6, 0, Math.PI * 2); ctx.fill();
  ctx.beginPath(); ctx.arc(x - r * 0.08, y - r * 0.7, r * 0.07, 0, Math.PI * 2); ctx.fill();
}

function arm(ctx, P, side, look, glow, back) {
  const sh = look.shoulders;
  const sx = side * 92 * sh + P.twist * 18, sy = -206;
  // front view: his right glove is on screen-left; back view: the player's left glove is on screen-left
  const G = back ? (side < 0 ? P.gL : P.gR) : (side < 0 ? P.gR : P.gL);
  const e = solveElbow(sx, sy, G.x, G.y, 80, 76, back ? -side : side);
  limb(ctx, sx, sy, e.x, e.y, 25 * sh, 19, look);
  limb(ctx, e.x, e.y, G.x, G.y, 19, 15 * Math.min(1.4, G.z), look);
  glove(ctx, G, look, glow && (glow.side === side || glow.side === 0) ? glow : null, back);
}

function torsoPath(ctx, P, look) {
  const W = 96 * look.shoulders, tw = P.twist * 18, b = look.belly * 30;
  ctx.beginPath();
  ctx.moveTo(-W + tw, -214);
  ctx.quadraticCurveTo(0 + tw, -236, W + tw, -214);
  ctx.quadraticCurveTo(W + 16 + tw, -150, 66 + b * 0.4, -72);
  ctx.quadraticCurveTo(68 + b, -22, 58, 0);
  ctx.lineTo(-58, 0);
  ctx.quadraticCurveTo(-68 - b, -22, -66 - b * 0.4, -72);
  ctx.quadraticCurveTo(-W - 16 + tw, -150, -W + tw, -214);
  ctx.closePath();
}

/** Flat muscle shadows (pecs, abs) or back blades. */
function muscles(ctx, P, look, back) {
  const t = P.twist * 18;
  ctx.fillStyle = look.skinShade;
  ctx.strokeStyle = INK; ctx.lineWidth = 3; ctx.lineCap = 'round';
  if (back) {
    ctx.beginPath(); ctx.moveTo(t, -205); ctx.quadraticCurveTo(t * 0.5 + 4, -110, 0, -20); ctx.stroke();
    for (const s of [-1, 1]) {
      ctx.beginPath(); ctx.moveTo(s * 28 + t, -190); ctx.quadraticCurveTo(s * 72 + t, -170, s * 62, -110); ctx.quadraticCurveTo(s * 40, -130, s * 28 + t, -190); ctx.fill();
    }
    return;
  }
  for (const s of [-1, 1]) {
    // pec shadow under each chest plate
    ctx.beginPath(); ctx.moveTo(s * 70 + t, -160); ctx.quadraticCurveTo(s * 36 + t, -122, s * 4 + t, -146);
    ctx.quadraticCurveTo(s * 36 + t, -134, s * 70 + t, -160); ctx.fill();
    ctx.beginPath(); ctx.moveTo(s * 70 + t, -160); ctx.quadraticCurveTo(s * 36 + t, -124, s * 4 + t, -146); ctx.stroke();
  }
  for (let i = 0; i < 3; i++) {
    for (const s of [-1, 1]) {
      ctx.beginPath(); ctx.roundRect(s > 0 ? 4 + t * 0.5 : -26 + t * 0.5, -112 + i * 28, 22, 20, 8);
      ctx.globalAlpha *= 0.55; ctx.fill(); ctx.globalAlpha /= 0.55;
    }
  }
  ctx.beginPath(); ctx.moveTo(t * 0.5, -118); ctx.lineTo(0, -30); ctx.stroke();
  ctx.beginPath(); ctx.arc(t * 0.3, -40, 3, 0, Math.PI * 2); ctx.fillStyle = INK; ctx.fill();
}

function face(ctx, P, look) {
  const F = P.face;
  ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  // brows: thick wedges
  const bl = F.brow ?? 0;
  ctx.fillStyle = look.hair;
  for (const s of [-1, 1]) {
    const inner = -22 + bl * 7, outer = -28 - bl * 4 - (look.brows === 'arched' ? 6 : 0);
    ctx.beginPath(); ctx.moveTo(s * 6, inner); ctx.quadraticCurveTo(s * 20, outer - 8, s * 36, outer + 2);
    ctx.lineTo(s * 34, outer + 9); ctx.quadraticCurveTo(s * 20, outer + 2, s * 7, inner + 7); ctx.closePath();
    ctx.fill(); ctx.lineWidth = 2.5; ctx.strokeStyle = INK; ctx.stroke();
  }
  // eyes
  ctx.lineWidth = 3.5; ctx.strokeStyle = INK;
  for (const s of [-1, 1]) {
    const ex = s * 19, ey = -8;
    if (F.eyes === 'closed') { ctx.beginPath(); ctx.moveTo(ex - 10, ey); ctx.quadraticCurveTo(ex, ey + 6, ex + 10, ey); ctx.stroke(); }
    else if (F.eyes === 'x') { ctx.lineWidth = 4.5; ctx.beginPath(); ctx.moveTo(ex - 8, ey - 8); ctx.lineTo(ex + 8, ey + 8); ctx.moveTo(ex + 8, ey - 8); ctx.lineTo(ex - 8, ey + 8); ctx.stroke(); ctx.lineWidth = 3.5; }
    else if (F.eyes === 'dizzy') {
      ctx.beginPath(); ctx.ellipse(ex, ey, 11, 10, 0, 0, Math.PI * 2); ctx.fillStyle = '#fffdf5'; ctx.fill(); ctx.stroke();
      ctx.beginPath();
      for (let k = 0; k < 16; k++) { const a = k * 0.8 + P.time * 9 * s, r = k * 0.55; ctx.lineTo(ex + Math.cos(a) * r, ey + Math.sin(a) * r); }
      ctx.stroke();
    } else {
      const h = F.eyes === 'narrow' ? 4.5 : F.eyes === 'wide' ? 12 : 9;
      ctx.beginPath(); ctx.ellipse(ex, ey, 11, h, 0, 0, Math.PI * 2); ctx.fillStyle = '#fffdf5'; ctx.fill(); ctx.stroke();
      const pr = F.eyes === 'wide' ? 3.5 : Math.min(5.5, h - 1.5);
      ctx.beginPath(); ctx.arc(ex + (F.look ?? 0) * 3, ey + 1, pr, 0, Math.PI * 2); ctx.fillStyle = look.eyes; ctx.fill();
      // heavy upper lid
      ctx.beginPath(); ctx.moveTo(ex - 12, ey - h * 0.3); ctx.quadraticCurveTo(ex, ey - h - 3, ex + 12, ey - h * 0.3); ctx.lineWidth = 5; ctx.stroke(); ctx.lineWidth = 3.5;
    }
  }
  // big nose with a hard shadow
  ctx.fillStyle = look.skinShade;
  ctx.beginPath(); ctx.moveTo(2, -4); ctx.quadraticCurveTo(14, 14, 6, 18); ctx.quadraticCurveTo(-4, 20, -10, 15); ctx.quadraticCurveTo(-2, 12, 2, -4); ctx.fill();
  ctx.beginPath(); ctx.moveTo(-2, -2); ctx.quadraticCurveTo(-14, 14, -8, 17); ctx.quadraticCurveTo(0, 21, 8, 17); ctx.lineWidth = 3; ctx.strokeStyle = INK; ctx.stroke();
  // mouth
  ctx.strokeStyle = INK; ctx.lineWidth = 3.5;
  const my = 36;
  ctx.beginPath();
  switch (F.mouth) {
    case 'open': ctx.ellipse(0, my, 12, 11, 0, 0, Math.PI * 2); ctx.fillStyle = '#4a1016'; ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.ellipse(0, my + 5, 7, 4, 0, 0, Math.PI * 2); ctx.fillStyle = '#d0505a'; ctx.fill(); break;
    case 'ouch': ctx.moveTo(-16, my - 2); ctx.quadraticCurveTo(-6, my - 12, 4, my - 4); ctx.quadraticCurveTo(14, my - 10, 18, my + 2);
      ctx.quadraticCurveTo(2, my + 14, -16, my - 2); ctx.fillStyle = '#4a1016'; ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.rect(-8, my - 6, 14, 5); ctx.fillStyle = '#fff'; ctx.fill(); break;
    case 'grin': ctx.moveTo(-18, my - 6); ctx.quadraticCurveTo(0, my + 14, 18, my - 6); ctx.closePath(); ctx.fillStyle = '#fff'; ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(-15, my - 2); ctx.lineTo(15, my - 2); ctx.lineWidth = 2; ctx.stroke(); break;
    case 'grit': ctx.roundRect(-15, my - 6, 30, 13, 4); ctx.fillStyle = '#fff'; ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(-15, my); ctx.lineTo(15, my); for (let i = -9; i <= 9; i += 6) { ctx.moveTo(i, my - 6); ctx.lineTo(i, my + 7); } ctx.lineWidth = 2; ctx.stroke(); break;
    case 'smirk': ctx.moveTo(-14, my + 1); ctx.quadraticCurveTo(4, my + 6, 16, my - 7); ctx.stroke(); break;
    default: ctx.moveTo(-12, my); ctx.lineTo(12, my); ctx.stroke();
  }
  if (look.moustache) {
    ctx.fillStyle = look.hair; ctx.strokeStyle = INK; ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(0, 22);
    ctx.bezierCurveTo(12, 15, 28, 21, 33, 12); ctx.bezierCurveTo(38, 5, 43, 13, 36, 20);
    ctx.bezierCurveTo(26, 30, 10, 28, 0, 26);
    ctx.bezierCurveTo(-10, 28, -26, 30, -36, 20); ctx.bezierCurveTo(-43, 13, -38, 5, -33, 12);
    ctx.bezierCurveTo(-28, 21, -12, 15, 0, 22);
    ctx.fill(); ctx.stroke();
  }
}

const acc = (look, a) => (look.acc ?? (look.accessory ? [look.accessory] : [])).includes(a);

/** Hair that sits behind the head (long hair, ponytail, bun, afro). */
function hairBack(ctx, P, look) {
  const c = look.hair, sh = darken(look.hair, 0.3), st = look.hairStyle;
  if (st === 'long') cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-44, -30); ctx.bezierCurveTo(-70, 30, -60, 90, -30, 100); ctx.lineTo(30, 100); ctx.bezierCurveTo(60, 90, 70, 30, 44, -30); ctx.closePath(); }, c, sh, 8, 0);
  if (st === 'ponytail') {
    const sw = Math.sin(P.time * 6) * 8 + P.headX * 0.5;
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(30, -40); ctx.bezierCurveTo(80 + sw, -50, 90 + sw, 30, 60 + sw, 70); ctx.bezierCurveTo(66 + sw, 20, 56, -10, 24, -24); ctx.closePath(); }, c, sh, 6, 2);
  }
  if (st === 'bun') cel(ctx, () => { ctx.beginPath(); ctx.arc(0, -64, 22, 0, Math.PI * 2); }, c, sh, 5, 4);
  if (st === 'afro') cel(ctx, () => { ctx.beginPath(); ctx.arc(0, -24, 66, 0, Math.PI * 2); }, c, sh, 10, 8);
}

/** Hair on top of the head. */
function hairFront(ctx, look) {
  const c = look.hair, sh = darken(look.hair, 0.3), st = look.hairStyle ?? 'short';
  const glint = (x1, y1, x2, y2) => { ctx.strokeStyle = 'rgba(255,255,255,0.45)'; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(x1, y1); ctx.quadraticCurveTo((x1 + x2) / 2, y1 - 12, x2, y2); ctx.stroke(); };
  if (st === 'slick') {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-42, -2); ctx.bezierCurveTo(-50, -56, -6, -70, 22, -60); ctx.bezierCurveTo(48, -52, 50, -22, 42, -4);
      ctx.bezierCurveTo(36, -30, 22, -38, 4, -38); ctx.bezierCurveTo(-14, -36, -32, -28, -42, -2); }, c, sh, 4, 4, 4);
    glint(-26, -42, 14, -54);
  } else if (st === 'mohawk') {
    ctx.fillStyle = 'rgba(0,0,0,0.18)'; ctx.beginPath(); ctx.ellipse(0, -36, 40, 20, 0, Math.PI, 0); ctx.fill();
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-14, -40); for (let i = 0; i < 5; i++) { const x = -14 + i * 7; ctx.lineTo(x + 3, -96 + Math.abs(i - 2) * 9); ctx.lineTo(x + 7, -46); } ctx.lineTo(14, -40); ctx.closePath(); }, c, sh, 4, 0, 4);
  } else if (st === 'bald') {
    ctx.strokeStyle = 'rgba(255,255,255,0.6)'; ctx.lineWidth = 5; ctx.beginPath(); ctx.arc(-6, -24, 26, Math.PI * 1.15, Math.PI * 1.5); ctx.stroke();
  } else if (st === 'buzz') {
    ctx.save(); ctx.globalAlpha *= 0.75;
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-41, -6); ctx.bezierCurveTo(-44, -56, 44, -56, 41, -6); ctx.bezierCurveTo(30, -28, -30, -28, -41, -6); }, c, sh, 3, 3, 3);
    ctx.restore();
  } else if (st === 'afro') {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-50, -8); ctx.bezierCurveTo(-60, -80, 60, -80, 50, -8); ctx.bezierCurveTo(30, -36, -30, -36, -50, -8); }, c, sh, 6, 4, 4);
  } else if (st === 'bun' || st === 'ponytail' || st === 'long') {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-43, 0); ctx.bezierCurveTo(-48, -60, 48, -60, 43, 0); ctx.bezierCurveTo(36, -26, 8, -34, 0, -30); ctx.bezierCurveTo(-8, -34, -36, -26, -43, 0); }, c, sh, 4, 4, 4);
    glint(-24, -40, -4, -46);
    if (st === 'long') for (const s of [-1, 1]) cel(ctx, () => { ctx.beginPath(); ctx.moveTo(s * 40, -16); ctx.quadraticCurveTo(s * 52, 30, s * 40, 60); ctx.lineTo(s * 30, 50); ctx.quadraticCurveTo(s * 40, 20, s * 34, -10); ctx.closePath(); }, c, sh, 2, 2, 3);
  } else {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-41, -6); ctx.bezierCurveTo(-46, -58, 46, -58, 41, -6); ctx.bezierCurveTo(30, -30, -30, -30, -41, -6); }, c, sh, 4, 4, 4);
    glint(-24, -40, 8, -48);
  }
}

/** Head accessories, drawn over the face. */
function accessories(ctx, P, look) {
  if (acc(look, 'beard')) {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-38, 4); ctx.bezierCurveTo(-40, 50, -16, 64, 0, 64); ctx.bezierCurveTo(16, 64, 40, 50, 38, 4);
      ctx.bezierCurveTo(30, 30, 18, 26, 0, 26); ctx.bezierCurveTo(-18, 26, -30, 30, -38, 4); }, look.hair, darken(look.hair, 0.3), 4, 3, 3);
  }
  if (acc(look, 'scar')) { ctx.strokeStyle = '#7a2a22'; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(22, -26); ctx.lineTo(34, 6); ctx.moveTo(24, -14); ctx.lineTo(32, -16); ctx.moveTo(27, -4); ctx.lineTo(35, -6); ctx.stroke(); }
  if (acc(look, 'earrings')) for (const s of [-1, 1]) { ctx.beginPath(); ctx.arc(s * 44, 20, 5, 0, Math.PI * 2); ctx.fillStyle = '#f2c14e'; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = INK; ctx.stroke(); }
  if (acc(look, 'headband')) cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-43, -30); ctx.quadraticCurveTo(0, -44, 43, -30); ctx.lineTo(42, -18); ctx.quadraticCurveTo(0, -32, -42, -18); ctx.closePath(); }, look.trim, darken(look.trim, 0.3), 3, 3, 3);
  if (acc(look, 'flower')) {
    for (let i = 0; i < 5; i++) { const a = i * 1.256; cel(ctx, () => { ctx.beginPath(); ctx.arc(-34 + Math.cos(a) * 9, -40 + Math.sin(a) * 9, 7, 0, Math.PI * 2); }, '#ff5a7a', '#c23a5a', 1, 1, 2); }
    ctx.beginPath(); ctx.arc(-34, -40, 5, 0, Math.PI * 2); ctx.fillStyle = '#ffd23f'; ctx.fill();
  }
  if (acc(look, 'freckles')) {
    ctx.fillStyle = darken(look.skin, 0.28);
    for (const s of [-1, 1]) for (const [x, y] of [[20, 10], [27, 15], [16, 18], [30, 7], [24, 22]]) { ctx.beginPath(); ctx.arc(s * x, y, 2.2, 0, Math.PI * 2); ctx.fill(); }
  }
  if (acc(look, 'monocle')) {
    ctx.beginPath(); ctx.arc(-19, -6, 15, 0, Math.PI * 2); ctx.fillStyle = 'rgba(200,230,255,0.25)'; ctx.fill();
    ctx.lineWidth = 4; ctx.strokeStyle = '#c9a14a'; ctx.stroke();
    ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(-32, 4); ctx.quadraticCurveTo(-46, 40, -38, 70); ctx.stroke();
    ctx.fillStyle = '#ffffff'; ctx.beginPath(); ctx.arc(-24, -11, 3, 0, Math.PI * 2); ctx.fill();
  }
  if (acc(look, 'feather')) {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(30, -30); ctx.quadraticCurveTo(62, -70, 56, -112); ctx.quadraticCurveTo(40, -76, 30, -30); }, '#f4f0e6', '#b8b0a0', 3, 0, 3);
    ctx.fillStyle = '#1a1410'; ctx.beginPath(); ctx.moveTo(56, -112); ctx.quadraticCurveTo(52, -96, 46, -88); ctx.quadraticCurveTo(54, -96, 56, -112); ctx.fill();
  }
  if (acc(look, 'goggles')) {
    ctx.fillStyle = '#2b2b2b'; ctx.beginPath(); ctx.roundRect(-46, -40, 92, 10, 4); ctx.fill();
    for (const s of [-1, 1]) {
      cel(ctx, () => { ctx.beginPath(); ctx.arc(s * 19, -36, 15, 0, Math.PI * 2); }, '#8a8f98', '#555a62', 2, 2, 4);
      ctx.beginPath(); ctx.arc(s * 19, -36, 10, 0, Math.PI * 2); ctx.fillStyle = '#7df9ff'; ctx.fill();
      ctx.fillStyle = '#ffffff'; ctx.beginPath(); ctx.arc(s * 19 - 4, -40, 3, 0, Math.PI * 2); ctx.fill();
    }
  }
  if (acc(look, 'mask')) {
    // domino mask with eye holes
    ctx.save(); ctx.fillStyle = '#120c20'; ctx.strokeStyle = INK; ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(-48, -14); ctx.bezierCurveTo(-40, -30, -8, -26, 0, -16); ctx.bezierCurveTo(8, -26, 40, -30, 48, -14);
    ctx.bezierCurveTo(44, 8, 12, 10, 0, 2); ctx.bezierCurveTo(-12, 10, -44, 8, -48, -14); ctx.closePath();
    for (const s of [-1, 1]) { ctx.moveTo(s * 19 + 11, -6); ctx.ellipse(s * 19, -6, 11, 8, 0, 0, Math.PI * 2); }
    ctx.fill('evenodd'); ctx.stroke();
    ctx.restore();
  }
  if (acc(look, 'crown')) {
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-34, -46); ctx.lineTo(-38, -82); ctx.lineTo(-20, -62); ctx.lineTo(0, -92); ctx.lineTo(20, -62); ctx.lineTo(38, -82); ctx.lineTo(34, -46); ctx.closePath(); }, '#f2c14e', '#b8892a', 4, 3, 4);
    for (const [x, y, c] of [[0, -58, '#ff3b6a'], [-22, -54, '#4fd8ff'], [22, -54, '#4fd8ff']]) { ctx.beginPath(); ctx.arc(x, y, 5, 0, Math.PI * 2); ctx.fillStyle = c; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = INK; ctx.stroke(); }
  }
  if (acc(look, 'toque')) {
    cel(ctx, () => { ctx.beginPath(); ctx.roundRect(-36, -74, 72, 32, 6); }, '#ffffff', '#d6d6dc', 6, 0, 4);
    cel(ctx, () => { ctx.beginPath(); ctx.ellipse(-24, -80, 22, 16, 0, 0, Math.PI * 2); ctx.ellipse(0, -88, 24, 18, 0, 0, Math.PI * 2); ctx.ellipse(24, -80, 22, 16, 0, 0, Math.PI * 2); }, '#ffffff', '#d6d6dc', 6, 4, 4);
  }
}

function head(ctx, P, look, back) {
  const hs = look.headScale ?? 1.2;
  ctx.save();
  ctx.translate(P.headX, -290 + P.headY + P.crouch * 0.5);
  ctx.rotate(P.headRot);
  // impact squash: the head flattens along the blow, then springs back
  const sq = Math.max(-0.3, Math.min(0.3, P.squish ?? 0));
  ctx.scale(hs * (1 + sq), hs * (1 - sq * 0.6));
  const skin = look.skin, shade = look.skinShade;
  if (!back) hairBack(ctx, P, look);
  for (const s of [-1, 1]) cel(ctx, () => { ctx.beginPath(); ctx.ellipse(s * 43, 2, 9, 15, 0, 0, Math.PI * 2); }, skin, shade, 3, 2, 4);
  // head: wide jaw, cel shadow on the right
  const headPath = () => {
    ctx.beginPath();
    ctx.moveTo(-40, -10); ctx.bezierCurveTo(-42, -58, 42, -58, 40, -10);
    ctx.bezierCurveTo(42, 22, 34, 50, 0, 54); ctx.bezierCurveTo(-34, 50, -42, 22, -40, -10); ctx.closePath();
  };
  cel(ctx, headPath, skin, shade, 10, 4);
  if (P.flash > 0) { headPath(); ctx.fillStyle = `rgba(255,70,60,${P.flash * 0.55})`; ctx.fill(); }
  ctx.fillStyle = look.hair; ctx.strokeStyle = INK; ctx.lineWidth = 4;
  if (back) {
    ctx.save(); headPath(); ctx.clip();
    ctx.beginPath(); ctx.rect(-60, -70, 120, 98); ctx.fill();
    ctx.restore(); headPath(); ctx.stroke();
  } else {
    hairFront(ctx, look);
    face(ctx, P, look);
    accessories(ctx, P, look);
  }
  ctx.restore();
}

/**
 * Draws only the opponent's gloves as glowing lights, with the same transform as drawBoxer (lights out).
 * @param {CanvasRenderingContext2D} ctx
 */
export function drawGloveLights(ctx, P, look, o) {
  ctx.save();
  ctx.translate(o.sx + P.x, o.sy + P.y);
  ctx.scale(o.scale, o.scale * (look.height ?? 1));
  ctx.rotate(P.lean); ctx.scale(1, P.squash);
  for (const [side, G] of [[-1, P.gR], [1, P.gL]]) {
    const r = 32 * G.z;
    const g = o.glow && (o.glow.side === side || o.glow.side === 0) ? o.glow : null;
    const halo = ctx.createRadialGradient(G.x, G.y, r * 0.4, G.x, G.y, r * 2.4);
    halo.addColorStop(0, g ? g.color : look.gloves); halo.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.globalAlpha = 0.5 + (g ? 0.5 * g.amount : 0);
    ctx.fillStyle = halo; ctx.beginPath(); ctx.arc(G.x, G.y, r * 2.4, 0, Math.PI * 2); ctx.fill();
    ctx.globalAlpha = 1; ctx.fillStyle = look.gloves; ctx.beginPath(); ctx.ellipse(G.x, G.y, r * 1.04, r * 1.12, 0, 0, Math.PI * 2); ctx.fill();
    if (g) { ctx.strokeStyle = g.color; ctx.lineWidth = 6; ctx.beginPath(); ctx.arc(G.x, G.y, r * (1.25 + (1 - g.amount) * 1.4), 0, Math.PI * 2); ctx.stroke(); }
  }
  ctx.restore();
}

/**
 * Draws one boxer.
 * @param {CanvasRenderingContext2D} ctx
 * @param {object} P pose (see animator.js)
 * @param {object} look colours and build
 * @param {{view:'front'|'back', sx:number, sy:number, scale:number, glow?:object, alpha?:number}} o
 */
export function drawBoxer(ctx, P, look, o) {
  const back = o.view === 'back';
  ctx.save();
  ctx.translate(o.sx + P.x, o.sy + P.y);
  ctx.scale(o.scale, o.scale * (look.height ?? 1));
  ctx.rotate(P.lean);
  ctx.globalAlpha = o.alpha ?? 1;
  ctx.lineJoin = 'round';
  for (const s of [-1, 1]) limb(ctx, s * 36, 20, s * 46, 160, 28, 22, look);
  const shorts = () => { ctx.beginPath(); ctx.moveTo(-68, -14); ctx.lineTo(68, -14); ctx.lineTo(80, 74); ctx.lineTo(8, 82); ctx.lineTo(0, 52); ctx.lineTo(-8, 82); ctx.lineTo(-80, 74); ctx.closePath(); };
  cel(ctx, shorts, look.shorts, darken(look.shorts, 0.35), 12, 6);
  cel(ctx, () => { ctx.beginPath(); ctx.rect(-68, -16, 136, 16); }, look.trim, darken(look.trim, 0.3), 0, 4, 4);

  ctx.save();
  ctx.scale(1, P.squash);
  if (back) { arm(ctx, P, -1, look, o.glow, true); arm(ctx, P, 1, look, o.glow, true); }
  cel(ctx, () => torsoPath(ctx, P, look), look.skin, look.skinShade, 16, 6);
  muscles(ctx, P, look, back);
  if (look.top) {
    // sports top: clipped to the torso, covers the chest
    ctx.save(); torsoPath(ctx, P, look); ctx.clip();
    const tw = P.twist * 18;
    cel(ctx, () => { ctx.beginPath(); ctx.moveTo(-120, -236); ctx.lineTo(120, -236); ctx.lineTo(120, -118); ctx.quadraticCurveTo(tw, back ? -112 : -104, -120, -118); ctx.closePath(); }, look.top, darken(look.top, 0.35), 14, 6, 4);
    ctx.restore();
    torsoPath(ctx, P, look); ctx.lineWidth = LINE; ctx.strokeStyle = INK; ctx.stroke();
  }
  if (P.flash > 0) { torsoPath(ctx, P, look); ctx.fillStyle = `rgba(255,70,60,${P.flash * 0.35})`; ctx.fill(); }
  // neck
  cel(ctx, () => { ctx.beginPath(); ctx.roundRect(-24 * look.neck + P.headX * 0.3, -254 + P.crouch * 0.5, 48 * look.neck, 44, 8); }, look.skin, look.skinShade, 8, 0, 4);
  if (acc(look, 'bowtie') && !back) {
    const bx = P.headX * 0.3, by = -216 + P.crouch * 0.5;
    cel(ctx, () => {
      ctx.beginPath(); ctx.moveTo(bx, by); ctx.lineTo(bx - 24, by - 13); ctx.lineTo(bx - 24, by + 13); ctx.closePath();
      ctx.moveTo(bx, by); ctx.lineTo(bx + 24, by - 13); ctx.lineTo(bx + 24, by + 13); ctx.closePath();
    }, look.trim, darken(look.trim, 0.3), 3, 3, 4);
    cel(ctx, () => { ctx.beginPath(); ctx.arc(bx, by, 6, 0, Math.PI * 2); }, look.trim, darken(look.trim, 0.3), 1, 1, 4);
  }
  head(ctx, P, look, back);
  if (!back) {
    const gloveCue = o.glow?.foot ? null : o.glow;
    arm(ctx, P, -1, look, gloveCue, false); arm(ctx, P, 1, look, gloveCue, false);
    // Bonus circuit kicks: bent knee and advancing boot, with an original foreshortened silhouette.
    const k = Math.abs(P.kick ?? 0), side = Math.sign(P.kick ?? 0);
    if (k > 0.02) {
      const kneeX = side * (44 + 36 * k), kneeY = 54 - 95 * k;
      const footX = side * (62 - 28 * k), footY = 125 - (165 + 210 * (P.kickH ?? 0)) * k;
      limb(ctx, side * 32, 30, kneeX, kneeY, 29, 24, look);
      limb(ctx, kneeX, kneeY, footX, footY, 24, 21, look);
      const boot = look.boots ?? look.shorts;
      const r = 28 + 26 * k;
      if (o.glow?.foot) { ctx.save(); ctx.globalAlpha = 0.35; ctx.fillStyle = o.glow.color; ctx.beginPath(); ctx.arc(footX, footY, r*1.6, 0, Math.PI*2); ctx.fill(); ctx.restore(); }
      cel(ctx, () => { ctx.beginPath(); ctx.ellipse(footX, footY, r, r*1.22, -side*0.14, 0, Math.PI*2); }, boot, darken(boot, 0.4), 8, 8);
      ctx.strokeStyle = look.trim; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(footX-r*0.5,footY-r*0.12); ctx.lineTo(footX+r*0.5,footY-r*0.12); ctx.stroke();
    }
  }
  ctx.restore();
  ctx.restore();
}
