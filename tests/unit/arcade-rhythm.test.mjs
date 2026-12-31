import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Match } from '../../src/core/match.js';
import { Player } from '../../src/core/player.js';
import { Opponent } from '../../src/core/opponent-ai.js';
import { Rng } from '../../src/core/rng.js';
import { CIRCUITS } from '../../src/data/roster.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';
import { attackHint } from '../../src/ui/hud.js';

const roster = CIRCUITS.flatMap(c => c.opponents);
const tuning = { ...TUNING, gags: { ...TUNING.gags, chance: 0 } };
const make = (opponent = roster[0], difficulty = DIFFICULTY.normal) => {
  const m = new Match({ tuning, opponent, difficulty });
  while (m.phase === 'intro') m.step();
  return m;
};

test('easy/normal have the same attack rhythm on retries, for every boxer', () => {
  for (const def of roster) for (const diff of [DIFFICULTY.facile, DIFFICULTY.normal]) {
    const trace = seed => {
      const o = new Opponent(def, new Rng(seed), diff), out = [];
      for (let i = 0; i < 2500; i++) {
        const events = [];
        o.tick(events);
        for (const e of events) if (e.type === 'telegraph') out.push([i, e.move, o.dur, !!e.feint]);
      }
      return out;
    };
    assert.deepEqual(trace(11), trace(456), def.id + '/' + diff.label);
  }
});

test('ordered patterns rotate, skip unmet conditions and restart when the phase changes', () => {
  const def = structuredClone(roster[0]);
  def.phases = [
    { speed: 1, jitter: 20, patterns: [
      { steps: [{ wait: 12 }] }, { if: { playerGuarding: 50 }, steps: [{ wait: 99 }] }, { steps: [{ wait: 18 }] },
    ] },
    { when: { healthBelow: 0.5 }, speed: 1, patterns: [{ steps: [{ wait: 21 }] }, { steps: [{ wait: 32 }] }] },
  ];
  const o = new Opponent(def, new Rng(1), DIFFICULTY.normal);
  const next = () => { o.next([]); return o.dur; };
  assert.deepEqual([next(), next(), next()], [12, 18, 12]);
  o.memory.guardFrames = 50;
  assert.equal(next(), 99);
  o.health = 1;
  assert.deepEqual([next(), next(), next()], [21, 32, 21]);
  o.resetForRound();
  assert.equal(next(), 21);
});

test('ordinary dodges obey recovery, confirmed late dodges and ducks cancel into a punch sooner', () => {
  for (const kind of ['dodge', 'duck']) {
    const m = make(), p = m.player, o = m.opp;
    const frame = TUNING[kind].invulnFrom + 1;
    p.setState(kind, TUNING[kind].total); p.f = frame;
    const move = { id: 'test', avoid: [kind === 'duck' ? 'duck' : 'dodgeL'], damage: 5, active: 3, recovery: 2, blockable: false };
    o.move = move; o.recoverFrames = 2; o.setState('active', move.active);
    const normal = p.attackCancelFrame();
    m.resolveAttack(move);
    assert.ok(p.attackCancelFrame() < normal);
    assert.equal(m.stats.perfectDodges, 1);
    assert.ok(o.cleanEvade && p.riposte > 0);
    assert.ok(o.recoverFrames + move.active >= p.attackCancelFrame() - frame + TUNING.punch.startup + m.diff.punishWindow);
    p.f = p.attackCancelFrame();
    assert.ok(p.canStart({ type: 'punch' }));
    o.setState('recover', o.recoverFrames);
    assert.equal(attackHint(m), 'RIPOSTE !');
  }
});

test('a scripted chain survives an evade; perfect defense suppresses only random extra blows', () => {
  const m = make(roster[0], { ...DIFFICULTY.legende, followUp: 1 }), p = m.player, o = m.opp;
  const ids = Object.keys(o.def.moves);
  p.setState('dodge', TUNING.dodge.total); p.f = 3;
  const mv = { ...o.def.moves[ids[0]], avoid: ['dodgeL'], chain: ids[1], active: 1 };
  o.move = mv; o.recoverFrames = 1; o.setState('active', 1);
  m.resolveAttack(mv);
  assert.equal(p.riposte, 0);
  assert.ok(!o.cleanEvade);
  o.tick([]);
  assert.equal(o.move.id, ids[1]);
  const final = { ...o.def.moves[ids[1]], avoid: ['dodgeL'], active: 1 };
  delete final.chain;
  o.move = final; o.setState('active', 1); o.queue = [];
  p.setState('dodge', TUNING.dodge.total); p.f = 3;
  m.resolveAttack(final);
  o.tick([]);
  assert.equal(o.state, 'recover');
});

test('non-perfect defense still has a legal punish; getting hit or missing forfeits a riposte', () => {
  const m = make(), p = m.player, o = m.opp;
  p.setState('duck', TUNING.duck.total); p.f = TUNING.duck.invulnTo;
  const mv = { id: 'test', avoid: ['duck'], damage: 5, active: 3, recovery: 1 };
  o.recoverFrames = 1; o.move = mv;
  m.resolveAttack(mv);
  assert.ok(o.recoverFrames + mv.active >= TUNING.punch.startup + m.diff.punishWindow);
  assert.equal(p.riposte, 0);
  p.riposte = 45; o.setState('down');
  m.resolvePunch({ hand: 'L', high: true, super: false });
  assert.equal(p.riposte, 0);
  p.riposte = 45; p.setState('idle'); m.resolveAttack(mv);
  assert.equal(p.riposte, 0);
});

test('combo statistics expire after a gap of active frames, never during hit-stop', () => {
  const m = make();
  m.opp.setState('recover', 100);
  m.resolvePunch({ hand: 'L', high: false, super: false });
  assert.equal(m.stats.combo, 1);
  const clock = m.comboClock;
  while (m.freeze) m.step();
  assert.equal(m.comboClock, clock);
  m.opp.setState('guard', 100);
  for (let i = 0; i < TUNING.counter.comboGap; i++) m.step();
  assert.equal(m.stats.combo, 0);
  assert.equal(m.stats.maxCombo, 1);
});

test('the duel player retains its original defensive timing', () => {
  const p = new Player(TUNING);
  p.setState('dodge', TUNING.dodge.total); p.riposte = 20;
  assert.equal(p.attackCancelFrame(), TUNING.dodge.punchCancelFrom);
});
