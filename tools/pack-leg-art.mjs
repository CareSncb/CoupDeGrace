import {createRequire} from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
const {createCanvas,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
const [source,dir]=process.argv.slice(2);
const im=await loadImage(source),cw=Math.floor(im.width/3),ch=Math.floor(im.height/2);
const names=['thigh','calf','boot','cloth','metal','fur'],meta={};
for(let f=0;f<6;f++){
 const tile=createCanvas(cw,ch),tc=tile.getContext('2d');tc.drawImage(im,(f%3)*cw,Math.floor(f/3)*ch,cw,ch,0,0,cw,ch);
 const img=tc.getImageData(0,0,cw,ch),a=img.data;
 let x0=cw,y0=ch,x1=0,y1=0;
 for(let y=0;y<ch;y++)for(let x=0;x<cw;x++){
  const k=(y*cw+x)*4;if(a[k+3]<25){a[k+3]=0;continue}if(a[k+3]>120){x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1)}
  // neutralise the brownish grayscale so the tint uses the actual boxer palette.
  let l=Math.round(a[k]*.299+a[k+1]*.587+a[k+2]*.114);a[k]=a[k+1]=a[k+2]=l;
 }
 tc.putImageData(img,0,0);
 const pad=4,x=Math.max(0,x0-pad),y=Math.max(0,y0-pad),w=Math.min(cw-x,x1-x+pad+1),h=Math.min(ch-y,y1-y+pad+1);
 const sc=Math.min(1,384/Math.max(w,h)),out=createCanvas(Math.ceil(w*sc),Math.ceil(h*sc)),oc=out.getContext('2d');oc.drawImage(tile,x,y,w,h,0,0,out.width,out.height);
 const center=(frac)=>{let r=Math.round(y0+(y1-y0)*frac);let set=[];for(let yy=Math.max(y0,r-3);yy<=Math.min(y1,r+3);yy++)for(let xx=x0;xx<=x1;xx++)if(a[(yy*cw+xx)*4+3]>150)set.push(xx);return [(set.length?set.reduce((s,n)=>s+n,0)/set.length-x:(x1+x0)/2-x)*sc,(r-y)*sc]};
 meta[names[f]]={from:center(.10),to:center(.90)};
 fs.writeFileSync(path.join(dir,'leg_'+names[f]+'.webp'),out.toBuffer('image/webp',94));
 console.log(names[f],out.width,out.height,meta[names[f]]);
}
fs.writeFileSync(path.join(dir,'leg_anchors.json'),JSON.stringify(meta));
