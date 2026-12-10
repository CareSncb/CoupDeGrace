/**
 * Circuit Frisson: the haunted-house fighters (more silly than scary). A bonus circuit that opens
 * once the Fête Foraine is cleared. Special fields: vanish, dark steps, drain, chain, armored,
 * whiffOpen and heal taunts (see legendes.js, platine.js and sauvage.js).
 */

/** Boo « Le Fantôme » — turns off the lights and floats through you. Lesson: watch the glow. */
export const BOO = {
  id: 'boo', name: 'Boo', nickname: 'Le Fantôme', origin: 'Grenier du Manoir Grinçant', circuit: 'frisson', record: '22 V – 9 D',
  quote: 'Houuuuu… tu as peur ?',
  bio: 'Un fantôme très poli qui hante le grenier du manoir depuis trois cents ans. Il s’ennuyait tellement qu’il s’est mis à la boxe. Il traverse les murs, mais pas les gants.',
  weaknessText: 'Quand la salle est noire, regarde la lueur de son drap. Sa Traversée rate souvent : il reste coincé dans les cordes, frappe-le !',
  health: 120, weakness: { head: 1.15, body: 1.05 },
  weakSpot: { on: 'crash', zone: 'any', label: 'DRAP COINCÉ' },
  gag: { id: 'sheet', kind: 'opp', frames: 120, text: 'SON DRAP S’ENVOLE… IL N’Y A PERSONNE DESSOUS !' },
  guard: { mode: 'random', period: 40, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.55, coverFrames: 20, stunFrames: 80, riposte: 'hou' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    hou: { id: 'hou', label: 'Hou !', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'hush' },
    frisson: { id: 'frisson', label: 'Frisson glacé', hand: 'R', anim: 'hook', telegraph: 34, active: 4, recovery: 40, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, vanish: 0.6, counterWindow: 0.35, cue: 'red', sound: 'blink' },
    chaine: { id: 'chaine', label: 'Bruit de chaînes', hand: 'L', anim: 'overhead', telegraph: 34, active: 4, recovery: 48, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'clank' },
    traversee: { id: 'traversee', label: 'Traversée', hand: 'R', anim: 'charge', telegraph: 40, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 70, whiffSay: 'Hé ! Je suis coincé dans les cordes !', cue: 'red', sound: 'wind' },
  },
  phases: [
    { name: 'Grincements', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 38 }, { move: 'hou' }, { wait: 18 }, { move: 'chaine' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'traversee' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'frisson' }] },
      { w: 1, steps: [{ wait: 30 }, { dark: 300, say: 'Houuu… qui a éteint ?' }] },
    ] },
    { name: 'Minuit', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { dark: 420 }, { move: 'frisson' }, { wait: 12 }, { move: 'traversee' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'chaine', at: 16 }, { wait: 8 }, { move: 'chaine' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'hou' }, { wait: 8 }, { move: 'hou' }, { wait: 10 }, { move: 'frisson' }] },
    ] },
  ],
  look: {
    skin: '#e8f0ff', skinShade: '#a8b8d8', hair: '#e8f0ff', hairStyle: 'bald', brows: 'flat', eyes: '#1a1a3a',
    shorts: '#e8f0ff', trim: '#8a5cff', gloves: '#f4f8ff', gloveTrim: '#8a5cff', boots: '#c8d4ee',
    shoulders: 0.9, height: 1.04, neck: 0.9, headScale: 1.3, acc: ['ghostsheet'],
  },
  lines: { intro: 'Houuuu… bonsoir.', knockdown: ['Je… m’évapore…', 'Houuu… aïe…'], win: 'Houuu ! Je t’ai fait peur !' },
};

/** Bandelette « La Momie » — slow, wrapped tight, her bandage whips back like a boomerang. */
export const MOMIE = {
  id: 'momie', name: 'Bandelette', nickname: 'La Momie', origin: 'Pyramide de Carton (au sous-sol)', circuit: 'frisson', record: '30 V – 11 D',
  quote: 'Trois mille ans que j’attends un adversaire…',
  bio: 'Elle a dormi trois mille ans dans un sarcophage et elle s’est réveillée de très mauvaise humeur. Quand elle se rembobine, elle oublie de se protéger.',
  weaknessText: 'Sa Bandelette part et revient : esquive deux fois. Quand elle se rembobine, cogne ! Son Sarcophage encaisse tes coups : esquive-le.',
  health: 145, weakness: { head: 1.1, body: 0.9 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'BANDE DÉFAITE' },
  gag: { id: 'unravel', kind: 'opp', frames: 120, text: 'ELLE SE DÉROULE COMME UNE PELOTE !' },
  guard: { mode: 'alternate', period: 56, first: 'high', second: 'low' },
  react: { hitstun: 15, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.45, coverFrames: 24, stunFrames: 88, riposte: 'poussiere' },
  getup: { counts: [5, 7, 9], restore: [0.6, 0.4, 0.25] },
  moves: {
    poussiere: { id: 'poussiere', label: 'Poussière', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tock' },
    bandelette: { id: 'bandelette', label: 'Bandelette', hand: 'R', anim: 'hook', telegraph: 28, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 9, avoid: ['dodgeL', 'duck'], blockable: true, counterWindow: 0.3, chain: 'bandelette2', cue: 'white', sound: 'whirr' },
    bandelette2: { id: 'bandelette2', label: 'Retour de bande', hand: 'L', anim: 'hook', telegraph: 18, active: 3, recovery: 40, recoveryOnHit: 14,
      damage: 9, avoid: ['dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'whirr' },
    sarcophage: { id: 'sarcophage', label: 'Sarcophage', hand: 'R', anim: 'overhead', telegraph: 44, active: 5, recovery: 58, recoveryOnHit: 20,
      damage: 21, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    malediction: { id: 'malediction', label: 'Malédiction', hand: 'L', anim: 'body', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 12, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 50, cue: 'red', sound: 'hush' },
  },
  phases: [
    { name: 'Réveil', speed: 0.92, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 46 }, { move: 'poussiere' }, { wait: 22 }, { move: 'bandelette' }] },
      { w: 2, steps: [{ wait: 46 }, { move: 'sarcophage' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'malediction' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 70, say: 'Je me rembobine…' }] },
    ] },
    { name: 'Colère du pharaon', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.05, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 32 }, { move: 'bandelette' }, { wait: 12 }, { move: 'sarcophage' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'malediction', at: 18 }, { wait: 8 }, { move: 'malediction' }] },
      { w: 2, steps: [{ wait: 30 }, { taunt: 56, say: 'Ça se défait encore…' }, { move: 'bandelette' }] },
    ] },
  ],
  look: {
    skin: '#e0d2ae', skinShade: '#a89a76', hair: '#e0d2ae', hairStyle: 'bald', brows: 'flat', eyes: '#2a6ad8', lips: '#8a6a4a',
    top: '#ece2c6', shorts: '#c9a34a', trim: '#2a6ad8', gloves: '#c9a34a', gloveTrim: '#2a6ad8', boots: '#ece2c6',
    shoulders: 1.0, height: 1.06, neck: 1.0, headScale: 1.2, acc: ['bandages'],
  },
  lines: { intro: 'Qui a ouvert mon sarcophage ?!', knockdown: ['Je me… déroule…', 'Encore trois mille ans de sieste…'], win: 'Retourne dans ta pyramide !' },
};

/** Comte Dracoule « Croc » — bites your Coup de grâce gauge, drinks tomato juice to get better. */
export const DRACOULE = {
  id: 'dracoule', name: 'Comte Dracoule', nickname: 'Croc', origin: 'Château de Clairdelune', circuit: 'frisson', record: '35 V – 7 D',
  quote: 'Je ne bois que… du jus de tomate. Bien frais.',
  bio: 'Un vampire de très bonne famille, allergique à l’ail et au soleil. Il ne mord personne : il croque ta jauge de Coup de grâce, et il boit du jus de tomate pour se remettre.',
  weaknessText: 'Sa Morsure vide ta jauge : esquive-la à droite. Quand il boit son jus de tomate, frappe-le au visage pour lui faire tout renverser.',
  health: 150, weakness: { head: 1.15, body: 0.95 },
  weakSpot: { on: 'heal', zone: 'head', label: 'JUS RENVERSÉ' },
  gag: { id: 'garlic', kind: 'opp', frames: 110, text: 'QUELQU’UN A MANGÉ DE L’AIL !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.65, coverFrames: 20, stunFrames: 80, riposte: 'griffe' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    griffe: { id: 'griffe', label: 'Griffe', hand: 'L', anim: 'jab', telegraph: 15, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    cape: { id: 'cape', label: 'Coup de cape', hand: 'R', anim: 'hook', telegraph: 26, active: 3, recovery: 32, recoveryOnHit: 12,
      damage: 12, avoid: ['dodgeL', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'wind' },
    morsure: { id: 'morsure', label: 'Morsure', hand: 'L', anim: 'charge', telegraph: 32, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 13, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, drain: 100, cue: 'red', sound: 'hush' },
    chauvesouris: { id: 'chauvesouris', label: 'Nuée de chauves-souris', hand: 'R', anim: 'uppercut', telegraph: 36, active: 4, recovery: 52, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, vanish: 0.5, duckPunish: 1.5, cue: 'red', sound: 'blink' },
  },
  phases: [
    { name: 'Crépuscule', speed: 1.02, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'griffe' }, { wait: 14 }, { move: 'cape' }] },
      { w: 2, steps: [{ wait: 38 }, { move: 'morsure' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 80, heal: 14, say: 'Un petit jus de tomate…' }] },
      { w: 1, steps: [{ wait: 34 }, { move: 'chauvesouris' }] },
    ] },
    { name: 'Pleine lune', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'cape' }, { wait: 10 }, { move: 'morsure' }] },
      { w: 2, steps: [{ wait: 26 }, { dark: 300, say: 'Que la nuit tombe !' }, { move: 'chauvesouris' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 70, heal: 16, say: 'Glou… glou…' }] },
      { w: 1, steps: [{ wait: 24 }, { feint: 'morsure', at: 18 }, { wait: 8 }, { move: 'morsure' }] },
    ] },
  ],
  look: {
    skin: '#e4dce8', skinShade: '#a898b4', hair: '#1a1020', hairStyle: 'slick', brows: 'arched', eyes: '#b0122a',
    shorts: '#1a1020', trim: '#b0122a', gloves: '#b0122a', gloveTrim: '#1a1020', boots: '#1a1020',
    shoulders: 1.0, height: 1.1, neck: 1.0, headScale: 1.2, acc: ['fangs', 'collar'],
  },
  lines: { intro: 'Bienvenue… dans mon ring.', knockdown: ['Le soleil… se lève ?', 'Mon jus… de tomate…'], win: 'Délicieux combat.' },
};

/** Sire Rouillé « Le Chevalier » — a rusty knight: slow, armoured, stuck after every big swing. */
export const ROUILLE = {
  id: 'rouille', name: 'Sire Rouillé', nickname: 'Le Chevalier', origin: 'Salle des Armures', circuit: 'frisson', record: '41 V – 5 D', boss: true,
  quote: 'Halte-là ! *grince* Nul ne passe !',
  bio: 'Une armure qui monte la garde au manoir depuis le Moyen Âge. Personne ne sait s’il y a quelqu’un dedans. Elle grince à chaque pas et n’a pas vu une goutte d’huile depuis six cents ans.',
  weaknessText: 'Ses grands coups encaissent tes poings : esquive-les. Après son Estoc, il reste grippé : c’est le moment de cogner fort.',
  health: 180, weakness: { head: 1.0, body: 0.85 },
  weakSpot: { on: 'crash', zone: 'any', label: 'ARMURE GRIPPÉE' },
  gag: { id: 'squeak', kind: 'opp', frames: 110, text: 'IL GRINCE ! QUELQU’UN A DE L’HUILE ?' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 16, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 26, stunFrames: 86, riposte: 'gantelet' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    gantelet: { id: 'gantelet', label: 'Gantelet', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'clank' },
    bouclier: { id: 'bouclier', label: 'Coup de bouclier', hand: 'R', anim: 'body', telegraph: 26, active: 4, recovery: 34, recoveryOnHit: 14,
      damage: 12, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'clank' },
    masse: { id: 'masse', label: 'Masse d’armes', hand: 'R', anim: 'overhead', telegraph: 44, active: 5, recovery: 58, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    estoc: { id: 'estoc', label: 'Estoc', hand: 'L', anim: 'charge', telegraph: 42, active: 5, recovery: 44, recoveryOnHit: 18,
      damage: 19, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 80, whiffSay: '*CRIIIC* … Je suis grippé !', cue: 'red', sound: 'charge' },
    visiere: { id: 'visiere', label: 'Coup de visière', hand: 'L', anim: 'uppercut', telegraph: 34, active: 4, recovery: 52, recoveryOnHit: 18,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'gong' },
  },
  phases: [
    { name: 'La garde', speed: 0.9, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 48 }, { move: 'gantelet' }, { wait: 22 }, { move: 'bouclier' }] },
      { w: 2, steps: [{ wait: 46 }, { move: 'estoc' }] },
      { w: 2, steps: [{ wait: 46 }, { move: 'masse' }] },
      { w: 1, steps: [{ wait: 40 }, { taunt: 60, say: '*grince* Halte-là !' }] },
    ] },
    { name: 'La charge', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.0, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'bouclier' }, { wait: 12 }, { move: 'estoc' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'visiere' }, { wait: 16 }, { move: 'masse' }] },
      { w: 2, steps: [{ wait: 32 }, { feint: 'estoc', at: 22 }, { wait: 10 }, { move: 'estoc' }] },
    ] },
    { name: 'Le dernier rempart', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.08, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'masse' }, { wait: 12 }, { move: 'estoc' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'gantelet' }, { wait: 8 }, { move: 'gantelet' }, { wait: 10 }, { move: 'visiere' }] },
    ] },
  ],
  look: {
    skin: '#d8b090', skinShade: '#a8805e', hair: '#5a4a3a', hairStyle: 'bald', brows: 'flat', eyes: '#ffb02e', lashes: false,
    top: '#8a7a6a', shorts: '#6a5a4a', trim: '#c86a3a', gloves: '#8a8f99', gloveTrim: '#c86a3a', boots: '#6a6f7a',
    shoulders: 1.3, height: 1.12, neck: 1.25, headScale: 1.2, acc: ['knighthelm'],
  },
  lines: { intro: '*grince* En garde !', knockdown: ['*CLONG*', 'Mes… boulons…'], win: '*grince* Victoire… du royaume.' },
};
