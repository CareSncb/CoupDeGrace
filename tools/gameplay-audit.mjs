// Reproduce the fixed-input baseline without loadout, difficulty mods or special rules.
// Only the opponent difficulty multipliers are varied, as in the original measurement.
import assert from 'node:assert/strict';
import { applyMods } from '../src/data/modes.js';
import { Match } from '../src/core/match.js';
import { TUNING } from '../src/data/tuning.js';
import { DIFFICULTY } from '../src/data/difficulty.js';
import { CIRCUITS } from '../src/data/roster.js';

const roster = CIRCUITS.flatMap(c => c.opponents);
for (const level of ['normal', 'legende']) {
  const stats = { fights: 0, wins: 0, tells: 0, shortest: Infinity, under15: 0, forcedHits: 0 };
  for (const opponent of roster) {
    const m = new Match({ tuning: TUNING, opponent, difficulty: DIFFICULTY[level], seed: 11 });
    for (let i = 0; i < 36000 && !m.result; i++) {
      m.step({ punchL: i % 4 === 0, up: true });
      for (const e of m.drainEvents()) {
        if (e.type !== 'telegraph' || e.feint) continue;
        const { player: p, opp: o } = m;
        stats.tells++;
        stats.shortest = Math.min(stats.shortest, o.dur);
        if (o.dur < 15) stats.under15++;
        if (p.state === 'hit' && o.dur < p.dur - p.f + TUNING.dodge.invulnFrom) stats.forcedHits++;
      }
    }
    assert.ok(m.result, opponent.id + ' timed out');
    stats.fights++;
    if (m.result.winner === 'player') stats.wins++;
  }
  console.log(level, stats);
}

// Second strategy: no direct state writes. Alternate dodges and targets, rest when tired.
// This bot knows the impact frame and valid defenses, so it tests feasibility, not human skill.
function respond(m, i) {
  const { player: p, opp: o } = m;
  if (m.phase === 'count') return { punchL: i % 4 === 0 };
  if (m.freeze || m.phase !== 'fight') return {};
  if (o.state === 'telegraph') {
    const left = o.dur - o.f, ways = o.move.avoid;
    if (!ways.length) return { down: true };
    if (left !== 5) return {};
    if (ways.includes('dodgeR') && (!ways.includes('dodgeL') || p.dodgeDir === 'L')) return { right: true };
    if (ways.includes('dodgeL')) return { left: true };
    return { duck: true };
  }
  if (!['recover', 'taunt', 'stunned', 'hit'].includes(o.state)) return {};
  if (p.charges && o.state === 'stunned') return { super: true, up: true };
  if (p.winded || p.stamina < m.t.stamina.punch) return {};
  const right = p.lock ? p.lockHand === 'L' : p.punch?.hand === 'L';
  return { punchL: !right, punchR: right, up: !p.lastHigh };
}

for (const [level, difficulty] of Object.entries(DIFFICULTY)) {
  const config = applyMods(TUNING, difficulty, difficulty.mods);
  let wins = 0, fights = 0;
  for (const opponent of roster) {
    let beaten = false;
    for (const seed of [11, 12345, 7, 23]) {
      const m = new Match({ ...config, opponent, seed });
      const label = [level, opponent.id, seed].join('/');
      for (let i = 0; i < 36000 && !m.result; i++) {
        m.step(respond(m, i));
        m.drainEvents();
        if (m.phase !== 'fight') continue;
        for (const p of [m.player, m.opp]) {
          if (p.dur > 0) assert.ok(p.f <= p.dur, label + ' overdue ' + p.state);
        }
      }
      assert.ok(m.result, label + ' timed out');
      assert.ok(m.stats.landed <= m.stats.thrown, label + ' invalid accuracy');
      fights++;
      if (m.result.winner === 'player') { wins++; beaten = true; }
    }
    assert.ok(beaten, level + '/' + opponent.id + ' no win across four seeds');
  }
  console.log(level, 'paced bot', wins, '/', fights);
}
