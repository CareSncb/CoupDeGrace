/**
 * Silver circuit. Field meanings: see metronome.js and bronze.js.
 * Extra move fields: counterMult (damage multiplier when countered), dodgeWindow (the dodge only works
 * if started at most N frames before the impact: a late dodge), whiffOpen / whiffSay (opening after a
 * dodged move).
 */

/** Octave « Doc Volt » Bobine — long charged blow, counterable almost to the end. Lesson: dare to counter. */
export const VOLT = {
  id: 'volt', name: 'Octave Bobine', nickname: 'Doc Volt', origin: 'Cité Néon', circuit: 'argent', record: '16 V – 5 D',
  quote: 'Ne bouge pas… je recharge.',
  bio: 'Ingénieur radié de la Cité Néon. Il croit que ses gants stockent l’électricité de la foule. Personne n’a osé le contredire.',
  weaknessText: 'Pendant qu’il charge sa Décharge, il reste vulnérable presque jusqu’au bout : un contre le court-circuite et fait des dégâts énormes. Attends trop, et c’est toi qui grilles.',
  health: 110, weakness: { head: 1.0, body: 1.15 },
  weakSpot: { on: 'counter', moves: ['decharge'], zone: 'any', label: 'COURT-CIRCUIT' },
  gag: { id: 'shock', kind: 'opp', frames: 100, text: 'IL S’ÉLECTROCUTE TOUT SEUL !' },
  guard: { mode: 'alternate', period: 45, first: 'high', second: 'low' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 22, stunFrames: 110, riposte: 'etincelle' },
  getup: { counts: [4, 6, 8], restore: [0.7, 0.45, 0.25] },
  moves: {
    etincelle: { id: 'etincelle', label: 'Étincelle', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'zap' },
    arc: { id: 'arc', label: 'Arc électrique', hand: 'R', anim: 'hook', telegraph: 28, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.45, stunOnCounter: true, cue: 'red', sound: 'zap' },
    decharge: { id: 'decharge', label: 'Décharge', hand: 'R', anim: 'uppercut', telegraph: 80, active: 5, recovery: 80, recoveryOnHit: 24,
      damage: 30, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.85, counterMult: 3.5, stunOnCounter: true, duckPunish: 1.3, cue: 'blue', sound: 'charge' },
    court: { id: 'court', label: 'Court-circuit', hand: 'L', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'zap' },
  },
  phases: [
    { name: 'Basse tension', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'etincelle' }, { wait: 20 }, { move: 'etincelle' }, { wait: 30 }, { move: 'arc' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'decharge' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'court' }, { wait: 18 }, { move: 'arc' }] },
    ] },
    { name: 'Haute tension', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'etincelle' }, { wait: 10 }, { move: 'etincelle' }, { wait: 10 }, { move: 'decharge' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'decharge', at: 40 }, { wait: 10 }, { move: 'arc' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'court' }, { wait: 14 }, { move: 'etincelle' }, { wait: 14 }, { move: 'arc' }] },
    ] },
    { name: 'Surtension', when: { healthBelow: 0.25, knockdownsAtLeast: 2 }, speed: 1.2, jitter: 8, patterns: [
      { w: 2, steps: [{ wait: 20 }, { move: 'decharge' }, { wait: 20 }, { move: 'decharge' }] },
      { w: 1, steps: [{ wait: 24 }, { move: 'arc' }, { wait: 12 }, { move: 'arc' }] },
      { w: 1, steps: [{ wait: 20 }, { taunt: 70, say: 'Surtension… bzzt…' }] },
    ] },
  ],
  look: {
    skin: '#e8c4a0', skinShade: '#b8926e', hair: '#39e6ff', hairStyle: 'mohawk', brows: 'flat', eyes: '#111111',
    shorts: '#1b1b2e', trim: '#39e6ff', gloves: '#ffd23f', gloveTrim: '#1b1b2e',
    shoulders: 0.95, height: 1.04, belly: 0.05, neck: 0.9, headScale: 1.3, acc: ['goggles'],
  },
  lines: { intro: 'Contact !', win: 'Court-circuité.' },
};

/** Mirela « Reflet » Saphir — guards where you aimed last and throws your own punch back. Lesson: vary. */
export const MIRELA = {
  id: 'mirela', name: 'Mirela Saphir', nickname: 'Reflet', origin: 'Port-Corail', circuit: 'argent', record: '22 V – 3 D',
  quote: 'Tout ce que tu fais, je le fais mieux.',
  bio: 'Elle étudie ses adversaires comme un miroir : elle protège ce que tu vises et te renvoie ton propre coup.',
  weaknessText: 'Elle garde la zone que tu as frappée le plus souvent et imite ton dernier coup. Alterne visage et corps : tu sauras aussi quel coup elle va te renvoyer.',
  health: 100, weakness: { head: 1.0, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['eclat'], zone: 'body', label: 'MIROIR BRISÉ' },
  gag: { id: 'mirror', kind: 'opp', frames: 100, text: 'ELLE SE RECOIFFE !' },
  guard: { mode: 'adaptive', first: 'high' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.75, coverFrames: 20, stunFrames: 75, riposte: 'echo' },
  getup: { counts: [4, 6, 8], restore: [0.7, 0.45, 0.25] },
  moves: {
    echoHaut: { id: 'echoHaut', label: 'Écho haut', hand: 'R', anim: 'jab', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'glass' },
    echoBas: { id: 'echoBas', label: 'Écho bas', hand: 'L', anim: 'body', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'glass' },
    eclat: { id: 'eclat', label: 'Éclat', hand: 'L', anim: 'hook', telegraph: 28, active: 4, recovery: 46, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'glass' },
    echo: { id: 'echo', label: 'Riposte', hand: 'L', anim: 'jab', telegraph: 10, active: 3, recovery: 18, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'glass' },
  },
  phases: [
    { name: 'Tain', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 40 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 24 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'eclat' }] },
      { w: 2, steps: [{ wait: 30 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 16 }, { move: 'eclat' }] },
    ] },
    { name: 'Brisure', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 10 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 10 }, { move: 'eclat' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'eclat', at: 14 }, { wait: 8 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }] },
      { w: 1, steps: [{ wait: 26 }, { taunt: 55, say: 'Regarde-toi…' }] },
    ] },
  ],
  look: {
    skin: '#8d5a3b', skinShade: '#64391f', hair: '#1a1530', hairStyle: 'long', brows: 'arched', eyes: '#1a1530',
    shorts: '#2bc4c4', trim: '#e9f7ff', gloves: '#5fd0f0', gloveTrim: '#ffffff', top: '#2bc4c4',
    shoulders: 0.9, height: 1.04, belly: 0, neck: 0.85, headScale: 1.25, acc: ['earrings'],
  },
  lines: { intro: 'Montre-moi qui tu es.', win: 'Joli reflet.' },
};

/** Idriss « Toro » Bakkali — a charge that goes through the guard; only a last-moment dodge works. */
export const TORO = {
  id: 'toro', name: 'Idriss Bakkali', nickname: 'Toro', origin: 'Plateau d’Ouarzir', circuit: 'argent', record: '19 V – 1 D',
  quote: 'Je ne contourne rien. Je traverse.',
  bio: 'Ancien porteur de pierres des carrières d’Ouarzir. Il charge tête baissée et ne s’arrête que contre les cordes.',
  weaknessText: 'Sa Charge traverse la garde : esquive au DERNIER moment, sinon il corrige sa course. Ratée, elle l’envoie dans les cordes, sans défense. Sa garde est toujours haute : le corps est ouvert.',
  health: 130, weakness: { head: 1.0, body: 0.85 },
  weakSpot: { on: 'crash', zone: 'body', label: 'DANS LES CORDES' },
  gag: { id: 'red', kind: 'opp', frames: 110, text: 'UN FOULARD ROUGE DANS LE PUBLIC !' },
  guard: { mode: 'high' },
  react: { hitstun: 12, maxCombo: 4, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 24, stunFrames: 90, riposte: 'coup' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    charge: { id: 'charge', label: 'Charge', hand: 'R', anim: 'charge', telegraph: 46, active: 5, recovery: 20, recoveryOnHit: 18,
      damage: 24, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, dodgeWindow: 7, whiffOpen: 110, whiffSay: 'DANS LES CORDES !', cue: 'red', sound: 'stomp' },
    corne: { id: 'corne', label: 'Coup de corne', hand: 'L', anim: 'uppercut', telegraph: 30, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'tock' },
    coup: { id: 'coup', label: 'Coup de tête… de gant', hand: 'R', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    sabot: { id: 'sabot', label: 'Sabot', hand: 'L', anim: 'body', telegraph: 22, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Arène', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 50 }, { move: 'coup' }, { wait: 20 }, { move: 'coup' }, { wait: 30 }, { move: 'charge' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'sabot' }, { wait: 20 }, { move: 'corne' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'charge' }] },
    ] },
    { name: 'Furie', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 6, patterns: [
      { w: 2, steps: [{ wait: 30 }, { move: 'charge' }, { wait: 20 }, { move: 'charge' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'charge', at: 26 }, { wait: 12 }, { move: 'charge' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'coup' }, { wait: 12 }, { move: 'corne' }] },
    ] },
  ],
  look: {
    skin: '#a8683f', skinShade: '#7a4527', hair: '#121212', hairStyle: 'buzz', brows: 'flat', eyes: '#1a0e08',
    shorts: '#7a1f1f', trim: '#e8b04a', gloves: '#7a1f1f', gloveTrim: '#e8b04a',
    shoulders: 1.25, height: 1.08, belly: 0.25, neck: 1.4, headScale: 1.15, acc: ['beard', 'scar'],
  },
  lines: { intro: 'Écarte-toi… ou pas.', win: 'Traversé.' },
};

/** Constance « La Parade » Ferrand — near-perfect guard, ripostes everything; attacks when you wait in guard. */
export const CONSTANCE = {
  id: 'constance', name: 'Constance Ferrand', nickname: 'La Parade', origin: 'Montroc', circuit: 'argent', record: '25 V – 0 D', champion: true,
  quote: 'Attaque. Je t’attends.',
  bio: 'Ancienne championne d’escrime, invaincue sur le circuit Argent. Elle ne frappe presque jamais la première : elle pare, puis elle punit.',
  weaknessText: 'Sa garde est presque parfaite et elle riposte à chaque coup bloqué. Reste en garde : elle s’impatiente et attaque. Esquive, puis punis. Quand elle salue, elle est ouverte.',
  health: 105, weakness: { head: 1.1, body: 1.1 },
  weakSpot: { on: 'counter', moves: ['estocade'], zone: 'head', label: 'TOUCHÉE' },
  gag: { id: 'bow', kind: 'opp', frames: 90, text: 'ELLE SALUE LE PUBLIC !' },
  guard: { mode: 'all' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.95, coverFrames: 18, stunFrames: 80, riposte: 'riposte' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    fleche: { id: 'fleche', label: 'Flèche', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 30, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'blade' },
    coupe: { id: 'coupe', label: 'Coupé', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 50, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'blade' },
    estocade: { id: 'estocade', label: 'Estocade', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 70, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.3, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'blade' },
    riposte: { id: 'riposte', label: 'Riposte', hand: 'R', anim: 'jab', telegraph: 8, active: 3, recovery: 16, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'blade' },
  },
  phases: [
    { name: 'En garde', speed: 1, jitter: 0, patterns: [
      { w: 4, steps: [{ wait: 30 }] },
      { w: 100, if: { playerGuarding: 45 }, steps: [{ wait: 6 }, { move: 'fleche' }, { wait: 20 }, { move: 'coupe' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'En garde.' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'fleche' }] },
    ] },
    { name: 'Touche', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 24 }] },
      { w: 100, if: { playerGuarding: 35 }, steps: [{ wait: 4 }, { move: 'fleche' }, { wait: 12 }, { move: 'coupe' }, { wait: 24 }, { move: 'estocade' }] },
      { w: 1, steps: [{ wait: 20 }, { feint: 'coupe', at: 14 }, { wait: 8 }, { move: 'fleche' }] },
      { w: 1, steps: [{ wait: 30 }, { move: 'estocade' }] },
      { w: 1, steps: [{ wait: 20 }, { taunt: 40, say: 'Touché ? Pas encore.' }] },
    ] },
  ],
  look: {
    skin: '#f0d0b8', skinShade: '#c4a088', hair: '#c9c9d2', hairStyle: 'bun', brows: 'arched', eyes: '#33445c',
    shorts: '#f4f4f4', trim: '#1d2a4a', gloves: '#1d2a4a', gloveTrim: '#f4f4f4', top: '#f4f4f4',
    shoulders: 0.92, height: 1.08, belly: 0, neck: 0.9, headScale: 1.25, acc: ['headband'],
  },
  lines: { intro: 'Saluez.', win: 'Touché.' },
};
