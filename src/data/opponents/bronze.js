/**
 * Bronze circuit, opponents 2 to 4. Field meanings: see metronome.js.
 * Extra fields used here: heal (taunt step, % of health regained unless interrupted), feintsSilent
 * (feints make no sound: only real attacks are heard), mirror steps, conditional patterns (`if`).
 */

/** Pia « Fjord » Lunde — fast southpaw whose guard changes at random. Lesson: react, don't guess. */
export const PIA = {
  id: 'pia', name: 'Pia Lunde', nickname: 'Fjord', origin: 'Îles de Skarre', circuit: 'bronze', record: '18 V – 4 D',
  quote: 'Trop lent. Encore.',
  bio: 'Pêcheuse des îles du Nord. Gauchère, vive comme une rafale de grésil.',
  weaknessText: 'Sa garde change au hasard : regarde ses gants avant de frapper. Quand elle sautille pour changer de pied, elle est grande ouverte.',
  health: 90, weakness: { head: 1.15, body: 1.0 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'PIED EN L’AIR' },
  gag: { id: 'selfie', kind: 'opp', frames: 100, text: 'ELLE PREND UN SELFIE !' },
  guard: { mode: 'random', period: 32, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 2, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 70, riposte: 'grain' },
  getup: { counts: [3, 5, 7], restore: [0.7, 0.5, 0.3] },
  moves: {
    grain: { id: 'grain', label: 'Grain', hand: 'R', anim: 'jab', telegraph: 14, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 5, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    rafale: { id: 'rafale', label: 'Rafale', hand: 'L', anim: 'hook', telegraph: 24, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 12, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'tock' },
    maree: { id: 'maree', label: 'Marée', hand: 'L', anim: 'body', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 7, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Houle', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 36 }, { move: 'grain' }, { wait: 10 }, { move: 'grain' }, { wait: 30 }, { move: 'rafale' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'maree' }, { wait: 14 }, { move: 'grain' }] },
      { w: 2, steps: [{ wait: 30 }, { taunt: 55, say: 'Hop, changement de pied !' }] },
      { w: 1, steps: [{ wait: 30 }, { move: 'grain' }, { wait: 8 }, { move: 'grain' }, { wait: 8 }, { move: 'grain' }] },
    ] },
    { name: 'Tempête', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 8, patterns: [
      { w: 2, steps: [{ wait: 28 }, { move: 'grain' }, { wait: 8 }, { move: 'rafale' }, { wait: 20 }, { move: 'rafale' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'rafale', at: 12 }, { wait: 10 }, { move: 'grain' }, { wait: 8 }, { move: 'grain' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'maree' }, { wait: 10 }, { move: 'rafale' }] },
      { w: 1, steps: [{ wait: 26 }, { taunt: 45, say: 'Hop !' }] },
    ] },
  ],
  look: {
    skin: '#f3d2bd', skinShade: '#c99a80', hair: '#ead27a', hairStyle: 'ponytail', brows: 'flat', eyes: '#3a6e9e',
    shorts: '#2b8fd6', trim: '#ffffff', gloves: '#2a4fae', gloveTrim: '#ffffff', top: '#2b8fd6',
    shoulders: 0.88, height: 0.98, belly: 0, neck: 0.85, headScale: 1.3, acc: ['earrings'],
  },
  lines: { intro: 'On fait vite.', win: 'Trop lent.' },
};

/** Gaëtan « Pâtissier » Brioche — heavy and slow, eats to heal. Lesson: punish the pause, aim for the face. */
export const BRIOCHE = {
  id: 'brioche', name: 'Gaëtan Brioche', nickname: 'Pâtissier', origin: 'Bourg-Fondant', circuit: 'bronze', record: '11 V – 6 D – 2 N',
  quote: 'Tu veux une part ? Viens la chercher.',
  bio: 'Champion de Bourg-Fondant et pâtissier le reste du temps. Il boxe lourd, et il a toujours un goûter dans le short.',
  weaknessText: 'Son ventre absorbe les coups : vise le visage. Quand il s’arrête pour goûter, frappe-le avant qu’il ne reprenne des forces.',
  health: 120, weakness: { head: 1.35, body: 0.5 },
  weakSpot: { on: 'heal', zone: 'head', label: 'LA BOUCHE PLEINE' },
  gag: { id: 'croissant', kind: 'opp', frames: 110, text: 'UN CROISSANT VOLE DANS LE RING !' },
  guard: { mode: 'alternate', period: 70, first: 'high', second: 'low' },
  react: { hitstun: 16, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.4, coverFrames: 26, stunFrames: 95, riposte: 'tape' },
  getup: { counts: [5, 7, 9], restore: [0.6, 0.4, 0.25] },
  moves: {
    rouleau: { id: 'rouleau', label: 'Rouleau', hand: 'R', anim: 'overhead', telegraph: 44, active: 5, recovery: 60, recoveryOnHit: 24,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'fermata' },
    fourchette: { id: 'fourchette', label: 'Fourchette', hand: 'L', anim: 'body', telegraph: 26, active: 3, recovery: 30, recoveryOnHit: 14,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
    tape: { id: 'tape', label: 'Tape', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'tick' },
    petrin: { id: 'petrin', label: 'Pétrin', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.45, stunOnCounter: true, cue: 'red', sound: 'tock' },
  },
  phases: [
    { name: 'Pâte', speed: 0.9, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 60 }, { move: 'tape' }, { wait: 30 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 50 }, { move: 'fourchette' }, { wait: 30 }, { move: 'petrin' }] },
      { w: 2, steps: [{ wait: 40 }, { taunt: 120, heal: 14, say: 'Pause goûter… miam !' }] },
    ] },
    { name: 'Four chaud', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.05, jitter: 6, patterns: [
      { w: 2, steps: [{ wait: 40 }, { move: 'tape' }, { wait: 14 }, { move: 'tape' }, { wait: 20 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 40 }, { feint: 'rouleau', at: 20 }, { wait: 12 }, { move: 'petrin' }] },
      { w: 2, steps: [{ wait: 34 }, { taunt: 100, heal: 18, say: 'Un petit éclair au café…' }] },
      { w: 1, steps: [{ wait: 36 }, { move: 'rouleau' }, { wait: 30 }, { move: 'rouleau' }] },
    ] },
  ],
  look: {
    skin: '#efc39c', skinShade: '#c08f68', hair: '#5a3a22', hairStyle: 'short', brows: 'flat', eyes: '#3b2a1e',
    shorts: '#f2e6cf', trim: '#c9473b', gloves: '#d98a2b', gloveTrim: '#fff3dc',
    shoulders: 1.15, height: 0.95, belly: 1.1, neck: 1.3, headScale: 1.25, acc: ['toque', 'beard'],
  },
  lines: { intro: 'Ça sent le roussi pour toi.', win: 'Encore une part ?', healBroken: 'MON GOÛTER !' },
};

/** Ixchel « Tacón » Rayo — dancer who feints constantly. Only real attacks have the heel click. Lesson: listen. */
export const IXCHEL = {
  id: 'ixchel', name: 'Ixchel Rayo', nickname: 'Tacón', origin: 'Sierra Ámbar', circuit: 'bronze', record: '20 V – 2 D', champion: true,
  quote: 'Mes pieds parlent avant mes poings.',
  bio: 'Danseuse devenue boxeuse, championne du circuit Bronze. Elle feinte sans cesse, mais ses vrais coups partent toujours sur un claquement de talon.',
  weaknessText: 'Ses feintes sont muettes : n’esquive que quand tu entends le talon claquer. Frappe-la au début d’une feinte pour la contrer.',
  feintsSilent: true,
  health: 100, weakness: { head: 1.1, body: 1.1 },
  weakSpot: { on: 'counter', moves: ['remate'], zone: 'head', label: 'CONTRE-PIED' },
  gag: { id: 'mariachi', kind: 'pause', frames: 170, text: 'UN ORCHESTRE DE MARIACHIS !' },
  guard: { mode: 'alternate', period: 30, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 75, riposte: 'punta' },
  getup: { counts: [4, 6, 8], restore: [0.7, 0.45, 0.25] },
  moves: {
    punta: { id: 'punta', label: 'Punta', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'heel' },
    vuelta: { id: 'vuelta', label: 'Vuelta', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 44, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'heel' },
    zapateo: { id: 'zapateo', label: 'Zapateo', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'heel' },
    remate: { id: 'remate', label: 'Remate', hand: 'L', anim: 'uppercut', telegraph: 34, active: 4, recovery: 64, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.3, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'heel' },
  },
  phases: [
    { name: 'Son', speed: 1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 34 }, { feint: 'vuelta', at: 18 }, { wait: 12 }, { move: 'vuelta' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'punta', at: 10 }, { wait: 10 }, { move: 'punta' }, { wait: 16 }, { move: 'punta' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'zapateo' }, { wait: 16 }, { feint: 'remate', at: 20 }, { wait: 10 }, { move: 'vuelta' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 70, say: '¡Olé!' }] },
    ] },
    { name: 'Fiesta', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 10, patterns: [
      { w: 2, steps: [{ wait: 28 }, { feint: 'vuelta', at: 14 }, { wait: 8 }, { feint: 'punta', at: 8 }, { wait: 8 }, { move: 'remate' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'punta' }, { wait: 10 }, { move: 'vuelta' }, { wait: 18 }, { move: 'zapateo' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'remate', at: 24 }, { wait: 10 }, { move: 'remate' }] },
      { w: 1, steps: [{ wait: 20 }, { taunt: 60, say: '¡Otra vez!' }] },
    ] },
  ],
  look: {
    skin: '#b9794f', skinShade: '#8a5535', hair: '#141014', hairStyle: 'bun', brows: 'arched', eyes: '#2a1a10',
    shorts: '#c21f4a', trim: '#f2c14e', gloves: '#c21f4a', gloveTrim: '#f2c14e', top: '#c21f4a',
    shoulders: 0.88, height: 1.02, belly: 0, neck: 0.85, headScale: 1.28, acc: ['earrings', 'flower'],
  },
  lines: { intro: 'Écoute bien.', win: '¡Hasta luego!' },
};
