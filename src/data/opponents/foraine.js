/**
 * Circuit Fête Foraine: the fairground fighters. A bonus circuit, open from the start in free fight.
 * Same move fields as metronome.js; the special ones used here: vanish (argent/legendes),
 * mirror and parry steps (opponent-ai.js), whiffOpen (sauvage.js), armored (legendes.js).
 */

/** Clown Pouet « Nez Rouge » — honks his nose to show off. Lesson: hit him while he honks. */
export const POUET = {
  id: 'pouet', name: 'Clown Pouet', nickname: 'Nez Rouge', origin: 'Chapiteau Zigzag', circuit: 'foraine', record: '18 V – 12 D',
  quote: 'Pouet pouet ! Tu veux voir un tour ?',
  bio: 'Il a été renvoyé du cirque parce qu’il faisait trop rire les lions. Ses chaussures font du 60, et son nez couine à chaque coup.',
  weaknessText: 'Quand il klaxonne son nez, il ne se protège plus : cogne ! Sa Grosse godasse arrive au corps : esquive sur le côté.',
  health: 110, weakness: { head: 1.15, body: 1.1 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'NEZ QUI COUINE' },
  gag: { id: 'squirt', kind: 'opp', frames: 110, text: 'SA FLEUR ARROSE L’ARBITRE !' },
  guard: { mode: 'alternate', period: 50, first: 'high', second: 'low' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.45, coverFrames: 22, stunFrames: 85, riposte: 'pif' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    pif: { id: 'pif', label: 'Pif', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    paf: { id: 'paf', label: 'Paf', hand: 'R', anim: 'hook', telegraph: 22, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'honk' },
    godasse: { id: 'godasse', label: 'Grosse godasse', hand: 'R', anim: 'kick', telegraph: 34, active: 4, recovery: 48, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'honk' },
    ressort: { id: 'ressort', label: 'Gant à ressort', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 52, recoveryOnHit: 18,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'boing' },
  },
  phases: [
    { name: 'Le numéro', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 42 }, { move: 'pif' }, { wait: 18 }, { move: 'paf' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'godasse' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 64, say: 'Pouet ! Pouet !' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'ressort' }] },
    ] },
    { name: 'Le grand final', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'paf' }, { wait: 12 }, { move: 'godasse' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'ressort', at: 18 }, { wait: 8 }, { move: 'ressort' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 54, say: 'POUEEET !' }, { move: 'pif' }] },
    ] },
  ],
  look: {
    skin: '#f2d3bd', skinShade: '#c9a48a', hair: '#39d353', hairStyle: 'clown', brows: 'arched', eyes: '#1a3a8a',
    shorts: '#ffd23a', trim: '#e0262f', gloves: '#e0262f', gloveTrim: '#ffd23a', boots: '#e0262f',
    shoulders: 1.0, height: 1.0, belly: 0.35, neck: 1.0, headScale: 1.25, acc: ['clownnose', 'bowtie'],
  },
  lines: { intro: 'Mesdames, messieurs, les enfants !', knockdown: ['Pouet…', 'Mon nez… il couine plus…'], win: 'Et c’est le clown qui gagne !' },
};

/** Le Grand Abracadabra « Magicien » — vanishes in a puff of smoke. Lesson: wait for him to reappear. */
export const ABRACA = {
  id: 'abraca', name: 'Le Grand Abracadabra', nickname: 'Magicien', origin: 'Roulotte des Mystères', circuit: 'foraine', record: '24 V – 8 D',
  quote: 'Et pouf ! Plus de boxeur.',
  bio: 'Il a appris la magie dans un livre trouvé au fond d’une boîte de céréales. Son tour préféré : couper son adversaire en deux. Ça n’a jamais marché.',
  weaknessText: 'Quand il disparaît, attends : il réapparaît juste avant de frapper. Si son tour de la Scie rate, il reste planté là, ouvert.',
  health: 120, weakness: { head: 1.1, body: 1.1 },
  weakSpot: { on: 'crash', zone: 'any', label: 'TOUR RATÉ' },
  gag: { id: 'rabbit', kind: 'opp', frames: 120, text: 'UN LAPIN SORT DE SON CHAPEAU !' },
  guard: { mode: 'random', period: 40, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.55, coverFrames: 20, stunFrames: 80, riposte: 'baguette' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    baguette: { id: 'baguette', label: 'Coup de baguette', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    pouf: { id: 'pouf', label: 'Pouf !', hand: 'R', anim: 'hook', telegraph: 34, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, vanish: 0.55, counterWindow: 0.35, cue: 'red', sound: 'pouf' },
    reapparition: { id: 'reapparition', label: 'Réapparition', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, vanish: 0.55, counterWindow: 0.35, duckPunish: 1.5, cue: 'red', sound: 'pouf' },
    scie: { id: 'scie', label: 'Le tour de la Scie', hand: 'R', anim: 'charge', telegraph: 40, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 72, whiffSay: 'Euh… ça marchait hier !', cue: 'red', sound: 'whirr' },
  },
  phases: [
    { name: 'Premier tour', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 38 }, { move: 'baguette' }, { wait: 18 }, { move: 'pouf' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'scie' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'reapparition' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'Abracadabra !' }] },
    ] },
    { name: 'Grande illusion', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'pouf' }, { wait: 10 }, { move: 'reapparition' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'scie', at: 18 }, { wait: 10 }, { move: 'scie' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'baguette' }, { wait: 8 }, { move: 'baguette' }, { wait: 10 }, { move: 'pouf' }] },
    ] },
  ],
  look: {
    skin: '#e8c0a0', skinShade: '#b88e70', hair: '#1a1420', hairStyle: 'slick', brows: 'arched', eyes: '#2a1a3a', moustache: true,
    shorts: '#2a1a4a', trim: '#e3b23c', gloves: '#f4f1e8', gloveTrim: '#2a1a4a', boots: '#1a1420',
    shoulders: 0.95, height: 1.05, neck: 1.0, headScale: 1.2, acc: ['tophat'],
  },
  lines: { intro: 'Regardez bien… rien dans les gants !', knockdown: ['Le lapin… a mangé mon tour…', 'Pouf…'], win: 'Ta-daaa !' },
};

/** Mime Silence « Chut » — never says a word, copies your punches, hides behind invisible walls. */
export const MIME = {
  id: 'mime', name: 'Mime Silence', nickname: 'Chut', origin: 'Place du Carrousel', circuit: 'foraine', record: '27 V – 5 D',
  quote: '…',
  bio: 'Il n’a jamais prononcé un seul mot. Il te renvoie tes propres coups, se cache derrière des murs que personne ne voit et te tire avec une corde invisible.',
  weaknessText: 'Ne frappe pas dans son mur invisible : attends qu’il le lâche. Quand il tire sa Corde, contre-le au corps.',
  health: 125, weakness: { head: 1.05, body: 1.15 },
  weakSpot: { on: 'counter', moves: ['corde'], zone: 'body', label: 'CORDE LÂCHÉE' },
  gag: { id: 'box', kind: 'opp', frames: 120, text: 'IL EST COINCÉ DANS UNE BOÎTE INVISIBLE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 18, stunFrames: 78, riposte: 'echoHaut' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    echoHaut: { id: 'echoHaut', label: 'Copie (haut)', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'hush' },
    echoBas: { id: 'echoBas', label: 'Copie (bas)', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'hush' },
    corde: { id: 'corde', label: 'La corde invisible', hand: 'R', anim: 'charge', telegraph: 34, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'hush' },
    vitre: { id: 'vitre', label: 'Vitre invisible', hand: 'L', anim: 'overhead', telegraph: 36, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 16, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'glass' },
  },
  phases: [
    { name: 'Le reflet', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 36 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 20 }, { move: 'corde' }] },
      { w: 2, steps: [{ wait: 34 }, { parry: 64, open: 46, say: '(un mur invisible)' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'vitre' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 46, say: '(fait semblant de pleurer)' }] },
    ] },
    { name: 'Le grand silence', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 10 }, { mirror: { high: 'echoHaut', low: 'echoBas' } }, { wait: 12 }, { move: 'corde' }] },
      { w: 2, steps: [{ wait: 26 }, { parry: 56, open: 38 }, { move: 'vitre' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'corde', at: 16 }, { wait: 8 }, { move: 'corde' }] },
    ] },
  ],
  look: {
    skin: '#f7f3ef', skinShade: '#cfc8c4', hair: '#1a1a1a', hairStyle: 'buzz', brows: 'arched', eyes: '#1a1a1a',
    shorts: '#1a1a1a', trim: '#f4f1e8', gloves: '#f4f1e8', gloveTrim: '#1a1a1a', boots: '#1a1a1a',
    shoulders: 0.95, height: 1.02, neck: 0.95, headScale: 1.2, acc: ['mimepaint', 'beret'],
  },
  lines: { intro: '(salue en silence)', knockdown: ['(mime une chute)', '(pleure sans un bruit)'], win: '(applaudit sans un bruit)', parry: '(un mur !)' },
};

/** El Taco « Extra Piquant » — a food-truck cook in a taco costume. Lesson: the Coup de grâce beats his spicy charge. */
export const TACO = {
  id: 'taco', name: 'El Taco', nickname: 'Extra Piquant', origin: 'Camion-Cantine de la Fête', circuit: 'foraine', record: '33 V – 6 D', boss: true,
  quote: 'Un taco, ça se mange chaud. Et toi, je te mange tout cru !',
  bio: 'Il tient le meilleur camion à tacos de la fête foraine. Le soir, il enfile son costume de taco et cogne. Sa sauce secrète lui donne une force… brûlante.',
  weaknessText: 'Quand il devient tout rouge avec son Piment fort, rien ne l’arrête… sauf ton Coup de grâce, qui le renverse. Esquive sa Salsa par la gauche.',
  health: 155, weakness: { head: 1.1, body: 0.95 },
  weakSpot: { on: 'armor', zone: 'any', label: 'TROP PIQUANT !' },
  gag: { id: 'sauce', kind: 'opp', frames: 110, text: 'LA SAUCE PIQUANTE GICLE PARTOUT !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.65, coverFrames: 22, stunFrames: 82, riposte: 'guacamole' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    guacamole: { id: 'guacamole', label: 'Guacamole', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    salsa: { id: 'salsa', label: 'Salsa', hand: 'R', anim: 'hook', telegraph: 28, active: 3, recovery: 36, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'tock' },
    piment: { id: 'piment', label: 'Piment fort', hand: 'R', anim: 'charge', telegraph: 42, active: 5, recovery: 52, recoveryOnHit: 18,
      damage: 21, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'charge' },
    tortilla: { id: 'tortilla', label: 'Tortilla roulée', hand: 'L', anim: 'body', telegraph: 22, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
    nacho: { id: 'nacho', label: 'Super Nacho', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 54, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'gong' },
  },
  phases: [
    { name: 'Doux', speed: 1.02, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'guacamole' }, { wait: 14 }, { move: 'salsa' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'tortilla' }, { wait: 16 }, { move: 'nacho' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'piment' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 60, say: '¡Olé, la sauce !' }] },
    ] },
    { name: 'Piquant', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'salsa' }, { wait: 10 }, { move: 'piment' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'nacho', at: 20 }, { wait: 8 }, { move: 'nacho' }] },
      { w: 2, steps: [{ wait: 24 }, { move: 'guacamole' }, { wait: 8 }, { move: 'guacamole' }, { wait: 10 }, { move: 'salsa' }] },
    ] },
    { name: 'Extra piquant', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.18, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'piment' }, { wait: 10 }, { move: 'piment' }] },
      { w: 2, steps: [{ wait: 22 }, { move: 'tortilla' }, { wait: 8 }, { move: 'salsa' }, { wait: 8 }, { move: 'nacho' }] },
    ] },
  ],
  look: {
    skin: '#c98a5e', skinShade: '#9a6440', hair: '#2a1a10', hairStyle: 'buzz', brows: 'flat', eyes: '#2a1a10', moustache: true,
    shorts: '#3d9a3a', trim: '#e0262f', gloves: '#ffd23a', gloveTrim: '#e0262f', boots: '#7a4a2a',
    shoulders: 1.15, height: 1.0, belly: 0.6, neck: 1.15, headScale: 1.2, acc: ['tacohood'],
  },
  lines: { intro: '¡Hola! Qui veut goûter ma sauce ?', knockdown: ['Trop… épicé…', 'Il me faut… un verre d’eau…'], win: 'Servi bien chaud !' },
};
