/**
 * Player and game-feel tuning. All durations are in frames at 60 Hz.
 * Rationale for each value: DOCUMENTATION/03-mecaniques.md, section 2.
 */
export const TUNING = {
  fps: 60,
  /** How long a pressed action waits for the player to be free (input buffer). */
  bufferFrames: 12,
  /** A dodge or duck cancels a punch's recovery (landed or not) and, from recoilDodgeFrom, a
   *  blocked punch's recoil; chainFrom: a new dodge or duck can follow one already under way. */
  punch: { startup: 4, active: 2, recovery: 10, chainFrom: 3, blockedRecoil: 24, recoilDodgeFrom: 10, dmgBody: 3, dmgHead: 4, chillRecovery: 10 },
  dodge: { total: 22, invulnFrom: 2, invulnTo: 16, punchCancelFrom: 12, chainFrom: 14, perfectWithin: 6 },
  duck: { total: 24, invulnFrom: 2, invulnTo: 18, chainFrom: 16 },
  block: { startup: 2, damageMult: 0.25 },
  hitstun: 18,
  /** The Coup de grâce arrow: one charge. Full, it lights up (gloves on fire): ordinary punches
   *  deal fire.mult until a hit taken (lossOnHit) puts it out, or the Coup de grâce spends it. */
  meter: { perCharge: 100, charges: 1, onHit: 8, onCounter: 25, onDodge: 6, onPerfectDodge: 12, lossOnHit: 34 },
  fire: { mult: 1.5 },
  /**
   * Super punches: the full arrow is spent on the one equipped (save: superLevel, 1-based). The
   * first is there from the start; each other one is given by Papy Rocco when the story reaches
   * `unlock` fights won (the end of a chapter). damage * mult is the total of the blows;
   * startup / spacing override the defaults; stun leaves him dazed after the last blow.
   */
  super: {
    startup: 10, active: 3, recovery: 24, damage: 16, spacing: 6,
    levels: [
      { id: 'grace', hits: 3, mult: 2, guardBreak: true, unlock: 0, name: 'COUP DE GRÂCE', desc: 'Trois coups qui traversent la garde.' },
      { id: 'tornade', hits: 6, spacing: 4, mult: 2.3, guardBreak: true, unlock: 4, name: 'TORNADE', desc: 'Six crochets tourbillonnants, à toute vitesse.' },
      { id: 'marteau', hits: 1, startup: 20, mult: 2.6, guardBreak: true, stun: 90, unlock: 8, name: 'MARTEAU DU PHARE', desc: 'Les deux poings s’abattent d’en haut et l’assomment.' },
      { id: 'comete', hits: 2, spacing: 12, mult: 2.8, guardBreak: true, stun: 110, unlock: 12, name: 'COMÈTE', desc: 'Un crochet, puis un uppercut qui décolle en flammes.' },
      { id: 'eternelle', hits: 5, spacing: 5, mult: 3.4, guardBreak: true, unlock: 16, name: 'GRÂCE ÉTERNELLE', desc: 'La rafale du Phare, finie par un uppercut doré.' },
      // won by beating a boxer of the Circuit Sauvage (beat: his id) instead of in the story
      { id: 'toupie', hits: 8, spacing: 3, mult: 2.7, guardBreak: true, beat: 'kiki', name: 'TOUPIE FOLLE', desc: 'Huit crochets en tourbillon, plus vite que l’éclair.' },
      { id: 'volcan', hits: 1, startup: 24, mult: 3.0, guardBreak: true, stun: 120, beat: 'gaspard', name: 'VOLCAN', desc: 'Un uppercut qui part du sol et explose en lave.' },
      { id: 'tonnerre', hits: 4, spacing: 8, mult: 3.3, guardBreak: true, beat: 'rex', name: 'TONNERRE', desc: 'Quatre coups de foudre : gauche, droite, gauche… BOUM !' },
    ],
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
  /**
   * Online duel between two friends (core/duel.js): both boxers are players. Punches get a real
   * wind-up (startup) so they can be read and dodged across the network like an opponent's.
   * A block holds guardCrush punches in a row, then breaks (crushStun). A duck only avoids head
   * punches; a body punch into it hurts duckBodyMult. Damage is scaled by damageMult.
   */
  duel: { startup: 15, recovery: 14, guardCrush: 3, crushStun: 36, counterMult: 1.5, duckBodyMult: 1.25, damageMult: 2.4, roundSeconds: 90, inputDelay: 3 },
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
      { id: 'bubble', kind: 'opp', frames: 100, text: 'BULLE DE CHEWING-GUM GÉANTE !' },
      { id: 'hiccup', kind: 'opp', frames: 95, text: 'CRISE DE HOQUET !' },
      { id: 'disco', kind: 'pause', frames: 180, text: 'LA BOULE DISCO DESCEND : TOUT LE MONDE DANSE !' },
      { id: 'cat', kind: 'pause', frames: 150, text: 'UN CHAT TRAVERSE LE RING !' },
      { id: 'cake', kind: 'pause', frames: 170, text: 'C’EST L’ANNIVERSAIRE DE L’ARBITRE !' },
      { id: 'fly', kind: 'player', frames: 60, text: 'UNE MOUCHE SUR TON NEZ !' },
    ],
  },
  getup: { mashPerPress: 9, decayPerFrame: 0.15, baseNeed: 100, needPerKnockdown: 45, restore: [0.6, 0.4, 0.25] },
  match: { rounds: 3, roundSeconds: 120, tkoKnockdowns: 3, betweenRoundHeal: 0.15, introFrames: 100, breakFrames: 240, fallFrames: 60, spinFrames: 150 },
  /** Sometimes he stays down for the ten: the chance on each knockdown (not a TKO). A Coup de
   *  grâce floors him spinning round the ring (match.spinFrames) and is likelier to finish him. */
  oneCountKO: { base: 0.12, super: 0.4, counter: 0.12, perKnockdown: 0.15 },
};
