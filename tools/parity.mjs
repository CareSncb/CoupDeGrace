// Prints the same bot-fight trace as godot/tests/parity.gd, from the web version: the two must match
// line for line (proof that the Godot port behaves exactly like the original). Run: node tools/parity.mjs
import { Match } from '../src/core/match.js';
import { TUNING } from '../src/data/tuning.js';
import { DIFFICULTY } from '../src/data/difficulty.js';
import { CIRCUITS } from '../src/data/roster.js';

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
console.log(out.join('\n'));
