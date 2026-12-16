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

test('sampling random guard at different display rates never changes the fight', () => {
  const d = roster.find(o => o.guard.mode === 'random');
  const a = fight(d), b = fight(d);
  for (let i = 0; i < 1200; i++) {
    a.opp.guardZone();
    a.opp.guardZone();
    if (i % 3 === 0) b.opp.guardZone();
    a.step({}); b.step({});
    assert.deepEqual(a.drainEvents(), b.drainEvents());
    assert.equal(a.rng.s, b.rng.s);
  }
});

test('pace rewards changing target, freezes on impact and recovers without locking defense', () => {
  const m = fight(), p = m.player, S = TUNING.stamina;
  m.step({ punchL: true });
  assert.equal(p.stamina, S.max - S.punch);
  m.freeze = 3;
  while (m.freeze) m.step({});
  assert.equal(p.rest, S.delay);
  p.setState('idle');
  m.step({ punchR: true, up: true });
  assert.equal(p.stamina, S.max - 2 * S.punch);
  p.stamina = S.punch;
  p.setState('idle');
  m.step({ punchL: true, up: true });
  assert.ok(p.punch.tired);
  const hp = m.opp.health;
  m.opp.setState('recover', 100);
  m.resolvePunch(p.punch);
  assert.ok(Math.abs(hp - m.opp.health - TUNING.punch.dmgHead * S.tiredMult) < 1e-8);
  assert.equal(p.meter, 0);
  p.setState('idle');
  m.step({ right: true });
  while (m.freeze) m.step({});
  if (p.state === 'idle') m.step({});
  assert.equal(p.state, 'dodge');
  for (let i = 0; i < 60; i++) m.step({});
  assert.equal(p.winded, false);
});
