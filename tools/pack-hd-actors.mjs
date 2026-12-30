// Asset preparation only: preserve the generated smooth artwork and its alpha.
// Usage: node tools/pack-hd-actors.mjs player-sheet.png referee-sheet.png output-dir
import {createRequire} from 'node:module'; const {createCanvas,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
import fs from 'node:fs'; import path from 'node:path';
const [player,official,dir]=process.argv.slice(2);
fs.mkdirSync(dir,{recursive:true});
function save(c,name){fs.writeFileSync(path.join(dir,name),c.toBuffer('image/webp',92));}
function poly(ctx,pts){ctx.beginPath();for(let i=0;i<pts.length;i++)i?ctx.lineTo(...pts[i]):ctx.moveTo(...pts[i]);ctx.closePath();}
async function atlas(src,rows,C,kind){
 const im=await loadImage(src),cw=Math.floor(im.width/4),ch=Math.floor(im.height/rows);
 const out=createCanvas(4*C,rows*C),outctx=out.getContext('2d');
 const meta={};
 for(let f=0;f<4*rows;f++){
  const raw=createCanvas(cw,ch),rc=raw.getContext('2d');rc.drawImage(im,(f%4)*cw,Math.floor(f/4)*ch,cw,ch,0,0,cw,ch);
  let img=rc.getImageData(0,0,cw,ch),a=img.data;
  // Suppress low-alpha remnants outside the silhouette, preserve its real antialiased boundary.
  let x0=cw,y0=ch,x1=0,y1=0;for(let y=0;y<ch;y++)for(let x=0;x<cw;x++){let k=(y*cw+x)*4;if(a[k+3]<35){a[k+3]=0;continue}if(a[k+3]>150){x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1)}}
  if(x1<=x0||y1<=y0)throw Error('empty '+kind+' '+f);
  rc.putImageData(img,0,0);
  let anchor=(x0+x1)/2;
  if(kind==='player'||kind==='referee'){
   let n=0,s=0;for(let y=Math.max(y0,y1-33);y<=y1;y++)for(let x=x0;x<=x1;x++){if(a[(y*cw+x)*4+3]>180){n++;s+=x}}if(n)anchor=s/n;
  }
  let k=Math.min((C-12)/Math.max(cw,ch),(C/2-5)/Math.max(anchor-x0,x1-anchor,1));
  const dx=C/2-anchor*k,dy=C-5-y1*k;
  const cell=createCanvas(C,C),cc=cell.getContext('2d');cc.imageSmoothingEnabled=true;cc.imageSmoothingQuality='high';cc.drawImage(raw,dx,dy,cw*k,ch*k);
  outctx.drawImage(cell,(f%4)*C,Math.floor(f/4)*C);
  if(kind==='player'&&[2,5].includes(f)){
   const high=f===2;
   let points=high?[[200,127],[243,108],[246,82],[252,41],[328,38],[332,108],[283,162],[245,195],[218,192],[200,164]]:[[181,147],[204,129],[241,133],[270,157],[347,154],[347,246],[245,245],[203,222],[181,196]];
   // Separate real arm art from same contact frame; remaining torso has no duplicate fist.
   const arm=createCanvas(C,C),ac=arm.getContext('2d');ac.drawImage(cell,0,0);ac.globalCompositeOperation='destination-in';poly(ac,points.map(([x,y])=>[dx+x*k,dy+y*k]));ac.fill();ac.globalCompositeOperation='source-over';
   const body=createCanvas(C,C),bc=body.getContext('2d');bc.drawImage(cell,0,0);bc.globalCompositeOperation='destination-out';poly(bc,points.map(([x,y])=>[dx+x*k,dy+y*k]));bc.fill();bc.globalCompositeOperation='source-over';
   const name=high?'high':'body',pv=high?[217,156]:[211,166],fi=high?[287,78]:[307,199];
   meta[name]={pivot:[dx+pv[0]*k,dy+pv[1]*k],fist:[dx+fi[0]*k,dy+fi[1]*k]};
   save(body,'punch_'+name+'_torso.webp');save(arm,'punch_'+name+'_arm.webp');
  }
  console.log(kind,f,[x0,y0,x1,y1].join(','),k.toFixed(3));
 }
 save(out,kind+'.webp');if(kind==='player')fs.writeFileSync(path.join(dir,'punch_anchors.json'),JSON.stringify(meta));
}
await atlas(player,3,320,'player');await atlas(official,2,400,'referee');
