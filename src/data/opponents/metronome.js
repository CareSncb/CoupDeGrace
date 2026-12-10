/**
 * Basile « Métronome » Ondrak — Bronze circuit, opponent 1 (prototype).
 *
 * Teaching goal: read a rhythm. He swaps his guard on every beat (40 frames), attacks on the beat,
 * and after his three-count he stands open. Later he syncopates (feints, delayed last beat).
 *
 * Move fields: telegraph / active / recovery in frames at speed 1; damage in player health points;
 * avoid: defenses that make it miss; blockable; counterWindow: share of the telegraph during which a
 * punch is a counter (0 = none); stunOnCounter; duckPunish: damage multiplier if the player ducks;
 * cue: 'white' (blockable) or 'red' (dodge it); anim: pose family; hand: his L or R (his right glove
 * is on the left of the screen).
 */
export const METRONOME = {
  id: 'metronome',
  name: 'Basile Ondrak',
  nickname: 'Métronome',
  origin: 'Valdorie',
  circuit: 'bronze',
  record: '14 V – 9 D',
  quote: 'Un, deux, trois… et tu es en retard.',
  bio: 'Ancien chef d’orchestre de bal. Il boxe comme il dirigeait : à la mesure, jamais en avance.',
  weaknessText: 'Corps fragile. Ouvert après sa mesure de trois. Frappé pendant son appel, il perd le tempo.',
  health: 100,
  weakness: { head: 1.0, body: 1.25 },
  weakSpot: { on: 'counter', moves: ['tac'], zone: 'body', label: 'CONTRETEMPS' },
  gag: { id: 'tick', kind: 'opp', frames: 100, text: 'IL REMONTE SA MONTRE !' },
  guard: { mode: 'alternate', period: 40, first: 'high', second: 'low' },
  react: { hitstun: 14, maxCombo: 3, stunBonusHits: 3, counterOnBlock: 0.55, coverFrames: 22, stunFrames: 80, riposte: 'riposte' },
  getup: { counts: [4, 6, 8], restore: [0.7, 0.45, 0.25] },
  moves: {
    tic: { id: 'tic', label: 'Tic', hand: 'L', anim: 'jab', telegraph: 20, active: 3, recovery: 24, recoveryOnHit: 12,
      damage: 7, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0.5, stunOnCounter: false, cue: 'white', sound: 'tick' },
    tac: { id: 'tac', label: 'Tac', hand: 'R', anim: 'hook', telegraph: 32, active: 4, recovery: 48, recoveryOnHit: 16,
      damage: 15, avoid: ['dodgeR', 'duck'], blockable: false, counterWindow: 0.45, stunOnCounter: true, cue: 'red', sound: 'tock' },
    basse: { id: 'basse', label: 'Basse continue', hand: 'L', anim: 'body', telegraph: 24, active: 3, recovery: 28, recoveryOnHit: 14,
      damage: 9, avoid: ['dodgeL', 'dodgeR'], blockable: true, counterWindow: 0.5, stunOnCounter: false, cue: 'white', sound: 'tick' },
    orgue: { id: 'orgue', label: 'Point d’orgue', hand: 'R', anim: 'uppercut', telegraph: 50, active: 4, recovery: 72, recoveryOnHit: 20,
      damage: 22, avoid: ['dodgeL', 'dodgeR'], blockable: false, counterWindow: 0, duckPunish: 1.5, cue: 'red', sound: 'fermata' },
    presto: { id: 'presto', label: 'Presto', hand: 'L', anim: 'jab', telegraph: 9, active: 3, recovery: 6, recoveryOnHit: 6,
      damage: 4, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'tick' },
    riposte: { id: 'riposte', label: 'Riposte', hand: 'R', anim: 'jab', telegraph: 11, active: 3, recovery: 20, recoveryOnHit: 10,
      damage: 6, avoid: ['dodgeL', 'dodgeR', 'duck'], blockable: true, counterWindow: 0, cue: 'white', sound: 'tick' },
  },
  phases: [
    {
      name: 'Andante', speed: 1, jitter: 0,
      patterns: [
        { w: 3, steps: [{ wait: 50 }, { move: 'tic' }, { wait: 30 }, { move: 'tic' }, { wait: 30 }, { move: 'tac' }] },
        { w: 2, steps: [{ wait: 40 }, { move: 'tic' }, { wait: 14 }, { move: 'tic' }, { wait: 14 }, { move: 'tic' }, { taunt: 75, say: 'Un, deux, trois !' }] },
        { w: 2, steps: [{ wait: 50 }, { move: 'basse' }, { wait: 26 }, { move: 'tac' }] },
        { w: 1, steps: [{ wait: 60 }, { taunt: 55, say: 'Écoute le tempo…' }] },
      ],
    },
    {
      name: 'Allegro', when: { healthBelow: 0.6, knockdownsAtLeast: 1 }, speed: 1.12, jitter: 6,
      patterns: [
        { w: 3, steps: [{ wait: 40 }, { move: 'tic' }, { wait: 24 }, { feint: 'tac', at: 14 }, { wait: 22 }, { move: 'tac' }] },
        { w: 2, steps: [{ wait: 46 }, { move: 'orgue' }] },
        { w: 2, steps: [{ wait: 36 }, { move: 'basse' }, { wait: 20 }, { move: 'tic' }, { wait: 20 }, { move: 'tac' }] },
        { w: 1, steps: [{ wait: 30 }, { move: 'tic' }, { wait: 12 }, { move: 'tic' }, { wait: 12 }, { move: 'tic' }, { taunt: 55, say: 'Contretemps !' }] },
      ],
    },
    {
      name: 'Presto', when: { healthBelow: 0.3, knockdownsAtLeast: 2 }, speed: 1.25, jitter: 10,
      patterns: [
        { w: 2, steps: [{ wait: 34 }, { move: 'presto' }, { wait: 5 }, { move: 'presto' }, { wait: 5 }, { move: 'presto' }, { wait: 5 }, { move: 'presto' }, { wait: 5 }, { move: 'presto' }, { taunt: 90, say: 'Ouf… à bout de souffle…' }] },
        { w: 2, steps: [{ wait: 30 }, { feint: 'orgue', at: 22 }, { wait: 12 }, { move: 'orgue' }] },
        { w: 2, steps: [{ wait: 30 }, { move: 'tic' }, { wait: 16 }, { move: 'tac' }, { wait: 30 }, { move: 'orgue' }] },
      ],
    },
  ],
  look: {
    skin: '#d7a17c', skinShade: '#a8714f', hair: '#1f1712', hairStyle: 'slick', moustache: true, brows: 'arched',
    eyes: '#2a1d14', shorts: '#27357f', trim: '#e9c548', gloves: '#c8302f', gloveTrim: '#f5e6c8',
    shoulders: 1.0, height: 1.06, belly: 0.15, neck: 0.9, acc: ['bowtie'], headScale: 1.3,
  },
  lines: {
    intro: 'La mesure commence.',
    knockdown: ['Hors tempo…', 'Je… recompte…', 'Fin… de la partition…'],
    win: 'Tu jouais faux.',
  },
};
