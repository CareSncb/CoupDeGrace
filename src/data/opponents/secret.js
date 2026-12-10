/**
 * The secret boss: the Referee himself, who has watched every fight and learned every trick. He
 * opens once the Bizarre-Bizarre circuit is cleared. While you fight him, the chicken referees.
 * He uses every special step: predict, mirror, parry, dark, vanish, chain, drain and armored, and
 * his own: the arm lock (lockArm), which leaves one of your arms dead for a while. Four phases.
 */

/** L'Arbitre « Le Patron » — knows every rule, and breaks all of them. Lesson: everything you learned. */
export const ARBITRE = {
  id: 'arbitre', name: 'L’Arbitre', nickname: 'Le Patron', origin: 'Au milieu de tous les rings', circuit: 'secret', record: '9 999 combats arbitrés', boss: true,
  quote: 'J’ai compté jusqu’à dix des milliers de fois. À ton tour d’écouter.',
  bio: 'Il a arbitré tous les combats du jeu. Il connaît chaque feinte, chaque esquive, chaque point faible. Un jour, il a posé son sifflet et enfilé des gants. Le poulet arbitre à sa place.',
  weaknessText: 'Il utilise les coups de tous les boxeurs. Quand il siffle une faute pour rien, il est grand ouvert : frappe ! Change de côté à chaque esquive.',
  health: 220, weakness: { head: 1.0, body: 1.0 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'FAUTE SIFFLÉE' },
  gag: { id: 'yellowcard', kind: 'opp', frames: 110, text: 'IL SE DONNE UN CARTON JAUNE À LUI-MÊME !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.75, coverFrames: 18, stunFrames: 76, riposte: 'sifflet' },
  getup: { counts: [6, 8, 9], restore: [0.7, 0.5, 0.35] },
  moves: {
    sifflet: { id: 'sifflet', label: 'Coup de sifflet', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    reglementG: { id: 'reglementG', label: 'Règlement (gauche)', hand: 'R', anim: 'hook', telegraph: 24, active: 4, recovery: 38, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'tock' },
    reglementD: { id: 'reglementD', label: 'Règlement (droite)', hand: 'L', anim: 'hook', telegraph: 24, active: 4, recovery: 38, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'tock' },
    replayHaut: { id: 'replayHaut', label: 'Ralenti (haut)', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'hush' },
    replayBas: { id: 'replayBas', label: 'Ralenti (bas)', hand: 'R', anim: 'body', telegraph: 16, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'hush' },
    compte: { id: 'compte', label: 'Compte jusqu’à 10', hand: 'R', anim: 'hook', telegraph: 24, active: 3, recovery: 10, recoveryOnHit: 8,
      damage: 9, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.3, chain: 'compte2', cue: 'red', sound: 'blade' },
    compte2: { id: 'compte2', label: 'Compte (… 5, 6…)', hand: 'L', anim: 'hook', telegraph: 14, active: 3, recovery: 10, recoveryOnHit: 8,
      damage: 9, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'compte3', cue: 'red', sound: 'blade' },
    compte3: { id: 'compte3', label: '… DIX !', hand: 'R', anim: 'uppercut', telegraph: 18, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 13, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    carton: { id: 'carton', label: 'Carton rouge', hand: 'L', anim: 'overhead', telegraph: 36, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, vanish: 0.5, duckPunish: 1.5, drain: 60, cue: 'red', sound: 'blink' },
    // his signature: he blows the whistle, then grabs a wrist and twists. Only a duck avoids it.
    cle: { id: 'cle', label: 'Clé de bras réglementaire', hand: 'R', anim: 'grab', telegraph: 40, active: 6, recovery: 44, recoveryOnHit: 26,
      damage: 8, avoid: ['duck'], blockable: false, counterWindow: 0.25, lockArm: 360, cue: 'red', sound: 'whistle' },
    expulsion: { id: 'expulsion', label: 'Expulsion', hand: 'R', anim: 'charge', telegraph: 42, active: 5, recovery: 54, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'charge' },
  },
  phases: [
    { name: 'Premier round', speed: 1.06, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'sifflet' }, { wait: 12 }, { predict: { L: 'reglementG', R: 'reglementD' }, say: { L: 'Esquive à gauche ? Refusé.', R: 'Esquive à droite ? Refusé.' } }] },
      { w: 2, steps: [{ wait: 30 }, { mirror: { high: 'replayHaut', low: 'replayBas' } }, { wait: 14 }, { move: 'compte' }] },
      { w: 2, steps: [{ wait: 32 }, { taunt: 56, say: 'FAUTE ! (il n’y avait pas faute)' }] },
      { w: 2, steps: [{ wait: 32 }, { parry: 60, open: 42, say: 'Pas de coup bas.' }] },
    ] },
    { name: 'Arrêt de jeu', when: { healthBelow: 0.65, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'carton' }, { wait: 10 }, { move: 'compte' }] },
      { w: 2, steps: [{ wait: 26 }, { dark: 360, say: 'Coupure de courant réglementaire.' }, { move: 'carton' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'expulsion', at: 22 }, { wait: 8 }, { move: 'expulsion' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 50, say: 'FAUTE !' }, { move: 'sifflet' }] },
      { w: 3, steps: [{ wait: 30 }, { move: 'cle' }, { wait: 16 }, { move: 'reglementG' }, { wait: 10 }, { move: 'reglementD' }] },
    ] },
    { name: 'Prolongations', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.2, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 20 }, { predict: { L: 'reglementG', R: 'reglementD' } }, { wait: 8 }, { move: 'expulsion' }] },
      { w: 2, steps: [{ wait: 20 }, { mirror: { high: 'replayHaut', low: 'replayBas' } }, { wait: 8 }, { move: 'compte' }] },
      { w: 2, steps: [{ wait: 22 }, { parry: 50, open: 34 }, { move: 'carton' }] },
      { w: 3, steps: [{ wait: 22 }, { move: 'cle' }, { wait: 8 }, { move: 'compte' }] },
    ] },
    // the last stand: he takes off his bow tie. Arm locks, then everything at once
    { name: 'Mort subite', when: { knockdownsAtLeast: 3 }, speed: 1.26, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 18 }, { move: 'cle' }, { wait: 6 }, { predict: { L: 'reglementG', R: 'reglementD' } }, { wait: 6 }, { move: 'expulsion' }] },
      { w: 2, steps: [{ wait: 18 }, { feint: 'cle', at: 20 }, { wait: 6 }, { move: 'carton' }, { wait: 8 }, { move: 'compte' }] },
      { w: 2, steps: [{ wait: 20 }, { dark: 300, say: 'Mort subite. Plus de lumière, plus de règles.' }, { move: 'cle' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 44, say: 'Je… je ne compte plus…' }] },
    ] },
  ],
  look: {
    skin: '#e8b898', skinShade: '#b88a6c', hair: '#3a3a40', hairStyle: 'bald', brows: 'flat', eyes: '#1a1a20', moustache: true,
    top: '#f4f4f4', lashes: false, shorts: '#1a1a1a', trim: '#f4f4f4', gloves: '#1a1a1a', gloveTrim: '#e0262f', boots: '#1a1a1a',
    shoulders: 1.1, height: 1.06, neck: 1.05, headScale: 1.2, acc: ['bowtie', 'whistle'],
  },
  lines: { intro: 'Je vous rappelle les règles : il n’y en a plus.', predict: 'Article 12 : interdit d’esquiver pareil !', knockdown: ['Un… deux… c’est moi qui compte, normalement !', 'Faute… technique…'], win: 'Fin du combat. Décision : MOI.', parry: 'Pas de coup bas.' },
};
