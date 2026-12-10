import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Match } from '../../src/core/match.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';
import { METRONOME } from '../../src/data/opponents/metronome.js';

/** Fresh match already in the fight phase, opponent idle on a long guard. */
function fightingMatch(seed = 7) {
  const m = new Match({ tuning: TUNING, opponent: METRONOME, difficulty: DIFFICULTY.normal, seed });
  while (m.phase !== 'fight') m.step({});
  m.drainEvents();
  m.opp.setState('guard', 100000);
  return m;
}
/** Runs n frames with the same input; returns all events. */
function run(m, n, inp = {}) { for (let i = 0; i < n; i++) m.step(inp); return m.drainEvents(); }
/** Presses an input for one frame. */
function press(m, inp) { m.step(inp); }
/** Opponent starts a move now; returns the frames until its impact. */
function oppAttack(m, id) { m.opp.startMove(id, m.events); return m.opp.dur; }

test('dodging the hook on the right side avoids it; the wrong side gets hit', () => {
  let m = fightingMatch();
  const t = oppAttack(m, 'tac');
  run(m, t - 6); press(m, { right: true });
  let ev = run(m, 10);
  assert.ok(ev.some((e) => e.type === 'dodge' && e.kind === 'dodgeR'), 'dodged right');
  assert.equal(m.player.health, 100);

  m = fightingMatch();
  const t2 = oppAttack(m, 'tac');
  run(m, t2 - 6); press(m, { left: true });
  ev = run(m, 10);
  assert.ok(ev.some((e) => e.type === 'hit' && e.by === 'opp'), 'wrong side is hit');
  assert.ok(m.player.health < 100);
});

test('the hook cannot be blocked, the jab can', () => {
  let m = fightingMatch();
  const t = oppAttack(m, 'tac');
  run(m, t + 3, { down: true });
  assert.equal(m.stats.taken, 1);
  m = fightingMatch();
  const t2 = oppAttack(m, 'tic');
  run(m, t2 + 3, { down: true });
  assert.equal(m.stats.guarded, 1);
  assert.equal(m.stats.taken, 0);
});

test('a punch into the guard recoils the player', () => {
  const m = fightingMatch();
  m.opp.def = { ...m.opp.def, guard: { mode: 'all' }, react: { ...m.opp.def.react, counterOnBlock: 0 } };
  press(m, { punchL: true });
  run(m, 6);
  assert.equal(m.player.state, 'recoil');
});

test('hitting the hook early in its wind-up is a counter that stuns him', () => {
  const m = fightingMatch();
  oppAttack(m, 'tac');
  press(m, { punchL: true, up: true }); // a face counter, inside the 45 % window (his weak spot is the body)
  const ev = run(m, 8);
  assert.ok(ev.some((e) => e.type === 'hit' && e.counter && !e.weak), 'counter registered');
  assert.equal(m.opp.state, 'stunned');
  assert.equal(m.player.meter, TUNING.meter.onCounter);
});

test('weak spot: a body counter on his hook dazes him and fills the gauge', () => {
  const m = fightingMatch();
  oppAttack(m, 'tac');
  press(m, { punchL: true }); // body: Métronome's weak spot
  const ev = run(m, 8);
  const w = ev.find((e) => e.type === 'weakSpot');
  assert.ok(w && w.n === 1 && !w.down, 'weak spot registered');
  assert.equal(m.opp.state, 'stunned');
  assert.equal(m.opp.dur, TUNING.weakSpot.dazeFrames);
  assert.equal(m.player.meter, TUNING.meter.onCounter + TUNING.weakSpot.meter);
  // dazed: a longer flurry lands before he covers up
  let landed = 0;
  for (let i = 0; i < 12 && m.opp.state === 'stunned'; i++) {
    press(m, { punchL: i % 2 === 0, punchR: i % 2 === 1, up: true });
    landed += run(m, 16).filter((e) => e.type === 'hit' && e.by === 'player').length;
  }
  assert.ok(landed > METRONOME.react.maxCombo + METRONOME.react.stunBonusHits, `flurry of ${landed}`);
});

test('weak spot: the third exploit floors him at once', () => {
  const m = fightingMatch();
  let down = null;
  for (let k = 0; k < 3; k++) {
    run(m, 30); m.opp.setState('guard', 100000);
    oppAttack(m, 'tac');
    press(m, { punchL: true });
    const ev = run(m, 8);
    down = ev.find((e) => e.type === 'weakSpot');
    assert.equal(down.n, k + 1);
  }
  assert.ok(down.down);
  assert.equal(m.phase, 'count');
  assert.ok(m.down.restore <= m.opp.health / m.def.health + 1e-9, 'gets up with no more health than he had');
});

test('hitting late in the wind-up meets his committed arm (blocked)', () => {
  const m = fightingMatch();
  const t = oppAttack(m, 'tac');
  run(m, t - 6); press(m, { punchL: true });
  const ev = run(m, 6);
  assert.ok(ev.some((e) => e.type === 'blocked' && e.by === 'opp'));
});

test('his guard alternates: body is open when he guards high', () => {
  const m = fightingMatch();
  m.opp.clock = 0; // high guard for the first beat
  press(m, { punchL: true }); // body
  let ev = run(m, 6);
  assert.ok(ev.some((e) => e.type === 'hit' && e.by === 'player'), 'body shot lands vs high guard');
  run(m, 40); m.opp.setState('guard', 100000); m.opp.clock = 0;
  press(m, { punchL: true, up: true }); // face
  ev = run(m, 6);
  assert.ok(ev.some((e) => e.type === 'blocked' && e.by === 'opp'), 'face shot blocked by high guard');
});

test('the input buffer keeps a dodge pressed during a punch', () => {
  const m = fightingMatch();
  m.opp.clock = 0;
  press(m, { punchL: true });
  run(m, 6); // landed; recovery
  press(m, { left: true });
  run(m, 6);
  assert.equal(m.player.state, 'dodge');
});

test('after three hits in a row he covers up and ripostes', () => {
  const m = fightingMatch();
  m.opp.setState('recover', 200);
  for (let i = 0; i < 3; i++) { press(m, { punchL: true }); run(m, 10); }
  const ev = run(m, 30);
  assert.ok(ev.some((e) => e.type === 'cover') || m.opp.state === 'cover' || m.opp.state === 'telegraph');
});

test('knockdown, count, get up with less health; third knockdown is a TKO', () => {
  const m = fightingMatch();
  m.t = { ...m.t, oneCountKO: { base: 0, super: 0, counter: 0, perKnockdown: 0 } }; // he always gets up here
  for (let k = 1; k <= 3; k++) {
    m.opp.health = 1; m.opp.setState('recover', 200); m.player.resetState();
    press(m, { punchL: true });
    run(m, 30);
    assert.equal(m.phase, 'count', `knockdown ${k}`);
    run(m, 60 * 12);
    if (k < 3) {
      assert.equal(m.phase, 'fight', 'he got up');
      assert.ok(Math.abs(m.opp.health - 100 * METRONOME.getup.restore[k - 1]) < 1e-9);
      run(m, 60);
    }
  }
  assert.equal(m.phase, 'over');
  assert.equal(m.result.method, 'KO technique');
  assert.equal(m.result.winner, 'player');
});

test('sometimes he stays down for the ten on the first knockdown', () => {
  const m = fightingMatch();
  m.t = { ...m.t, oneCountKO: { base: 1, super: 0, counter: 0, perKnockdown: 0 } };
  m.opp.health = 1; m.opp.setState('recover', 200); m.player.resetState();
  press(m, { punchL: true });
  run(m, 30);
  assert.equal(m.phase, 'count');
  assert.equal(m.down.getupAt, 99);
  run(m, 60 * 12);
  assert.equal(m.phase, 'over');
  assert.equal(m.result.method, 'KO');
});

test('a Coup de grace knockdown sends him spinning: the count waits for the spin', () => {
  const m = fightingMatch();
  m.opp.health = 1; m.opp.setState('recover', 200); m.player.resetState(); m.player.meter = 100;
  press(m, { super: true });
  run(m, 40);
  assert.equal(m.phase, 'count');
  assert.equal(m.down.spin, true);
  assert.equal(m.down.fall, m.t.match.fallFrames + m.t.match.spinFrames);
  run(m, m.t.match.fallFrames + 30);
  assert.equal(m.down.count, 0, 'no count while he spins');
});

test('a dodge cancels a missed punch and chains into another dodge', () => {
  const m = fightingMatch();
  m.opp.setState('guard', 999);
  m.opp.vulnerability = () => ({ guard: 'immune' }); // the punch whiffs
  press(m, { punchL: true });
  run(m, 7);
  assert.equal(m.player.landed, false);
  assert.equal(m.player.state, 'punch');
  press(m, { left: true });
  assert.equal(m.player.state, 'dodge');
  run(m, 14);
  press(m, { right: true });
  assert.equal(m.player.state, 'dodge');
  assert.equal(m.player.dodgeDir, 'R');
});

test('the player gets up by mashing, stays down without', () => {
  let m = fightingMatch();
  m.player.health = 1; const t = oppAttack(m, 'tic'); run(m, t + 2);
  assert.equal(m.phase, 'count');
  for (let i = 0; i < 400 && m.phase === 'count'; i++) m.step(i % 4 === 0 ? { punchL: true } : {});
  assert.equal(m.phase, 'fight');
  m = fightingMatch();
  m.player.health = 1; const t2 = oppAttack(m, 'tic'); run(m, t2 + 2);
  run(m, 60 * 13);
  assert.equal(m.phase, 'over');
  assert.equal(m.result.winner, 'opp');
});

test('same seed and same inputs give the same fight', () => {
  const play = () => {
    const m = new Match({ tuning: TUNING, opponent: METRONOME, difficulty: DIFFICULTY.normal, seed: 42 });
    const log = [];
    for (let i = 0; i < 60 * 40; i++) {
      m.step({ punchL: i % 37 === 0, left: i % 53 === 0, up: i % 3 === 0 });
      for (const e of m.drainEvents()) log.push(`${i}:${e.type}`);
    }
    return log.join(',') + `|${m.player.health}|${m.opp.health}`;
  };
  assert.equal(play(), play());
});

test('a whole AI fight runs without errors through all phases', () => {
  const m = new Match({ tuning: TUNING, opponent: METRONOME, difficulty: DIFFICULTY.facile, seed: 3 });
  const seen = new Set();
  for (let i = 0; i < 60 * 60 * 8 && m.phase !== 'over'; i++) {
    const o = m.opp;
    const inp = {};
    // A decent bot: dodges red cues right, blocks white ones, punches openings.
    if (o.state === 'telegraph' && o.dur - o.f === 6) { if (o.move.cue === 'red') inp.right = true; }
    inp.down = o.state === 'telegraph' && o.move.cue === 'white';
    if ((o.state === 'recover' || o.state === 'taunt' || o.state === 'stunned') && i % 8 === 0) inp.punchL = true;
    if (m.phase === 'count' && i % 4 === 0) inp.punchL = true;
    m.step(inp);
    seen.add(o.phase);
  }
  assert.equal(m.phase, 'over');
  assert.ok(seen.has(1), 'reached phase 2');
});

test('recover: mashing while the opponent is down heals, up to the cap', () => {
  const m = fightingMatch();
  m.player.health = 40;
  m.knockdown('opp');
  const ev = [];
  for (let i = 0; i < 160 && m.phase === 'count'; i++) { m.step(i % 2 ? { punchL: true } : {}); ev.push(...m.drainEvents()); }
  assert.ok(ev.some(e => e.type === 'recover'), 'recover events');
  assert.ok(m.player.health > 40, 'healed');
  assert.ok(m.player.health <= 40 + TUNING.recover.maxPerDown + 1e-9, 'capped per knockdown');
});

test('gags: a wacky incident happens in some rounds and the fight goes on after it', () => {
  let seen = 0;
  for (let seed = 1; seed <= 12; seed++) {
    const m = fightingMatch(seed);
    for (let i = 0; i < 60 * 60 && m.phase !== 'over'; i++) {
      m.step({ down: true });
      for (const e of m.drainEvents()) {
        if (e.type !== 'gag') continue;
        seen++;
        assert.ok(['opp', 'pause', 'player'].includes(e.kind));
        if (e.kind === 'opp') assert.equal(m.opp.state, 'stunned');
        if (e.kind === 'pause') {
          assert.equal(m.phase, 'gag');
          run(m, e.frames + 2, { down: true });
          assert.equal(m.phase, 'fight');
        }
      }
    }
  }
  assert.ok(seen >= 5, `incidents seen: ${seen}`);
});
