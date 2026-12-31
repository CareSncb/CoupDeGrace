// Source atlas analysis only: two joins at the lower edge of each existing pose.
// No art is modified. Runtime attaches the original upper image to animated legs.
import fs from 'node:fs/promises';
import {createRequire} from 'node:module';
const {createCanvas,loadImage}=createRequire(import.meta.url)('@napi-rs/canvas');
const root = new URL('../godot/',import.meta.url);
const manifest=JSON.parse(await fs.readFile(new URL('data/boxer_atlases.json',root)));
const data={};
for(const [id,m] of Object.entries(manifest)){
 if(id==='player')continue;
 const im=await loadImage(new URL('assets/sprites/'+id+'.png',root).pathname);
 const ca=createCanvas(im.width, im.height),ctx=ca.getContext('2d');ctx.drawImage(im,0,0);
 const pix=ctx.getImageData(0,0,im.width,im.height).data;
 let frames=[];
 for(let f=0;f<m.rows*4;f++){
  const ox=f%4*144,oy=Math.floor(f/4)*144;
  const px=(x,y)=>{const a=((oy+y)*im.width+ox+x)*4;return [pix[a],pix[a+1],pix[a+2],pix[a+3]]};
  // Use 6 rows so feathered transparency or individual dark pixels don't cut the legs.
  let columns=[];
  for(let x=14;x<130;x++){let n=0;for(let y=132;y<=138;y++)if(px(x,y)[3]>85)n++;
    if(n>=4)columns.push(x)}
  let lo=columns.length?columns[0]:38,hi=columns.length?columns.at(-1):105;
  // Hit-reaction fists can reach the lower edge; avoid assigning a glove as a thigh.
  if(f>0&&frames.length){let b=frames[0],baseLo=b[0].x-b[0].w/2,baseHi=b[1].x+b[1].w/2;
    lo=Math.max(lo,baseLo-15);hi=Math.min(hi,baseHi+15)}
  let mid=Math.max(55,Math.min(89,(lo+hi)/2));
  if(f===11)mid=Math.max(48,Math.min(99,(lo+hi)/2));
  let pair=[];
  for(let side of [-1,1]){
    let a=side<0?lo:mid+3,b=side<0?mid-3:hi;
    if(b-a<12){a=side<0?mid-30:mid+5;b=side<0?mid-5:mid+30;}
    const valid=columns.filter(x=>x>=a&&x<=b);
    if(valid.length>12){a=valid[0];b=valid.at(-1)}
    let x=(a+b)/2,w=Math.max(14,Math.min(45,b-a+1));
    let samples=[];
    for(let yy=132;yy<=139;yy++)for(let xx=Math.round(x-w*.32);xx<=x+w*.32;xx++){
      let color=px(xx,yy);if(color[3]>160)samples.push(color.slice(0,3));
    }
    const lum=c=>c[0]*.299+c[1]*.587+c[2]*.114;
    samples.sort((a,b)=>lum(a)-lum(b));
    let col=samples[Math.floor(samples.length*.62)]||[168,117,91];
    let lastY=136;
    for(let y=132;y<142;y++){let n=0;for(let xx=Math.round(x-w*.36);xx<=x+w*.36;xx++)if(px(xx,y)[3]>85)n++;if(n>=w*.32)lastY=y;}
    pair.push({x:+x.toFixed(1),y:lastY-3,w:+w.toFixed(1),color:'#'+col.map(c=>c.toString(16).padStart(2,'0')).join('')});
  }
  frames.push(pair);
 }
 data[id]=frames;
}
await fs.writeFile(new URL('data/stance_anchors.json',root),JSON.stringify(data)+'\n');
console.log('Scanned '+Object.keys(data).length+' original boxer atlases; '+Object.values(data).reduce((n,f)=>n+f.length,0)+' poses.');
