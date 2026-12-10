import { test } from 'node:test';
import assert from 'node:assert/strict';
import { OPTIONS, TABS, DEFAULT_CHAMP, COINS, NICK, option, owned, buy, fightCoins, champLook } from '../../src/data/champion.js';

test('champion: every tab has options with unique ids, and the default is free', () => {
  for (const [kind] of TABS) {
    const ids = OPTIONS[kind].map((o) => o.id);
    assert.equal(new Set(ids).size, ids.length, kind);
    assert.ok(!option(kind, DEFAULT_CHAMP[kind]).price, `${kind} default is free`);
    assert.ok(OPTIONS[kind].filter((o) => !o.price).length >= 2, `${kind} has free choices`);
  }
  assert.ok(NICK.nouns.length >= 10 && NICK.tails.length >= 10);
});

test('champion: buying spends coins once, never below zero', () => {
  const crown = option('hat', 'couronne');
  const poor = { coins: crown.price - 1, owned: [] };
  assert.equal(buy(poor, 'hat', crown), null);
  const rich = { coins: crown.price + 5, owned: [] };
  const after = buy(rich, 'hat', crown);
  assert.equal(after.coins, 5);
  assert.ok(owned('hat', crown, after));
  assert.equal(buy(after, 'hat', crown), null, 'not twice');
  assert.equal(buy(rich, 'hat', option('hat', 'rien')), null, 'free ones are not sold');
});

test('champion: coins reward winning, KOs and perfect fights; a loss still pays a little', () => {
  assert.equal(fightCoins({ won: false }), COINS.loss);
  assert.ok(fightCoins({ won: true }) > fightCoins({ won: false }));
  assert.ok(fightCoins({ won: true, ko: true, perfect: true, firstWin: true }) > fightCoins({ won: true }));
});

test('champion: the look carries the chosen colours and accessories', () => {
  const l = champLook({ ...DEFAULT_CHAMP, hat: 'couronne', face: 'moustache', shorts: 'rouge' });
  assert.ok(l.acc.includes('crown'));
  assert.equal(l.moustache, true);
  assert.equal(l.shorts, option('shorts', 'rouge').color);
});

test('champion: a helmet squashes the hair, the mime paint whitens the face', () => {
  const helm = champLook({ ...DEFAULT_CHAMP, hairStyle: 'afro', hat: 'heaume' });
  assert.equal(helm.hairStyle, 'bald');
  assert.ok(helm.acc.includes('knighthelm'));
  assert.equal(champLook({ ...DEFAULT_CHAMP, hairStyle: 'afro' }).hairStyle, 'afro');
  assert.equal(champLook({ ...DEFAULT_CHAMP, face: 'mime' }).skin, '#f4f1ec');
});
