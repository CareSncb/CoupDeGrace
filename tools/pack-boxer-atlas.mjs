// Normalize generated original 4x3 or 4x4 sprite sheets into uniform runtime atlases.
// Optional authoring tool: npm install --no-save @napi-rs/canvas
// Usage: node tools/pack-boxer-atlas.mjs source.png godot/assets/sprites/id.png [rows=3]
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
const {createCanvas,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
const [src,dest,rowArg="3"]=process.argv.slice(2);
const rows=Number(rowArg);if(![3,4].includes(rows))throw Error("rows must be 3 or 4");
if(!src||!dest) throw new Error('source and destination required');
const image=await loadImage(src);
const cw=Math.floor(image.width/4),ch=Math.floor(image.height/rows),C=144;
const canvas=createCanvas(image.width,image.height),ctx=canvas.getContext('2d');
ctx.drawImage(image,0,0);
const {data}=ctx.getImageData(0,0,image.width,image.height);
const out=createCanvas(4*C,rows*C),oc=out.getContext('2d');
const pixels=oc.createImageData(4*C,rows*C);
for(let f=0;f<4*rows;f++){
 const sx=(f%4)*cw,sy=Math.floor(f/4)*ch,n=cw*ch;
 const solid=new Uint8Array(n),visited=new Uint8Array(n),queue=new Int32Array(n);
 const source=(i)=>((sy+Math.floor(i/cw))*image.width+sx+i%cw)*4;
 for(let i=0;i<n;i++)solid[i]=data[source(i)+3]>=170?1:0;
 // Largest connected shape in each cell; clears background ghosts and neighboring specks.
 let largest=[];
 for(let i=0;i<n;i++){
  if(!solid[i]||visited[i])continue;
  let head=0,end=1;queue[0]=i;visited[i]=1;
  while(head<end){
   const cur=queue[head++],x=cur%cw,y=Math.floor(cur/cw);
   for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){
    if(!dx&&!dy)continue;
    const nx=x+dx,ny=y+dy;if(nx<0||nx>=cw||ny<0||ny>=ch)continue;
    const v=ny*cw+nx;if(solid[v]&&!visited[v]){visited[v]=1;queue[end++]=v;}
   }
  }
  if(end>largest.length)largest=Array.from(queue.subarray(0,end));
 }
 if(largest.length<100)throw new Error('Empty frame '+f);
 const keep=new Uint8Array(n); let x0=cw,y0=ch,x1=0,y1=0;
 for(const i of largest){keep[i]=1;const x=i%cw,y=Math.floor(i/cw);x0=Math.min(x0,x);y0=Math.min(y0,y);x1=Math.max(x1,x);y1=Math.max(y1,y);}
 let xsum=0,ct=0;
 for(const i of largest)if(Math.floor(i/cw)>y1-Math.max(12,(y1-y0)*0.13)){xsum+=i%cw;ct++;}
 const anchorX=ct?xsum/ct:(x0+x1)/2;
 const scale=Math.min((C-8)/cw,(C-8)/ch,(C/2-3)/Math.max(anchorX-x0,x1-anchorX,1));
 const ox=(f%4)*C,oy=Math.floor(f/4)*C;
 for(let y=0;y<C;y++)for(let x=0;x<C;x++){
  const ix=Math.round((x-C/2)/scale+anchorX),iy=Math.round((y-(C-4))/scale+y1);
  if(ix<0||ix>=cw||iy<0||iy>=ch||!keep[iy*cw+ix])continue;
  const k=source(iy*cw+ix),j=((oy+y)*4*C+ox+x)*4;
  for(let c=0;c<3;c++)pixels.data[j+c]=Math.round(data[k+c]/8)*8;
  pixels.data[j+3]=255;
 }
 console.log(f,largest.length,[x0,y0,x1,y1].join(','),scale.toFixed(3));
}
oc.putImageData(pixels,0,0);writeFileSync(dest,out.toBuffer('image/png'));
