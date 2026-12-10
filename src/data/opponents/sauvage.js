/**
 * Circuit Sauvage: four brawlers from the back-alley rings, where there are no rules. They kick
 * (anim 'kick' at the body, 'highkick' at the face: the leg comes at the camera). Same move fields
 * as metronome.js; for a kick, `hand` is the leg (his L or R).
 */

/** Kiki « Kangourou » Rebond — hops everywhere, kicks with both feet. Lesson: watch the hop. */
export const KIKI = {
  id: 'kiki', name: 'Kiki Rebond', nickname: 'Kangourou', origin: 'Plaines de Sautemouton', circuit: 'sauvage', record: '21 V – 7 D',
  quote: 'Boing ! Boing ! Tu me suis ?',
  bio: 'Elle a grandi au milieu d’un troupeau de kangourous et elle n’a jamais appris à marcher. Elle saute, et elle tape avec les pieds.',
  weaknessText: 'Ses pieds arrivent après un petit saut : esquive sur le côté. Quand elle fait le kangourou en se tapant le ventre, elle est grande ouverte.',
  health: 100, weakness: { head: 1.1, body: 1.15 },
  weakSpot: { on: 'taunt', zone: 'any', label: 'POCHE OUVERTE' },
  gag: { id: 'pouch', kind: 'opp', frames: 110, text: 'SA POCHE EST PLEINE DE BONBONS !' },
  guard: { mode: 'alternate', period: 46, first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.5, coverFrames: 20, stunFrames: 80, riposte: 'pichenette' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    pichenette: { id: 'pichenette', label: 'Pichenette', hand: 'L', anim: 'jab', telegraph: 16, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    ruade: { id: 'ruade', label: 'Ruade', hand: 'R', anim: 'kick', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 14, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.4, cue: 'red', sound: 'stomp' },
    boing: { id: 'boing', label: 'Super Boing', hand: 'L', anim: 'highkick', telegraph: 36, active: 4, recovery: 56, recoveryOnHit: 18,
      damage: 17, avoid: ['dodgeL', 'duck'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'heel' },
    ventre: { id: 'ventre', label: 'Coup de ventre', hand: 'R', anim: 'body', telegraph: 22, active: 3, recovery: 26, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Petits bonds', speed: 1, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 40 }, { move: 'pichenette' }, { wait: 20 }, { move: 'ruade' }] },
      { w: 2, steps: [{ wait: 44 }, { move: 'ventre' }, { wait: 18 }, { move: 'pichenette' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 60, say: 'Boing ! Boing !' }] },
      { w: 1, steps: [{ wait: 40 }, { move: 'boing' }] },
    ] },
    { name: 'Grands bonds', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 30 }, { move: 'ruade' }, { wait: 16 }, { move: 'boing' }] },
      { w: 2, steps: [{ wait: 30 }, { feint: 'ruade', at: 16 }, { wait: 10 }, { move: 'ruade' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'pichenette' }, { wait: 10 }, { move: 'pichenette' }, { taunt: 50, say: 'Attrape-moi !' }] },
    ] },
  ],
  look: {
    skin: '#e6b48c', skinShade: '#b8865f', hair: '#c4672e', hairStyle: 'ponytail', brows: 'arched', eyes: '#3a2414',
    shorts: '#d98a3a', trim: '#fff1d6', gloves: '#7a4a2a', gloveTrim: '#f3d3a6', top: '#d98a3a', boots: '#7a4a2a',
    shoulders: 0.95, height: 0.98, neck: 0.95, headScale: 1.25, acc: ['ears', 'freckles'],
  },
  lines: { intro: 'Boing ! C’est parti !', knockdown: ['Ouille, mes ressorts…', 'Plus de boing…'], win: 'Trop lent, le marcheur !' },
};

/** Zaza « Roller » Vrille — skates round the ring, a dash and a skate kick. Lesson: wait for the brake. */
export const ZAZA = {
  id: 'zaza', name: 'Zaza Vrille', nickname: 'Roller', origin: 'Piste de Glissefort', circuit: 'sauvage', record: '25 V – 6 D',
  quote: 'Tu freines, tu perds !',
  bio: 'Reine du roller-derby de Glissefort. Elle n’a jamais retiré ses patins, même pour dormir.',
  weaknessText: 'Après sa Glissade, elle doit freiner : c’est le moment de frapper. Son Coup de patin arrive au visage : baisse-toi.',
  health: 110, weakness: { head: 1.0, body: 1.2 },
  weakSpot: { on: 'crash', zone: 'any', label: 'FREINAGE RATÉ' },
  gag: { id: 'roller', kind: 'opp', frames: 100, text: 'ELLE PERD UN ROLLER !' },
  guard: { mode: 'random', period: 34, first: 'high', second: 'low' },
  react: { hitstun: 12, maxCombo: 2, stunBonusHits: 2, counterOnBlock: 0.65, coverFrames: 18, stunFrames: 75, riposte: 'virage' },
  getup: { counts: [4, 6, 8], restore: [0.65, 0.45, 0.25] },
  moves: {
    virage: { id: 'virage', label: 'Virage', hand: 'L', anim: 'hook', telegraph: 20, active: 3, recovery: 22, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'duck'], blockable: true, counterWindow: 0.4, cue: 'white', sound: 'tick' },
    glissade: { id: 'glissade', label: 'Glissade', hand: 'R', anim: 'charge', telegraph: 38, active: 5, recovery: 40, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeL', 'dodgeR'], blockable: false, duckPunish: 1.5, whiffOpen: 70, whiffSay: 'Mes freins !', cue: 'red', sound: 'whirr' },
    patin: { id: 'patin', label: 'Coup de patin', hand: 'R', anim: 'highkick', telegraph: 30, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 15, avoid: ['duck', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, cue: 'red', sound: 'heel' },
    roue: { id: 'roue', label: 'Roue libre', hand: 'L', anim: 'kick', telegraph: 24, active: 3, recovery: 30, recoveryOnHit: 12,
      damage: 10, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'stomp' },
  },
  phases: [
    { name: 'Échauffement', speed: 1.05, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 36 }, { move: 'virage' }, { wait: 16 }, { move: 'roue' }] },
      { w: 2, steps: [{ wait: 40 }, { move: 'glissade' }] },
      { w: 2, steps: [{ wait: 34 }, { move: 'patin' }] },
      { w: 1, steps: [{ wait: 30 }, { taunt: 50, say: 'Regarde ma vrille !' }] },
    ] },
    { name: 'Derby', when: { healthBelow: 0.55, knockdownsAtLeast: 1 }, speed: 1.15, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'roue' }, { wait: 10 }, { move: 'patin' }] },
      { w: 2, steps: [{ wait: 26 }, { feint: 'glissade', at: 18 }, { wait: 10 }, { move: 'glissade' }] },
      { w: 2, steps: [{ wait: 24 }, { move: 'virage' }, { wait: 8 }, { move: 'virage' }, { wait: 12 }, { move: 'patin' }] },
    ] },
  ],
  look: {
    skin: '#9c6644', skinShade: '#6e4128', hair: '#ff4f9a', hairStyle: 'afro', brows: 'arched', eyes: '#24140c',
    shorts: '#3a2a6a', trim: '#ff4f9a', gloves: '#ffd23a', gloveTrim: '#3a2a6a', top: '#3a2a6a', boots: '#f4f1e8',
    shoulders: 1.0, height: 1.02, neck: 1.0, headScale: 1.25, acc: ['helmet', 'earrings'],
  },
  lines: { intro: 'Attache ta ceinture !', knockdown: ['Sortie de piste…', 'Crevaison…'], win: 'Je t’ai doublé, champion !' },
};

/** Gaspard « Grosses Bottes » Galoche — a mountain in huge boots. Lesson: the slow kick is a trap. */
export const GASPARD = {
  id: 'gaspard', name: 'Gaspard Galoche', nickname: 'Grosses Bottes', origin: 'Forêt de Bûcheronne', circuit: 'sauvage', record: '30 V – 9 D',
  quote: 'Mes bottes ont écrasé plus de boxeurs que mes poings.',
  bio: 'Bûcheron le jour, bagarreur la nuit. Il chausse du 52 et il s’en sert.',
  weaknessText: 'Son Coup de botte est lent : baisse-toi et cogne pendant qu’il tient sur un pied. Quand il écrase, il s’ouvre : contre au corps !',
  health: 140, weakness: { head: 1.3, body: 0.8 },
  weakSpot: { on: 'counter', moves: ['ecrase'], zone: 'body', label: 'SUR UN PIED' },
  gag: { id: 'sock', kind: 'opp', frames: 110, text: 'UNE ODEUR DE CHAUSSETTE !' },
  guard: { mode: 'alternate', period: 60, first: 'high', second: 'low' },
  react: { hitstun: 16, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.4, coverFrames: 26, stunFrames: 90, riposte: 'paluche' },
  getup: { counts: [5, 7, 9], restore: [0.6, 0.4, 0.25] },
  moves: {
    paluche: { id: 'paluche', label: 'Paluche', hand: 'L', anim: 'jab', telegraph: 18, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    botte: { id: 'botte', label: 'Coup de botte', hand: 'R', anim: 'highkick', telegraph: 44, active: 5, recovery: 62, recoveryOnHit: 22,
      damage: 22, avoid: ['duck', 'dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, cue: 'red', sound: 'stomp' },
    ecrase: { id: 'ecrase', label: 'Écrase-orteils', hand: 'L', anim: 'kick', telegraph: 30, active: 4, recovery: 44, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.45, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'stomp' },
    hache: { id: 'hache', label: 'La hache', hand: 'R', anim: 'overhead', telegraph: 40, active: 5, recovery: 58, recoveryOnHit: 20,
      damage: 20, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'fermata' },
  },
  phases: [
    { name: 'Le pas lourd', speed: 0.92, jitter: 4, patterns: [
      { w: 3, steps: [{ wait: 50 }, { move: 'paluche' }, { wait: 26 }, { move: 'botte' }] },
      { w: 2, steps: [{ wait: 46 }, { move: 'ecrase' }] },
      { w: 2, steps: [{ wait: 44 }, { move: 'hache' }] },
      { w: 1, steps: [{ wait: 40 }, { taunt: 70, say: 'Tu sens mes chaussettes ?' }] },
    ] },
    { name: 'Le bûcheron', when: { healthBelow: 0.5, knockdownsAtLeast: 1 }, speed: 1.05, jitter: 6, patterns: [
      { w: 3, steps: [{ wait: 36 }, { move: 'ecrase' }, { wait: 16 }, { move: 'botte' }] },
      { w: 2, steps: [{ wait: 34 }, { feint: 'botte', at: 22 }, { wait: 10 }, { move: 'hache' }] },
      { w: 2, steps: [{ wait: 30 }, { move: 'paluche' }, { wait: 10 }, { move: 'paluche' }, { wait: 16 }, { move: 'ecrase' }] },
    ] },
  ],
  look: {
    skin: '#e0a882', skinShade: '#b07a58', hair: '#7a3a1a', hairStyle: 'short', brows: 'flat', eyes: '#2a1a10',
    shorts: '#2f5a2a', trim: '#e04a3a', gloves: '#e04a3a', gloveTrim: '#2a2a2a', boots: '#5a3a1e',
    shoulders: 1.3, height: 1.1, belly: 0.5, neck: 1.3, headScale: 1.2, acc: ['beard', 'bandana'],
  },
  lines: { intro: 'TIMBEEER !', knockdown: ['L’arbre tombe…', 'Mes bottes… trop lourdes…'], win: 'Écrasé comme une pomme de pin.' },
};

/** Rex « Dino » Rugissant — the boss of the alley, in a dinosaur costume. Lesson: break his roar. */
export const REX = {
  id: 'rex', name: 'Rex Rugissant', nickname: 'Dino', origin: 'Vallée Préhistorique (un parc d’attractions)', circuit: 'sauvage', record: '40 V – 4 D',
  quote: 'GRAAAOU ! Je suis le roi de la bagarre !',
  bio: 'Il a gagné un costume de dinosaure à une kermesse en 1998 et ne l’a plus jamais quitté. Sa queue cogne aussi fort que ses poings.',
  weaknessText: 'Quand il rugit, il reprend des forces : frappe-le au visage pour lui couper le sifflet. Sa Queue balaie au corps : esquive, ne te baisse pas.',
  health: 160, weakness: { head: 1.15, body: 0.9 },
  weakSpot: { on: 'heal', zone: 'head', label: 'RUGISSEMENT COUPÉ' },
  gag: { id: 'egg', kind: 'opp', frames: 120, text: 'UN ŒUF DE DINO ÉCLOT !' },
  guard: { mode: 'adaptive', first: 'high', second: 'low' },
  react: { hitstun: 13, maxCombo: 3, stunBonusHits: 2, counterOnBlock: 0.7, coverFrames: 20, stunFrames: 80, riposte: 'griffe' },
  getup: { counts: [5, 7, 9], restore: [0.7, 0.5, 0.3] },
  moves: {
    griffe: { id: 'griffe', label: 'Griffette', hand: 'L', anim: 'jab', telegraph: 14, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 8, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.35, cue: 'white', sound: 'tick' },
    queue: { id: 'queue', label: 'Coup de queue', hand: 'R', anim: 'kick', telegraph: 32, active: 4, recovery: 46, recoveryOnHit: 16,
      damage: 16, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, stunOnCounter: true, duckPunish: 1.5, cue: 'red', sound: 'stomp' },
    meteorite: { id: 'meteorite', label: 'Météorite', hand: 'L', anim: 'highkick', telegraph: 38, active: 4, recovery: 60, recoveryOnHit: 20,
      damage: 20, avoid: ['duck', 'dodgeR'], blockable: false, counterWindow: 0.35, stunOnCounter: true, cue: 'red', sound: 'heel' },
    croc: { id: 'croc', label: 'Grand croc', hand: 'R', anim: 'uppercut', telegraph: 36, active: 4, recovery: 54, recoveryOnHit: 18,
      damage: 18, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0.4, duckPunish: 1.5, cue: 'red', sound: 'gong' },
    patte: { id: 'patte', label: 'Petite patte', hand: 'L', anim: 'body', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, cue: 'white', sound: 'tick' },
  },
  phases: [
    { name: 'Jurassique', speed: 1.05, jitter: 5, patterns: [
      { w: 3, steps: [{ wait: 34 }, { move: 'griffe' }, { wait: 14 }, { move: 'queue' }] },
      { w: 2, steps: [{ wait: 36 }, { move: 'patte' }, { wait: 16 }, { move: 'meteorite' }] },
      { w: 2, steps: [{ wait: 36 }, { taunt: 90, heal: 14, say: 'GRAAAOU !' }] },
      { w: 1, steps: [{ wait: 34 }, { move: 'croc' }] },
    ] },
    { name: 'Crétacé', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 7, patterns: [
      { w: 3, steps: [{ wait: 26 }, { move: 'queue' }, { wait: 10 }, { move: 'meteorite' }] },
      { w: 2, steps: [{ wait: 28 }, { feint: 'croc', at: 20 }, { wait: 8 }, { move: 'croc' }] },
      { w: 2, steps: [{ wait: 28 }, { taunt: 80, heal: 16, say: 'GRAAAAAOU !!' }] },
      { w: 1, steps: [{ wait: 24 }, { move: 'griffe' }, { wait: 8 }, { move: 'griffe' }, { wait: 8 }, { move: 'queue' }] },
    ] },
    { name: 'Extinction', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.2, jitter: 8, patterns: [
      { w: 3, steps: [{ wait: 20 }, { move: 'meteorite' }, { wait: 10 }, { move: 'queue' }, { wait: 10 }, { move: 'croc' }] },
      { w: 2, steps: [{ wait: 22 }, { taunt: 70, heal: 18, say: 'Je… suis… éternel !' }] },
    ] },
  ],
  look: {
    skin: '#d9a57e', skinShade: '#a87652', hair: '#3a2a1a', hairStyle: 'buzz', brows: 'flat', eyes: '#1e140c',
    shorts: '#3d9a3a', trim: '#ffd23a', gloves: '#3d9a3a', gloveTrim: '#ffd23a', boots: '#2f7a2c',
    shoulders: 1.2, height: 1.08, belly: 0.4, neck: 1.2, headScale: 1.25, acc: ['dinohood'],
  },
  lines: { intro: 'GRAAAOU !', knockdown: ['Météorite… en vue…', 'Retour… à l’œuf…'], win: 'Le roi, c’est Rex !' },
};
