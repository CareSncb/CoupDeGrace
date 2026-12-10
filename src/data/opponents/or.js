/**
 * Gold circuit. Field meanings: see metronome.js, bronze.js and argent.js.
 * Extra fields used here:
 * - def.stoic: no facial tell, a wind-up shown at 40 %; with cue 'none' only the sound announces attacks.
 * - move.chill: on hit, the player's punches recover slower for N frames.
 * - move.chain: when the move ends, this other move starts at once (the boomerang comes back).
 * - move.airborne: during the wind-up the boxer is in the air, out of reach; the dive is avoided by ducking.
 * - step.predict {L, R} + say {L, R}: throws the move that catches the side the player dodged to most.
 */

/** Kazimir « Banquise » Gel — shows nothing; only his frosty breath gives his attacks away. Lesson: listen. */
export const KAZIMIR = {
  id: 'kazimir', name: 'Kazimir Gel', nickname: 'Banquise', origin: 'Toundra Blanche', circuit: 'or', record: '27 V – 2 D',
  quote: '…',
  bio: 'Il a grandi sur la glace, où celui qui montre ce qu’il pense ne passe pas l’hiver. Personne ne l’a jamais vu sourire, ni froncer les sourcils.',
  weaknessText: 'Aucun signal visuel : écoute son souffle glacé avant chaque attaque. Un coup gelé ralentit tes poings. Après sa Stalactite, il reste figé longtemps.',
  stoic: true,
  health: 115, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['stalactite'], zone: 'body', label: 'DÉGEL' },
  gag: { id: 'sneeze', kind: 'opp', frames: 90, text: 'ATCHOUM GLACÉ !' },
  guard: { mode: 'alternate', period: 90, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 22, stunFrames: 80, riposte: 'givre' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    givre: { id: 'givre', label: 'Givre', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'none', sound: 'breath' },
    blizzard: { id: 'blizzard', label: 'Blizzard', hand: 'R', anim: 'hook', telegraph: 28, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, chill: 150, cue: 'none', sound: 'breath' },
    congere: { id: 'congere', label: 'Congère', hand: 'L', anim: 'body', telegraph: 22, active: 3, recovery: 28, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'none', sound: 'breath' },
    stalactite: { id: 'stalactite', label: 'Stalactite', hand: 'R', anim: 'uppercut', telegraph: 36, active: 4, recovery: 80, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.3, stunOnCounter: true, duckPunish: 1.5, chill: 200, cue: 'none', sound: 'breath' },
  },
  phases: [
    { name: 'Calme plat', speed: 1, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'givre' }, { wait: 24 }, { move: 'blizzard' }] },
      { w: 2, steps: [{ wait: 44 }, { move: 'congere' }, { wait: 18 }, { move: 'stalactite' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'givre' }, { wait: 12 }, { move: 'givre' }, { wait: 30 }, { move: 'congere' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 60, say: 'Hhhhh…' }] },
    ] },
    { name: 'Tempête blanche', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 12, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'blizzard' }, { wait: 16 }, { move: 'blizzard' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'stalactite', at: 18 }, { wait: 8 }, { move: 'stalactite' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'givre' }, { wait: 8 }, { move: 'congere' }, { wait: 14 }, { move: 'blizzard' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 50, say: 'Hhhhh…' }] },
    ] },
  ],
  look: {
    skin: '#f4e4dc', skinShade: '#c9b2a8', hair: '#e8f4ff', hairStyle: 'buzz', brows: 'flat', eyes: '#8fd8ff',
    shorts: '#eaf6ff', trim: '#4aa8d8', gloves: '#9fdcff', gloveTrim: '#ffffff',
    shoulders: 1.1, height: 1.1, belly: 0.1, neck: 1.2, headScale: 1.2, acc: ['beard'],
  },
  lines: { intro: '…', win: '…' },
};

/** Lulu « Boomerang » Wattle — her hooks come back from the other side. Lesson: dodge twice. */
export const LULU = {
  id: 'lulu', name: 'Lulu Wattle', nickname: 'Boomerang', origin: 'Outback Rouge', circuit: 'or', record: '23 V – 4 D',
  quote: 'Tout ce qui part revient, mon chou !',
  bio: 'Championne de lancer de boomerang avant de monter sur le ring. Elle frappe large, et ses crochets reviennent toujours par l’autre côté.',
  weaknessText: 'Son Boomerang revient de l’autre côté juste après : esquive une fois, puis de l’autre côté. Si tu évites l’aller ET le retour, elle reste ouverte longtemps.',
  health: 105, weakness: { head: 1.1, body: 1.1 },
  weakSpot: { on: 'counter', moves: ['lancer'], zone: 'head', label: 'PRISE AU VOL' },
  gag: { id: 'boomerang', kind: 'opp', frames: 110, text: 'SON BOOMERANG LUI REVIENT DESSUS !' },
  guard: { mode: 'alternate', period: 50, first: 'low', second: 'high' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.6, coverFrames: 20, stunFrames: 80, riposte: 'pichenette' },
  getup: { counts: [4, 6, 8], restore: [0.7, 0.45, 0.25] },
  moves: {
    pichenette: { id: 'pichenette', label: 'Pichenette', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    boomerang: { id: 'boomerang', label: 'Boomerang', hand: 'L', anim: 'hook', telegraph: 26, active: 4, recovery: 20, recoveryOnHit: 14,
      damage: 12, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, chain: 'retour', cue: 'red', sound: 'whirr' },
    retour: { id: 'retour', label: 'Retour', hand: 'R', anim: 'hook', telegraph: 24, active: 4, recovery: 80, recoveryOnHit: 16,
      damage: 12, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, cue: 'red', sound: 'whirr' },
    lancer: { id: 'lancer', label: 'Double lancer', hand: 'R', anim: 'hook', telegraph: 24, active: 4, recovery: 20, recoveryOnHit: 14,
      damage: 11, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, chain: 'retourVite', cue: 'red', sound: 'whirr' },
    retourVite: { id: 'retourVite', label: 'Retour', hand: 'L', anim: 'hook', telegraph: 24, active: 4, recovery: 20, recoveryOnHit: 16,
      damage: 11, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0, chain: 'retourFinal', cue: 'red', sound: 'whirr' },
    retourFinal: { id: 'retourFinal', label: 'Re-retour', hand: 'R', anim: 'hook', telegraph: 24, active: 4, recovery: 100, recoveryOnHit: 16,
      damage: 11, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, cue: 'red', sound: 'whirr' },
    kangourou: { id: 'kangourou', label: 'Kangourou', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Aller', speed: 1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'boomerang' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'pichenette' }, { wait: 14 }, { move: 'kangourou' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'pichenette' }, { wait: 20 }, { move: 'boomerang' }] },
      { w: 1, steps: [{ wait: 28 }, { taunt: 55, say: 'Salut, mon chou !' }] },
    ] },
    { name: 'Retour', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.1, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'lancer' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'boomerang', at: 14 }, { wait: 8 }, { move: 'boomerang' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'kangourou' }, { wait: 10 }, { move: 'boomerang' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 45, say: 'Il revient toujours !' }] },
    ] },
  ],
  look: {
    skin: '#f2c9a8', skinShade: '#c99a78', hair: '#d9542b', hairStyle: 'afro', brows: 'arched', eyes: '#3d6a3a',
    shorts: '#e0862b', trim: '#3a1f12', gloves: '#e0862b', gloveTrim: '#3a1f12', top: '#e0862b',
    shoulders: 0.92, height: 1.0, belly: 0, neck: 0.85, headScale: 1.28, acc: ['freckles'],
  },
  lines: { intro: 'On va s’amuser !', win: 'Revenu à l’envoyeur !' },
};

/** Hilaire « Le Notaire » Cachet — notes your dodging habit, then announces and punishes it. Lesson: vary. */
export const NOTAIRE = {
  id: 'notaire', name: 'Hilaire Cachet', nickname: 'Le Notaire', origin: 'Grand-Duché de Paraphe', circuit: 'or', record: '30 V – 3 D',
  quote: 'Tout est consigné. Tout.',
  bio: 'Notaire le jour, boxeur le soir. Il tient un registre de chacun de tes gestes et frappe exactement là où tu as l’habitude d’aller.',
  weaknessText: 'Il note de quel côté tu esquives et y envoie son crochet, en l’annonçant. Lis son article : esquive de l’autre côté, ou baisse-toi. Son Tampon le laisse ouvert.',
  health: 110, weakness: { head: 1.0, body: 1.2 },
  weakSpot: { on: 'counter', moves: ['tampon'], zone: 'head', label: 'VICE DE FORME' },
  gag: { id: 'paper', kind: 'pause', frames: 160, text: 'IL FAIT SIGNER UN FORMULAIRE À L’ARBITRE !' },
  guard: { mode: 'alternate', period: 60, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.8, coverFrames: 20, stunFrames: 80, riposte: 'signature' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    signature: { id: 'signature', label: 'Signature', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    articleG: { id: 'articleG', label: 'Article (gauche)', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, cue: 'red', sound: 'stamp' },
    articleD: { id: 'articleD', label: 'Article (droite)', hand: 'L', anim: 'hook', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 14,
      damage: 15, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, cue: 'red', sound: 'stamp' },
    tampon: { id: 'tampon', label: 'Tampon', hand: 'R', anim: 'overhead', telegraph: 38, active: 4, recovery: 70, recoveryOnHit: 20,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'stamp' },
    alinea: { id: 'alinea', label: 'Alinéa', hand: 'R', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Lecture', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 40 }, { predict: { L: 'articleG', R: 'articleD' }, say: { L: 'Article 1 : tu esquives à gauche.', R: 'Article 2 : tu esquives à droite.' } }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'signature' }, { wait: 16 }, { move: 'alinea' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'tampon' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 60, say: 'Veuillez parapher ici.' }] },
    ] },
    { name: 'Jurisprudence', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 28 }, { predict: { L: 'articleG', R: 'articleD' }, say: { L: 'Alinéa 3 : à gauche, encore.', R: 'Alinéa 4 : à droite, encore.' } }, { wait: 14 }, { move: 'signature' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'signature' }, { wait: 10 }, { predict: { L: 'articleG', R: 'articleD' } }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'tampon', at: 20 }, { wait: 8 }, { move: 'tampon' }] },
      { w: 1, steps: [{ wait: 24 }, { taunt: 50, say: 'Lu et approuvé.' }] },
    ] },
  ],
  look: {
    skin: '#ecd0b8', skinShade: '#bf9f88', hair: '#8b8b95', hairStyle: 'bald', brows: 'flat', eyes: '#2a2a33', moustache: true,
    shorts: '#1f1f2a', trim: '#b89b4a', gloves: '#3a2a1f', gloveTrim: '#b89b4a',
    shoulders: 0.9, height: 1.1, belly: 0.15, neck: 0.85, headScale: 1.3, acc: ['monocle', 'bowtie'],
  },
  lines: { intro: 'Séance ouverte.', win: 'Affaire classée.' },
};

/** Amaru « Cóndor » Quispe — leaps and dives from above; only ducking avoids the dive. Champion. */
export const AMARU = {
  id: 'amaru', name: 'Amaru Quispe', nickname: 'Cóndor', origin: 'Altiplano', circuit: 'or', record: '31 V – 1 D', champion: true,
  quote: 'Regarde en l’air. Trop tard.',
  bio: 'Il a appris à boxer à quatre mille mètres d’altitude, là où l’air manque. Champion du circuit Or, il bondit plus haut que les cordes.',
  weaknessText: 'Quand il s’envole, il est hors de portée : ne frappe pas, BAISSE-TOI. Son Piqué ne s’esquive pas sur les côtés. À l’atterrissage, il est ouvert longtemps.',
  health: 120, weakness: { head: 1.0, body: 1.1 },
  weakSpot: { on: 'counter', moves: ['ala'], zone: 'body', label: 'AILE BRISÉE' },
  gag: { id: 'pigeon', kind: 'opp', frames: 110, text: 'UN PIGEON LE PREND POUR UN NID !' },
  guard: { mode: 'alternate', period: 45, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.65, coverFrames: 20, stunFrames: 85, riposte: 'garra' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    garra: { id: 'garra', label: 'Garra', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.3, cue: 'white', sound: 'tick' },
    ala: { id: 'ala', label: 'Ala', hand: 'R', anim: 'hook', telegraph: 26, active: 4, recovery: 42, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'tock' },
    rafaga: { id: 'rafaga', label: 'Ráfaga', hand: 'L', anim: 'body', telegraph: 20, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
    picado: { id: 'picado', label: 'Piqué', hand: 'R', anim: 'dive', telegraph: 52, active: 5, recovery: 95, recoveryOnHit: 24,
      damage: 24, avoid: ['duck'], blockable: false, airborne: true, cue: 'red', sound: 'wind' },
  },
  phases: [
    { name: 'Vol plané', speed: 1, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'garra' }, { wait: 18 }, { move: 'ala' }] },
      { w: 3, steps: [{ wait: 40 }, { move: 'picado' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'rafaga' }, { wait: 14 }, { move: 'garra' }, { wait: 20 }, { move: 'ala' }] },
      { w: 1, steps: [{ wait: 26 }, { taunt: 55, say: 'Le vent des Andes…' }] },
    ] },
    { name: 'Haute altitude', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'picado' }, { wait: 10 }, { move: 'ala' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'picado', at: 26 }, { wait: 6 }, { move: 'ala' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'garra' }, { wait: 8 }, { move: 'garra' }, { wait: 14 }, { move: 'picado' }] },
    ] },
    { name: 'Cime', when: { healthBelow: 0.25, knockdownsAtLeast: 2 }, speed: 1.2, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 24 }, { move: 'picado' }, { wait: 12 }, { move: 'picado' }] },
      { w: 2, steps: [{ wait: 24 }, { feint: 'picado', at: 26 }, { wait: 6 }, { move: 'rafaga' }, { wait: 8 }, { move: 'ala' }] },
      { w: 1, steps: [{ wait: 20 }, { taunt: 45, say: '¡Más alto!' }] },
    ] },
  ],
  look: {
    skin: '#b07a52', skinShade: '#80522f', hair: '#14110f', hairStyle: 'long', brows: 'flat', eyes: '#1d120a',
    shorts: '#1f6b5a', trim: '#e8c14a', gloves: '#e8c14a', gloveTrim: '#1f6b5a',
    shoulders: 1.05, height: 1.06, belly: 0, neck: 1.0, headScale: 1.22, acc: ['headband', 'feather'],
  },
  lines: { intro: 'Lève les yeux.', win: 'Le ciel est à moi.' },
};
