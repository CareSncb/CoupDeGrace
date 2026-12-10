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

import { newSurvival, survivalNext, survivalResult, survivalMods, SURVIVAL, mirrorDef, padLife, padPoints, miniCoins, MINIGAME, ADS, adFor } from '../../src/data/modes.js';

test('modes: survival carries the health over, heals a bit, climbs and ends on a defeat', () => {
  let s = survivalNext(newSurvival(3));
  assert.ok(findOpponent(s.next));
  s = survivalResult(s, true, 0.4);
  assert.equal(s.n, 1);
  assert.equal(s.hp, 0.4 + SURVIVAL.heal);
  assert.equal(survivalResult(s, true, 1).hp, 1, 'never above full health');
  const next = survivalNext(s);
  assert.notEqual(next.next, s.last, 'never the same boxer twice in a row');
  assert.ok(survivalMods(next)[0].oppSpeed > 1);
  assert.equal(survivalResult(next, false, 0).over, true);
});

test('modes: the mirror swaps hands, dodges and predictions, and leaves the original alone', () => {
  const ada = findOpponent('ada');
  const before = JSON.stringify(ada);
  const m = mirrorDef(ada);
  assert.equal(JSON.stringify(ada), before);
  for (const [id, mv] of Object.entries(ada.moves)) {
    if (mv.hand) assert.notEqual(m.moves[id].hand, mv.hand, id);
    assert.equal(m.moves[id].avoid.includes('dodgeL'), mv.avoid.includes('dodgeR'), id);
  }
  const step = (d) => d.phases.flatMap((p) => p.patterns.flatMap((x) => x.steps)).find((s) => s.predict);
  assert.equal(step(m).predict.L, step(ada).predict.R);
  assert.deepEqual(mirrorDef(m).moves, ada.moves, 'mirroring twice gives the boxer back');
});

test('modes: the punching-ball speeds up with the combo, pays capped coins; ads cycle', () => {
  assert.ok(padLife(20) < padLife(0));
  assert.equal(padLife(1000), MINIGAME.life[1]);
  assert.ok(padPoints(30) > padPoints(0));
  assert.equal(miniCoins(10000), MINIGAME.coinMax);
  assert.equal(new Set(ADS.map((a) => a.brand)).size, ADS.length);
  assert.notDeepEqual(adFor(1, 1), adFor(1, 2));
});

import { MINIGAMES, DODGE, dodgeNeed, dodgeFlight, GETUP, getupLevel } from '../../src/data/modes.js';

test('modes: the dodge game asks the other side, speeds up; getting up gets harder each round', () => {
  assert.equal(dodgeNeed('L'), 'right');
  assert.equal(dodgeNeed('R'), 'left');
  assert.equal(dodgeNeed('C'), 'down');
  assert.ok(dodgeFlight(10) < dodgeFlight(0));
  assert.equal(dodgeFlight(1000), DODGE.flight[1]);
  const a = getupLevel(0), b = getupLevel(GETUP.rounds - 1);
  assert.ok(b.count < a.count && b.perTap < a.perTap && b.drain > a.drain);
  assert.deepEqual(getupLevel(99), b);
  // the first round is easy: 10 counts at 4 taps a second beat the drain with room to spare
  assert.ok(a.count * 10 * (4 * a.perTap - a.drain) > 100);
  assert.equal(new Set(MINIGAMES.map((m) => m.best)).size, MINIGAMES.length);
});
