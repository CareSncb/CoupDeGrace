import test from 'node:test';
import assert from 'node:assert/strict';
import { Animator, opponentTarget, playerTarget, defenseEnvelope } from '../../src/render/animator.js';
import { CIRCUITS } from '../../src/data/roster.js';
import { TUNING } from '../../src/data/tuning.js';
import { DIFFICULTY } from '../../src/data/difficulty.js';
import { Player } from '../../src/core/player.js';
import { Opponent } from '../../src/core/opponent-ai.js';
import { Rng } from '../../src/core/rng.js';

const defs = CIRCUITS.flatMap(c => c.opponents);
const draw = (a, t, dt=1/60) => { a.update(dt,t.target,t.arcade); return a.pose(); };
const finite = p => { for (const [k,v] of Object.entries(p)) assert.ok(Number.isFinite(v), `nonfinite ${k}: ${v}`); };
test('first punch contact is drawn on the impact frame, even with zero animation delta', () => {
  for (const hand of ['L','R']) for (const high of [true,false]) {
    const p = new Player(TUNING), a = new Animator('back',true);
    p.start({type:'punch',hand,high},[]);
    let impact; while (p.f < TUNING.punch.startup) {
      const t=playerTarget(p,TUNING,0,'fight'); draw(a,t); impact=p.tick([]);
    }
    assert.ok(impact);
    const t=playerTarget(p,TUNING,0,'fight'), shot=draw(a,t,0);
    assert.equal(shot['g'+hand].y,t.target['g'+hand+'y']);
    assert.ok(shot['g'+hand].y < (high?-550:-390));
    assert.deepEqual(draw(a,t,0)['g'+hand],shot['g'+hand]);
  }
});
test('all scripted attack families have finite wind-up, contact and opening poses', () => {
  let moves=0;
  for (const def of defs) {
    const o=new Opponent(def,new Rng(11),DIFFICULTY.normal), a=new Animator('front',true);
    for(const move of Object.values(def.moves)) {
      o.move=move; moves++;
      for(const state of ['telegraph','active','recover','feint']) {
        o.setState(state,state==='active'?move.active:state==='recover'?Math.max(3,move.recover??12):move.telegraph);
        for(const f of [0,Math.floor(o.dur/2),Math.max(0,o.dur-1)]) {
          o.f=f; const t=opponentTarget(o,1,0); finite(t.target);
          const po=draw(a,t,f===0?0:1/60);
          assert.ok(Number.isFinite(po.gL.x)&&Number.isFinite(po.gR.y),def.id+'/'+move.id);
          if(state==='active'&&f===0) assert.equal(po['g'+move.hand].y,t.target['g'+move.hand+'y']);
          if (state==='recover'&&f===o.dur-1) assert.ok(t.target.gLy>=-155&&t.target.gRy>=-155);
        }
      }
    }
  }
  assert.equal(defs.length,49); assert.ok(moves>200);
});
test('defensive animation spans precisely the protected window', () => {
  const p=new Player(TUNING), a=new Animator('back',true);
  for (const action of ['dodge','duck']) {
    p.start({type:action,dir:'L'},[]);
    const cfg=TUNING[action];
    for(let f=0;f<p.dur;f++) {
      p.f=f; const t=playerTarget(p,TUNING,0,'fight'), shot=draw(a,t);
      const envelope=defenseEnvelope(f,p.dur,cfg.invulnFrom,cfg.invulnTo);
      if(f>=cfg.invulnFrom&&f<=cfg.invulnTo) assert.equal(envelope,1);
      if(action==='dodge') assert.equal(shot.x,-215*envelope);
      else assert.equal(shot.crouch,38*envelope);
    }
  }
});
test('each super blow uses the hand selected by the combat simulation', () => {
  for(let level=1;level<=TUNING.super.levels.length;level++) {
    const p=new Player(TUNING),a=new Animator('back',true);
    p.superLevel=level;p.meter=TUNING.meter.perCharge;
    p.start({type:'super',hand:'R',high:true},[]);
    let hits=0;
    while(p.state==='super') {
      const impact=p.tick([]);
      if(p.state!=='super') break;
      const t=playerTarget(p,TUNING,0,'fight');
      const shot=draw(a,t,impact?0:1/60);
      finite(t.target);
      if(impact) {
        hits++;
        assert.ok(t.arcade.id.includes(':'+impact.hand+':'));
        assert.equal(shot['g'+impact.hand].y,t.target['g'+impact.hand+'y']);
      }
    }
    assert.equal(hits,TUNING.super.levels[level-1].hits);
  }
});
test('held poses ignore extra render calls, but active contact overrides a held bucket', () => {
  const o=new Opponent(defs[0],new Rng(11),DIFFICULTY.normal);
  o.move=Object.values(o.def.moves)[0]; o.setState('telegraph',30); o.f=10;
  const a=new Animator('front',true), t=opponentTarget(o,0,0), shot=draw(a,t);
  for(let i=0;i<5;i++) assert.equal(draw(a,t,1/120).gL.x,shot.gL.x);
  o.setState('active',o.move.active);const hit=opponentTarget(o,0,0);
  assert.equal(draw(a,hit,0)['g'+o.move.hand].y,hit.target['g'+o.move.hand+'y']);
});
