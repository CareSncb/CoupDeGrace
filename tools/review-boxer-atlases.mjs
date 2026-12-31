// Optional asset review via @napi-rs/canvas, using the exact runtime PNGs.
import fs from 'node:fs';
import {createRequire} from 'node:module';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {ATLAS_CONFIG} from '../src/render/boxer-atlas-data.js';
import {CIRCUITS} from '../src/data/roster.js';
const {createCanvas,loadImage,GlobalFonts}=createRequire(import.meta.url)('@napi-rs/canvas');
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
GlobalFonts.registerFromPath(path.join(root,'godot/assets/grace_arcade.ttf'),'Grace Arcade');
const defs=CIRCUITS.flatMap(c=>c.opponents);
const report=[];
const images={};
for(const [id,cfg] of Object.entries(ATLAS_CONFIG)){
  const img=await loadImage(path.join(root,cfg.url));images[id]=img;
  const c=createCanvas(img.width,img.height),ctx=c.getContext('2d');ctx.drawImage(img,0,0);
  const seen=new Set(), frames=[];
  for(let f=0;f<cfg.rows*4;f++){
    const d=ctx.getImageData(f%4*144,Math.floor(f/4)*144,144,144).data;
    let opaque=0,partial=0, x0=144,x1=0,y0=144,y1=0;
    for(let i=3;i<d.length;i+=4){
      if(d[i]===255){opaque++;const n=(i-3)/4,x=n%144,y=Math.floor(n/144);x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1);}
      else if(d[i]!==0)partial++;
    }
    const key=Buffer.from(d).toString('base64');
    if(seen.has(key)||opaque<1700||opaque>144*144*0.9||partial>1)throw Error(id+' invalid frame '+f+' coverage: '+opaque+' partial: '+partial);
    seen.add(key);frames.push({f,opaque,w:x1-x0+1,h:y1-y0+1});
  }
  report.push({id,rows:cfg.rows,frames});
}
const available=defs.filter(d=>images[d.id]);
function sheet(filename, title, sourceFrame){
  const cols=7,w=150,h=174,rows=Math.ceil(available.length/cols);
  const c=createCanvas(cols*w,rows*h+52),ctx=c.getContext('2d');
  ctx.fillStyle='#11192a';ctx.fillRect(0,0,c.width,c.height);ctx.imageSmoothingEnabled=false;
  ctx.font='25px "Grace Arcade"';ctx.fillStyle='#f0da93';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(title,c.width/2,27);
  for(let i=0;i<available.length;i++){
    const d=available[i],cfg=ATLAS_CONFIG[d.id],f=sourceFrame(cfg),x=i%cols*w,y=52+Math.floor(i/cols)*h;
    ctx.fillStyle=i%2?'#253951':'#1f3047';ctx.fillRect(x+2,y+2,w-4,h-4);
    ctx.drawImage(images[d.id],f%4*144,Math.floor(f/4)*144,144,144,x+3,y+1,144,144);
    ctx.fillStyle='#f4f3e8';ctx.font='14px sans-serif';ctx.fillText(d.nick??d.name,x+w/2,y+155,w-8);
  }
  fs.writeFileSync(path.join(root,'docs',filename),c.toBuffer('image/png'));
}
sheet('boxers-roster.png','COUP DE GRÂCE — BOXEURS',()=>0);
sheet('boxers-signature.png','COUP DE GRÂCE — ATTAQUES SIGNATURE',cfg=>cfg.rows===4?13:7);
fs.writeFileSync('/tmp/cdg-atlas-review.json',JSON.stringify(report));
console.log('Reviewed '+report.length+' atlases / '+report.reduce((n,r)=>n+r.frames.length,0)+' nonempty unique poses.');
