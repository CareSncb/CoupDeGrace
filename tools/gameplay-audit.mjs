// Reproduce the fixed-input baseline without loadout, difficulty mods or special rules.
// Only the opponent difficulty multipliers are varied, as in the original measurement.
import assert from 'node:assert/strict';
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
