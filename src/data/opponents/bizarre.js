/**
 * Circuit Bizarre-Bizarre: the strangest fighters in the world. A bonus circuit that opens once the
 * Grande Aventure is cleared. Special fields: vanish, dark, parry, chain, drain, armored, whiffOpen
 * and heal taunts (see legendes.js, platine.js and sauvage.js).
 */

/** Prof Électron « Court-Circuit » — a mad scientist: power cuts, teleports, and a Eureka that leaves him open. */
export const ELECTRON = {
  id: 'electron', name: 'Prof Électron', nickname: 'Court-Circuit', origin: 'Laboratoire du Grenier', circuit: 'bizarre', record: '27 V – 9 D',
  quote: 'Selon mes calculs… tu vas recevoir 10 000 volts !',
  bio: 'Il a inventé le gant électrique, la chaussette téléporteuse et le grille-pain qui chante. Rien ne marche comme prévu, mais tout fait des étincelles.',
  weaknessText: 'Quand il crie « EURÊKA ! », il oublie de se protéger : cogne ! Pendant les coupures de courant, regarde les étincelles de ses gants.',
  health: 160, weakness: { head: 1.15, body: 1.0 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'EURÊKA RATÉ' },
  gag: { id: 'explosion', kind: 'opp', frames: 110, text: 'SA POTION EXPLOSE : CHEVEUX EN PÉTARD !' },
  guard: { mode: 'random', period: 36, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 80, riposte: 'etincelle' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    etincelle: { id: 'etincelle', label: 'Étincelle', hand: 'L', anim: 'jab', telegraph: 15, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'zap' },
    volts: { id: 'volts', label: '10 000 volts', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 40, cue: 'red', sound: 'zap' },
    teleport: { id: 'teleport', label: 'Téléportation', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, vanish: 0.65, duckPunish: 1.5, cue: 'red', sound: 'blink' },
    bobine: { id: 'bobine', label: 'Bobine Tesla', hand: 'R', anim: 'overhead', telegraph: 40, active: 5, recovery: 54, recoveryOnHit: 18,
      damage: 19, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'charge' },
  },
  phases: [
    { name: 'Expérience n°1', speed: 1.04, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'etincelle' }, { wait: 14 }, { move: 'volts' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'teleport' }] },
      { w: 2, steps: [{ wait: 34 }, { taunt: 62, say: 'EURÊKA !' }] },
      { w: 1, steps: [{ wait: 36 }, { move: 'bobine' }] },
    ] },
    { name: 'Court-circuit', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 7, patterns: [
      { w: 3, steps: [{ wait: 26 }, { dark: 360, say: 'Oups, les plombs !' }, { move: 'teleport' }, { wait: 12 }, { move: 'volts' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'bobine', at: 20 }, { wait: 8 }, { move: 'bobine' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 54, say: 'EURÊKAAA !' }, { move: 'etincelle' }] },
    ] },
  ],
  look: {
    skin: '#f0d0b8', skinShade: '#c0a08a', hair: '#f4f4f8', hairStyle: 'short', brows: 'arched', eyes: '#2a6a3a', moustache: true,
    shorts: '#f4f4f8', trim: '#39e639', gloves: '#39e6ff', gloveTrim: '#1a1a2a', boots: '#3a3a40',
    shoulders: 0.95, height: 1.02, neck: 0.95, headScale: 1.25, acc: ['goggles'],
  },
  lines: { intro: 'L’expérience commence !', knockdown: ['Erreur… de calcul…', 'Bzzt… pfiou…'], win: 'C’est scientifique : j’ai gagné !' },
};

/** DJ Wub « Boum-Boum » — fights on the beat, scratches his record, then drops the bass. */
export const WUB = {
  id: 'wub', name: 'DJ Wub', nickname: 'Boum-Boum', origin: 'Boîte de nuit Le Caisson', circuit: 'bizarre', record: '31 V – 6 D',
  quote: 'Mets le son plus fort ! BOUM ! BOUM !',
  bio: 'Il ne parle qu’en rythme et ne boxe qu’en musique. Quand il fait monter le son, prépare-toi : le « drop » arrive, et ça secoue tout le ring.',
  weaknessText: 'Quand il scratche son disque, il est grand ouvert : frappe ! Son Drop encaisse tes coups : esquive-le au dernier moment.',
  health: 165, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'DISQUE RAYÉ' },
  gag: { id: 'bass', kind: 'opp', frames: 110, text: 'LES BASSES FONT TREMBLER TOUT LE RING !' },
  guard: { mode: 'alternate', period: 32, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 18, stunFrames: 78, riposte: 'boum' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    boum: { id: 'boum', label: 'Boum', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 16, recoveryOnHit: 8,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, chain: 'tchak', cue: 'white', sound: 'tock' },
    tchak: { id: 'tchak', label: 'Tchak', hand: 'R', anim: 'body', telegraph: 16, active: 3, recovery: 30, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'tick' },
    basse: { id: 'basse', label: 'Grosse basse', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 38, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'stomp' },
    drop: { id: 'drop', label: 'LE DROP', hand: 'L', anim: 'overhead', telegraph: 48, active: 5, recovery: 60, recoveryOnHit: 20,
      damage: 24, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'stomp' },
  },
  phases: [
    { name: 'Échauffement', speed: 1.05, jitter: 2, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'boum' }, { wait: 30 }, { move: 'basse' }] },
      { w: 2, steps: [{ wait: 30 }, { taunt: 56, say: 'Wiki-wiki-wiki !' }] },
      { w: 2, steps: [{ wait: 30 }, { taunt: 30, say: 'Le son monte…' }, { move: 'drop' }] },
      { w: 1, steps: [{ wait: 30 }, { parry: 56, open: 40, say: 'Rewind !' }] },
    ] },
    { name: 'Le drop', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 2, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'boum' }, { wait: 22 }, { move: 'boum' }, { wait: 22 }, { move: 'drop' }] },
      { w: 2, steps: [{ wait: 22 }, { feint: 'drop', at: 26 }, { wait: 8 }, { move: 'basse' }] },
      { w: 2, steps: [{ wait: 22 }, { taunt: 48, say: 'Wiki-wiki !' }, { move: 'basse' }] },
    ] },
  ],
  look: {
    skin: '#6e4a34', skinShade: '#4a2e1e', hair: '#39e6ff', hairStyle: 'mohawk', brows: 'flat', eyes: '#1a1210',
    shorts: '#1a1a2a', trim: '#ff3af0', gloves: '#ff3af0', gloveTrim: '#39e6ff', boots: '#1a1a2a',
    shoulders: 1.05, height: 1.04, neck: 1.0, headScale: 1.2, acc: ['headphones'],
  },
  lines: { intro: 'Mesdames et messieurs… BOUM !', knockdown: ['Disque… rayé…', 'Fin… du set…'], win: 'Applaudissez le DJ !', parry: 'Rewind !' },
};

/** Reine Bzzz « Miel » — the queen bee: fast stings, a swarm, and a honey pot that heals her. */
export const BZZZ = {
  id: 'bzzz', name: 'Reine Bzzz', nickname: 'Miel', origin: 'Ruche Royale du Grand Pré', circuit: 'bizarre', record: '38 V – 3 D',
  quote: 'Bzzz… À genoux devant ta reine !',
  bio: 'La reine de la plus grande ruche du pays. Elle pique plus vite qu’on ne la voit, et quand elle se lèche les gants pleins de miel, elle repart de plus belle.',
  weaknessText: 'Ses piqûres arrivent par trois : esquive à gauche, à droite, puis baisse-toi. Quand elle mange son miel, frappe-la pour renverser le pot.',
  health: 170, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'heal', zone: 'any', label: 'POT RENVERSÉ' },
  gag: { id: 'swarm', kind: 'opp', frames: 120, text: 'SES ABEILLES POURSUIVENT L’ARBITRE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 18, stunFrames: 78, riposte: 'bzz' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    bzz: { id: 'bzz', label: 'Bzz', hand: 'L', anim: 'jab', telegraph: 12, active: 3, recovery: 18, recoveryOnHit: 9,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'whirr' },
    dard: { id: 'dard', label: 'Dard', hand: 'R', anim: 'hook', telegraph: 22, active: 3, recovery: 10, recoveryOnHit: 8,
      damage: 9, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.3, chain: 'dard2', cue: 'red', sound: 'blade' },
    dard2: { id: 'dard2', label: 'Dard (2)', hand: 'L', anim: 'hook', telegraph: 14, active: 3, recovery: 10, recoveryOnHit: 8,
      damage: 9, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'dard3', cue: 'red', sound: 'blade' },
    dard3: { id: 'dard3', label: 'Dard royal', hand: 'R', anim: 'uppercut', telegraph: 16, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 11, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, duckPunish: 1.5, cue: 'red', sound: 'blade' },
    essaim: { id: 'essaim', label: 'Essaim', hand: 'L', anim: 'charge', telegraph: 34, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'whirr' },
  },
  phases: [
    { name: 'Butinage', speed: 1.08, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'bzz' }, { wait: 12 }, { move: 'bzz' }, { wait: 14 }, { move: 'essaim' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'dard' }] },
      { w: 2, steps: [{ wait: 34 }, { taunt: 78, heal: 14, say: 'Mmmh, du miel…' }] },
    ] },
    { name: 'Ruche en colère', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.16, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 24 }, { move: 'essaim' }, { wait: 10 }, { move: 'dard' }] },
      { w: 2, steps: [{ wait: 24 }, { feint: 'dard', at: 14 }, { wait: 8 }, { move: 'dard' }] },
      { w: 2, steps: [{ wait: 26 }, { taunt: 66, heal: 16, say: 'Encore un peu de miel…' }] },
    ] },
  ],
  look: {
    skin: '#e8b890', skinShade: '#b88864', hair: '#1a1210', hairStyle: 'long', brows: 'arched', eyes: '#3a2a10', lips: '#c8503a',
    top: '#ffd23a', shorts: '#1a1210', trim: '#ffd23a', gloves: '#ffd23a', gloveTrim: '#1a1210', boots: '#1a1210',
    shoulders: 0.95, height: 1.02, neck: 0.95, headScale: 1.2, acc: ['antennae', 'crown'],
  },
  lines: { intro: 'Bzzz ! Place à la reine !', knockdown: ['Mes ailes…', 'Bzz… bzz…'], win: 'Vive la reine ! Bzzz !' },
};

/** Gros Nounours « Câlin » — a giant teddy bear: his hug is terrible, but it often grabs thin air. */
export const NOUNOURS = {
  id: 'nounours', name: 'Gros Nounours', nickname: 'Câlin', origin: 'Coffre à jouets', circuit: 'bizarre', record: '44 V – 2 D', boss: true,
  quote: 'Viens faire un gros câlin… UN TRÈS GROS CÂLIN !',
  bio: 'Un ours en peluche géant, tout doux et tout gentil… jusqu’à ce que la cloche sonne. Ses câlins écrasent, et sa bourre ne le protège de rien.',
  weaknessText: 'Son Gros câlin rate souvent : il reste les bras ouverts, cogne ! Pendant sa Colère d’ours, il encaisse tout : esquive.',
  health: 200, weakness: { head: 1.1, body: 0.9 },
  weakSpot: { on: 'crash', zone: 'any', label: 'CÂLIN DANS LE VIDE' },
  gag: { id: 'stuffing', kind: 'opp', frames: 110, text: 'IL PERD SA BOURRE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 15, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.65, coverFrames: 24, stunFrames: 86, riposte: 'patoune' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    patoune: { id: 'patoune', label: 'Patoune', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tock' },
    calin: { id: 'calin', label: 'Gros câlin', hand: 'R', anim: 'charge', telegraph: 40, active: 5, recovery: 40, recoveryOnHit: 18,
      damage: 21, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 80, whiffSay: 'Hé ! Reviens faire un câlin !', cue: 'red', sound: 'stomp' },
    colere: { id: 'colere', label: 'Colère d’ours', hand: 'L', anim: 'overhead', telegraph: 42, active: 5, recovery: 56, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'stomp' },
    miel: { id: 'miel', label: 'Patte de miel', hand: 'R', anim: 'hook', telegraph: 28, active: 4, recovery: 36, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'tock' },
    berceuse: { id: 'berceuse', label: 'Berceuse', hand: 'L', anim: 'uppercut', telegraph: 34, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'gong' },
  },
  phases: [
    { name: 'Tout doux', speed: 0.98, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 38 }, { move: 'patoune' }, { wait: 16 }, { move: 'miel' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'calin' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'colere' }] },
      { w: 1, steps: [{ wait: 34 }, { taunt: 50, say: 'Un câlin ? Non ? Dommage…' }] },
    ] },
    { name: 'Plus du tout doux', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.08, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'miel' }, { wait: 10 }, { move: 'calin' }] },
      { w: 2, steps: [{ wait: 28 }, { move: 'berceuse' }, { wait: 14 }, { move: 'colere' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'calin', at: 22 }, { wait: 8 }, { move: 'calin' }] },
    ] },
    { name: 'Ours en furie', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.16, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 22 }, { move: 'colere' }, { wait: 10 }, { move: 'calin' }] },
      { w: 2, steps: [{ wait: 22 }, { move: 'patoune' }, { wait: 8 }, { move: 'patoune' }, { wait: 8 }, { move: 'berceuse' }] },
    ] },
  ],
  look: {
    skin: '#c08a52', skinShade: '#8a5e34', hair: '#c08a52', hairStyle: 'bald', brows: 'flat', eyes: '#1a1210',
    shorts: '#ff9ad0', trim: '#f7f3ea', gloves: '#c08a52', gloveTrim: '#f2d0a8', boots: '#c08a52',
    shoulders: 1.35, height: 1.16, belly: 0.9, neck: 1.2, headScale: 1.35, acc: ['bearears', 'stitches'],
  },
  lines: { intro: 'Câliiin !', knockdown: ['Ma bourre…', 'Je veux… mon coffre à jouets…'], win: 'Gros câlin de la victoire !' },
};
