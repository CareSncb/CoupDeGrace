/**
 * Circuit Grande Aventure: explorers from the sea, the snow and space. A bonus circuit that opens
 * once À la Maison is cleared. Special fields: whiffOpen, armored, dark steps, chain and taunts
 * (see legendes.js, platine.js and sauvage.js).
 */

/** Capitaine Moussaillon « Mal de Mer » — a sea captain who is always seasick. Lesson: his boarding slips. */
export const CAPITAINE = {
  id: 'capitaine', name: 'Capitaine Moussaillon', nickname: 'Mal de Mer', origin: 'Le Rafiot Joyeux', circuit: 'aventure', record: '26 V – 10 D',
  quote: 'Hissez les voiles ! Euh… je crois que je vais être malade.',
  bio: 'Il a fait sept fois le tour du monde et il a eu le mal de mer les sept fois. Son perroquet répète tout ce qu’il dit, surtout les bêtises.',
  weaknessText: 'Il tangue : ses coups arrivent en retard, attends-les. Quand son Abordage glisse, il reste les bras en l’air : cogne !',
  health: 150, weakness: { head: 1.15, body: 1.0 },
  weakSpot: { on: 'crash', zone: 'any', label: 'ABORDAGE RATÉ' },
  gag: { id: 'parrot', kind: 'opp', frames: 120, text: 'SON PERROQUET RÉPÈTE TOUT !' },
  guard: { mode: 'alternate', period: 48, first: 'high', second: 'low' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 22, stunFrames: 84, riposte: 'roulis' },
  getup: { counts: [5, 7, 9], restore: [0.65, 0.45, 0.25] },
  moves: {
    roulis: { id: 'roulis', label: 'Roulis', hand: 'L', anim: 'jab', telegraph: 22, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'wind' },
    tangage: { id: 'tangage', label: 'Tangage', hand: 'R', anim: 'hook', telegraph: 30, active: 3, recovery: 34, recoveryOnHit: 14,
      damage: 13, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.45, stunOnCounter: true, cue: 'red', sound: 'wind' },
    abordage: { id: 'abordage', label: 'À l’abordage !', hand: 'R', anim: 'charge', telegraph: 40, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 74, whiffSay: 'Le pont est tout mouillé !', cue: 'red', sound: 'charge' },
    ancre: { id: 'ancre', label: 'Coup d’ancre', hand: 'L', anim: 'overhead', telegraph: 40, active: 4, recovery: 54, recoveryOnHit: 18,
      damage: 19, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'clank' },
  },
  phases: [
    { name: 'Mer calme', speed: 0.96, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'roulis' }, { wait: 18 }, { move: 'tangage' }] },
      { w: 2, steps: [{ wait: 42 }, { move: 'abordage' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'ancre' }] },
      { w: 1, steps: [{ wait: 34 }, { taunt: 54, say: 'Bleuargh… ça tangue…' }] },
    ] },
    { name: 'Tempête', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.08, jitter: 9, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'tangage' }, { wait: 12 }, { move: 'abordage' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'ancre', at: 20 }, { wait: 8 }, { move: 'ancre' }] },
      { w: 2, steps: [{ wait: 26 }, { move: 'roulis' }, { wait: 8 }, { move: 'roulis' }, { wait: 10 }, { move: 'tangage' }] },
    ] },
  ],
  look: {
    skin: '#e4b08a', skinShade: '#b4805e', hair: '#e8e0d0', hairStyle: 'short', brows: 'flat', eyes: '#2a4a8a', moustache: true,
    shorts: '#1a2a5a', trim: '#f2c14e', gloves: '#1a2a5a', gloveTrim: '#f2c14e', boots: '#3a2a1a',
    shoulders: 1.1, height: 1.0, belly: 0.5, neck: 1.1, headScale: 1.2, acc: ['bicorne', 'beard', 'parrot'],
  },
  lines: { intro: 'Moussaillon, en garde !', knockdown: ['Un homme à la mer…', 'Terre… en vue…'], win: 'Victoire, matelots ! Bleuargh.' },
};

/** Scaphandre « Bulle » — a deep-sea diver: heavy armoured blows in the dark of the abyss. */
export const SCAPHANDRE = {
  id: 'scaphandre', name: 'Scaphandre', nickname: 'Bulle', origin: 'Fosse des Abysses', circuit: 'aventure', record: '33 V – 5 D',
  quote: 'Blub. Blub blub. (Ça veut dire : tu vas couler.)',
  bio: 'Il a passé vingt ans au fond de l’océan et il a oublié comment on enlève son casque. Là-dessous, tout est lent, lourd… et très sombre.',
  weaknessText: 'Ses grands coups encaissent tout : un Coup de grâce les fait éclater. Dans le noir des abysses, suis ses bulles.',
  health: 170, weakness: { head: 0.95, body: 1.1 },
  weakSpot: { on: 'armor', zone: 'any', label: 'CASQUE FÊLÉ' },
  gag: { id: 'octopus', kind: 'opp', frames: 120, text: 'UNE PIEUVRE S’ACCROCHE À SON CASQUE !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 15, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.55, coverFrames: 24, stunFrames: 86, riposte: 'bulle' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    bulle: { id: 'bulle', label: 'Bulle', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tock' },
    pression: { id: 'pression', label: 'Haute pression', hand: 'R', anim: 'body', telegraph: 26, active: 4, recovery: 34, recoveryOnHit: 14,
      damage: 12, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.45, cue: 'white', sound: 'tock' },
    plomb: { id: 'plomb', label: 'Semelle de plomb', hand: 'R', anim: 'overhead', telegraph: 46, active: 5, recovery: 58, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'clank' },
    harpon: { id: 'harpon', label: 'Harpon', hand: 'L', anim: 'uppercut', telegraph: 36, active: 4, recovery: 52, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'gong' },
  },
  phases: [
    { name: 'Plongée', speed: 0.9, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 46 }, { move: 'bulle' }, { wait: 20 }, { move: 'pression' }] },
      { w: 2, steps: [{ wait: 48 }, { move: 'plomb' }] },
      { w: 2, steps: [{ wait: 44 }, { move: 'harpon' }] },
      { w: 1, steps: [{ wait: 36 }, { dark: 320, say: 'Blub… (on descend)' }] },
    ] },
    { name: 'Abysses', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.0, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { dark: 420 }, { move: 'pression' }, { wait: 14 }, { move: 'plomb' }] },
      { w: 2, steps: [{ wait: 32 }, { feint: 'harpon', at: 20 }, { wait: 10 }, { move: 'harpon' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'bulle' }, { wait: 8 }, { move: 'bulle' }, { wait: 12 }, { move: 'plomb' }] },
    ] },
  ],
  look: {
    skin: '#d8a888', skinShade: '#a8785e', hair: '#3a2a1a', hairStyle: 'bald', brows: 'flat', eyes: '#2a3a4a',
    top: '#c88a3a', lashes: false, shorts: '#2a4a5a', trim: '#e3b23c', gloves: '#c88a3a', gloveTrim: '#2a4a5a', boots: '#3a3a40',
    shoulders: 1.3, height: 1.08, belly: 0.4, neck: 1.3, headScale: 1.2, acc: ['divinghelm'],
  },
  lines: { intro: 'Blub !', knockdown: ['Blub… blub…', 'Remontée… d’urgence…'], win: 'Bloub bloub ! (victoire)' },
};

/** Yéti Frisquet « Bonhomme des Neiges » — huge and furry, but he sneezes all the time. */
export const YETI = {
  id: 'yeti', name: 'Yéti Frisquet', nickname: 'Bonhomme des Neiges', origin: 'Sommet du Mont Glagla', circuit: 'aventure', record: '29 V – 6 D',
  quote: 'Grrr… ATCHOUM ! Pardon. GRRR !',
  bio: 'Le yéti le plus enrhumé des montagnes. Il cogne comme une avalanche, mais chaque fois qu’il éternue, il oublie de se protéger.',
  weaknessText: 'Quand il éternue, il ferme les yeux : frappe ! Son Avalanche encaisse tes coups : esquive-la sur le côté.',
  health: 175, weakness: { head: 1.1, body: 0.9 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'ATCHOUM !' },
  gag: { id: 'avalanche', kind: 'opp', frames: 120, text: 'UNE AVALANCHE TOMBE SUR LE RING !' },
  guard: { mode: 'alternate', period: 52, first: 'high', second: 'low' },
  react: { hitstun: 15, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 24, stunFrames: 88, riposte: 'patte' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    patte: { id: 'patte', label: 'Grosse patte', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'stomp' },
    blizzard: { id: 'blizzard', label: 'Blizzard', hand: 'R', anim: 'hook', telegraph: 30, active: 4, recovery: 38, recoveryOnHit: 14,
      damage: 14, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'wind' },
    avalanche: { id: 'avalanche', label: 'Avalanche', hand: 'R', anim: 'overhead', telegraph: 42, active: 5, recovery: 56, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, armored: true, duckPunish: 1.5, cue: 'steel', sound: 'stomp' },
    calin: { id: 'calin', label: 'Câlin glacé', hand: 'L', anim: 'body', telegraph: 26, active: 4, recovery: 34, recoveryOnHit: 14,
      damage: 12, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'wind' },
  },
  phases: [
    { name: 'Neige fraîche', speed: 0.95, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'patte' }, { wait: 18 }, { move: 'blizzard' }] },
      { w: 2, steps: [{ wait: 42 }, { move: 'avalanche' }] },
      { w: 2, steps: [{ wait: 38 }, { taunt: 66, say: 'Ah… ah… ATCHOUM !' }] },
      { w: 1, steps: [{ wait: 36 }, { move: 'calin' }, { wait: 14 }, { move: 'patte' }] },
    ] },
    { name: 'Tempête de neige', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.08, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 28 }, { move: 'blizzard' }, { wait: 10 }, { move: 'avalanche' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'avalanche', at: 22 }, { wait: 8 }, { move: 'blizzard' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 56, say: 'ATCHOUUUM !' }, { move: 'patte' }] },
    ] },
  ],
  look: {
    skin: '#9ac8e8', skinShade: '#6a98b8', hair: '#f4f8ff', hairStyle: 'bald', brows: 'flat', eyes: '#1a2a4a',
    top: '#f4f8ff', lashes: false, shorts: '#3a6ac8', trim: '#f4f8ff', gloves: '#f4f8ff', gloveTrim: '#3a6ac8', boots: '#f4f8ff',
    shoulders: 1.35, height: 1.14, belly: 0.5, neck: 1.3, headScale: 1.25, acc: ['furhood'],
  },
  lines: { intro: 'GRRRAOU ! … atchoum.', knockdown: ['Je fonds…', 'J’ai froid aux pieds…'], win: 'Glagla ! Victoire !' },
};

/** Cosmo « Apesanteur » — an astronaut: floats in, fires her rocket combo, lands badly. */
export const COSMO = {
  id: 'cosmo', name: 'Cosmo', nickname: 'Apesanteur', origin: 'Station Orbitale Étoile-3', circuit: 'aventure', record: '35 V – 4 D', boss: true,
  quote: 'Trois, deux, un… DÉCOLLAGE !',
  bio: 'Première boxeuse de l’espace. Sans pesanteur, elle flotte, tourne et tape sous tous les angles. Revenue sur Terre, elle a encore un peu de mal à atterrir.',
  weaknessText: 'Sa Fusée part en trois étages : esquive à gauche, à droite, puis baisse-toi. Quand son Propulseur s’allume, contre-la au visage.',
  health: 180, weakness: { head: 1.1, body: 1.0 },
  weakSpot: { on: 'counter', moves: ['propulseur'], zone: 'head', label: 'MOTEUR COUPÉ' },
  gag: { id: 'alien', kind: 'opp', frames: 120, text: 'UN PETIT EXTRATERRESTRE FAIT COUCOU AU PUBLIC !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 20, stunFrames: 80, riposte: 'orbite' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    orbite: { id: 'orbite', label: 'Orbite', hand: 'L', anim: 'jab', telegraph: 15, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'zap' },
    fusee: { id: 'fusee', label: 'Fusée (1er étage)', hand: 'R', anim: 'hook', telegraph: 26, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 10, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.35, stunOnCounter: true, chain: 'fusee2', cue: 'red', sound: 'charge' },
    fusee2: { id: 'fusee2', label: 'Fusée (2e étage)', hand: 'L', anim: 'hook', telegraph: 16, active: 3, recovery: 12, recoveryOnHit: 8,
      damage: 10, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0, chain: 'fusee3', cue: 'red', sound: 'charge' },
    fusee3: { id: 'fusee3', label: 'Fusée (3e étage)', hand: 'R', anim: 'uppercut', telegraph: 18, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 12, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, duckPunish: 1.5, cue: 'red', sound: 'charge' },
    propulseur: { id: 'propulseur', label: 'Propulseur', hand: 'L', anim: 'charge', telegraph: 34, active: 4, recovery: 48, recoveryOnHit: 16,
      damage: 17, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'whirr' },
    comete: { id: 'comete', label: 'Comète', hand: 'R', anim: 'overhead', telegraph: 36, active: 4, recovery: 50, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, vanish: 0.5, duckPunish: 1.5, cue: 'red', sound: 'blink' },
  },
  phases: [
    { name: 'Compte à rebours', speed: 1.04, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'orbite' }, { wait: 14 }, { move: 'propulseur' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'fusee' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'comete' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'Houston, tout va bien !' }] },
    ] },
    { name: 'Orbite basse', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'propulseur' }, { wait: 10 }, { move: 'fusee' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'comete', at: 18 }, { wait: 8 }, { move: 'comete' }] },
      { w: 2, steps: [{ wait: 24 }, { move: 'orbite' }, { wait: 8 }, { move: 'orbite' }, { wait: 10 }, { move: 'propulseur' }] },
    ] },
    { name: 'Hyperespace', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.2, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 20 }, { move: 'fusee' }, { wait: 12 }, { move: 'comete' }] },
      { w: 2, steps: [{ wait: 22 }, { move: 'propulseur' }, { wait: 8 }, { move: 'propulseur' }] },
    ] },
  ],
  look: {
    skin: '#a86e4a', skinShade: '#7a4a2e', hair: '#1a1210', hairStyle: 'bun', brows: 'arched', eyes: '#2a1a10', lips: '#a8505a',
    top: '#f4f4f8', shorts: '#e8e8f0', trim: '#ff6a3a', gloves: '#f4f4f8', gloveTrim: '#3a6ac8', boots: '#f4f4f8',
    shoulders: 1.0, height: 1.04, neck: 1.0, headScale: 1.2, acc: ['spacehelm'],
  },
  lines: { intro: 'Trois, deux, un… DÉCOLLAGE !', knockdown: ['Perte… de signal…', 'Retour… sur Terre…'], win: 'Mission accomplie, Houston !' },
};
