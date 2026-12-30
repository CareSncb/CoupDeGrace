import { drawBoxer, drawGloveLights } from './rig.js';
import { Animator, opponentTarget, playerTarget } from './animator.js';
import { Arena } from './arena.js';
import { Fx } from './fx.js';
import { drawRetroArena } from './retro.js';
import { PLAYER_LOOK } from '../data/player-look.js';
import { preloadBoxerAtlases, drawSpriteBoxer, opponentSpriteFrame, playerSpriteFrame, opponentVictoryFrame } from './sprite-boxer.js';

const CHILLED_LOOK = { ...PLAYER_LOOK, gloves: '#bfefff', gloveTrim: '#ffffff' };

/** Where things sit on the 1280×720 stage. */
export const STAGE = {
  opp: { x: 640, y: 585, scale: 1.35 },
  player: { x: 640, y: 905, scale: 1.3 },
  oppHead: { x: 640, y: 172 }, oppBody: { x: 640, y: 395 }, playerHead: { x: 640, y: 540 },
};

/**
 * Draws a match. Reads the match state, reacts to its events; never changes the match.
 */
export class Renderer {
  /** @param {CanvasRenderingContext2D} ctx */
  constructor(ctx, retro = true) {
    this.ctx = ctx; this.time = 0; this.retro = retro;
    if (retro) preloadBoxerAtlases();
    this.arena = new Arena(); this.fx = new Fx();
    this.oppAnim = new Animator('front', false); this.playerAnim = new Animator('back');
    // the player is drawn opaque off-screen, then laid on the scene as a see-through silhouette
    this.layer = document.createElement('canvas'); this.layer.width = 1280; this.layer.height = 720;
    this.lctx = this.layer.getContext('2d');
    this.zoom = 1; this.zoomTarget = 1; this.glow = null; this.alpha = 1; this.darkness = 0;
    /** Last blow taken by the opponent: drives a held reaction pose. */
    this.react = null; this.hitSerial = 0; this.playerHit = null;
  }

  /** Feeds combat events to effects and body reactions. */
  onEvents(events, match) {
    const fx = this.fx, oa = this.oppAnim, pa = this.playerAnim;
    const px = pa.s.x.v;
    for (const e of events) {
      if (e.type === 'hit' && e.by === 'player') {
        const pt = e.high ? STAGE.oppHead : STAGE.oppBody;
        const dir = e.hand === 'L' ? 1 : -1;
        const power = e.super ? 1 : e.counter ? 0.8 : 0.35;
        fx.impact(pt.x + oa.s.x.v + dir * -18 + oa.s.headX.v * (e.high ? 1 : 0), pt.y, power, e.super ? '#ff5fd2' : e.counter ? '#7ef9ff' : '#ffe27a');
        const k = 0.7 + power;
        this.react = { dir, high: e.high, power, t: 0, serial: ++this.hitSerial };
        if (e.high) {
          oa.impulse('headX', dir * 520 * k); oa.impulse('headRot', dir * 8 * k); oa.impulse('headY', -90 * k);
          oa.impulse('squish', 7 * k);
        } else {
          oa.impulse('crouch', 900 * k); oa.impulse('squash', -3 * k); oa.impulse('headY', 300 * k); oa.impulse('squish', -5 * k);
        }
        oa.impulse('lean', dir * 2.2 * power); oa.impulse('y', 380 * power); oa.impulse('x', dir * 400 * power);
        oa.flash = 0.6 + power * 0.4;
        this.arena.cheer(e.counter || e.super ? 0.35 : 0.06);
        if (e.counter) { fx.flashScreen(0.5, '200,255,255'); this.zoomPulse(1.06); }
        if (e.super) { fx.speed = 1.2; fx.flashScreen(0.8, '255,200,255'); this.zoomPulse(1.1); }
      } else if (e.type === 'hit' && e.by === 'opp') {
        fx.impact(STAGE.playerHead.x + px, STAGE.playerHead.y, Math.min(1, e.dmg / 18), '#ff7a5a');
        fx.vignette = 0.5 + Math.min(0.5, e.dmg / 30);
        this.playerHit = { dir: e.hand === 'L' ? -1 : 1, kind: ['body','kick'].includes(match.def.moves[e.move]?.anim) ? 'body' : match.def.moves[e.move]?.anim === 'uppercut' ? 'jaw' : 'head', serial: ++this.hitSerial };
        pa.flash = 1; pa.impulse('y', 900); pa.impulse('headY', 400); pa.impulse('lean', (e.hand === 'L' ? -1 : 1) * 2.5);
        this.arena.cheer(0.12);
        if (match.def.moves[e.move]?.quake) fx.shake(0.9);
      } else if (e.type === 'armorBroken') { fx.flashScreen(0.7, '220,230,255'); fx.shake(0.6); this.zoomPulse(1.08); this.arena.cheer(0.6);
      } else if (e.type === 'parried') { fx.flashScreen(0.4, '255,220,120'); fx.impact(640, 300, 0.4, '#ffd84a');
      } else if (e.type === 'blocked' && e.by === 'opp') {
        fx.impact(STAGE.oppHead.x + oa.s.x.v, e.high ? 215 : 380, 0.12, '#ffffff');
        oa.impulse('y', 90);
      } else if (e.type === 'blocked' && e.by === 'player') {
        if (match.def.moves[e.move]?.quake) { fx.shake(0.8); this.zoomPulse(1.04); }
        fx.impact(STAGE.playerHead.x + px, STAGE.playerHead.y - 20, 0.18, '#ffffff');
        pa.impulse('y', 300);
      } else if (e.type === 'dodge' && e.perfect) {
        fx.flashScreen(0.18, '160,255,230');
      } else if (e.type === 'knockdown') {
        fx.shake(1); fx.flashScreen(0.9); this.arena.cheer(1); this.zoomPulse(1.08);
      } else if (e.type === 'getup') this.arena.cheer(0.4);
      else if (e.type === 'matchEnd') this.arena.cheer(1);
    }
  }

  zoomPulse(z) { this.zoom = Math.max(this.zoom, z); }

  /** @param {number} dt seconds of real time @param {import('../core/match.js').Match} m */
  update(dt, m) {
    this.time += dt;
    const scaled = m.freeze > 0 ? 0 : dt * m.timeScale;
    this.arena.update(dt); this.fx.update(dt);
    this.zoom += (1 - this.zoom) * Math.min(1, dt * 4);
    const ot = opponentTarget(m.opp, this.time, this.playerAnim.s.x.v);
    this.oppAnim.face = ot.face; this.glow = ot.glow; this.alpha = ot.alpha;
    // lights out: fade in and out of darkness
    const d = m.opp.dark > 0 ? 1 : 0; this.darkness += (d - this.darkness) * Math.min(1, dt * 5);
    if (this.react) {
      // key pose held ~0.12 s, then released: head snapped aside and squashed, or body folded
      const r = this.react; r.t += scaled;
      const w = r.t < 0.12 ? 1 : Math.max(0, 1 - (r.t - 0.12) / 0.18);
      const P = ot.target, a = w * (0.6 + r.power * 0.6);
      if (r.high) { P.gLx += 66*a; P.gRx -= 66*a; P.gLy -= 40*a; P.gRy -= 30*a; P.headX += r.dir * 48 * a; P.headRot += r.dir * 0.42 * a; P.headY -= 10 * a; P.squish += 0.22 * a; P.lean += r.dir * 0.1 * a; P.x += r.dir * 22 * a; }
      else { P.gLx -= 28*a; P.gRx += 28*a; P.gLy += 105*a; P.gRy += 105*a; P.crouch += 40 * a; P.squash -= 0.1 * a; P.headY += 22 * a; P.squish -= 0.12 * a; P.y += 14 * a; }
      if (ot.arcade && m.opp.state === 'hit') ot.arcade.id += ':' + r.serial;
      if (w === 0) this.react = null;
    }
    this.oppAnim.update(scaled, ot.target, this.retro ? ot.arcade : null);
    const pt = playerTarget(m.player, m.t, this.time, m.phase, this.playerHit);
    this.playerAnim.face = pt.face;
    this.playerAnim.update(scaled, pt.target, this.retro ? pt.arcade : null);
  }

  /** Draws the scene (not the HUD). */
  draw(m) {
    const ctx = this.ctx, shake = this.fx.cameraShake(this.time);
    const camX = -this.playerAnim.s.x.v * 0.08;
    ctx.save();
    ctx.translate(640 + shake.x, 330 + shake.y); ctx.scale(this.zoom, this.zoom); ctx.translate(-640, -330);
    if (this.retro) drawRetroArena(ctx, this.time, this.arena.excite, m.def.circuit, camX);
    else this.arena.draw(ctx, this.time, camX);
    ctx.translate(camX, 0);
    const op = this.oppAnim.pose();
    this.arena.shadow(ctx, STAGE.opp.x + op.x, STAGE.opp.y + 160, 150);
    const oo = { view: 'front', sx: STAGE.opp.x, sy: STAGE.opp.y, scale: STAGE.opp.scale, glow: this.glow, alpha: this.alpha };
    const of=m.phase==='over'&&m.result?.winner==='opp'?opponentVictoryFrame(m.def.id):opponentSpriteFrame(m.opp,this.react);
    const spr = this.retro && drawSpriteBoxer(ctx,m.def.id,of,op,{...oo,state:m.opp.state});
    if(!spr)drawBoxer(ctx, op, m.def.look, oo);
    if (this.darkness > 0.01) {
      // the hall goes dark; only the glowing gloves remain
      ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.fillStyle = `rgba(3,2,10,${0.93 * this.darkness})`; ctx.fillRect(0, 0, 1280, 720); ctx.restore();
      if (m.def.look.glowGloves) { ctx.save(); ctx.globalAlpha = this.darkness; drawGloveLights(ctx, op, m.def.look, oo); ctx.restore(); }
    }
    ctx.translate(-camX * 1.6, 0);
    const pp = this.playerAnim.pose(), l = this.lctx;
    l.setTransform(1, 0, 0, 1, 0, 0); l.clearRect(0, 0, 1280, 720);
    l.setTransform(ctx.getTransform());
    const look = m.player.chill > 0 ? CHILLED_LOOK : PLAYER_LOOK; // frosted gloves while chilled
    const po={view:'back',sx:STAGE.player.x,sy:STAGE.player.y,scale:STAGE.player.scale,state:m.player.state};
    if(!this.retro||!drawSpriteBoxer(l,'player',playerSpriteFrame(m.player,m.t,m.phase,this.playerHit),pp,po))drawBoxer(l,pp,look,po);
    ctx.restore();
    ctx.save(); ctx.globalAlpha = this.retro ? 0.96 : 0.62; ctx.drawImage(this.layer, 0, 0); ctx.restore();
    ctx.save(); ctx.translate(shake.x, shake.y);
    this.fx.draw(ctx);
    ctx.restore();
    this.fx.drawOverlay(ctx, this.time);
  }
}
