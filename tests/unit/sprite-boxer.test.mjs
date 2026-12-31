import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {BOXER_ATLAS_CELL, BOXER_ATLAS_IDS, registerBoxerAtlas, drawSpriteBoxer, opponentSpriteFrame, playerSpriteFrame, boxerAtlasInfo, attackSpriteFrames, opponentVictoryFrame, drawAtlasPreview} from '../../src/render/sprite-boxer.js';
import {CIRCUITS} from '../../src/data/roster.js';
import {TUNING} from '../../src/data/tuning.js';
import {DIFFICULTY} from '../../src/data/difficulty.js';
import {Opponent} from '../../src/core/opponent-ai.js';
import {Player} from '../../src/core/player.js';
import {Rng} from '../../src/core/rng.js';

test('all 49 adversaries plus the champion are covered, with 46 extended signature atlases',()=>{
  const defs=CIRCUITS.flatMap(c=>c.opponents);
  assert.equal(defs.length,49);
  assert.equal(BOXER_ATLAS_IDS.length,50);
  assert.equal(BOXER_ATLAS_IDS.filter(id=>boxerAtlasInfo(id).rows===4).length,46);
  for(const d of defs)assert.ok(boxerAtlasInfo(d.id),d.id+' missing');
  const manifest=JSON.parse(fs.readFileSync(new URL('../../godot/data/boxer_atlases.json',import.meta.url)));
  assert.deepEqual(manifest,Object.fromEntries(BOXER_ATLAS_IDS.map(id=>[id,boxerAtlasInfo(id)])));
});

test('each original atlas contains its own transparent 4-column grid',()=>{
  const hashes=new Set();
  for(const id of BOXER_ATLAS_IDS){
    const b=fs.readFileSync(new URL('../../godot/assets/sprites/'+id+'.png',import.meta.url));
    const cfg=boxerAtlasInfo(id);
    assert.equal(b.readUInt32BE(16),4*BOXER_ATLAS_CELL);
    assert.equal(b.readUInt32BE(20),cfg.rows*BOXER_ATLAS_CELL);
    assert.equal(b[25],6);
    const hash=b.toString('base64');
    assert.ok(!hashes.has(hash),id+' must not reuse another fighter atlas');hashes.add(hash);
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
          assert.ok(frame.frame>=0&&frame.frame<boxerAtlasInfo(def.id).rows*4);
          assert.equal(typeof frame.flip,'boolean');
          if(state==='active') assert.equal(frame.frame,attackSpriteFrames(def.id,move)[1]);
        }
      }
    }
  }
});
test('all extended fighters have a distinct signature animation linked to a real move',()=>{
  for(const def of CIRCUITS.flatMap(c=>c.opponents)){
    const c=boxerAtlasInfo(def.id);
    if(c?.rows!==4)continue;
    const signature=def.moves[c.signature]??Object.values(def.moves).find(m=>m.id===c.signature);
    assert.ok(signature,def.id+' signature missing in combat rules');
    assert.deepEqual(attackSpriteFrames(def.id,signature),[12,13]);
    assert.equal(opponentVictoryFrame(def.id).frame,15);
    const o=new Opponent(def,new Rng(11),DIFFICULTY.normal);
    o.move=signature;
    o.setState('telegraph',signature.telegraph);o.f=Math.floor(o.dur*0.7);
    assert.equal(opponentSpriteFrame(o).frame,12);
    o.setState('active',signature.active);o.f=0;
    assert.equal(opponentSpriteFrame(o).frame,13);
    for(const move of Object.values(def.moves).filter(m=>m.anim==='throw'))assert.deepEqual(attackSpriteFrames(def.id,move),[2,14]);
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
test('menu portrait shares the exact combat atlas, clips pose bounds and keeps locked fighter silhouettes',()=>{
  const atlas={width:576,height:576},calls=[];
  registerBoxerAtlas('gaspard',atlas);
  const ctx={save(){},restore(){},drawImage(...a){calls.push([this.filter,...a]);}};
  assert.equal(drawAtlasPreview(ctx,'gaspard',10,20,272,999,true),true);
  assert.deepEqual(calls[0],['brightness(0)',atlas,432,432,144,144,10,20,272,272]);
  assert.equal(drawAtlasPreview(ctx,'missing',0,0,200),false);
});
