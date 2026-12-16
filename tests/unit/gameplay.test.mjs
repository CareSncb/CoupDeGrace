import { cardPosition } from '../../src/ui/screens.js';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { Input } from '../../src/input/input.js';
import { attackHint } from '../../src/ui/hud.js';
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
  assert.equal(m.opp.state, 'recover', 'tired punch does not stun-lock the opponent');
  p.setState('idle');
  m.step({ right: true });
  while (m.freeze) m.step({});
  if (p.state === 'idle') m.step({});
  assert.equal(p.state, 'dodge');
  for (let i = 0; i < 60; i++) m.step({});
  assert.equal(p.winded, false);
});

test('every real move respects the reading floor even in the fastest phase', () => {
  for (const d of roster) {
    assert.ok(Number.isInteger(d.readFrames), d.id);
    for (const level of Object.values(DIFFICULTY)) {
      const { opp } = fight(d, level);
      opp.phase = d.phases.length - 1;
      opp.raged = !!level.rageSpeed;
      for (const move of Object.values(d.moves)) {
        opp.startMove(move.id, []);
        assert.ok(opp.dur >= d.readFrames + level.tellOffset, d.id + '.' + move.id);
        assert.ok(move.blockable || move.avoid.some(a => ['dodgeL', 'dodgeR', 'duck'].includes(a)));
      }
    }
  }
});

test('a follow-up cannot land before the first legal dodge after hit-stun', () => {
  const m = fight(roster.at(-1), DIFFICULTY.legende);
  const move = { ...roster[0].moves.tac, telegraph: 3, id: 'rush' };
  m.opp.def = { ...m.opp.def, moves: { rush: move } };
  m.opp.move = { ...move, chain: 'rush' };
  m.opp.setState('active', 1);
  m.player.setState('hit', TUNING.hitstun);
  m.step({});
  assert.equal(m.opp.dur, TUNING.hitstun - 1 + TUNING.dodge.invulnFrom);
  while (m.opp.state === 'telegraph') m.step({ right: m.player.f === TUNING.hitstun - 1 });
  assert.equal(m.stats.dodges, 1);
});

test('Godot roster matches the source and every assisted prompt describes a valid defense', () => {
  const dir = new URL('../../godot/data/opponents/', import.meta.url);
  assert.deepEqual(readdirSync(dir).filter(f => f.endsWith('.json')).sort(), roster.map(d => d.id + '.json').sort());
  for (const d of roster) {
    const json = JSON.parse(readFileSync(new URL(d.id + '.json', dir)));
    assert.deepEqual(json, JSON.parse(JSON.stringify(d)));
    const m = fight(json, DIFFICULTY.facile);
    for (const move of Object.values(json.moves)) {
      m.opp.startMove(move.id, []);
      const hints = { GARDE: !!move.blockable, GAUCHE: move.avoid.includes('dodgeL'),
        DROITE: move.avoid.includes('dodgeR'), 'BAISSE-TOI': move.avoid.includes('duck'),
        'GAUCHE OU DROITE': ['dodgeL', 'dodgeR'].every(a => move.avoid.includes(a)) };
      assert.ok(hints[attackHint(m)], d.id + '.' + move.id);
    }
  }
});

test('sub-step display frames retain high punches exactly once without repeating UI toggles', () => {
  const input = Object.assign(Object.create(Input.prototype), {
    held: new Set(), nativeHeld: new Set(), pressed: new Set(['up', 'punchL', 'debug']), pollPad() {},
  });
  for (let i = 0; i < 3; i++) input.deferFight(input.collect());
  const step = input.collect();
  assert.ok(step.punchL && step.up);
  assert.equal(step.debug, false);
  assert.equal(input.collect().punchL, false);
});

test('super accuracy counts each blow once and stops counting on knockout', () => {
  for (const health of [1, 100]) {
    const m = fight();
    m.opp.health = health;
    m.opp.setState('recover', 100);
    m.player.addMeter(TUNING.meter.perCharge);
    m.step({ super: true });
    for (let i = 0; i < 180 && m.player.state === 'super'; i++) m.step({});
    assert.equal(m.stats.supers, 1);
    assert.equal(m.stats.thrown, health === 1 ? 1 : TUNING.super.levels[0].hits);
    assert.equal(m.stats.thrown, m.stats.landed);
  }
});

test('every circuit and fighter stays inside the web canvas when selected', () => {
  for (const list of [CIRCUITS, ...CIRCUITS.map(c => c.opponents)]) {
    for (let selected = 0; selected < list.length; selected++) {
      const slots = list.map((_, i) => cardPosition(i, selected, list.length));
      assert.ok(slots[selected] >= 150 && slots[selected] <= 1130);
      assert.equal(new Set(slots.filter(x => x !== null)).size, Math.min(list.length, 4));
    }
  }
});

test('web display rates agree on step boundaries, including entry and exit from slow motion', () => {
  function replay(hz, slow) {
    const m = fight();
    let last = 0, steps = 0;
    for (let i = 1; i <= 3 * hz; i++) {
      const now = 1000 * i / hz;
      m.advance((now - last) / 1000, {}, () => {
        if (++steps === 13 && slow) m.slow = 11;
      });
      last = now;
    }
    return [steps, m.timeLeft, m.player.health, m.opp.state, m.opp.f];
  }
  for (const slow of [false, true]) {
    const ref = replay(30, slow);
    if (!slow) assert.equal(ref[0], 180);
    for (const hz of [60, 90, 120, 144]) assert.deepEqual(replay(hz, slow), ref);
  }
});
