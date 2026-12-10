// Prints the same bot-fight trace as godot/tests/parity.gd, from the web version: the two must match
// line for line (proof that the Godot port behaves exactly like the original). Run: node tools/parity.mjs
import { Match } from '../src/core/match.js';
import { TUNING } from '../src/data/tuning.js';
import { DIFFICULTY } from '../src/data/difficulty.js';
import { CIRCUITS } from '../src/data/roster.js';
import { Duel } from '../src/core/duel.js';

function bot(m, i) {
  const o = m.opp, inp = {};
  if (m.phase === 'count') return i % 4 === 0 ? { punchL: true } : {};
  if (o.state === 'telegraph' && o.move) {
    const left = o.dur - o.f, lead = o.move.dodgeWindow ? 4 : 6;
    if (left === lead) {
      const d = o.move.avoid.find((a) => a.startsWith('dodge'));
      if ((!o.move.blockable || o.move.cue !== 'white') && o.move.avoid.length) { if (d === 'dodgeL') inp.left = true; else if (d === 'dodgeR') inp.right = true; else inp.duck = true; }
    }
    inp.down = !!o.move.blockable && (o.move.cue === 'white' || !o.move.avoid.length) && left < 12;
  }
  const open = ['recover', 'taunt', 'stunned', 'hit'].includes(o.state);
  if (open && i % 7 === 0) { inp.punchL = true; inp.up = Math.floor(i / 7) % 2 === 0; }
  if (m.player.charges >= 1 && (o.state === 'stunned' || (o.move?.armored && o.state === 'telegraph'))) inp.super = true;
  return inp;
}

const out = [];
for (const c of CIRCUITS) for (const def of c.opponents) for (const seed of [11, 12345]) {
  const m = new Match({ tuning: TUNING, opponent: def, difficulty: DIFFICULTY.normal, seed });
  let i = 0;
  for (; i < 60 * 60 * 10 && m.phase !== 'over'; i++) {
    m.step(bot(m, i)); m.drainEvents();
    if (i % 60 === 0) out.push(`${def.id} ${seed} ${i} ${m.phase} ${m.player.health.toFixed(6)} ${m.opp.health.toFixed(6)} ${m.player.state} ${m.opp.state} ${m.player.meter.toFixed(6)}`);
  }
  out.push(`${def.id} ${seed} END ${m.result.winner} ${m.result.method} ${m.result.round} ${m.result.seconds}`);
}
// duels between two scripted friends
for (const k of [1, 2, 3]) {
  const d = new Duel({ tuning: TUNING, supers: [k, 6 - k] });
  let i = 0;
  for (; i < 60 * 60 * 8 && d.phase !== 'over'; i++) {
    const a = i % (17 + k) === 0 ? { punchL: true, up: i % 2 === 0 } : i % 41 === 0 ? { left: true } : i % 97 === 0 ? { super: true } : {};
    const b = i % (23 + k) === 0 ? { punchR: true, up: i % 3 === 0 } : i % 37 === 0 ? { down: true } : i % 53 === 0 ? { duck: true } : {};
    d.step(a, b); d.drainEvents();
    if (i % 60 === 0) out.push(`duel ${k} ${i} ${d.phase} ${d.p[0].health.toFixed(6)} ${d.p[1].health.toFixed(6)} ${d.p[0].state} ${d.p[1].state} ${d.p[0].meter.toFixed(6)} ${d.hash()}`);
  }
  out.push(`duel ${k} END ${d.result?.winner} ${d.result?.method} ${d.round}`);
}
console.log(out.join('\n'));
