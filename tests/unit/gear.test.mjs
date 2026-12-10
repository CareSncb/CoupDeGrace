import test from 'node:test';
import assert from 'node:assert/strict';
import { GLOVES, ITEMS, gearUnlocked, applyItem } from '../../src/data/gear.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';

const item = (id) => ITEMS.find((i) => i.id === id);

test('the first glove and no item are open from the start; others need their condition', () => {
  const fresh = { wins: 0, trophies: [], beaten: {} };
  assert.ok(gearUnlocked(GLOVES[0], fresh));
  assert.ok(gearUnlocked(item('aucun'), fresh));
  assert.ok(!gearUnlocked(item('barbele'), fresh));
  assert.ok(gearUnlocked(item('barbele'), { ...fresh, wins: 2 }));
  assert.ok(gearUnlocked(item('trefle'), { ...fresh, beaten: { rex: 1 } }));
  assert.ok(gearUnlocked(GLOVES.find((g) => g.id === 'etoiles'), { ...fresh, trophies: ['bronze'] }));
});

test('an item changes copies, never the shared tuning', () => {
  const before = JSON.stringify(TUNING);
  const { tuning, difficulty } = applyItem(TUNING, DIFFICULTY.normal, item('barbele'));
  assert.equal(difficulty.playerDamage, DIFFICULTY.normal.playerDamage * 1.25);
  assert.equal(JSON.stringify(TUNING), before);
  assert.equal(tuning.punch.recovery, TUNING.punch.recovery);
  const r = applyItem(TUNING, DIFFICULTY.normal, item('ressort'));
  assert.equal(r.tuning.punch.recovery, TUNING.punch.recovery - 4);
  const p = applyItem(TUNING, DIFFICULTY.normal, item('plume'));
  assert.equal(p.tuning.dodge.invulnTo, TUNING.dodge.invulnTo + 3);
  const t = applyItem(TUNING, DIFFICULTY.normal, item('trefle'));
  assert.ok(Math.abs(t.tuning.oneCountKO.base - (TUNING.oneCountKO.base + 0.2)) < 1e-9);
});

test('every gear id is unique', () => {
  for (const list of [GLOVES, ITEMS]) assert.equal(new Set(list.map((g) => g.id)).size, list.length);
});
