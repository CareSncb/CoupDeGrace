import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Duel } from '../../src/core/duel.js';
import { TUNING } from '../../src/data/tuning.js';

/** A duel past the intro, both boxers standing in guard. */
function fresh() {
  const d = new Duel({ tuning: TUNING });
  while (d.phase !== 'fight') { d.step(); d.drainEvents(); }
  return d;
}

/** Runs n frames with fixed inputs and returns the events. */
function run(d, n, a = {}, b = {}) {
  const ev = [];
  for (let i = 0; i < n; i++) { d.step(i === 0 ? a : {}, i === 0 ? b : {}); ev.push(...d.drainEvents()); }
  return ev;
}

test('duel: a punch into an idle boxer lands after its wind-up', () => {
  const d = fresh();
  const ev = run(d, 40, { punchL: true, up: true });
  const hit = ev.find((e) => e.type === 'hit');
  assert.ok(hit && hit.by === 0 && hit.who === 1);
  assert.ok(d.p[1].health < TUNING.player.health);
});

test('duel: a dodge during the wind-up avoids the punch', () => {
  const d = fresh();
  run(d, 6, { punchL: true, up: true });
  const ev = run(d, 40, {}, { left: true });
  assert.ok(ev.some((e) => e.type === 'dodge' && e.who === 1));
  assert.equal(d.p[1].health, TUNING.player.health);
});

test('duel: ducking avoids a head punch but not a body punch', () => {
  const d = fresh();
  run(d, 8, { punchL: true, up: true });
  let ev = run(d, 40, {}, { duck: true });
  assert.ok(ev.some((e) => e.type === 'dodge'));
  run(d, 40);
  run(d, 8, { punchR: true });
  ev = run(d, 40, {}, { duck: true });
  assert.ok(ev.some((e) => e.type === 'hit' && e.who === 1));
});

test('duel: a guard breaks after a few punches in a row', () => {
  const d = fresh();
  let crushed = false;
  for (let k = 0; k < 5 && !crushed; k++) {
    for (let i = 0; i < 70; i++) {
      d.step(i === 0 ? { punchL: true, up: true } : {}, { down: true });
      if (d.drainEvents().some((e) => e.type === 'guardCrush')) crushed = true;
    }
  }
  assert.ok(crushed);
});

test('duel: same inputs, same fight (lockstep determinism) and a KO ends it', () => {
  const play = () => {
    const d = new Duel({ tuning: TUNING });
    for (let i = 0; i < 60 * 400 && d.phase !== 'over'; i++) {
      const a = i % 23 === 0 ? { punchL: true, up: i % 2 === 0 } : i % 41 === 0 ? { left: true } : {};
      const b = i % 29 === 0 ? { punchR: true } : i % 37 === 0 ? { down: true } : {};
      d.step(a, b); d.drainEvents();
    }
    return d;
  };
  const x = play(), y = play();
  assert.equal(x.hash(), y.hash());
  assert.equal(x.phase, 'over');
  assert.ok(['KO', 'KO technique', 'Décision'].includes(x.result.method));
});

test('duel: super accuracy counts each blow', () => {
  const d = fresh();
  d.p[0].addMeter(TUNING.meter.perCharge);
  run(d, 120, { super: true });
  assert.equal(d.stats[0].thrown, TUNING.super.levels[0].hits);
  assert.equal(d.stats[0].landed, d.stats[0].thrown);
});
