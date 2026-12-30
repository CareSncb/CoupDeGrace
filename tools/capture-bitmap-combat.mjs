// Optional render-only preview of original signature moves in the actual game engine.
// Requires @napi-rs/canvas (and ffmpeg for assembling the silent video).
import {createRequire} from 'node:module';
import path from 'node:path';
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
import {Renderer} from '../src/render/renderer.js';
import {RetroRaster} from '../src/render/retro.js';
import {Hud} from '../src/ui/hud.js';
import {Match} from '../src/core/match.js';
import {TUNING} from '../src/data/tuning.js';
import {DIFFICULTY} from '../src/data/difficulty.js';
import {CIRCUITS} from '../src/data/roster.js';
import {ATLAS_CONFIG} from '../src/render/boxer-atlas-data.js';
import {registerBoxerAtlas,opponentSpriteFrame} from '../src/render/sprite-boxer.js';
const {createCanvas,GlobalFonts,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
GlobalFonts.registerFromPath(path.join(root,'godot/assets/grace_arcade.ttf'),'Grace Arcade');
globalThis.document={createElement:()=>createCanvas(1,1)};
for(const [id,cfg] of Object.entries(ATLAS_CONFIG))registerBoxerAtlas(id,await loadImage(path.join(root,cfg.url)));
const IDs=['gaspard','robot','zaza','titan','boo','cosmo'];
const outDir=process.argv[2]??'/tmp/cdg-atlas-combat';
fs.mkdirSync(outDir,{recursive:true});
const montage=createCanvas(1280,720),mc=montage.getContext('2d');mc.imageSmoothingEnabled=false;
const defs=CIRCUITS.flatMap(c=>c.opponents);
let totalFrames=0;
for(let i=0;i<IDs.length;i++){
  const id=IDs[i],cfg=ATLAS_CONFIG[id],def=defs.find(d=>d.id===id);
  if(!cfg)throw Error('Missing '+id);
  const c=createCanvas(1280,720),ctx=c.getContext('2d'),small=createCanvas(640,360),sc=small.getContext('2d');
  const m=new Match({tuning:TUNING,opponent:def,difficulty:DIFFICULTY.normal,seed:11});
  const r=new Renderer(ctx,true),hud=new Hud(),raster=new RetroRaster(()=>createCanvas(1,1));
  m.phase='fight';m.gagAt=-1;m.opp.setState('guard',999);m.drainEvents();
  let contacted=false,started=false,post=0;
  // Capture an actual simulation with a scripted choice of the signature attack.
  for(let f=0;f<250;f++){
    if(f===20){m.opp.startMove(cfg.signature,m.events);started=true;}
    m.step({});
    const ev=m.drainEvents();r.onEvents(ev,m);hud.onEvents(ev,m);r.update(1/60,m);hud.update(1/60,m);
    const contact=started&&!contacted&&m.opp.state==='active'&&opponentSpriteFrame(m.opp).frame===13;
    if(f%4===0||contact){
      r.draw(m);raster.present(ctx);hud.draw(ctx,m,'TOI');
      sc.imageSmoothingEnabled=false;sc.drawImage(c,0,0,640,360);
      fs.writeFileSync(path.join(outDir,'frame-'+String(totalFrames++).padStart(5,'0')+'.png'),small.toBuffer('image/png'));
      if(contact){contacted=true;if(i<4)mc.drawImage(c,i%2*640,Math.floor(i/2)*360,640,360);}
    }
    if(contacted){post++;if(post>=46)break;}
  }
  if(!contacted)throw Error(id+' never selected its signature active frame');
  console.log(id+' actual signature attack captured');
}
fs.writeFileSync(path.join(root,'docs/boxers-gameplay.png'),montage.toBuffer('image/png'));
console.log(totalFrames+' frames, 15 FPS');
