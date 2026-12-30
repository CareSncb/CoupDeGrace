/** Original individually posed bitmap atlas. Combat state selects frames; no game rules change. */
export const BOXER_ATLAS_CELL = 144;
export const BOXER_ATLAS_IDS = ['player', 'metronome', 'toro', 'imperia'];
const ATLAS_URLS = {
  player: 'godot/assets/sprites/player.png',
  metronome: 'godot/assets/sprites/metronome.png',
  toro: 'godot/assets/sprites/toro.png',
  imperia: 'godot/assets/sprites/imperia.png',
};
const atlasCache = new Map();
/** The loader is deliberately optional in headless gameplay tests. */
export function registerBoxerAtlas(id, image) { atlasCache.set(id, image); }
export function preloadBoxerAtlases() {
  if (typeof Image === 'undefined') return;
  for (const id of BOXER_ATLAS_IDS) if (!atlasCache.has(id)) {
    const img = new Image(); img.src=ATLAS_URLS[id]; atlasCache.set(id,img);
  }
}
function spriteFrame(frame, flip=false) { return {frame,flip}; }
export function opponentSpriteFrame(o, hit = null) {
  const m=o.move, f=o.f, t=o.dur?f/o.dur:0;
  const wind = ['hook'].includes(m?.anim)?4:['uppercut','body','charge','dive','overhead'].includes(m?.anim)?6:2;
  const strike = m?.anim==='hook'||m?.anim==='body'?5:['uppercut','dive','overhead'].includes(m?.anim)?7:3;
  const flipFor = frame => {
    // Different original artists' poses are authored on different sides.
    const native = o.def.id==='toro' || (o.def.id==='metronome' && frame===7) ? 'L' : 'R';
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
  if(o.state==='victory')return spriteFrame(7);
  if(o.state==='taunt')return spriteFrame(f%24<12?2:10);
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
  const positions={0:[.22,.33],1:[.16,.64],2:[.29,.34],3:[.21,.48],4:[.35,.42],5:[.16,.45],6:[.19,.76],7:[.29,.18]};
  let [x,y]=positions[frame.frame]??[.22,.5];
  if(frame.frame===5)x=-x;
  return {x:.5+side*x,y};
}
export function drawSpriteBoxer(ctx,id,frame,pose,options) {
  const im=atlasCache.get(id);
  if(!im||!(im.naturalWidth||im.width)||im.complete===false)return false;
  const C=BOXER_ATLAS_CELL,back=id==='player';
  // fixed scale and waist anchoring: changes of pose do not resize the fighter.
  const size=back?535:id==='toro'?555:id==='imperia'?530:525;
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
      const gx=-size/2+size*pos.x,gy=top+size*pos.y,r=29+g.amount*12;
      ctx.save();ctx.globalAlpha=.22*g.amount;ctx.fillStyle=g.color;ctx.beginPath();ctx.arc(gx,gy,r*1.35,0,Math.PI*2);ctx.fill();
      ctx.globalAlpha=.7*g.amount;ctx.strokeStyle=g.color;ctx.lineWidth=4;ctx.beginPath();ctx.arc(gx,gy,r,0,Math.PI*2);ctx.stroke();ctx.restore();
    }
  }
  ctx.restore();return true;
}
