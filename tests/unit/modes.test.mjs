import { test } from 'node:test';
import assert from 'node:assert/strict';
import { RULES, CARDS, TOUR, applyMods, dailyFor, newTour, planNext, drawCards, takeCard, tourResult, tourMods, hash } from '../../src/data/modes.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';
import { findOpponent } from '../../src/data/roster.js';

test('modes: rules and cards have unique ids; tour opponents exist', () => {
  for (const list of [RULES, CARDS]) assert.equal(new Set(list.map((x) => x.id)).size, list.length);
  for (const id of TOUR.tiers.flat()) assert.ok(findOpponent(id), id);
});

test('modes: mods change copies only', () => {
  const before = JSON.stringify(TUNING);
  const { tuning, difficulty } = applyMods(TUNING, DIFFICULTY.normal, { playerDamage: 2, playerHealth: 20, meterStart: 0.5, oppSpeed: 0.5 });
  assert.equal(JSON.stringify(TUNING), before);
  assert.equal(difficulty.playerDamage, DIFFICULTY.normal.playerDamage * 2);
  assert.equal(tuning.player.health, TUNING.player.health + 20);
  assert.equal(tuning.meterStart, 0.5);
});

test('modes: the daily challenge is the same for a day and changes with the day', () => {
  assert.deepEqual(dailyFor('2026-12-10'), dailyFor('2026-12-10'));
  const days = new Set(Array.from({ length: 20 }, (_, i) => JSON.stringify(dailyFor(`2026-12-${10 + i}`))));
  assert.ok(days.size > 15);
  assert.equal(dailyFor('2026-12-10').rules.length, 2);
  assert.notEqual(hash('a'), hash('b'));
});

test('modes: a tour climbs the tiers, offers three different cards, and ends with the lives', () => {
  let t = newTour(7);
  for (let i = 0; i < 16; i++) {
    t = planNext(t);
    assert.ok(t.next);
    if ((t.n + 1) % TOUR.bossEvery === 0) assert.ok(t.rules.length >= 1, 'boss fights have a rule');
    t = tourResult(t, true);
    assert.equal(new Set(t.offer).size, 3);
    t = takeCard(t, t.offer[0]);
  }
  assert.equal(t.n, 16);
  assert.ok(tourMods(planNext(t)).length >= 1);
  for (let i = 0; i < 10 && !t.over; i++) t = tourResult(planNext(t), false);
  assert.ok(t.over);
});

test('modes: a heart gives a life, a bet forces a rule', () => {
  let t = takeCard(newTour(1), 'coeur');
  assert.equal(t.lives, TOUR.lives + 1);
  assert.equal(t.cards.length, 0);
  t = planNext(takeCard(t, 'pari'));
  assert.equal(t.coins, 80);
  assert.equal(t.rules.length, 1);
});
