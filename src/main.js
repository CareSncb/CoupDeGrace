import { Match } from './core/match.js';
import { applyMods } from './data/modes.js';
import { TUNING } from './data/tuning.js';
import { DIFFICULTY, DIFFICULTY_ORDER } from './data/difficulty.js';
import { CIRCUITS, circuitUnlocked, opponentUnlocked } from './data/roster.js';
import { Renderer } from './render/renderer.js';
import { RetroRaster } from './render/retro.js';
import { Hud, text, HINTS } from './ui/hud.js';
import { drawTitle, drawVersus, drawResult, drawPause, drawCircuits, drawSelect } from './ui/screens.js';
import { Input } from './input/input.js';
import { Sfx } from './audio/sfx.js';
import { loadSave, recordFight, writeSave } from './save/save.js';

/** Screen flow: title → circuits → select → versus → fight → result. Logic runs at a fixed 60 Hz. */
const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const retroEnabled = !new URLSearchParams(location.search).has('vector');
const raster = retroEnabled ? new RetroRaster() : null;
canvas.style.imageRendering = retroEnabled ? 'pixelated' : 'auto';
const input = new Input();
const sfx = new Sfx();
const save = loadSave();

const game = {
  screen: 'title', t: 0, paused: false, debug: false,
  diffIndex: save.difficulty ?? 1, circuit: 0, pick: 0, opponent: CIRCUITS[0].opponents[0],
  match: null, renderer: null, hud: null, seed: 1, newBest: false,
};
window.__cdg = game; // inspection hook for debugging and automated checks

function startFight() {
  const diff = DIFFICULTY[DIFFICULTY_ORDER[game.diffIndex]];
  game.seed = (Date.now() & 0xffff) || 1;
  game.match = new Match({ ...applyMods(TUNING, diff, diff.mods), opponent: game.opponent, seed: game.seed });
  game.renderer = new Renderer(ctx, retroEnabled); game.hud = new Hud();
  game.screen = 'fight'; game.paused = false; game.newBest = false;
}
game.startFight = startFight;

/** Index of the first boxer still to beat in a circuit (the last one if all are beaten). */
function firstUnbeaten(ci) {
  const ops = CIRCUITS[ci].opponents, i = ops.findIndex((o) => !save.beaten[o.id]);
  return i < 0 ? ops.length - 1 : i;
}

function resize() {
  const r = Math.min(window.innerWidth / 1280, window.innerHeight / 720);
  canvas.style.width = `${1280 * r}px`; canvas.style.height = `${720 * r}px`;
}
window.addEventListener('resize', resize); resize();
window.addEventListener('keydown', () => sfx.unlock());
window.addEventListener('pointerdown', () => sfx.unlock());
input.onNative = () => sfx.unlock(); // Android app: the built-in controls start the sound too

function frameLogic(dt) {
  const inp = input.collect();
  HINTS.pad = input.padMode;
  if (inp.debug) game.debug = !game.debug;
  game.t += dt;
  switch (game.screen) {
    case 'title':
      if (inp.left) { game.diffIndex = Math.max(0, game.diffIndex - 1); sfx.menu(); }
      if (inp.right) { game.diffIndex = Math.min(DIFFICULTY_ORDER.length - 1, game.diffIndex + 1); sfx.menu(); }
      if (inp.confirm || inp.punchR) { save.difficulty = game.diffIndex; writeSave(save); game.screen = 'circuits'; sfx.menu(); }
      break;
    case 'circuits':
      if (inp.left) { game.circuit = Math.max(0, game.circuit - 1); sfx.menu(); }
      if (inp.right) { game.circuit = Math.min(CIRCUITS.length - 1, game.circuit + 1); sfx.menu(); }
      if ((inp.confirm || inp.punchR) && circuitUnlocked(game.circuit, save.beaten) && CIRCUITS[game.circuit].opponents.length) {
        game.pick = firstUnbeaten(game.circuit); game.screen = 'select'; sfx.menu();
      }
      if (inp.pause || inp.back) game.screen = 'title';
      break;
    case 'select': {
      const n = CIRCUITS[game.circuit].opponents.length;
      if (inp.left) { game.pick = Math.max(0, game.pick - 1); sfx.menu(); }
      if (inp.right) { game.pick = Math.min(n - 1, game.pick + 1); sfx.menu(); }
      if ((inp.confirm || inp.punchR) && opponentUnlocked(game.circuit, game.pick, save.beaten)) {
        game.opponent = CIRCUITS[game.circuit].opponents[game.pick]; game.screen = 'versus'; sfx.menu();
      }
      if (inp.pause || inp.back) game.screen = 'circuits';
      break;
    }
    case 'versus':
      if (inp.confirm || inp.punchR) startFight();
      if (inp.pause || inp.back) game.screen = 'select';
      break;
    case 'fight': {
      const m = game.match;
      if (inp.pause) game.paused = !game.paused;
      if (game.paused) { if (inp.quit) game.screen = 'title'; return; }
      // fixed-step logic, slowed during slow motion; presses go to the first step only
      const steps = m.advance(dt, inp, ev => {
        game.renderer.onEvents(ev, m); game.hud.onEvents(ev, m); sfx.onEvents(ev, m);
        for (const e of ev) if (e.type === 'matchEnd') {
          const wasBeaten = !!save.beaten[game.opponent.id];
          game.newBest = recordFight(save, game.opponent.id, m.result);
          game.unlocked = !wasBeaten && m.result.winner === 'player';
        }
      });
      if (!steps) input.deferFight(inp);
      game.renderer.update(dt, m); game.hud.update(dt, m); sfx.setCrowd(game.renderer.arena.excite);
      if (m.phase === 'over' && m.pf > 150) game.screen = 'result';
      break;
    }
    case 'result':
      game.renderer.update(dt, game.match);
      if (inp.confirm) {
        if (game.match.result.winner === 'player') { game.pick = firstUnbeaten(game.circuit); game.screen = 'select'; }
        else startFight();
      }
      if (inp.pause || inp.back) game.screen = 'select';
      break;
  }
}

function draw() {
  const m = game.match;
  switch (game.screen) {
    case 'title': drawTitle(ctx, game.t, { diffs: DIFFICULTY_ORDER.map((k) => DIFFICULTY[k]), diffIndex: game.diffIndex }); break;
    case 'circuits': drawCircuits(ctx, game.t, CIRCUITS, game.circuit, save.beaten); break;
    case 'select': drawSelect(ctx, game.t, CIRCUITS, game.circuit, game.pick, save, retroEnabled); break;
    case 'versus': drawVersus(ctx, game.t, game.opponent, save.best[game.opponent.id], CIRCUITS.find((c) => c.id === game.opponent.circuit), CIRCUITS.find((c) => c.id === game.opponent.circuit).opponents.indexOf(game.opponent), retroEnabled); break;
    case 'fight': case 'result':
      game.renderer.draw(m);
      if (raster) raster.present(ctx);
      game.hud.draw(ctx, m, 'Toi');
      if (game.screen === 'result') {
        drawResult(ctx, game.t, m);
        if (game.newBest) text(ctx, 'NOUVEAU RECORD !', 640, 610, 30, '#ffe27a');
        if (game.unlocked) text(ctx, 'ADVERSAIRE SUIVANT DÉBLOQUÉ', 640, 575, 26, '#9dffe0');
      }
      if (game.paused) drawPause(ctx);
      if (game.debug) debugOverlay(m);
      break;
  }
  // Portraits are already pixel-art; keep menu lettering at native resolution.
}

function debugOverlay(m) {
  const o = m.opp, p = m.player, v = o.vulnerability();
  const lines = [
    `phase ${m.phase} f${m.frame} freeze ${m.freeze} slow ${m.slow}`,
    `player ${p.state} f${p.f}/${p.dur} def ${p.defense()} buf ${p.buffer ? p.buffer.type : '-'}`,
    `opp ${o.state} f${o.f}/${o.dur} move ${o.move?.id ?? '-'} phase ${o.def.phases[o.phase].name} guard ${v.guard}${v.counter ? ' COUNTER' : ''}`,
    `hp ${p.health.toFixed(1)} / ${o.health.toFixed(1)} stamina ${p.stamina.toFixed(0)} meter ${p.meter.toFixed(0)} seed ${game.seed}`,
  ];
  ctx.fillStyle = 'rgba(0,0,0,0.6)'; ctx.fillRect(10, 130, 700, lines.length * 22 + 12);
  ctx.font = '16px monospace'; ctx.fillStyle = '#9dffe0'; ctx.textAlign = 'left'; ctx.textBaseline = 'top';
  lines.forEach((l, i) => ctx.fillText(l, 18, 138 + i * 22));
}

let last = performance.now();
function loop(now) {
  const dt = Math.min(0.1, (now - last) / 1000); last = now;
  frameLogic(dt);
  draw();
  requestAnimationFrame(loop);
}
requestAnimationFrame(loop);
