import {createRequire} from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
const {createCanvas,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
const [source,dir]=process.argv.slice(2);
const im=await loadImage(source),cw=Math.floor(im.width/4),ch=Math.floor(im.height/2),C=320;
const out=createCanvas(4*C,2*C),oc=out.getContext('2d');
const save=(c,n)=>fs.writeFileSync(path.join(dir,n),c.toBuffer('image/webp',94));
const points=(ctx,p)=>{ctx.beginPath();p.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath()};
for(let f=0;f<8;f++){
 const raw=createCanvas(cw,ch),rc=raw.getContext('2d');rc.drawImage(im,(f%4)*cw,Math.floor(f/4)*ch,cw,ch,0,0,cw,ch);
 const img=rc.getImageData(0,0,cw,ch),a=img.data;
 let x0=cw,y0=ch,x1=0,y1=0;
 for(let y=0;y<ch;y++)for(let x=0;x<cw;x++){
  const k=(y*cw+x)*4,v=a[k+3],lo=Math.min(a[k],a[k+1],a[k+2]),hi=Math.max(a[k],a[k+1],a[k+2]);
  // The generated atlas has a partially transparent, near-white backing.
  // Remove only the backing, preserve opaque cream wraps and edge AA.
  if(v<220&&lo>155&&hi-lo<32){a[k+3]=0;continue}
  a[k+3]=Math.min(255,Math.round(v*255/248));
  if(a[k+3]>150&&lo<220){x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1)}
 }
 rc.putImageData(img,0,0);
 let sum=0,n=0;for(let y=y1-32;y<=y1;y++)for(let x=x0;x<=x1;x++)if(a[(y*cw+x)*4+3]>200){sum+=x;n++}
 const anchor=n?sum/n:(x0+x1)/2;
 const k=Math.min((C-16)/Math.max(cw,ch),(C/2-9)/Math.max(anchor-x0,x1-anchor,1));
 const dx=C/2-anchor*k,dy=C-5-y1*k;
 const tile=createCanvas(C,C),tc=tile.getContext('2d');tc.drawImage(raw,dx,dy,cw*k,ch*k);
 oc.drawImage(tile,(f%4)*C,Math.floor(f/4)*C);
 if(f===1){
  const masks=[
   {key:'left',poly:[[73,12],[221,12],[221,92],[190,123],[178,153],[169,181],[137,209],[93,204],[61,158]],pivot:[139,170],fist:[169,53]},
   {key:'right',poly:[[221,12],[378,12],[383,159],[348,207],[303,205],[271,181],[257,151],[241,123],[221,92]],pivot:[303,170],fist:[270,53]}
  ];
  const torso=createCanvas(C,C),bt=torso.getContext('2d');bt.drawImage(tile,0,0);
  const meta={};
  for(const m of masks){
   const poly=m.poly.map(([x,y])=>[dx+x*k,dy+y*k]);
   let arm=createCanvas(C,C),at=arm.getContext('2d');at.drawImage(tile,0,0);
   at.globalCompositeOperation='destination-in';points(at,poly);at.fill();at.globalCompositeOperation='source-over';
   bt.globalCompositeOperation='destination-out';points(bt,poly);bt.fill();bt.globalCompositeOperation='source-over';
   meta[m.key]={pivot:[dx+m.pivot[0]*k,dy+m.pivot[1]*k],fist:[dx+m.fist[0]*k,dy+m.fist[1]*k]};
   save(arm,'super_'+m.key+'_arm.webp');
  }
  save(torso,'super_dual_torso.webp');
  fs.writeFileSync(path.join(dir,'super_anchors.json'),JSON.stringify(meta));
 }
 console.log(f,[x0,y0,x1,y1].join(','),k.toFixed(3));
}
save(out,'super_poses.webp');
