import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Match } from '../../src/core/match.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';
import { CIRCUITS, circuitUnlocked, opponentUnlocked } from '../../src/data/roster.js';
import { PIA, BRIOCHE, IXCHEL } from '../../src/data/opponents/bronze.js';
import { VOLT, MIRELA, TORO, CONSTANCE } from '../../src/data/opponents/argent.js';
import { KAZIMIR, LULU, NOTAIRE, AMARU } from '../../src/data/opponents/or.js';
import { HANA, TITAN, VESPER, IMPERIA } from '../../src/data/opponents/platine.js';

const ALL = CIRCUITS.flatMap((c) => c.opponents);
const DEFENSES = ['dodgeL', 'dodgeR', 'duck'];
const ANIMS = ['throw', 'jab', 'hook', 'body', 'uppercut', 'overhead', 'charge', 'dive', 'kick', 'highkick', 'grab'];

function fightingMatch(def, seed = 5) {
  const m = new Match({ tuning: TUNING, opponent: def, difficulty: DIFFICULTY.normal, seed });
  while (m.phase !== 'fight') m.step({});
  m.drainEvents();
  m.opp.setState('guard', 100000);
  return m;
}
const run = (m, n, inp = {}) => { for (let i = 0; i < n; i++) m.step(inp); return m.drainEvents(); };

/** A competent bot: reads cues, dodges on time, punishes openings, varies targets. */
function bot(m, i) {
  const o = m.opp, inp = {};
  if (m.phase === 'count') return i % 4 === 0 ? { punchL: true } : {};
  if ((o.state === 'telegraph') && o.move) {
    const left = o.dur - o.f, lead = o.move.dodgeWindow ? 4 : 6;
    if (left === lead) {
      const d = o.move.avoid.find((a) => a.startsWith('dodge'));
      if ((!o.move.blockable || o.move.cue !== 'white') && o.move.avoid.length) { if (d === 'dodgeL') inp.left = true; else if (d === 'dodgeR') inp.right = true; else inp.duck = true; }
    }
    inp.down = o.move.blockable && (o.move.cue === 'white' || !o.move.avoid.length) && left < 12;
  }
  const open = ['recover', 'taunt', 'stunned', 'hit'].includes(o.state);
  if (open && i % 7 === 0) { inp.punchL = true; inp.up = (i / 7) % 2 === 0; }
  if (m.player.charges >= 1 && (o.state === 'stunned' || (o.move?.armored && o.state === 'telegraph'))) inp.super = true;
  return inp;
}

test('every opponent definition is complete and consistent', () => {
  assert.equal(ALL.length, 49);
  const ids = new Set();
  for (const d of ALL) {
    assert.ok(!ids.has(d.id), `duplicate id ${d.id}`); ids.add(d.id);
    for (const k of ['name', 'nickname', 'origin', 'quote', 'bio', 'weaknessText', 'look', 'react', 'getup']) assert.ok(d[k], `${d.id}.${k}`);
    assert.ok(d.moves[d.react.riposte], `${d.id}: riposte move exists`);
    if (d.react.parryRiposte) assert.ok(d.moves[d.react.parryRiposte], `${d.id}: parry riposte exists`);
    for (const [id, mv] of Object.entries(d.moves)) {
      assert.equal(mv.id, id, `${d.id}.${id} id`);
      assert.ok(ANIMS.includes(mv.anim), `${d.id}.${id} anim`);
      assert.ok(mv.avoid.every((a) => DEFENSES.includes(a)), `${d.id}.${id} avoid`);
      assert.ok(mv.avoid.length > 0 || mv.blockable, `${d.id}.${id} can be avoided or blocked`);
      if (mv.chain) assert.ok(d.moves[mv.chain], `${d.id}.${id} chains to an existing move`);
    }
    for (const ph of d.phases) {
      assert.ok(ph.patterns.some((p) => !p.if), `${d.id} ${ph.name}: an unconditional pattern exists`);
      for (const p of ph.patterns) for (const s of p.steps) {
        for (const ref of [s.move, s.feint, s.mirror?.high, s.mirror?.low, s.predict?.L, s.predict?.R]) if (ref) assert.ok(d.moves[ref], `${d.id}: step uses ${ref}`);
      }
    }
  }
});

test('progression: circuits and boxers open in order', () => {
  assert.equal(circuitUnlocked(0, {}), true);
  assert.equal(opponentUnlocked(0, 1, {}), false);
  assert.equal(opponentUnlocked(0, 1, { metronome: true }), true);
  const bronze = Object.fromEntries(CIRCUITS[0].opponents.map((o) => [o.id, true]));
  const argent = CIRCUITS.findIndex((c) => c.id === 'argent');
  const sauvage = CIRCUITS.findIndex((c) => c.id === 'sauvage');
  assert.equal(circuitUnlocked(sauvage, {}), true, 'the bonus circuit is open from the start');
  assert.equal(circuitUnlocked(argent, {}), false);
  assert.equal(circuitUnlocked(argent, bronze), true, 'the bonus circuit does not block the next one');
  const idx = (id) => CIRCUITS.findIndex((c) => c.id === id);
  const all = (id) => Object.fromEntries(CIRCUITS[idx(id)].opponents.map((o) => [o.id, true]));
  assert.equal(circuitUnlocked(idx('foraine'), {}), true, 'the Fête Foraine is open from the start');
  assert.equal(circuitUnlocked(idx('frisson'), {}), false, 'Frisson waits for the Fête Foraine');
  assert.equal(circuitUnlocked(idx('frisson'), all('foraine')), true);
  assert.equal(circuitUnlocked(idx('maison'), all('foraine')), false, 'À la Maison waits for Frisson');
  assert.equal(circuitUnlocked(idx('maison'), all('frisson')), true);
  assert.equal(circuitUnlocked(idx('secret'), all('aventure')), false, 'the Referee waits for Bizarre-Bizarre');
  assert.equal(circuitUnlocked(idx('secret'), all('bizarre')), true);
  assert.equal(opponentUnlocked(argent, 0, bronze), true);
});

test('Pia: random guard is deterministic per seed', () => {
  const a = fightingMatch(PIA, 9), b = fightingMatch(PIA, 9);
  const seq = (m) => { const out = []; for (let i = 0; i < 400; i++) { m.opp.clock = i; out.push(m.opp.guardZone()); } return out.join(); };
  assert.equal(seq(a), seq(b));
  assert.ok(seq(a).includes('high') && seq(a).includes('low'));
});

test('Brioche: hitting him during his snack stuns him; leaving him heals him', () => {
  let m = fightingMatch(BRIOCHE);
  m.opp.health = 60; m.opp.queue = [{ taunt: 120, heal: 14, say: 'x' }]; m.opp.next(m.events);
  run(m, 120);
  assert.ok(m.opp.health > 70, 'healed');
  m = fightingMatch(BRIOCHE);
  m.opp.health = 60; m.opp.queue = [{ taunt: 120, heal: 14, say: 'x' }]; m.opp.next(m.events);
  run(m, 20); m.step({ punchL: true, up: true });
  const ev = run(m, 8);
  assert.ok(ev.some((e) => e.type === 'weakSpot'), 'his snack is his weak spot');
  assert.equal(m.opp.state, 'stunned');
});

test('Brioche: his belly absorbs body blows', () => {
  const m = fightingMatch(BRIOCHE);
  m.opp.setState('recover', 200);
  m.step({ punchL: true }); run(m, 8);
  assert.ok(Math.abs(m.opp.health - (120 - TUNING.punch.dmgBody * 0.5)) < 1e-9);
});

test('Ixchel: feints are flagged so they can stay silent', () => {
  const m = fightingMatch(IXCHEL);
  m.opp.queue = [{ feint: 'vuelta', at: 18 }]; m.opp.next(m.events);
  const ev = m.drainEvents();
  assert.ok(ev.some((e) => e.type === 'telegraph' && e.feint));
  assert.equal(IXCHEL.feintsSilent, true);
});

test('Doc Volt: countering the charged Décharge deals the big multiplier', () => {
  const m = fightingMatch(VOLT);
  m.opp.startMove('decharge', m.events);
  run(m, 50); // still inside the 85 % window
  m.step({ punchL: true, up: true });
  const ev = run(m, 8);
  const hit = ev.find((e) => e.type === 'hit' && e.counter);
  assert.ok(hit, 'counter');
  assert.ok(hit.weak, 'the Décharge is his weak spot');
  assert.ok(Math.abs(hit.dmg - TUNING.punch.dmgHead * 3.5 * TUNING.weakSpot.mult) < 1e-9);
});

test('Mirela: guards where you aimed and throws your punch back', () => {
  const m = fightingMatch(MIRELA);
  for (let i = 0; i < 3; i++) { m.opp.setState('recover', 200); m.step({ punchL: true }); run(m, 30); }
  m.opp.setState('guard', 100000);
  assert.equal(m.opp.guardZone(), 'low');
  m.opp.queue = [{ mirror: { high: 'echoHaut', low: 'echoBas' } }]; m.opp.next(m.events);
  assert.equal(m.opp.move.id, 'echoBas');
});

test('Toro: an early dodge fails, a last-moment dodge sends him into the ropes', () => {
  let m = fightingMatch(TORO);
  let t = (m.opp.startMove('charge', m.events), m.opp.dur);
  run(m, t - 14); m.step({ right: true });
  let ev = run(m, 16);
  assert.ok(ev.some((e) => e.type === 'early'), 'too early');
  assert.ok(m.player.health < 100);
  m = fightingMatch(TORO);
  t = (m.opp.startMove('charge', m.events), m.opp.dur);
  run(m, t - 5); m.step({ right: true });
  ev = run(m, 8);
  assert.ok(ev.some((e) => e.type === 'crash'), 'into the ropes');
  assert.equal(m.player.health, 100);
});

test('Constance: she only attacks once you stay in guard', () => {
  let m = new Match({ tuning: TUNING, opponent: CONSTANCE, difficulty: DIFFICULTY.normal, seed: 2 });
  let attacks = 0;
  for (let i = 0; i < 600; i++) { m.step({}); attacks += m.drainEvents().filter((e) => e.type === 'telegraph' && !e.feint).length; }
  const idle = attacks;
  m = new Match({ tuning: TUNING, opponent: CONSTANCE, difficulty: DIFFICULTY.normal, seed: 2 });
  attacks = 0;
  for (let i = 0; i < 600; i++) { m.step({ down: true }); attacks += m.drainEvents().filter((e) => e.type === 'telegraph' && !e.feint).length; }
  assert.ok(attacks > idle * 2, `guarding provokes her (${idle} → ${attacks})`);
});

test('Coup de grâce: the full arrow breaks the guard in three blows', () => {
  const m = fightingMatch(CONSTANCE); // guard: all
  m.player.meter = 100;
  m.step({ super: true });
  const ev = run(m, 80);
  const hits = ev.filter((e) => e.type === 'hit' && e.by === 'player' && e.super);
  assert.equal(hits.length, 3);
  assert.equal(m.player.meter, 0);
});

test('fire: a full arrow lights the gloves, punches hit harder until a hit taken puts it out', () => {
  const plain = fightingMatch(PIA); plain.opp.queue = [{ open: 200 }]; plain.opp.setState('stunned', 200);
  const lit = fightingMatch(PIA); lit.opp.queue = [{ open: 200 }]; lit.opp.setState('stunned', 200);
  lit.player.meter = 100;
  assert.ok(lit.player.onFire && !plain.player.onFire);
  const hp = [plain.opp.health, lit.opp.health];
  plain.step({ punchL: true }); lit.step({ punchL: true });
  const ev = run(lit, 12); run(plain, 12);
  const hit = ev.find((e) => e.type === 'hit' && e.by === 'player');
  assert.ok(hit && hit.fire, 'the punch is a fire punch');
  const dPlain = hp[0] - plain.opp.health, dLit = hp[1] - lit.opp.health;
  assert.ok(Math.abs(dLit - dPlain * TUNING.fire.mult) < 1e-6, `${dPlain} x ${TUNING.fire.mult} = ${dLit}`);
  lit.player.addMeter(-TUNING.meter.lossOnHit);
  assert.ok(!lit.player.onFire, 'a hit taken puts the fire out');
});

test('riposte: the punch right after a perfect dodge hits harder', () => {
  const m = fightingMatch(PIA);
  const t = (m.opp.startMove('grain', m.events), m.opp.dur);
  run(m, t - 3); m.step({ left: true }); run(m, 3);
  assert.ok(m.player.riposte > 0);
  m.opp.setState('recover', 100); run(m, 14);
  m.step({ punchL: true, up: true });
  const ev = run(m, 8);
  const hit = ev.find((e) => e.type === 'hit' && e.riposte);
  assert.ok(hit);
  assert.ok(Math.abs(hit.dmg - TUNING.punch.dmgHead * TUNING.counter.riposteMult * PIA.weakness.head) < 1e-9);
});

test('Kazimir: no visual cue, and his frozen blow slows your punches', () => {
  assert.ok(Object.values(KAZIMIR.moves).every((mv) => mv.cue === 'none'));
  const m = fightingMatch(KAZIMIR);
  m.opp.startMove('blizzard', m.events);
  const ev = run(m, m.opp.dur + 2);
  assert.ok(ev.some((e) => e.type === 'chill'));
  run(m, 40);
  m.step({ punchL: true });
  assert.equal(m.player.dur, TUNING.punch.startup + TUNING.punch.active + TUNING.punch.recovery + TUNING.punch.chillRecovery);
});

test('Lulu: the boomerang comes back from the other side', () => {
  const m = fightingMatch(LULU);
  m.opp.startMove('boomerang', m.events);
  let t = m.opp.dur;
  run(m, t - 4); m.step({ left: true });
  run(m, 8);
  assert.equal(m.player.health, 100, 'first dodge works');
  assert.equal(m.opp.move.id, 'retour');
  t = m.opp.dur - m.opp.f;
  run(m, t - 4); m.step({ left: true }); // same side again: caught
  run(m, 8);
  assert.ok(m.player.health < 100, 'dodging the same side twice gets caught');
});

test('Lulu: dodging both ways leaves her wide open', () => {
  const m = fightingMatch(LULU);
  m.opp.startMove('boomerang', m.events);
  run(m, m.opp.dur - 4); m.step({ left: true }); run(m, 8);
  run(m, m.opp.dur - m.opp.f - 4); m.step({ right: true }); run(m, 12);
  assert.equal(m.player.health, 100);
  assert.equal(m.opp.state, 'recover');
  assert.ok(m.opp.dur >= 80);
});

test('Le Notaire: aims at your favourite dodge side and says so', () => {
  const m = fightingMatch(NOTAIRE);
  m.opp.memory.lastDodges = ['L', 'L', 'R', 'L'];
  m.opp.queue = [{ predict: { L: 'articleG', R: 'articleD' }, say: { L: 'gauche', R: 'droite' } }]; m.opp.next(m.events);
  assert.equal(m.opp.move.id, 'articleG');
  assert.equal(m.opp.say, 'gauche');
  assert.ok(!m.opp.move.avoid.includes('dodgeL'), 'dodging left again gets caught');
  m.opp.memory.lastDodges = ['R', 'R'];
  m.opp.queue = [{ predict: { L: 'articleG', R: 'articleD' } }]; m.opp.next(m.events);
  assert.equal(m.opp.move.id, 'articleD');
});

test('Cóndor: out of reach in the air, only ducking avoids the dive', () => {
  let m = fightingMatch(AMARU);
  m.opp.startMove('picado', m.events);
  run(m, 10);
  assert.equal(m.opp.vulnerability().guard, 'immune');
  run(m, m.opp.dur - m.opp.f - 4); m.step({ left: true }); run(m, 8);
  assert.ok(m.player.health < 100, 'a side dodge fails');
  m = fightingMatch(AMARU);
  m.opp.startMove('picado', m.events);
  run(m, m.opp.dur - 4); m.step({ duck: true }); run(m, 8);
  assert.equal(m.player.health, 100, 'ducking works');
  assert.equal(m.opp.state, 'recover');
});

for (const def of ALL) {
  test(`a full bot fight against ${def.nickname} ends cleanly`, () => {
    const m = new Match({ tuning: TUNING, opponent: def, difficulty: DIFFICULTY.normal, seed: 11 });
    for (let i = 0; i < 60 * 60 * 10 && m.phase !== 'over'; i++) {
      m.step(bot(m, i));
      m.drainEvents();
      if (m.phase !== 'fight') continue;
      for (const fighter of [m.player, m.opp]) {
        if (fighter.dur > 0) assert.ok(fighter.f <= fighter.dur, def.id + ': overdue ' + fighter.state);
      }
    }
    assert.equal(m.phase, 'over');
    assert.equal(m.result.winner, 'player', def.id + ': no win for the reference bot');
    assert.ok(Number.isFinite(m.opp.health) && Number.isFinite(m.player.health));
    test.diagnostic?.(`${def.nickname}: ${m.result.winner} by ${m.result.method} in round ${m.result.round}`);
    console.log(`  [bot] ${def.nickname}: ${m.result.winner} — ${m.result.method}, round ${m.result.round}, ${m.result.seconds}s`);
  });
}

test('Hana: out of reach while vanished, back in sight at the end of her wind-up', () => {
  const m = fightingMatch(HANA);
  m.opp.startMove('raiG', m.events);
  run(m, 5);
  assert.equal(m.opp.vulnerability().guard, 'immune');
  run(m, Math.ceil(m.opp.dur * 0.6) - m.opp.f + 1);
  assert.notEqual(m.opp.vulnerability().guard, 'immune');
  run(m, m.opp.dur - m.opp.f - 6); m.step({ left: true }); run(m, 10);
  assert.equal(m.player.health, 100, 'dodging after she reappears works');
});

test('Titan: punches only scratch his armoured wind-up; a Coup de grâce breaks it', () => {
  let m = fightingMatch(TITAN);
  m.opp.startMove('grue', m.events);
  const h = m.opp.health;
  m.step({ punchL: true }); run(m, 10);
  assert.ok(m.opp.health < h && h - m.opp.health < 2, 'chip damage only');
  assert.equal(m.opp.state, 'telegraph', 'he keeps coming');
  m = fightingMatch(TITAN);
  m.player.meter = 100;
  m.opp.startMove('grue', m.events);
  m.step({ super: true }); const ev = run(m, 14);
  assert.ok(ev.some((e) => e.type === 'weakSpot'), 'breaking the armour is his weak spot');
  assert.equal(m.opp.state, 'stunned');
});

test('Toro: the opening after a missed Charge is his weak spot, the body only', () => {
  for (const [up, weak] of [[false, true], [true, false]]) {
    const m = fightingMatch(TORO);
    m.opp.startMove('charge', m.events);
    run(m, m.opp.dur - 3); m.step({ left: true }); run(m, 12);
    assert.ok(m.opp.crashed, 'crashed into the ropes');
    m.step({ punchL: true, up }); const ev = run(m, 8);
    assert.equal(ev.some((e) => e.type === 'weakSpot'), weak);
  }
});

test('every opponent has a weak spot that names real moves', () => {
  for (const c of CIRCUITS) for (const o of c.opponents) {
    const ws = o.weakSpot;
    assert.ok(ws && ws.label && ['counter', 'taunt', 'heal', 'crash', 'armor'].includes(ws.on), o.id);
    assert.ok(['head', 'body', 'any'].includes(ws.zone), o.id);
    for (const id of ws.moves ?? []) assert.ok(o.moves[id]?.counterWindow > 0, `${o.id} ${id}`);
  }
});

test('Titan: the quake cannot be dodged, only guarded', () => {
  let m = fightingMatch(TITAN);
  m.opp.startMove('seisme', m.events);
  run(m, m.opp.dur - 5); m.step({ left: true }); run(m, 8);
  assert.ok(m.player.health <= 84, 'a dodge fails');
  m = fightingMatch(TITAN);
  m.opp.startMove('seisme', m.events);
  run(m, m.opp.dur - 8, { down: true }); run(m, 8, { down: true });
  assert.ok(m.player.health > 95, 'guarding takes a quarter');
});

test('Vesper: puts the lights out and steals the super meter', () => {
  const m = fightingMatch(VESPER);
  m.opp.queue = [{ dark: 300 }]; m.opp.setState('guard', 1);
  run(m, 3);
  assert.ok(m.opp.dark > 0);
  m.player.meter = 100;
  m.opp.startMove('eclipse', m.events);
  const ev = run(m, m.opp.dur + 3);
  assert.ok(ev.some((e) => e.type === 'drain'));
  assert.equal(m.player.meter, 0);
});

test('Imperia: a punch into her parry stance is answered at once; waiting opens her', () => {
  let m = fightingMatch(IMPERIA);
  m.opp.queue = [{ parry: 60, open: 40 }]; m.opp.setState('guard', 1); run(m, 3);
  assert.equal(m.opp.state, 'parry');
  m.step({ punchL: true }); const ev = run(m, 8);
  assert.ok(ev.some((e) => e.type === 'parried'));
  assert.equal(m.opp.move.id, 'sentence');
  assert.equal(m.player.state, 'recoil');
  m = fightingMatch(IMPERIA);
  m.opp.queue = [{ parry: 30, open: 40 }]; m.opp.setState('guard', 1); run(m, 35);
  assert.equal(m.opp.state, 'recover');
  assert.equal(m.opp.vulnerability().open, true);
});

test('story: every boxer of the game once, circuits kept whole, the Referee last', async () => {
  const { FIGHTS, CAST, PROLOGUE, CHAPTERS, ENDING, LOSE_LINES } = await import('../../src/data/story.js');
  const { CIRCUITS } = await import('../../src/data/roster.js');
  const ids = CIRCUITS.flatMap((c) => c.opponents.map((o) => o.id));
  assert.deepEqual([...FIGHTS.map((f) => f.opp)].sort(), [...ids].sort());
  assert.equal(FIGHTS[FIGHTS.length - 1].opp, 'arbitre');
  // each circuit is fought in its own order, in one block
  for (const c of CIRCUITS) {
    const at = FIGHTS.findIndex((f) => f.opp === c.opponents[0].id);
    assert.deepEqual(FIGHTS.slice(at, at + c.opponents.length).map((f) => f.opp), c.opponents.map((o) => o.id), c.id);
  }
  const moods = ['confident', 'jolly', 'taunt', 'focus', 'angry', 'shout', 'smug', 'tired', 'pain', 'panic', 'dizzy', 'down', 'defeated', 'victory'];
  const lines = [...PROLOGUE, ...ENDING, ...LOSE_LINES, ...Object.values(CHAPTERS).flatMap((c) => c.lines), ...FIGHTS.flatMap((f) => [...f.before, ...f.win])];
  for (const l of lines) {
    assert.ok(CAST[l.who] || ids.includes(l.who), `speaker ${l.who}`);
    assert.ok(moods.includes(l.mood), `mood ${l.mood}`);
    assert.ok(l.text.length <= 130, `too long: ${l.text}`);
  }
  for (const c of CIRCUITS) assert.ok(CHAPTERS[c.id], `chapter ${c.id}`);
});

test('trophies: 92, unique, each refers to something that exists', async () => {
  const { TROPHIES } = await import('../../src/data/trophies.js');
  const ids = CIRCUITS.flatMap((c) => c.opponents.map((o) => o.id));
  const circuits = ['*', ...CIRCUITS.map((c) => c.id)];
  const stats = ['hitsTaken', 'counters', 'perfectDodges', 'maxCombo', 'weakSpots', 'supers', 'superKO', 'fireHits', 'litUp', 'recovered', 'knockedDown', 'seconds', 'round', 'gags', 'spins', 'oneCountKO', 'hard', 'mirror', 'expert', 'armFreed', 'frostHits', 'shocks', 'oppSlips'];
  assert.equal(TROPHIES.length, 92);
  assert.equal(new Set(TROPHIES.map((t) => t.id)).size, 92);
  for (const t of TROPHIES) {
    assert.ok(t.name && t.desc && t.icon, t.id);
    if (t.kind === 'beat') assert.ok(ids.includes(t.opp), t.id);
    else if (t.kind === 'beatAll') assert.ok(circuits.includes(t.circuit), t.id);
    else if (['fight', 'fightMax', 'total'].includes(t.kind)) assert.ok(stats.includes(t.stat), t.id);
    else if (t.kind === 'gear') assert.ok(['gloves', 'items'].includes(t.what), t.id);
    else if (t.kind === 'record') assert.ok(['tourBest', 'survieBest', 'miniBest', 'dailyStreak', 'coins', 'beaten', 'gold', 'dodgeBest', 'getupBest', 'owned', 'finishes'].includes(t.key), t.id);
    else assert.ok(['story', 'wins', 'distinctGags'].includes(t.kind), `${t.id}: ${t.kind}`);
  }
});

test('thrown objects: every boxer throws, volleys grow, every throw can be dodged', async () => {
  for (const c of CIRCUITS) for (const def of c.opponents) {
    if (def.id === 'lulu') continue;
    const throws = Object.values(def.moves).filter((m) => m.thrown);
    assert.ok(throws.length >= 3, def.id);
    for (const m of throws) {
      assert.ok(m.avoid.includes('dodgeL') && m.avoid.includes('dodgeR'), m.id);
      assert.ok(m.telegraph > m.thrown.flight + 10, 'a wind-up before the flight');
    }
    for (const ph of def.phases) assert.ok(ph.patterns.some((p) => p.steps.some((s) => s.move === 'jetFin')), def.id);
  }
  const n = (id) => CIRCUITS.flatMap((c) => c.opponents).find((o) => o.id === id).phases[0].patterns.at(-1).steps.filter((s) => s.move).length;
  assert.ok(n('sam') > n('pia'));
});

test('supers: each one lands its blows; the hammer and the comet leave him dazed', () => {
  for (let lv = 1; lv <= TUNING.super.levels.length; lv++) {
    const L = TUNING.super.levels[lv - 1];
    const m = new Match({ tuning: TUNING, opponent: CIRCUITS[0].opponents[0], difficulty: DIFFICULTY.normal, seed: 3, superLevel: lv });
    while (m.phase !== 'fight') { m.step({}); m.drainEvents(); }
    m.opp.setState('guard', 100000); m.player.meter = 100;
    m.step({ super: true });
    const ev = [...m.drainEvents()];
    let stunned = false;
    for (let i = 0; i < 120; i++) { m.step({}); for (const e of m.drainEvents()) ev.push(e); if (m.opp.state === 'stunned') stunned = true; }
    const hits = ev.filter((e) => e.type === 'hit' && e.by === 'player' && e.super);
    assert.equal(ev.find((e) => e.type === 'super')?.id, L.id);
    assert.equal(hits.length, L.hits, L.id);
    if (L.stun) assert.ok(stunned, `${L.id} dazes`);
  }
});
