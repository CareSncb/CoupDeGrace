/** Original individually posed bitmap atlas. Combat state selects frames; no game rules change. */
import { ATLAS_CONFIG } from './boxer-atlas-data.js';
export const BOXER_ATLAS_CELL = 144;
export const BOXER_ATLAS_IDS = Object.keys(ATLAS_CONFIG);
const atlasCache = new Map();
/** The loader is deliberately optional in headless gameplay tests. */
export function registerBoxerAtlas(id, image) { atlasCache.set(id, image); }
export function preloadBoxerAtlases(...ids) {
  if (typeof Image === 'undefined') return;
  for (const id of ids.length?ids:['player']) if (ATLAS_CONFIG[id]&&!atlasCache.has(id)) {
    const img = new Image(); img.src=ATLAS_CONFIG[id].url; atlasCache.set(id,img);
    // Keep the champion and the four visible opponent cards decoded.
    while(atlasCache.size>5){
      const stale=[...atlasCache.keys()].find(key=>key!=='player'&&key!==id);
      if(!stale)break;atlasCache.delete(stale);
    }
  }
}
function spriteFrame(frame, flip=false) { return {frame,flip}; }
export function boxerAtlasInfo(id) { return ATLAS_CONFIG[id]??null; }
/** Use the original atlas cells in the menu without combat position/scale offsets. */
export function drawAtlasPreview(ctx,id,x,y,size,frame=0,dark=false){
  preloadBoxerAtlases(id);
  const c=ATLAS_CONFIG[id],im=atlasCache.get(id);
  if(!c||!im||!(im.naturalWidth||im.width)||im.complete===false)return false;
  const n=Math.max(0,Math.min(c.rows*4-1,Math.floor(frame))),C=BOXER_ATLAS_CELL;
  ctx.save();ctx.imageSmoothingEnabled=false;
  if(dark)ctx.filter='brightness(0)';
  ctx.drawImage(im,n%4*C,Math.floor(n/4)*C,C,C,x,y,size,size);
  ctx.restore();return true;
}
export function attackSpriteFrames(id,move) {
  const c=ATLAS_CONFIG[id], anim=move?.anim??'jab', extended=c?.rows===4;
  const special=extended&&(move?.id===c.signature ||
    (['kick','highkick'].includes(anim)&&['kick','highkick'].includes(c.anim)) ||
    (['overhead','charge','dive','grab'].includes(anim)&&anim===c.anim));
  if(special)return [12,13];
  if(extended&&anim==='throw')return [2,14];
  if(extended&&anim==='overhead')return [14,3];
  return [
    anim==='hook'?4:['uppercut','body','charge','dive','overhead','grab'].includes(anim)?6:2,
    anim==='hook'||anim==='body'?5:['uppercut','dive','overhead'].includes(anim)?7:3
  ];
}
export function opponentVictoryFrame(id){return spriteFrame(ATLAS_CONFIG[id]?.rows===4?15:7);}
export function opponentSpriteFrame(o, hit = null) {
  const m=o.move, f=o.f, t=o.dur?f/o.dur:0;
  const id=o.def.id, cfg=ATLAS_CONFIG[id], [wind,strike]=attackSpriteFrames(id,m);
  const flipFor = frame => {
    const native = cfg?.nativeLeft.includes(frame)?'L':'R';
    return (m?.hand??native)!==native;
  };
  if (['telegraph','feint'].includes(o.state)) {
    if (t<0.12) return spriteFrame(0);
    if (m?.thrown && t>=1-m.thrown.flight/m.telegraph) return spriteFrame(strike,flipFor(strike));
    return spriteFrame(wind,flipFor(wind));
  }
  if(o.state==='active')return spriteFrame(strike,flipFor(strike));
  if(o.state==='recover')return f<2?spriteFrame(strike,flipFor(strike)):spriteFrame(o.crashed?11:10);
  if(o.state==='hit')return spriteFrame(t>0.72?10:hit?.high===false?9:8, (hit?.dir??1)<0);
  if(['stunned','down','ko'].includes(o.state))return spriteFrame(11);
  if(o.state==='getup')return spriteFrame(t<0.4?9:t<0.75?1:0);
  if(o.state==='victory')return opponentVictoryFrame(id);
  if(o.state==='taunt')return spriteFrame(cfg?.rows===4?(f%30<22?15:10):(f%24<12?2:10));
  if(['parry','block','cover'].includes(o.state))return spriteFrame(0);
  const zone=o.guardZone();
  return spriteFrame(zone==='low'?1:zone==='none'?10:0);
}
export function playerSpriteFrame(p,T,phase,hit=null) {
  const f=p.f;
  if(p.state==='block')return spriteFrame(1);
  if(p.state==='dodge')return spriteFrame(p.dodgeDir==='L'?7:6);
  if(p.state==='duck')return spriteFrame(8);
  if(p.state==='slip')return spriteFrame(9,p.dodgeDir==='R');
  if(['hit','recoil','down','ko'].includes(p.state))return spriteFrame(9,(hit?.dir??1)>0);
  if(p.state==='victory')return spriteFrame(11);
  if(p.state==='punch'){
    const flip=p.punch.hand==='L',start=T.punch.startup,active=T.punch.active;
    if(f<start)return spriteFrame(f===0?0:10,flip);
    if(f<start+active+2)return spriteFrame(p.punch.high?2:5,flip);
    return spriteFrame(f<start+active+5?1:0);
  }
  if(p.state==='super'){
    const L=T.super.levels[p.punch.level-1],start=L.startup??T.super.startup,sp=L.spacing??T.super.spacing,k=f-start;
    if(k<0)return spriteFrame(10);
    const blow=Math.min(L.hits-1,Math.floor(k/sp)),since=k-blow*sp;
    if(since<T.super.active+1)return spriteFrame(11,blow%2===1);
    if(blow<L.hits-1)return spriteFrame(10,(blow+1)%2===1);
    return spriteFrame(0);
  }
  return spriteFrame(phase==='count'?8:0);
}
function spriteGlovePoint(id,frame,side) {
  // local normalized glove centre relative to atlas cell; keep a solid cue even on full sprites.
  const positions={0:[.22,.33],1:[.16,.64],2:[.29,.34],3:[.21,.48],4:[.35,.42],5:[.16,.45],6:[.19,.76],7:[.29,.18],12:[.26,.40],13:[.20,.50],14:[.26,.18],15:[.26,.26]};
  let [x,y]=positions[frame.frame]??[.22,.5];
  if(frame.frame===5)x=-x;
  return {x:.5+side*x,y};
}
export function drawSpriteBoxer(ctx,id,frame,pose,options) {
  preloadBoxerAtlases(id);
  const im=atlasCache.get(id);
  if(!im||!(im.naturalWidth||im.width)||im.complete===false)return false;
  const C=BOXER_ATLAS_CELL,back=id==='player';
  // fixed scale and waist anchoring: changes of pose do not resize the fighter.
  const size=ATLAS_CONFIG[id]?.size??525;
  const terminal=options.state==='down'||options.state==='ko'||options.state==='getup';
  const x=options.sx+pose.x*(back?0.98:0.72);
  const y=options.sy+pose.y*(terminal ? 1 : (back ? 0.65 : 0.52));
  ctx.save();ctx.imageSmoothingEnabled=false;
  ctx.translate(x,y);
  ctx.rotate(pose.lean*(terminal?1.5:.34));
  if(terminal)ctx.scale(1,Math.min(1.05,Math.max(0.52,pose.squash??1)));
  ctx.globalAlpha=options.alpha??1;
  const bottom=back?-10:75,top=bottom-size;
  ctx.save();if(frame.flip)ctx.scale(-1,1);
  ctx.drawImage(im,(frame.frame%4)*C,Math.floor(frame.frame/4)*C,C,C,-size/2,top,size,size);
  ctx.restore();
  if(options.glow&&options.glow.amount>0){
    const g=options.glow;
    for(const side of g.side===0?[-1,1]:[g.side]){
      const pos=spriteGlovePoint(id,frame,side);
      const gx=-size/2+size*pos.x,gy=top+size*(g.foot ? 0.73 : pos.y),r=29+g.amount*12;
      ctx.save();ctx.globalAlpha=.22*g.amount;ctx.fillStyle=g.color;ctx.beginPath();ctx.arc(gx,gy,r*1.35,0,Math.PI*2);ctx.fill();
      ctx.globalAlpha=.7*g.amount;ctx.strokeStyle=g.color;ctx.lineWidth=4;ctx.beginPath();ctx.arc(gx,gy,r,0,Math.PI*2);ctx.stroke();ctx.restore();
    }
  }
  ctx.restore();return true;
}
