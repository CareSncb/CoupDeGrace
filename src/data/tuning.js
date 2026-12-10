/**
 * Player and game-feel tuning. All durations are in frames at 60 Hz.
 * Rationale for each value: DOCUMENTATION/03-mecaniques.md, section 2.
 */
export const TUNING = {
  fps: 60,
  /** How long a pressed action waits for the player to be free (input buffer). */
  bufferFrames: 8,
  punch: { startup: 4, active: 2, recovery: 10, chainFrom: 3, blockedRecoil: 24, dmgBody: 3, dmgHead: 4, chillRecovery: 10 },
  dodge: { total: 22, invulnFrom: 2, invulnTo: 16, punchCancelFrom: 12, perfectWithin: 6 },
  duck: { total: 24, invulnFrom: 2, invulnTo: 18 },
  block: { startup: 2, damageMult: 0.25, staminaCost: 6 },
  hitstun: 18,
  stamina: { max: 100, whiff: 4, blocked: 10, onHitTaken: 5, regenPerFrame: 0.35, regenDelay: 30, windedFrames: 90, windedRefill: 40 },
  /** The Coup de grâce arrow: one charge. Full, it lights up (gloves on fire): ordinary punches
   *  deal fire.mult until a hit taken (lossOnHit) puts it out, or the Coup de grâce spends it. */
  meter: { perCharge: 100, charges: 1, onHit: 8, onCounter: 25, onDodge: 6, onPerfectDodge: 12, lossOnHit: 34 },
  fire: { mult: 1.5 },
  /**
   * Coup de grâce: spends the full arrow for a three-blow storm through the guard.
   * Damage is the total of the three blows.
   */
  super: {
    startup: 10, active: 3, recovery: 24, damage: 16, spacing: 6,
    levels: [{ hits: 3, mult: 2, guardBreak: true, name: 'COUP DE GRÂCE' }],
  },
  /** riposte: after a perfect dodge, the next punch within riposteFrames hits harder. */
  // weak spot: the opponent's one fatal flaw. Each exploit dazes him (a long flurry window);
  // the knockdownAt-th sends him to the floor at once.
  weakSpot: { mult: 1.5, meter: 40, dazeFrames: 110, extraHits: 4, knockdownAt: 3 },
  counter: { mult: 2, stunFrames: 80, perfectDodgeOpening: 14, riposteFrames: 45, riposteMult: 1.6 },
  /** Armoured wind-ups (Titan): ordinary punches deal chipMult of their damage and do not stop him. */
  armor: { chipMult: 0.3 },
  /** Freeze frames on impact (hit-stop). */
  hitstop: { hit: 4, counter: 8, super: 12, knockdown: 24, blocked: 3, playerHit: 6 },
  /** Logic slow-motion after a knockdown (frames, and the speed the loop runs at). */
  slowmo: { knockdownFrames: 70, scale: 0.35 },
  player: { health: 100 },
  /** While the opponent is on the floor, each punch press heals the player (health points),
   *  up to maxPerDown per knockdown. */
  recover: { perPress: 1.5, maxPerDown: 25 },
  /** Wacky incidents: at most one per round, at a random moment between minFrame and maxFrame
   *  of fighting, when both boxers are neutral. kind 'opp': he is distracted (open to punches);
   *  'pause': the referee stops the fight for a moment; 'player': you are stuck (he waits, laughing).
   *  An opponent's own `gag` joins the list with weight 3. */
  gags: {
    chance: 0.7, minFrame: 600, maxFrame: 2400,
    list: [
      { id: 'short', kind: 'opp', frames: 110, text: 'SON SHORT TOMBE !' },
      { id: 'sneeze', kind: 'opp', frames: 70, text: 'ATCHOUM !' },
      { id: 'phone', kind: 'opp', frames: 95, text: 'SON TÉLÉPHONE SONNE !' },
      { id: 'mum', kind: 'opp', frames: 95, text: 'SA MAMAN EST DANS LE PUBLIC !' },
      { id: 'pigeon', kind: 'opp', frames: 110, text: 'UN PIGEON SUR SA TÊTE !' },
      { id: 'duck', kind: 'pause', frames: 170, text: 'UN CANARD EN PLASTIQUE SUR LE RING !' },
      { id: 'mascot', kind: 'pause', frames: 190, text: 'LA MASCOTTE ENVAHIT LE RING !' },
      { id: 'ball', kind: 'pause', frames: 150, text: 'BALLON DE PLAGE !' },
      { id: 'banana', kind: 'player', frames: 55, text: 'PEAU DE BANANE !' },
      { id: 'lace', kind: 'player', frames: 65, text: 'TON LACET EST DÉFAIT !' },
    ],
  },
  getup: { mashPerPress: 9, decayPerFrame: 0.15, baseNeed: 100, needPerKnockdown: 45, restore: [0.6, 0.4, 0.25] },
  match: { rounds: 3, roundSeconds: 120, tkoKnockdowns: 3, betweenRoundHeal: 0.15, introFrames: 100, breakFrames: 240, fallFrames: 60 },
};
