import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {BOXER_ATLAS_CELL, BOXER_ATLAS_IDS, registerBoxerAtlas, drawSpriteBoxer, opponentSpriteFrame, playerSpriteFrame} from '../../src/render/sprite-boxer.js';
import {CIRCUITS} from '../../src/data/roster.js';
import {TUNING} from '../../src/data/tuning.js';
import {DIFFICULTY} from '../../src/data/difficulty.js';
import {Opponent} from '../../src/core/opponent-ai.js';
import {Player} from '../../src/core/player.js';
import {Rng} from '../../src/core/rng.js';

test('each original atlas contains a transparent 4 by 3 grid',()=>{
  for(const id of BOXER_ATLAS_IDS){
    const b=fs.readFileSync(new URL('../../godot/assets/sprites/'+id+'.png',import.meta.url));
    assert.equal(b.readUInt32BE(16),4*BOXER_ATLAS_CELL);
    assert.equal(b.readUInt32BE(20),3*BOXER_ATLAS_CELL);
    assert.equal(b[25],6);
  }
});
test('all supported opponents use a valid contact, windup and recovery frame',()=>{
  for(const def of CIRCUITS.flatMap(c=>c.opponents).filter(d=>BOXER_ATLAS_IDS.includes(d.id))){
    const o=new Opponent(def,new Rng(11),DIFFICULTY.normal);
    for(const move of Object.values(def.moves)){
      o.move=move;
      for(const state of ['telegraph','active','recover','hit','stunned','getup','ko']){
        o.setState(state,state==='telegraph'?move.telegraph:state==='active'?move.active:16);
        for(let f=0;f<o.dur;f++){
          o.f=f;
          const frame=opponentSpriteFrame(o);
          assert.ok(frame.frame>=0&&frame.frame<12);
          assert.equal(typeof frame.flip,'boolean');
          if(state==='active') assert.ok([3,5,7].includes(frame.frame));
        }
      }
    }
  }
});
test('player switches to high or body contact on the exact rules frame',()=>{
  for(const hand of ['L','R'])for(const high of [true,false]){
    const p=new Player(TUNING);
    p.start({type:'punch',hand,high},[]);
    while(p.f<TUNING.punch.startup)p.tick([]);
    assert.deepEqual(playerSpriteFrame(p,TUNING,'fight'),{frame:high?2:5,flip:hand==='L'});
  }
});
test('bitmap renderer selects the correct atlas cell and falls back when missing',()=>{
  const pose={x:0,y:0,lean:0};
  const calls=[];
  const ctx={save(){},restore(){},translate(){},rotate(){},scale(){},drawImage(...a){calls.push(a)}};
  assert.equal(drawSpriteBoxer(ctx,'missing',{frame:6},pose,{sx:0,sy:0}),false);
  const atlas={width:576,height:432};
  registerBoxerAtlas('toro',atlas);
  assert.equal(drawSpriteBoxer(ctx,'toro',{frame:6,flip:true},pose,{sx:0,sy:0}),true);
  assert.deepEqual(calls[0].slice(0,5),[atlas,288,144,144,144]);
});
