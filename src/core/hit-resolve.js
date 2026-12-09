/**
 * The "hitboxes" of a frontal boxing game. Nothing here is spatial: an attack targets a lane,
 * and the defender's state at the impact frame decides the outcome.
 */

/**
 * Outcome of an opponent attack against the player's current defense.
 * @param {{avoid:string[], blockable:boolean, duckPunish?:number}} move
 * @param {string|null} defense 'dodgeL' | 'dodgeR' | 'duck' | 'block' | null
 * @returns {{result:'avoided'|'blocked'|'hit', mult:number}}
 */
export function resolveAttackOnPlayer(move, defense) {
  if (defense && defense !== 'block' && move.avoid.includes(defense)) return { result: 'avoided', mult: 0 };
  if (defense === 'block' && move.blockable) return { result: 'blocked', mult: 0 };
  if (defense === 'duck' && move.duckPunish) return { result: 'hit', mult: move.duckPunish };
  return { result: 'hit', mult: 1 };
}

/**
 * Outcome of a player punch against the opponent's vulnerability.
 * @param {{high:boolean}} punch
 * @param {{guard:string, counter?:boolean, taunt?:boolean, stunned?:boolean}} v
 * @returns {{result:'whiff'|'blocked'|'hit'|'counter', mult:number}}
 */
export function resolvePunchOnOpponent(punch, v) {
  if (v.guard === 'immune') return { result: 'whiff', mult: 0 };
  const covered = v.guard === 'all' || (v.guard === 'high' && punch.high) || (v.guard === 'low' && !punch.high);
  if (covered) return { result: 'blocked', mult: 0 };
  if (v.counter) return { result: 'counter', mult: 1 };
  if (v.taunt) return { result: 'hit', mult: 1.5 };
  if (v.stunned) return { result: 'hit', mult: 1.25 };
  return { result: 'hit', mult: 1 };
}

/**
 * Whether a landed punch exploits the opponent's weak spot.
 * on: 'counter' (a counter during one of ws.moves), 'taunt', 'heal' (a taunt that heals),
 * 'crash' (the opening after a missed charge) or 'armor' (a Coup de grâce into an armoured wind-up).
 * zone: 'head', 'body' or 'any'.
 */
export function isWeakSpot(ws, punch, opp, counter, v) {
  if (ws.zone !== 'any' && (ws.zone === 'head') !== punch.high) return false;
  switch (ws.on) {
    case 'counter': return counter && !punch.super && opp.move != null && ws.moves.includes(opp.move.id);
    case 'taunt': return opp.state === 'taunt' && !punch.super;
    case 'heal': return opp.state === 'taunt' && opp.healing > 0 && !punch.super;
    case 'crash': return opp.state === 'recover' && opp.crashed && !punch.super;
    case 'armor': return !!v.armor && punch.super;
  }
  return false;
}
