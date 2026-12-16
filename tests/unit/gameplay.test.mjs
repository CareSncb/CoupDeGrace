import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Match } from '../../src/core/match.js';
import { CIRCUITS } from '../../src/data/roster.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';

const roster = CIRCUITS.flatMap(c => c.opponents);
function fight(opponent = roster[0], difficulty = DIFFICULTY.normal) {
  const m = new Match({ tuning: TUNING, opponent, difficulty, seed: 11 });
  while (m.phase === 'intro') m.step({});
  return m;
}

test('escape survives a blocked punch, hit-stop and an impatient follow-up', () => {
  const m = fight();
  m.step({ punchL: true, up: true, super: true });
  assert.equal(m.player.state, 'punch');
  for (let i = 1; i < TUNING.punch.startup; i++) m.step({});
  m.step({ left: true });
  assert.equal(m.player.state, 'recoil');
  while (m.freeze) m.step({ punchR: true });
  for (let i = 0; i < TUNING.punch.recoilDodgeFrom; i++) m.step({ punchR: true });
  assert.equal(m.player.defense(), null);
  assert.equal(m.player.state, 'dodge');
  for (let i = 1; i <= TUNING.dodge.invulnTo + 1; i++) {
    m.step({});
    assert.equal(m.player.defense(), i >= TUNING.dodge.invulnFrom && i <= TUNING.dodge.invulnTo ? 'dodgeL' : null);
  }
});
