/**
 * Platinum circuit: the four bosses. Field meanings: see metronome.js, bronze.js, argent.js and or.js.
 * Extra fields used here:
 * - move.vanish: share of the wind-up during which the boxer has vanished (out of reach, no glow).
 * - move.armored: the wind-up shrugs off punches (chip damage only); a Coup de grâce cracks it (long stun).
 * - move.quake: shakes the ring; with avoid [] and blockable it can only be guarded.
 * - move.drain: on hit, removes this much super meter from the player.
 * - step.dark (+pause, say): the lights go out for N frames; only the gloves glow.
 * - step.parry (+open, say): parry stance; a punch thrown into it is turned aside and answered with
 *   react.parryRiposte. Left alone, the stance ends in an opening of `open` frames.
 */

/** Hana « Shiden » — vanishes during her wind-up and reappears at the last moment. Lesson: wait, then react. */
export const HANA = {
  id: 'hana', name: 'Hana Shiden', nickname: 'Éclair', origin: 'Monts du Tonnerre', circuit: 'platine', record: '34 V – 2 D',
  quote: 'Tu as cligné des yeux ?',
  bio: 'On dit qu’elle s’entraîne pendant les orages, à frapper entre l’éclair et le tonnerre. Quand elle prend son élan, elle disparaît.',
  weaknessText: 'Elle disparaît pendant son élan : ne bouge pas trop tôt. Attends qu’elle réapparaisse, le halo dit de quel côté. Après un éclair esquivé, elle reste ouverte.',
  health: 115, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['averse'], zone: 'head', label: 'FOUDRE RENVOYÉE' },
  gag: { id: 'phone', kind: 'opp', frames: 95, text: 'SON FAN-CLUB L’APPELLE !' },
  guard: { mode: 'random', period: 40, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 80, riposte: 'etincelle' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    etincelle: { id: 'etincelle', label: 'Étincelle', hand: 'L', anim: 'jab', telegraph: 12, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'zap' },
    raiG: { id: 'raiG', label: 'Éclair (gauche)', hand: 'L', anim: 'hook', telegraph: 50, active: 4, recovery: 60, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, vanish: 0.6, cue: 'red', sound: 'blink' },
    raiD: { id: 'raiD', label: 'Éclair (droite)', hand: 'R', anim: 'hook', telegraph: 50, active: 4, recovery: 60, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, vanish: 0.6, cue: 'red', sound: 'blink' },
    tonnerre: { id: 'tonnerre', label: 'Tonnerre', hand: 'R', anim: 'uppercut', telegraph: 54, active: 4, recovery: 80, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, vanish: 0.6, cue: 'red', sound: 'blink' },
    averse: { id: 'averse', label: 'Averse', hand: 'L', anim: 'body', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'zap' },
  },
  phases: [
    { name: 'Orage lointain', speed: 1, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 36 }, { move: 'raiG' }] },
      { w: 3, steps: [{ wait: 36 }, { move: 'raiD' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'etincelle' }, { wait: 10 }, { move: 'etincelle' }, { wait: 16 }, { move: 'averse' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'tonnerre' }] },
      { w: 1, steps: [{ wait: 28 }, { taunt: 50, say: 'Trop lent.' }] },
    ] },
    { name: 'Foudre', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'raiG' }, { wait: 12 }, { move: 'raiD' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'etincelle' }, { wait: 8 }, { move: 'tonnerre' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'raiD', at: 20 }, { wait: 6 }, { move: 'raiG' }] },
      { w: 1, steps: [{ wait: 22 }, { taunt: 40, say: 'Ici. Non, là.' }] },
    ] },
  ],
  look: {
    skin: '#f1d3b8', skinShade: '#c6a588', hair: '#1c1630', hairStyle: 'ponytail', brows: 'arched', eyes: '#5a3aa8',
    shorts: '#5b2ea8', trim: '#ffd84a', gloves: '#7d4dff', gloveTrim: '#ffd84a', top: '#5b2ea8',
    shoulders: 0.9, height: 1.02, belly: 0, neck: 0.85, headScale: 1.25, acc: ['headband'],
  },
  lines: { intro: 'Ne cligne pas des yeux.', win: 'Tu n’as rien vu venir.' },
};

/** Titan Oduya — armoured wind-ups and a ground quake. Lesson: guard the quake, save the super. */
export const TITAN = {
  id: 'titan', name: 'Titan Oduya', nickname: 'Titan', origin: 'Port de Lagune', circuit: 'platine', record: '40 V – 0 D',
  quote: 'Frappe. Je t’attends.',
  bio: 'Ancien docker, il déchargeait les conteneurs à mains nues. Rien ne l’arrête quand il s’élance : ses poings brillent comme de l’acier.',
  weaknessText: 'Quand ses poings brillent comme l’acier, tes coups ne l’arrêtent pas : esquive, ou casse son blindage avec un COUP DE GRÂCE. Son Séisme ne s’esquive pas : reste en GARDE.',
  health: 145, weakness: { head: 1.0, body: 0.9 },
  weakSpot: { on: 'armor', zone: 'any', label: 'BLINDAGE FENDU' },
  gag: { id: 'short', kind: 'opp', frames: 120, text: 'SON SHORT CRAQUE !' },
  guard: { mode: 'alternate', period: 70, first: 'high', second: 'low' },
  react: { hitstun: 10, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 24, stunFrames: 90, riposte: 'poussee' },
  getup: { counts: [6, 8, 9], restore: [0.6, 0.4, 0.25] },
  moves: {
    poussee: { id: 'poussee', label: 'Poussée', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    grue: { id: 'grue', label: 'Grue', hand: 'R', anim: 'hook', telegraph: 40, active: 4, recovery: 60, recoveryOnHit: 16,
      damage: 18, avoid: ['dodgeR', 'duck'], blockable: false, armored: true, cue: 'steel', sound: 'clank' },
    conteneur: { id: 'conteneur', label: 'Conteneur', hand: 'L', anim: 'charge', telegraph: 48, active: 5, recovery: 80, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    seisme: { id: 'seisme', label: 'Séisme', hand: 'R', anim: 'overhead', telegraph: 42, active: 5, recovery: 70, recoveryOnHit: 20,
      damage: 16, avoid: [], blockable: true, quake: true, counterWindow: 0.3, cue: 'white', sound: 'stomp' },
    cale: { id: 'cale', label: 'Cale', hand: 'R', anim: 'body', telegraph: 22, active: 3, recovery: 28, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Chargement', speed: 1, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 44 }, { move: 'grue' }] },
      { w: 2, steps: [{ wait: 44 }, { move: 'seisme' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'poussee' }, { wait: 18 }, { move: 'cale' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'conteneur' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 60, say: 'C’est tout ?' }] },
    ] },
    { name: 'Tempête au port', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'seisme' }, { wait: 14 }, { move: 'grue' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'conteneur' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'seisme', at: 22 }, { wait: 6 }, { move: 'grue' }] },
      { w: 1, steps: [{ wait: 26 }, { taunt: 50, say: 'Je ne recule pas.' }] },
    ] },
  ],
  look: {
    skin: '#6b4530', skinShade: '#4a2d1e', hair: '#16100c', hairStyle: 'bald', brows: 'flat', eyes: '#1a0f08',
    shorts: '#3a4a5a', trim: '#f08a24', gloves: '#5a6878', gloveTrim: '#f08a24',
    shoulders: 1.25, height: 1.12, belly: 0.2, neck: 1.35, headScale: 1.12, acc: ['beard', 'earrings'],
  },
  lines: { intro: 'Vas-y. Frappe.', win: 'Déchargé.' },
};

/** Vesper — puts the lights out and steals your super meter. Lesson: read the gloves, guard your meter. */
export const VESPER = {
  id: 'vesper', name: 'Vesper', nickname: 'Vesper', origin: 'Cité Nocturne', circuit: 'platine', record: '33 V – 3 D',
  quote: 'Chut. Écoute le noir.',
  bio: 'Personne ne connaît son vrai nom. Elle combat masquée, et quand la salle plonge dans le noir, on ne voit plus que ses gants phosphorescents.',
  weaknessText: 'Dans le noir, seuls ses gants brillent : leur hauteur montre sa garde, et le halo rouge son attaque. Son Éclipse vole ta jauge de grâce : dépense-la avant !',
  health: 120, weakness: { head: 1.1, body: 1.1 },
  weakSpot: { on: 'counter', moves: ['minuit'], zone: 'head', label: 'LEVER DU JOUR' },
  gag: { id: 'lights', kind: 'pause', frames: 150, text: 'PANNE DE COURANT !' },
  guard: { mode: 'alternate', period: 55, first: 'low', second: 'high' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 80, riposte: 'murmure' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    murmure: { id: 'murmure', label: 'Murmure', hand: 'L', anim: 'jab', telegraph: 15, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'hush' },
    eclipse: { id: 'eclipse', label: 'Éclipse', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 46, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 100, cue: 'red', sound: 'hush' },
    crepuscule: { id: 'crepuscule', label: 'Crépuscule', hand: 'L', anim: 'hook', telegraph: 30, active: 4, recovery: 46, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 100, cue: 'red', sound: 'hush' },
    nocturne: { id: 'nocturne', label: 'Nocturne', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'hush' },
    minuit: { id: 'minuit', label: 'Minuit', hand: 'R', anim: 'uppercut', telegraph: 38, active: 4, recovery: 75, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'hush' },
  },
  phases: [
    { name: 'Crépuscule', speed: 1, jitter: 8, patterns: [
      { w: 2, steps: [{ wait: 30 }, { dark: 420, say: 'Bonne nuit.' }] },
      { w: 3, steps: [{ wait: 36 }, { move: 'murmure' }, { wait: 16 }, { move: 'eclipse' }] },
      { w: 3, steps: [{ wait: 36 }, { move: 'nocturne' }, { wait: 14 }, { move: 'crepuscule' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'minuit' }] },
    ] },
    { name: 'Nuit noire', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 24 }, { dark: 540, say: 'Plus de lumière.' }, { move: 'eclipse' }] },
      { w: 2, steps: [{ wait: 28 }, { move: 'crepuscule' }, { wait: 12 }, { move: 'eclipse' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'minuit', at: 20 }, { wait: 6 }, { move: 'minuit' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 45, say: 'Chhh…' }] },
    ] },
  ],
  look: {
    skin: '#e6c4b0', skinShade: '#b8937e', hair: '#0e0b18', hairStyle: 'long', brows: 'arched', eyes: '#c8a8ff',
    shorts: '#1a1428', trim: '#7df9c8', gloves: '#7df9c8', gloveTrim: '#1a1428', top: '#1a1428',
    shoulders: 0.92, height: 1.06, belly: 0, neck: 0.85, headScale: 1.22, acc: ['mask'], glowGloves: true,
  },
  lines: { intro: 'Éteignez.', win: 'Dors bien.' },
};

/** Imperia Vax — the final champion: parries anything thrown carelessly, then strikes in decrees. */
export const IMPERIA = {
  id: 'imperia', name: 'Imperia Vax', nickname: 'L’Impératrice', origin: 'Palais d’Opale', circuit: 'platine', record: '50 V – 0 D', champion: true,
  quote: 'Agenouille-toi. Ou tombe.',
  bio: 'Invaincue, couronnée, impitoyable. Elle a tout vu, tout appris, et ne gaspille jamais un geste. Battre l’Impératrice, c’est devenir la légende.',
  weaknessText: 'Quand ses gants dorés se croisent, NE FRAPPE PAS : elle pare et riposte aussitôt. Attends que sa garde s’ouvre. Son Décret frappe trois fois : gauche, droite, puis d’en bas.',
  health: 150, weakness: { head: 1.0, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['couronne'], zone: 'head', label: 'LÈSE-MAJESTÉ' },
  gag: { id: 'crown', kind: 'opp', frames: 110, text: 'SA COURONNE TOMBE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.8, coverFrames: 18, stunFrames: 80, riposte: 'sceptre', parryRiposte: 'sentence' },
  getup: { counts: [6, 8, 9], restore: [0.65, 0.45, 0.3] },
  moves: {
    sceptre: { id: 'sceptre', label: 'Sceptre', hand: 'L', anim: 'jab', telegraph: 13, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    sentence: { id: 'sentence', label: 'Sentence', hand: 'R', anim: 'hook', telegraph: 38, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, cue: 'red', sound: 'gong' },
    decret: { id: 'decret', label: 'Décret', hand: 'L', anim: 'hook', telegraph: 28, active: 4, recovery: 20, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, chain: 'decret2', cue: 'red', sound: 'gong' },
    decret2: { id: 'decret2', label: 'Décret II', hand: 'R', anim: 'hook', telegraph: 22, active: 4, recovery: 20, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'decret3', cue: 'red', sound: 'gong' },
    decret3: { id: 'decret3', label: 'Décret III', hand: 'R', anim: 'uppercut', telegraph: 26, active: 4, recovery: 95, recoveryOnHit: 18,
      damage: 14, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    couronne: { id: 'couronne', label: 'Couronne', hand: 'R', anim: 'overhead', telegraph: 40, active: 4, recovery: 70, recoveryOnHit: 20,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    edit: { id: 'edit', label: 'Édit', hand: 'L', anim: 'body', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Audience', speed: 1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { parry: 80, open: 50, say: 'Approche, si tu l’oses.' }] },
      { w: 3, steps: [{ wait: 36 }, { move: 'sceptre' }, { wait: 14 }, { move: 'edit' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'decret' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'couronne' }] },
    ] },
    { name: 'Règne', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.08, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 26 }, { parry: 70, open: 40 }, { move: 'decret' }] },
      { w: 2, steps: [{ wait: 28 }, { move: 'sceptre' }, { wait: 8 }, { move: 'decret' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'couronne', at: 22 }, { wait: 6 }, { move: 'couronne' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 45, say: 'À genoux.' }] },
    ] },
    { name: 'Absolutisme', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.15, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 22 }, { parry: 60, open: 34, say: 'Je t’attends.' }, { move: 'couronne' }] },
      { w: 3, steps: [{ wait: 22 }, { move: 'decret' }, { wait: 10 }, { move: 'sceptre' }] },
      { w: 2, steps: [{ wait: 22 }, { move: 'edit' }, { wait: 6 }, { move: 'decret' }] },
    ] },
  ],
  look: {
    skin: '#c99272', skinShade: '#9c6a4e', hair: '#f4f0f8', hairStyle: 'bun', brows: 'arched', eyes: '#3a1a4a',
    shorts: '#f4f0f8', trim: '#d9a62a', gloves: '#d9a62a', gloveTrim: '#f4f0f8', top: '#f4f0f8',
    shoulders: 0.98, height: 0.98, belly: 0, neck: 0.9, headScale: 1.18, acc: ['crown', 'earrings'],
  },
  lines: { intro: 'L’audience est ouverte.', win: 'Longue vie à moi.', parry: 'Insolent.' },
};
