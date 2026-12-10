/**
 * Legends circuit: eight original veterans met after the Empress, the end of the story. Field
 * meanings: see metronome.js, bronze.js, argent.js, or.js and platine.js. They reuse the mechanics
 * of the earlier circuits, faster and combined. The last one, Sam « Le Vieux Lion » Dalton, is the
 * final boss (def.legend: true).
 */

/** Sasha « Paillettes » Moreau — a showman who works the crowd. Lesson: punish the show. */
export const SASHA = {
  id: 'sasha', name: 'Sasha Moreau', nickname: 'Paillettes', origin: 'Boulevard des Étoiles', circuit: 'legendes', record: '41 V – 3 D',
  quote: 'Souris, gamin : tu passes à la télé.',
  bio: 'Champion du monde il y a vingt ans, roi des plateaux télé depuis. Il entre sur le ring en cape à paillettes et salue la foule plus souvent que son adversaire.',
  weaknessText: 'Quand il salue la foule pour se faire applaudir, il reprend des forces : frappe-le en plein numéro. Ses feintes sont muettes, seuls ses vrais coups claquent.',
  health: 150, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'RIDEAU !' },
  gag: { id: 'selfie', kind: 'opp', frames: 100, text: 'IL SIGNE UN AUTOGRAPHE !' },
  feintsSilent: true,
  guard: { mode: 'random', period: 36, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 80, riposte: 'paillette' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    paillette: { id: 'paillette', label: 'Paillette', hand: 'L', anim: 'jab', telegraph: 12, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'heel' },
    strass: { id: 'strass', label: 'Strass', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'heel' },
    projecteur: { id: 'projecteur', label: 'Coup de projecteur', hand: 'L', anim: 'uppercut', telegraph: 34, active: 4, recovery: 70, recoveryOnHit: 18,
      damage: 19, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'heel' },
    rappel: { id: 'rappel', label: 'Rappel', hand: 'R', anim: 'body', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'heel' },
  },
  phases: [
    { name: 'Première partie', speed: 1.05, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'paillette' }, { wait: 10 }, { move: 'strass' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'strass', at: 16 }, { wait: 6 }, { move: 'rappel' }] },
      { w: 2, steps: [{ wait: 34 }, { taunt: 110, heal: 12, say: 'Applaudissez-moi !' }] },
      { w: 1, steps: [{ wait: 36 }, { move: 'projecteur' }] },
    ] },
    { name: 'Grand final', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 24 }, { move: 'paillette' }, { wait: 6 }, { move: 'paillette' }, { wait: 6 }, { move: 'projecteur' }] },
      { w: 2, steps: [{ wait: 24 }, { feint: 'projecteur', at: 18 }, { wait: 4 }, { move: 'strass' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 90, heal: 14, say: 'Un rappel ! Un rappel !' }] },
    ] },
  ],
  look: {
    skin: '#8a5a3c', skinShade: '#63402a', hair: '#1a1210', hairStyle: 'slick', brows: 'arched', eyes: '#2a1a10',
    shorts: '#f2f2f6', trim: '#e8b83a', gloves: '#e8b83a', gloveTrim: '#f2f2f6', top: '#e8b83a',
    shoulders: 1.05, height: 1.04, belly: 0, neck: 1.0, headScale: 1.1, acc: ['earrings'],
  },
  lines: { intro: 'Mesdames et messieurs…', win: 'Merci, merci, vous êtes trop bons.' },
};

/** Gus « Bulldozer » Krank — a brute who never stops coming. Lesson: let him crash into the ropes. */
export const GUS = {
  id: 'gus', name: 'Gus Krank', nickname: 'Bulldozer', origin: 'Carrières du Sud', circuit: 'legendes', record: '38 V – 6 D',
  quote: 'Je vais te démolir.',
  bio: 'Il a appris la boxe derrière une carrière, contre des sacs remplis de gravier. Il avance, il frappe, il avance encore. Il n’a jamais reculé, pas même pour dormir.',
  weaknessText: 'Sa Démolition fonce droit devant : esquive au dernier moment et il finit dans les cordes, grand ouvert. Ses rafales au corps se bloquent en GARDE.',
  health: 165, weakness: { head: 1.0, body: 0.9 },
  weakSpot: { on: 'crash', zone: 'any', label: 'DANS LE MUR !' },
  gag: { id: 'short', kind: 'opp', frames: 110, text: 'SA CEINTURE CRAQUE !' },
  guard: { mode: 'alternate', period: 50, first: 'low', second: 'high' },
  react: { hitstun: 10, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 24, stunFrames: 90, riposte: 'pioche' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    pioche: { id: 'pioche', label: 'Pioche', hand: 'L', anim: 'body', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.3, chain: 'pioche2', cue: 'white', sound: 'stamp' },
    pioche2: { id: 'pioche2', label: 'Pioche II', hand: 'R', anim: 'body', telegraph: 12, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0, cue: 'white', sound: 'stamp' },
    demolition: { id: 'demolition', label: 'Démolition', hand: 'R', anim: 'charge', telegraph: 46, active: 5, recovery: 40, recoveryOnHit: 20,
      damage: 24, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, dodgeWindow: 8, whiffOpen: 110, whiffSay: 'DANS LES CORDES !', cue: 'red', sound: 'stomp' },
    masse: { id: 'masse', label: 'Masse', hand: 'L', anim: 'overhead', telegraph: 36, active: 4, recovery: 60, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'stomp' },
    crochet: { id: 'crochet', label: 'Crochet de chantier', hand: 'R', anim: 'hook', telegraph: 24, active: 4, recovery: 36, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, cue: 'red', sound: 'stamp' },
  },
  phases: [
    { name: 'Terrassement', speed: 1.05, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'pioche' }, { wait: 12 }, { move: 'crochet' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'demolition' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'masse' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'Viens là !' }] },
    ] },
    { name: 'Démolition', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'pioche' }, { wait: 8 }, { move: 'demolition' }] },
      { w: 2, steps: [{ wait: 24 }, { move: 'crochet' }, { wait: 8 }, { move: 'masse' }] },
      { w: 2, steps: [{ wait: 24 }, { feint: 'demolition', at: 24 }, { wait: 4 }, { move: 'crochet' }] },
    ] },
  ],
  look: {
    skin: '#d9a07a', skinShade: '#a8704f', hair: '#3a2010', hairStyle: 'buzz', brows: 'flat', eyes: '#3a2a20',
    shorts: '#2b2b2b', trim: '#f0c020', gloves: '#c8381e', gloveTrim: '#f0c020',
    shoulders: 1.22, height: 1.05, belly: 0.15, neck: 1.4, headScale: 1.05, acc: ['scar'],
  },
  lines: { intro: 'Tu vas tomber.', win: 'Rasé.' },
};

/** Björn « Avalanche » Halvorsen — a mountain of a man. Lesson: guard the slide, break the axe. */
export const BJORN = {
  id: 'bjorn', name: 'Björn Halvorsen', nickname: 'Avalanche', origin: 'Fjords de Hvit', circuit: 'legendes', record: '44 V – 1 D',
  quote: 'La montagne ne se presse pas.',
  bio: 'Bûcheron des hauts fjords. Il abattait des sapins d’un seul coup de poing, dit-on. Il parle peu, avance lentement, et quand il frappe, la neige tombe des toits.',
  weaknessText: 'Son Avalanche secoue tout le ring : reste en GARDE. Quand ses poings deviennent d’acier, tes coups ne l’arrêtent pas : esquive, ou fends la Hache avec un COUP DE GRÂCE.',
  health: 185, weakness: { head: 1.05, body: 0.9 },
  weakSpot: { on: 'armor', zone: 'any', label: 'HACHE BRISÉE' },
  gag: { id: 'sneeze', kind: 'opp', frames: 90, text: 'ATCHOUM DES MONTAGNES !' },
  guard: { mode: 'alternate', period: 80, first: 'high', second: 'low' },
  react: { hitstun: 10, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 26, stunFrames: 95, riposte: 'souche' },
  getup: { counts: [6, 8, 9], restore: [0.6, 0.4, 0.25] },
  moves: {
    souche: { id: 'souche', label: 'Souche', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    hache: { id: 'hache', label: 'Hache', hand: 'R', anim: 'overhead', telegraph: 44, active: 5, recovery: 70, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    tronc: { id: 'tronc', label: 'Tronc', hand: 'L', anim: 'hook', telegraph: 38, active: 4, recovery: 56, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'duck'], blockable: false, armored: true, cue: 'steel', sound: 'clank' },
    avalanche: { id: 'avalanche', label: 'Avalanche', hand: 'R', anim: 'overhead', telegraph: 40, active: 5, recovery: 70, recoveryOnHit: 20,
      damage: 17, avoid: [], blockable: true, quake: true, counterWindow: 0.3, cue: 'white', sound: 'stomp' },
    congere: { id: 'congere', label: 'Congère', hand: 'R', anim: 'body', telegraph: 24, active: 3, recovery: 28, recoveryOnHit: 12,
      damage: 11, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, chill: 120, cue: 'white', sound: 'breath' },
  },
  phases: [
    { name: 'Premières neiges', speed: 1.0, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 42 }, { move: 'hache' }] },
      { w: 2, steps: [{ wait: 42 }, { move: 'avalanche' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'souche' }, { wait: 16 }, { move: 'congere' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'tronc' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 60, say: '…' }] },
    ] },
    { name: 'Tempête blanche', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'avalanche' }, { wait: 12 }, { move: 'hache' }] },
      { w: 2, steps: [{ wait: 28 }, { move: 'tronc' }, { wait: 10 }, { move: 'congere' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'avalanche', at: 22 }, { wait: 6 }, { move: 'tronc' }] },
    ] },
  ],
  look: {
    skin: '#f0cfb4', skinShade: '#c4a08a', hair: '#c87a3a', hairStyle: 'long', brows: 'flat', eyes: '#3a6a9a',
    shorts: '#2a5a3a', trim: '#e8e0c8', gloves: '#7a4a2a', gloveTrim: '#e8e0c8',
    shoulders: 1.3, height: 1.15, belly: 0.15, neck: 1.4, headScale: 1.1, acc: ['beard'],
  },
  lines: { intro: 'Hm.', win: 'La neige retombe.' },
};

/** Ada « Algorithme » Lin — calculates your habits. Lesson: break your patterns. */
export const ADA = {
  id: 'ada', name: 'Ada Lin', nickname: 'Algorithme', origin: 'Campus de Silice', circuit: 'legendes', record: '36 V – 2 D',
  quote: 'Probabilité de ta défaite : 97,3 %.',
  bio: 'Docteure en mathématiques, elle a mis en équations chaque combat de l’histoire. Elle sait où tu vas esquiver avant toi, et te renvoie tes propres coups.',
  weaknessText: 'Elle frappe là où tu esquives le plus souvent : varie tes esquives. Elle copie tes coups : vise la tête, puis le corps. Pendant son Calcul, contre-la, elle bugue.',
  health: 150, weakness: { head: 1.1, body: 1.05 },
  weakSpot: { on: 'counter', moves: ['calcul'], zone: 'head', label: 'ERREUR DE CALCUL' },
  gag: { id: 'phone', kind: 'opp', frames: 95, text: 'SA CALCULATRICE SONNE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 85, riposte: 'octet' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    octet: { id: 'octet', label: 'Octet', hand: 'L', anim: 'jab', telegraph: 13, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tock' },
    vecteurG: { id: 'vecteurG', label: 'Vecteur (gauche)', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'tock' },
    vecteurD: { id: 'vecteurD', label: 'Vecteur (droite)', hand: 'L', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, cue: 'red', sound: 'tock' },
    copieHaut: { id: 'copieHaut', label: 'Copie (haut)', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'glass' },
    copieBas: { id: 'copieBas', label: 'Copie (bas)', hand: 'R', anim: 'body', telegraph: 16, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'glass' },
    calcul: { id: 'calcul', label: 'Calcul', hand: 'R', anim: 'uppercut', telegraph: 40, active: 4, recovery: 75, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'whirr' },
  },
  phases: [
    { name: 'Hypothèse', speed: 1.05, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 32 }, { predict: { L: 'vecteurG', R: 'vecteurD' }, say: { L: 'Tu vas à gauche.', R: 'Tu vas à droite.' } }] },
      { w: 2, steps: [{ wait: 30 }, { mirror: { high: 'copieHaut', low: 'copieBas' } }, { wait: 14 }, { move: 'octet' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'calcul' }] },
      { w: 1, steps: [{ wait: 28 }, { taunt: 50, say: 'Données insuffisantes.' }] },
    ] },
    { name: 'Démonstration', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 24 }, { predict: { L: 'vecteurG', R: 'vecteurD' } }, { wait: 10 }, { predict: { L: 'vecteurG', R: 'vecteurD' } }] },
      { w: 2, steps: [{ wait: 24 }, { mirror: { high: 'copieHaut', low: 'copieBas' } }, { wait: 8 }, { move: 'calcul' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'calcul', at: 20 }, { wait: 6 }, { move: 'octet' }] },
    ] },
  ],
  look: {
    skin: '#f2d6bc', skinShade: '#c8a88e', hair: '#141018', hairStyle: 'bun', brows: 'arched', eyes: '#1a1a2a',
    shorts: '#1f3f8a', trim: '#5ee0ff', gloves: '#5ee0ff', gloveTrim: '#1f3f8a', top: '#1f3f8a',
    shoulders: 0.9, height: 0.98, belly: 0, neck: 0.85, headScale: 1.2, acc: ['goggles'],
  },
  lines: { intro: 'Début de l’expérience.', win: 'Comme prévu.' },
};

/** Rafael « Fils du Roi » Mendez — the son of a legend, all combos. Lesson: survive the flurry, answer the opener. */
export const RAFAEL = {
  id: 'rafael', name: 'Rafael Mendez', nickname: 'Fils du Roi', origin: 'Quartier des Arènes', circuit: 'legendes', record: '29 V – 0 D',
  quote: 'Mon père était une légende. Moi, je suis la suite.',
  bio: 'Fils d’un champion disparu trop tôt, il boxe pour un nom plus grand que lui. Ses enchaînements sont si rapides qu’on les compte à la télévision, au ralenti.',
  weaknessText: 'Sa Dynastie frappe trois fois de suite, gauche, droite, puis d’en bas : esquive chaque coup. Son Héritage s’arrête net si tu le contres au départ.',
  health: 155, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['heritage'], zone: 'head', label: 'NOM DE FAMILLE' },
  gag: { id: 'mum', kind: 'opp', frames: 95, text: 'SA MÈRE LUI FAIT COUCOU !' },
  guard: { mode: 'random', period: 34, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.75, coverFrames: 16, stunFrames: 80, riposte: 'blason' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    blason: { id: 'blason', label: 'Blason', hand: 'L', anim: 'jab', telegraph: 11, active: 3, recovery: 16, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    dynastie: { id: 'dynastie', label: 'Dynastie', hand: 'L', anim: 'hook', telegraph: 24, active: 4, recovery: 18, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, chain: 'dynastie2', cue: 'red', sound: 'blade' },
    dynastie2: { id: 'dynastie2', label: 'Dynastie II', hand: 'R', anim: 'hook', telegraph: 18, active: 4, recovery: 18, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'dynastie3', cue: 'red', sound: 'blade' },
    dynastie3: { id: 'dynastie3', label: 'Dynastie III', hand: 'R', anim: 'uppercut', telegraph: 22, active: 4, recovery: 90, recoveryOnHit: 18,
      damage: 14, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, duckPunish: 1.5, cue: 'red', sound: 'blade' },
    heritage: { id: 'heritage', label: 'Héritage', hand: 'R', anim: 'overhead', telegraph: 38, active: 4, recovery: 70, recoveryOnHit: 20,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'blade' },
    tribune: { id: 'tribune', label: 'Tribune', hand: 'L', anim: 'body', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Héritier', speed: 1.08, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'blason' }, { wait: 10 }, { move: 'tribune' }] },
      { w: 3, steps: [{ wait: 34 }, { move: 'dynastie' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'heritage' }] },
      { w: 1, steps: [{ wait: 26 }, { taunt: 45, say: 'Regarde, papa.' }] },
    ] },
    { name: 'Roi', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'blason' }, { wait: 6 }, { move: 'dynastie' }] },
      { w: 2, steps: [{ wait: 24 }, { feint: 'heritage', at: 20 }, { wait: 4 }, { move: 'heritage' }] },
      { w: 2, steps: [{ wait: 24 }, { move: 'tribune' }, { wait: 6 }, { move: 'dynastie' }] },
    ] },
  ],
  look: {
    skin: '#b87a52', skinShade: '#8a5638', hair: '#120c0a', hairStyle: 'afro', brows: 'arched', eyes: '#2a1408',
    shorts: '#8a1a2a', trim: '#f4d03a', gloves: '#f4f0e8', gloveTrim: '#8a1a2a',
    shoulders: 1.02, height: 1.02, belly: 0, neck: 0.95, headScale: 1.12, acc: ['feather'],
  },
  lines: { intro: 'Pour le nom.', win: 'Tu as vu, papa ?' },
};

/** Mama Tess « Grand-Mère » Okafor — the oldest champion alive, tea breaks included. Lesson: no rest for her. */
export const TESS = {
  id: 'tess', name: 'Tess Okafor', nickname: 'Grand-Mère', origin: 'Faubourg des Lavandières', circuit: 'legendes', record: '61 V – 9 D',
  quote: 'Assieds-toi, mon petit. Prends un biscuit. Et tombe.',
  bio: 'Soixante-et-une victoires, onze petits-enfants. Elle entraîne tout son quartier le matin, boxe l’après-midi et fait des confitures le soir. Personne ne lui a jamais dit non deux fois.',
  weaknessText: 'Quand elle sort sa tasse de thé, elle reprend des forces : frappe-la, ça lui renverse la tasse. Son Rouleau à pâtisserie s’abat d’en haut : esquive sur le côté.',
  health: 160, weakness: { head: 1.05, body: 1.05 },
  weakSpot: { on: 'heal', zone: 'any', label: 'THÉ RENVERSÉ' },
  gag: { id: 'croissant', kind: 'opp', frames: 110, text: 'ELLE SORT UN GÂTEAU !' },
  guard: { mode: 'alternate', period: 60, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.6, coverFrames: 22, stunFrames: 85, riposte: 'tricot' },
  getup: { counts: [6, 8, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    tricot: { id: 'tricot', label: 'Tricot', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, chain: 'tricot2', cue: 'white', sound: 'tock' },
    tricot2: { id: 'tricot2', label: 'Maille à l’envers', hand: 'R', anim: 'jab', telegraph: 10, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'tock' },
    rouleau: { id: 'rouleau', label: 'Rouleau à pâtisserie', hand: 'R', anim: 'overhead', telegraph: 36, active: 4, recovery: 70, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    torchon: { id: 'torchon', label: 'Coup de torchon', hand: 'L', anim: 'hook', telegraph: 26, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, cue: 'red', sound: 'wind' },
    sac: { id: 'sac', label: 'Sac à main', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 28, recoveryOnHit: 12,
      damage: 11, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tock' },
  },
  phases: [
    { name: 'L’heure du thé', speed: 1.0, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'tricot' }, { wait: 14 }, { move: 'torchon' }] },
      { w: 2, steps: [{ wait: 38 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 120, heal: 16, say: 'Une petite tasse de thé…' }] },
      { w: 1, steps: [{ wait: 30 }, { move: 'sac' }] },
    ] },
    { name: 'Colère de mamie', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 24 }, { move: 'sac' }, { wait: 8 }, { move: 'rouleau' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'tricot' }, { wait: 8 }, { move: 'torchon' }] },
      { w: 2, steps: [{ wait: 30 }, { taunt: 100, heal: 18, say: 'Avec deux sucres.' }] },
    ] },
  ],
  look: {
    skin: '#5a3a28', skinShade: '#3e2618', hair: '#eae6e0', hairStyle: 'bun', brows: 'arched', eyes: '#2a1a10',
    shorts: '#7a3a8a', trim: '#f4e0a0', gloves: '#f07aa8', gloveTrim: '#f4e0a0', top: '#7a3a8a',
    shoulders: 0.98, height: 0.94, belly: 0.25, neck: 0.95, headScale: 1.15, acc: ['earrings', 'monocle'],
  },
  lines: { intro: 'Tiens-toi droit.', win: 'Va te coucher, maintenant.' },
};

/** Kiro « Néon Rouge » — a phantom of the night clubs: vanishes, darkens the ring. Lesson: patience in the dark. */
export const KIRO = {
  id: 'kiro', name: 'Kiro Tanabe', nickname: 'Néon Rouge', origin: 'Ruelles de Shinkō', circuit: 'legendes', record: '39 V – 4 D',
  quote: 'Les néons s’éteignent toujours. Moi, jamais.',
  bio: 'Champion des combats de minuit dans les ruelles de Shinkō. Ses gants rouges laissent des traînées de néon, et quand il disparaît, il ne reste que leur lueur.',
  weaknessText: 'Il plonge le ring dans le noir et disparaît pendant son élan : attends qu’il réapparaisse, le halo dit le côté. Son Néon vole ta jauge : dépense-la avant.',
  health: 155, weakness: { head: 1.1, body: 1.05 },
  weakSpot: { on: 'counter', moves: ['aube'], zone: 'head', label: 'COURT-CIRCUIT' },
  gag: { id: 'lights', kind: 'pause', frames: 140, text: 'UN NÉON GRÉSILLE !' },
  guard: { mode: 'random', period: 40, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 80, riposte: 'reflet' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    reflet: { id: 'reflet', label: 'Reflet', hand: 'L', anim: 'jab', telegraph: 12, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'zap' },
    fantomeG: { id: 'fantomeG', label: 'Fantôme (gauche)', hand: 'L', anim: 'hook', telegraph: 46, active: 4, recovery: 56, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeL', 'duck'], blockable: false, vanish: 0.6, cue: 'red', sound: 'blink' },
    fantomeD: { id: 'fantomeD', label: 'Fantôme (droite)', hand: 'R', anim: 'hook', telegraph: 46, active: 4, recovery: 56, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, vanish: 0.6, cue: 'red', sound: 'blink' },
    neon: { id: 'neon', label: 'Néon', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 46, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 100, cue: 'red', sound: 'hush' },
    aube: { id: 'aube', label: 'Aube', hand: 'R', anim: 'uppercut', telegraph: 38, active: 4, recovery: 75, recoveryOnHit: 18,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'hush' },
  },
  phases: [
    { name: 'Minuit', speed: 1.05, jitter: 8, patterns: [
      { w: 2, steps: [{ wait: 30 }, { dark: 360, say: 'Lumières.' }] },
      { w: 3, steps: [{ wait: 34 }, { move: 'fantomeG' }] },
      { w: 3, steps: [{ wait: 34 }, { move: 'fantomeD' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'reflet' }, { wait: 12 }, { move: 'neon' }] },
      { w: 1, steps: [{ wait: 38 }, { move: 'aube' }] },
    ] },
    { name: 'Trois heures du matin', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 10, patterns: [
      { w: 3, steps: [{ wait: 24 }, { dark: 480 }, { move: 'fantomeG' }, { wait: 10 }, { move: 'fantomeD' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'neon' }, { wait: 10 }, { move: 'aube' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'aube', at: 20 }, { wait: 6 }, { move: 'neon' }] },
    ] },
  ],
  look: {
    skin: '#ecc8a8', skinShade: '#c09e84', hair: '#c81e3a', hairStyle: 'spiky', brows: 'arched', eyes: '#c81e3a',
    shorts: '#141018', trim: '#ff2a4a', gloves: '#ff2a4a', gloveTrim: '#141018', top: '#141018',
    shoulders: 0.98, height: 1.0, belly: 0, neck: 0.9, headScale: 1.15, acc: ['scar'], glowGloves: true,
  },
  lines: { intro: 'Éteignez tout.', win: 'Rideau de fer.' },
};

/** Sam « Le Vieux Lion » Dalton — the final boss: an old champion who never stays down. Everything he
 *  knows, at once: parries, armoured haymakers, three-blow combos, and a heart that gets him up again. */
export const SAM = {
  id: 'sam', name: 'Sam Dalton', nickname: 'Le Vieux Lion', origin: 'Salle du Phare (autrefois)', circuit: 'legendes', record: '72 V – 8 D', legend: true,
  quote: 'On ne gagne pas en frappant fort. On gagne en se relevant.',
  bio: 'Le dernier ami de jeunesse de Papy Rocco, et son plus grand rival. Il a quitté le Phare il y a quarante ans pour devenir la légende des légendes. Il ne reste jamais au tapis.',
  weaknessText: 'Quand il lève les gants en croix, NE FRAPPE PAS : il pare. Son Rugissement frappe trois fois. Quand ses poings deviennent d’acier, garde ton COUP DE GRÂCE pour son Cœur de lion.',
  health: 190, weakness: { head: 1.0, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['coeur'], zone: 'head', label: 'CŒUR TOUCHÉ' },
  gag: { id: 'crown', kind: 'opp', frames: 110, text: 'IL PERD SON VIEUX CHAPEAU !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 11, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.8, coverFrames: 18, stunFrames: 80, riposte: 'patte', parryRiposte: 'griffe' },
  getup: { counts: [5, 7, 9], restore: [0.75, 0.55, 0.35] },
  moves: {
    patte: { id: 'patte', label: 'Patte', hand: 'L', anim: 'jab', telegraph: 12, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    griffe: { id: 'griffe', label: 'Griffe', hand: 'R', anim: 'hook', telegraph: 34, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, cue: 'red', sound: 'gong' },
    rugissement: { id: 'rugissement', label: 'Rugissement', hand: 'L', anim: 'hook', telegraph: 26, active: 4, recovery: 18, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, chain: 'rugissement2', cue: 'red', sound: 'gong' },
    rugissement2: { id: 'rugissement2', label: 'Rugissement II', hand: 'R', anim: 'hook', telegraph: 20, active: 4, recovery: 18, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'rugissement3', cue: 'red', sound: 'gong' },
    rugissement3: { id: 'rugissement3', label: 'Rugissement III', hand: 'R', anim: 'uppercut', telegraph: 24, active: 4, recovery: 90, recoveryOnHit: 18,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    criniere: { id: 'criniere', label: 'Crinière d’acier', hand: 'R', anim: 'charge', telegraph: 44, active: 5, recovery: 70, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    coeur: { id: 'coeur', label: 'Cœur de lion', hand: 'R', anim: 'overhead', telegraph: 40, active: 4, recovery: 75, recoveryOnHit: 20,
      damage: 21, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    savane: { id: 'savane', label: 'Savane', hand: 'L', anim: 'body', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Le vieux lion', speed: 1.05, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'patte' }, { wait: 12 }, { move: 'savane' }] },
      { w: 2, steps: [{ wait: 30 }, { parry: 70, open: 46, say: 'Vas-y, petit. Frappe.' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'rugissement' }] },
      { w: 2, steps: [{ wait: 38 }, { move: 'criniere' }] },
      { w: 1, steps: [{ wait: 38 }, { move: 'coeur' }] },
    ] },
    { name: 'Le lion se lève', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 26 }, { parry: 60, open: 40 }, { move: 'rugissement' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'criniere' }, { wait: 10 }, { move: 'patte' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'coeur', at: 22 }, { wait: 6 }, { move: 'coeur' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 45, say: 'Encore debout.' }] },
    ] },
    { name: 'Dernier round', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.16, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 20 }, { move: 'rugissement' }, { wait: 10 }, { move: 'coeur' }] },
      { w: 2, steps: [{ wait: 20 }, { parry: 56, open: 34, say: 'Pas encore.' }, { move: 'criniere' }] },
      { w: 2, steps: [{ wait: 22 }, { move: 'savane' }, { wait: 6 }, { move: 'rugissement' }] },
    ] },
  ],
  look: {
    skin: '#d8a682', skinShade: '#a87a5a', hair: '#9a948c', hairStyle: 'short', brows: 'flat', eyes: '#3a2a1a',
    shorts: '#4a4038', trim: '#d8b070', gloves: '#8a2a1a', gloveTrim: '#d8b070', top: '#6a6a6a',
    shoulders: 1.12, height: 1.04, belly: 0.1, neck: 1.15, headScale: 1.08, moustache: true, acc: ['scar', 'beard'],
  },
  lines: { intro: 'Bonsoir, fils.', win: 'Relève-toi. Toujours.', parry: 'Trop tôt.' },
};
