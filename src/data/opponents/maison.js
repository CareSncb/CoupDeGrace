/**
 * Circuit À la Maison: fighters from an ordinary house, gone completely wrong. A bonus circuit that
 * opens once the Circuit Frisson is cleared. Also: predict steps (legendes.js, Ada). Special fields: parry steps, chain, armored, whiffOpen
 * and heal taunts (see legendes.js, platine.js and sauvage.js).
 */

/** Chef Flambé « Trois Étoiles » — hides behind his frying pan, then sets his gloves on fire. */
export const FLAMBE = {
  id: 'flambe', name: 'Chef Flambé', nickname: 'Trois Étoiles', origin: 'Cuisine du Grand Restaurant', circuit: 'maison', record: '28 V – 6 D',
  quote: 'Dans ma cuisine, c’est moi qui cogne !',
  bio: 'Trois étoiles au guide, zéro patience. Il pare tes coups avec sa poêle et termine chaque plat — et chaque adversaire — au flambé.',
  weaknessText: 'Ne frappe pas dans sa poêle : attends qu’il la baisse. Quand il prépare son Flambé, esquive et contre-le au visage.',
  health: 140, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['flambe'], zone: 'head', label: 'FLAMBÉ RATÉ' },
  gag: { id: 'souffle', kind: 'opp', frames: 120, text: 'SON SOUFFLÉ S’EFFONDRE… IL PLEURE.' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 80, riposte: 'louche' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    louche: { id: 'louche', label: 'Louche', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    fouet: { id: 'fouet', label: 'Coup de fouet', hand: 'R', anim: 'hook', telegraph: 24, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 8, avoid: ['dodgeL', 'duck'], blockable: true, counterWindow: 0.3, chain: 'fouet2', cue: 'white', sound: 'whirr' },
    fouet2: { id: 'fouet2', label: 'Fouet battu', hand: 'L', anim: 'hook', telegraph: 14, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 8, avoid: ['dodgeR', 'duck'], blockable: true, counterWindow: 0, chain: 'fouet3', cue: 'white', sound: 'whirr' },
    fouet3: { id: 'fouet3', label: 'Monté en neige', hand: 'R', anim: 'uppercut', telegraph: 16, active: 3, recovery: 40, recoveryOnHit: 14,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'whirr' },
    flambe: { id: 'flambe', label: 'Au flambé !', hand: 'R', anim: 'overhead', telegraph: 38, active: 4, recovery: 54, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'charge' },
  },
  phases: [
    { name: 'Mise en place', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 36 }, { move: 'louche' }, { wait: 16 }, { move: 'fouet' }] },
      { w: 2, steps: [{ wait: 34 }, { parry: 66, open: 46, say: 'Pas dans ma poêle !' }] },
      { w: 2, steps: [{ wait: 38 }, { move: 'flambe' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'Oh là là, quelle cuisine !' }] },
    ] },
    { name: 'Coup de feu', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'fouet' }, { wait: 12 }, { move: 'flambe' }] },
      { w: 2, steps: [{ wait: 26 }, { parry: 56, open: 38 }, { move: 'flambe' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'flambe', at: 18 }, { wait: 8 }, { move: 'louche' }, { wait: 8 }, { move: 'flambe' }] },
    ] },
  ],
  look: {
    skin: '#f0c8a8', skinShade: '#c09a7c', hair: '#e8e4dc', hairStyle: 'buzz', brows: 'flat', eyes: '#2a3a6a', moustache: true,
    shorts: '#f7f3ea', trim: '#2a4ad8', gloves: '#e0262f', gloveTrim: '#f7f3ea', boots: '#1a1a1a',
    shoulders: 1.05, height: 1.02, belly: 0.5, neck: 1.05, headScale: 1.2, acc: ['toque'],
  },
  lines: { intro: 'Service ! Un boxeur saignant, un !', knockdown: ['Mon soufflé…', 'C’est… trop cuit…'], win: 'À point !', parry: 'Pas dans ma poêle !' },
};

/** Bébé Costaud « Gros Bébé » — a giant baby: tantrums he cannot feel, and a bottle that heals him. */
export const BEBE = {
  id: 'bebe', name: 'Bébé Costaud', nickname: 'Gros Bébé', origin: 'Chambre d’enfant (le grand lit)', circuit: 'maison', record: '19 V – 0 D',
  quote: 'AREUH ! AREUUUH !',
  bio: 'Il a dix-huit mois et il pèse déjà autant qu’un frigo. Quand il fait un caprice, il ne sent plus rien. Il ne lâche son biberon que pour cogner.',
  weaknessText: 'Pendant son Caprice, il encaisse tout : esquive. Quand il boit son biberon, frappe-le pour le lui confisquer. Sa Roulade rate souvent : profites-en.',
  health: 170, weakness: { head: 1.2, body: 0.85 },
  weakSpot: { on: 'heal', zone: 'any', label: 'BIBERON CONFISQUÉ' },
  gag: { id: 'lullaby', kind: 'opp', frames: 130, text: 'LE PUBLIC LUI CHANTE UNE BERCEUSE…' },
  guard: { mode: 'alternate', period: 54, first: 'high', second: 'low' },
  react: { hitstun: 15, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.45, coverFrames: 24, stunFrames: 90, riposte: 'hochet' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    hochet: { id: 'hochet', label: 'Hochet', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    caprice: { id: 'caprice', label: 'Caprice', hand: 'R', anim: 'overhead', telegraph: 40, active: 5, recovery: 52, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'stomp' },
    roulade: { id: 'roulade', label: 'Roulade', hand: 'L', anim: 'charge', telegraph: 38, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 70, whiffSay: 'Ouiiin ! Boum la tête !', cue: 'red', sound: 'stomp' },
    tapette: { id: 'tapette', label: 'Tapette', hand: 'R', anim: 'body', telegraph: 22, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Sieste finie', speed: 0.95, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'hochet' }, { wait: 18 }, { move: 'tapette' }] },
      { w: 2, steps: [{ wait: 42 }, { move: 'roulade' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'caprice' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 84, heal: 14, say: 'Glou glou glou…' }] },
    ] },
    { name: 'Grosse colère', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.08, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'caprice' }, { wait: 12 }, { move: 'roulade' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 74, heal: 16, say: 'BIBERON !' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'hochet' }, { wait: 8 }, { move: 'hochet' }, { wait: 10 }, { move: 'caprice' }] },
    ] },
  ],
  look: {
    skin: '#f6cdb4', skinShade: '#d4a488', hair: '#e8b860', hairStyle: 'bald', brows: 'flat', eyes: '#3a6ac8',
    shorts: '#f7f7f7', trim: '#8ad0ff', gloves: '#ff9ad0', gloveTrim: '#f7f7f7', boots: '#8ad0ff',
    shoulders: 1.15, height: 1.12, belly: 0.8, neck: 0.9, headScale: 1.45, acc: ['bonnet', 'pacifier'],
  },
  lines: { intro: 'AREUH !', knockdown: ['Ouiiin…', 'Maman…'], win: 'AREUH AREUH ! (il est content)' },
};

/** Robot Ménager 3000 « Aspirator » — a house robot that learns where you dodge, then vacuums. */
export const ROBOT = {
  id: 'robot', name: 'Robot Ménager 3000', nickname: 'Aspirator', origin: 'Placard à balais', circuit: 'maison', record: '30 V – 3 D',
  quote: 'BIP BOUP. NETTOYAGE DE L’ADVERSAIRE EN COURS.',
  bio: 'Il devait passer l’aspirateur, faire la vaisselle et plier le linge. Un bug l’a transformé en boxeur. Il calcule où tu vas esquiver… mais sa batterie se vide vite.',
  weaknessText: 'Il esquive-calcule : change de côté à chaque esquive pour le tromper. Quand son Aspiration rate, sa batterie est à plat : cogne !',
  health: 160, weakness: { head: 1.1, body: 0.95 },
  weakSpot: { on: 'crash', zone: 'any', label: 'BATTERIE FAIBLE' },
  gag: { id: 'vacuum', kind: 'opp', frames: 110, text: 'IL ASPIRE LA SERVIETTE DE L’ARBITRE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 80, riposte: 'spatule' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    spatule: { id: 'spatule', label: 'Spatule', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'zap' },
    calculG: { id: 'calculG', label: 'Calcul (gauche)', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'zap' },
    calculD: { id: 'calculD', label: 'Calcul (droite)', hand: 'L', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'zap' },
    aspiration: { id: 'aspiration', label: 'Aspiration', hand: 'R', anim: 'charge', telegraph: 40, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 76, whiffSay: 'BATTERIE… FAIBLE… BIP…', cue: 'red', sound: 'charge' },
    essorage: { id: 'essorage', label: 'Essorage', hand: 'L', anim: 'uppercut', telegraph: 34, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'whirr' },
  },
  phases: [
    { name: 'Mode éco', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'spatule' }, { wait: 14 }, { predict: { L: 'calculG', R: 'calculD' }, say: { L: 'CALCUL : GAUCHE.', R: 'CALCUL : DROITE.' } }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'aspiration' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'essorage' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'BIP BOUP.' }] },
    ] },
    { name: 'Mode turbo', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { predict: { L: 'calculG', R: 'calculD' } }, { wait: 10 }, { predict: { L: 'calculG', R: 'calculD' } }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'aspiration', at: 18 }, { wait: 8 }, { move: 'aspiration' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'spatule' }, { wait: 8 }, { move: 'spatule' }, { wait: 10 }, { move: 'essorage' }] },
    ] },
  ],
  look: {
    skin: '#b8c4d0', skinShade: '#7f8c99', hair: '#5a6470', hairStyle: 'bald', brows: 'flat', eyes: '#39e6ff', lashes: false,
    top: '#e8eef4', shorts: '#39a0e6', trim: '#f4f1e8', gloves: '#ffd23a', gloveTrim: '#39a0e6', boots: '#5a6470',
    shoulders: 1.1, height: 1.05, neck: 1.1, headScale: 1.2, acc: ['robothead'],
  },
  lines: { intro: 'BIP. ADVERSAIRE DÉTECTÉ.', knockdown: ['ERREUR 404…', 'REDÉMARRAGE…'], win: 'NETTOYAGE TERMINÉ. BIP.' },
};

/** Mamie Pantoufle « La Savate » — throws her slippers, swings her handbag, sucks a mint to get better. */
export const PANTOUFLE = {
  id: 'pantoufle', name: 'Mamie Pantoufle', nickname: 'La Savate', origin: 'Fauteuil du salon', circuit: 'maison', record: '52 V – 4 D', boss: true,
  quote: 'Mets un pull, tu vas attraper froid. Et prends ça !',
  bio: 'La terreur du salon. Sa pantoufle vole plus vite que le chat, son sac à main pèse une tonne et ses bonbons à la menthe lui redonnent des forces.',
  weaknessText: 'Son Sac à main revient en deux temps : esquive deux fois. Quand elle suce un bonbon à la menthe, frappe-la pour le lui faire avaler de travers.',
  health: 175, weakness: { head: 1.15, body: 0.9 },
  weakSpot: { on: 'heal', zone: 'any', label: 'BONBON VOLÉ' },
  gag: { id: 'photos', kind: 'opp', frames: 130, text: 'ELLE MONTRE LES PHOTOS DE SES PETITS-ENFANTS…' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 20, stunFrames: 80, riposte: 'pichenette' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    pichenette: { id: 'pichenette', label: 'Pichenette', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    sac: { id: 'sac', label: 'Sac à main', hand: 'R', anim: 'hook', telegraph: 26, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 10, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.3, chain: 'sac2', cue: 'red', sound: 'whirr' },
    sac2: { id: 'sac2', label: 'Retour de sac', hand: 'L', anim: 'hook', telegraph: 16, active: 3, recovery: 42, recoveryOnHit: 14,
      damage: 10, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'whirr' },
    savate: { id: 'savate', label: 'La savate', hand: 'R', anim: 'kick', telegraph: 30, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'heel' },
    rouleau: { id: 'rouleau', label: 'Rouleau à pâtisserie', hand: 'L', anim: 'overhead', telegraph: 38, active: 4, recovery: 54, recoveryOnHit: 18,
      damage: 19, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'stomp' },
  },
  phases: [
    { name: 'Le goûter', speed: 1.02, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'pichenette' }, { wait: 14 }, { move: 'sac' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'savate' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 80, heal: 14, say: 'Un petit bonbon à la menthe…' }] },
      { w: 1, steps: [{ wait: 34 }, { move: 'rouleau' }] },
    ] },
    { name: 'Le feuilleton', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'sac' }, { wait: 10 }, { move: 'savate' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'rouleau', at: 20 }, { wait: 8 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 70, heal: 16, say: 'Ah, ça fait du bien !' }] },
    ] },
    { name: 'Au lit !', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.18, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'savate' }, { wait: 8 }, { move: 'sac' }, { wait: 8 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 22 }, { taunt: 60, heal: 18, say: 'Allez, encore un !' }] },
    ] },
  ],
  look: {
    skin: '#f0cdb6', skinShade: '#c49c86', hair: '#d8d8e4', hairStyle: 'bun', brows: 'arched', eyes: '#4a3a6a', lips: '#c86a8a',
    top: '#b89ad8', shorts: '#6a4a8a', trim: '#ffd8f0', gloves: '#ff9ad0', gloveTrim: '#6a4a8a', boots: '#e05a8a',
    shoulders: 0.95, height: 0.92, belly: 0.3, neck: 0.95, headScale: 1.25, acc: ['glasses', 'curlers'],
  },
  lines: { intro: 'Tu as bien mangé, au moins ?', knockdown: ['Mon dos…', 'Où sont mes lunettes ?'], win: 'Allez, au lit maintenant !' },
};
