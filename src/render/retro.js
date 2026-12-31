/** Original 16-bit direction: a 480×270 raster stage, stepped tiles, limited arena ramps.
 * Coordinates are visual only; all gameplay still uses the existing 1280×720 canvas.
 */
export const RETRO_W = 480, RETRO_H = 270;
export const RETRO_PALETTES = {
  bronze: ['#14263a','#223b4e','#36586a','#b5ddc8','#6b9b9f','#447780','#d99851','#ffda86'],
  argent: ['#101d39','#1c3159','#304e79','#b4d7ed','#6798bd','#426b92','#6484bd','#e4f0e2'],
  or: ['#321e32','#513040','#70464a','#f0d7a2','#bd9c70','#8d694a','#bf893e','#ffe4a0'],
  platine: ['#191632','#30234d','#423768','#bac5ef','#7f89b6','#555b96','#9d63c9','#f9b9ec'],
  foraine: ['#34243e','#58314c','#865069','#eac3b4','#c48b87','#925f72','#cb6b65','#ffdb93'],
  sauvage: ['#172d33','#284741','#466850','#cedcaf','#8eac80','#5b8468','#b88955','#e9d998'],
  frisson: ['#201b32','#322744','#50405b','#c4bed4','#89809f','#665975','#97698d','#efb6da'],
  aventure: ['#162b40','#213f58','#3c5a70','#c2dbd3','#82aeb0','#557d91','#ca905b','#ffdfab'],
  maison: ['#2b2839','#454052','#635c68','#e3d3bb','#ad9b89','#796f77','#c48268','#ffe4b2'],
  bizarre: ['#211c39','#3a2f5c','#5b4677','#d6d3ec','#9b8cbf','#6b5b95','#df93a5','#f8cbec'],
  legendes: ['#122d36','#1f4750','#356974','#c4dedf','#7c9fa7','#416b78','#c99751','#fff0b0'],
  secret: ['#141d2a','#253046','#3c465c','#c9d5de','#8b9caf','#5a6c85','#bc7c62','#f4be8a'],
};
export function retroPalette(circuit) { return RETRO_PALETTES[circuit] ?? RETRO_PALETTES.bronze; }

export class RetroRaster {
  constructor(create = () => document.createElement('canvas')) {
    this.canvas = create();
    this.canvas.width = RETRO_W; this.canvas.height = RETRO_H;
    this.ctx = this.canvas.getContext('2d');
    this.ctx.imageSmoothingEnabled = false;
  }
  present(ctx, width = 1280, height = 720) {
    this.ctx.clearRect(0, 0, RETRO_W, RETRO_H);
    this.ctx.drawImage(ctx.canvas, 0, 0, width, height, 0, 0, RETRO_W, RETRO_H);
    ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1;
    ctx.imageSmoothingEnabled = false; ctx.clearRect(0, 0, width, height);
    ctx.drawImage(this.canvas, 0, 0, width, height); ctx.restore();
  }
}

const retroInk = '#172234';
const retroCrowd = ['#47617c','#895350','#57786e','#847454','#61577c','#7d6859','#484e64','#9d7965'];
const retroSkin = ['#dcb08a','#bc886a','#936748','#765140'];
/** Independent visual RNG — never consumes combat RNG. */
function tileHash(x, y) { return ((Math.imul(x + 29, 374761393) ^ Math.imul(y + 17, 668265263)) >>> 0); }
function rectPx(ctx, x, y, w, h, color) {
  ctx.fillStyle = color; ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}
function polyPx(ctx, color, points) {
  ctx.fillStyle = color; ctx.beginPath();
  points.forEach(([x, y], i) => i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.closePath(); ctx.fill();
}
function retroLine(ctx, a, b, color, width) {
  ctx.strokeStyle = color; ctx.lineWidth = width; ctx.lineCap = 'butt';
  ctx.beginPath(); ctx.moveTo(...a); ctx.lineTo(...b); ctx.stroke();
}
function spectator(ctx, x, y, hash, cheer) {
  const shirt = retroCrowd[hash % retroCrowd.length], skin = retroSkin[(hash >>> 5) % retroSkin.length];
  const cap = (hash >>> 10) % 4 === 0;
  rectPx(ctx, x-6, y+7, 12, 14, retroInk);
  rectPx(ctx, x-5, y+8, 10, 12, shirt);
  rectPx(ctx, x-4, y+7, 8, 2, '#9b9c9b');
  if ((hash >>> 14) % 3 === 0) rectPx(ctx,x-4,y+11,8,2,'#b29d81');
  if ((hash >>> 16) % 4 === 0) rectPx(ctx,x-1,y+9,2,9,retroInk);
  rectPx(ctx,x-5,y+18,10,2,retroInk);
  rectPx(ctx, x-4, y, 8, 9, retroInk);
  rectPx(ctx, x-3, y+1, 6, 6, skin);
  rectPx(ctx, x-3, y+1, 6, 2, cap ? shirt : '#30283a');
  if ((hash >>> 12)%5===0) rectPx(ctx,x-4,y+2,2,6,'#33283a');
  rectPx(ctx, x-2, y+4, 1, 1, retroInk); rectPx(ctx, x+1, y+4, 1, 1, retroInk);
  if (cap) rectPx(ctx, x-4, y+2, 9, 1, shirt);
  if (cheer) {
    rectPx(ctx, x-8, y+1, 3, 10, skin); rectPx(ctx, x+5, y+2, 3, 10, skin);
    rectPx(ctx, x-8, y, 3, 3, '#f2d1aa'); rectPx(ctx, x+5, y+1, 3, 3, '#f2d1aa');
  } else {
    rectPx(ctx, x-7, y+11, 3, 7, shirt); rectPx(ctx, x+4, y+11, 3, 7, shirt);
  }
}

/** Draws an original arena at virtual raster coordinates, including a stepped crowd and corner ropes. */
export function drawRetroArena(ctx, time, excite, circuit, camX = 0) {
  const [wall, middle, rail, matLight, mat, matDark, accent, lamp] = retroPalette(circuit);
  const xPar = Math.round(camX * 0.1);
  ctx.save(); ctx.scale(1280 / RETRO_W, 720 / RETRO_H);
  rectPx(ctx, -60, -35, 600, 220, wall);
  // Steel roof and terraced stands; every detail placed on the virtual pixel grid.
  for (let x = -24; x < 520; x += 49) {
    rectPx(ctx, x, 0, 3, 148, middle);
    rectPx(ctx, x+3, 0, 1, 148, rail);
    rectPx(ctx, x+7, 16, 31, 4, '#0f1825');
    rectPx(ctx, x+9, 17, 27, 2, lamp);
    rectPx(ctx, x+12, 19, 21, 1, accent);
  }
  rectPx(ctx, -60, 33, 600, 4, middle);
  rectPx(ctx, -60, 37, 600, 1, rail);
  for (let row = 0; row < 5; row++) {
    const y = 44 + row * 22;
    rectPx(ctx, -60, y+17, 600, 7, middle);
    rectPx(ctx, -60, y+17, 600, 2, rail);
    const spacing = 12 + row;
    for (let col = -5; col < Math.ceil(530 / spacing); col++) {
      const h = tileHash(col, row);
      const step = Math.floor(time * 8 + (h % 7));
      const cheer = excite > .28 && (h % 5 === 0) && step % 5 < 3;
      const bob = cheer ? -2 : step % 11 === 0 ? -1 : 0;
      ctx.save(); ctx.translate(col * spacing + (row % 2) * 6 + xPar + (h % 3)-1, y + bob + ((h>>>11)%3)-1);
      const scale = 0.8 + row * 0.05; ctx.scale(scale,scale);
      ctx.globalAlpha=0.76+row*0.06; spectator(ctx,0,0,h,cheer); ctx.restore();
    }
  }
  rectPx(ctx,-60,148,600,16,retroInk);
  rectPx(ctx,-60,153,600,3,rail);
  // Ring floor: broad bands, a painted original diamond insignia, and pixel scuffs.
  polyPx(ctx, matDark, [[58,150],[422,150],[560,280],[-80,280]]);
  polyPx(ctx, mat, [[63,158],[417,158],[560,280],[-80,280]]);
  polyPx(ctx, matLight, [[63,158],[417,158],[451,185],[29,185]]);
  polyPx(ctx, mat, [[29,185],[451,185],[496,225],[-16,225]]);
  polyPx(ctx, matDark, [[-16,225],[496,225],[560,280],[-80,280]]);
  for (const y of [168,200,242]) { retroLine(ctx,[-35,y],[515,y],matDark,1); }
  for(let i=0;i<72;i++) {
    const h=tileHash(i,15), x=(h % 460)+10, y=167+((h>>>12)%96);
    rectPx(ctx,x,y,2+(h%3),1,i%3===0?matLight:matDark);
  }
  // An original double-chevron marque on the canvas.
  polyPx(ctx, matDark, [[240,184],[306,210],[240,236],[174,210]]);
  polyPx(ctx, matLight, [[240,189],[292,210],[240,231],[188,210]]);
  polyPx(ctx, mat, [[240,193],[282,210],[240,227],[198,210]]);
  polyPx(ctx, matDark, [[219,204],[240,196],[261,204],[240,217]]);
  polyPx(ctx, accent, [[224,204],[240,198],[256,204],[240,214]]);
  polyPx(ctx, matDark, [[218,211],[240,220],[262,211],[240,224]]);
  // Rear apron & posts. Three ropes use a distinct ivory/ochre/blue-green palette.
  rectPx(ctx,59,148,362,7,retroInk); rectPx(ctx,61,148,358,3,accent);
  for (const x of [62,418]) {
    rectPx(ctx,x-4,80,8,79,retroInk); rectPx(ctx,x-3,81,6,75,rail);
    rectPx(ctx,x-2,82,2,73,matLight);
    rectPx(ctx,x-6,78,12,5,retroInk); rectPx(ctx,x-5,78,10,3,lamp);
    for(const y of [100,119,138]) {
      rectPx(ctx,x-7,y-5,14,10,retroInk); rectPx(ctx,x-6,y-4,12,8,accent);
      rectPx(ctx,x-5,y-3,10,2,lamp);
    }
  }
  const ropes=[lamp,accent,matLight];
  for(let i=0;i<3;i++) {
    const y=100+i*19, c=ropes[i];
    retroLine(ctx,[69,y],[411,y],retroInk,5); retroLine(ctx,[69,y],[411,y],c,3);
    retroLine(ctx,[69,y-1],[411,y-1],'#f4eed0',1);
    for(const side of [-1,1]) {
      const x=side<0?62:418, end=side<0?-65:545;
      retroLine(ctx,[x,y],[end,y+46],retroInk,5);
      retroLine(ctx,[x,y],[end,y+46],c,3);
    }
  }
  // Tie-downs. No external branding or sprites.
  for(const x of [143,337]) { rectPx(ctx,x,99,3,41,retroInk); rectPx(ctx,x,100,2,39,rail); }
  ctx.restore();
}
