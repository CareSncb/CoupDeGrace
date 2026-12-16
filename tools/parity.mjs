// Prints the same bot-fight trace as godot/tests/parity.gd, from the web version: the two must match
// line for line (proof that the Godot port behaves exactly like the original). Run: node tools/parity.mjs
import { Match } from '../src/core/match.js';
import { TUNING } from '../src/data/tuning.js';
import { DIFFICULTY } from '../src/data/difficulty.js';
import { CIRCUITS } from '../src/data/roster.js';
import { Duel } from '../src/core/duel.js';
import { RULES, applyMods } from '../src/data/modes.js';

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
    if (i % 60 === 0) out.push(`${def.id} ${seed} ${i} ${m.phase} ${m.player.health.toFixed(6)} ${m.opp.health.toFixed(6)} ${m.player.state} ${m.opp.state} ${m.player.meter.toFixed(6)} ${m.player.stamina.toFixed(6)} ${Number(m.player.winded)} ${m.stats.thrown} ${m.stats.landed}`);
  }
  out.push(`${def.id} ${seed} END ${m.result.winner} ${m.result.method} ${m.result.round} ${m.result.seconds}`);
}
// the Légende level, with the ice and lightning elements and every super
{
  const els = ['glace', 'foudre', 'feu'];
  let k = 0;
  for (const c of CIRCUITS) for (const def of c.opponents) {
    const m = new Match({ ...applyMods(TUNING, DIFFICULTY.legende, DIFFICULTY.legende.mods), opponent: def, seed: 7, element: els[k % 3], superLevel: 1 + (k % TUNING.super.levels.length) });
    let i = 0;
    for (; i < 60 * 60 * 10 && m.phase !== 'over'; i++) {
      m.step(bot(m, i)); m.drainEvents();
      if (i % 60 === 0) out.push(`leg ${k} ${i} ${m.phase} ${m.player.health.toFixed(6)} ${m.opp.health.toFixed(6)} ${m.player.state} ${m.opp.state} ${m.player.meter.toFixed(6)} ${m.opp.frost} ${m.player.lock}`);
    }
    out.push(`leg ${k} END ${m.result.winner} ${m.result.method} ${m.result.round} ${m.result.seconds} ${m.down?.finish ?? ''}`);
    k++;
  }
}
// the soap ring: slides, slips (a bot that dodges left over and over) and his falls
{
  const { tuning: ts, difficulty: ds } = applyMods(TUNING, DIFFICULTY.normal, RULES.find((r) => r.id === 'savon').mods);
  let k = 0;
  for (const c of CIRCUITS) for (const def of c.opponents) {
    if (k % 4 === 0) {
      const m = new Match({ tuning: ts, opponent: def, difficulty: ds, seed: 3 });
      let i = 0, slips = 0;
      for (; i < 60 * 60 * 10 && m.phase !== 'over'; i++) {
        const inp = bot(m, i); if (i % 29 === 0) inp.left = true;
        m.step(inp); for (const e of m.drainEvents()) if (e.type === 'slip' || e.type === 'oppSlip') slips++;
        if (i % 60 === 0) out.push(`soap ${k} ${i} ${m.phase} ${m.player.health.toFixed(6)} ${m.opp.health.toFixed(6)} ${m.player.state} ${m.opp.state} ${slips}`);
      }
      out.push(`soap ${k} END ${m.result.winner} ${m.result.method} ${m.result.round} ${m.result.seconds}`);
    }
    k++;
  }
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
