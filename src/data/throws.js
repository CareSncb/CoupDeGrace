/**
 * Thrown objects: each boxer (but Lulu, whose boomerang is already her own move) has a non-boxing
 * object he throws in volleys, to be dodged, Super Punch-Out style. addThrows() turns this table
 * into ordinary moves and patterns, so the combat engine needs nothing new: a throw is a move whose
 * telegraph is the wind-up followed by the object's flight (thrown.flight frames, drawn by
 * godot/render/props.gd), and whose impact is the object reaching the player.
 *
 *  - 'jet': thrown straight at the face: dodge either side or duck.
 *  - 'lob': lobbed high, it drops on whoever ducks: dodge only (circuit Or and up).
 * The volley grows with the circuit: more objects, faster, closer together. The last throw of a
 * volley leaves him open (long recovery): that is the moment to punish him.
 */
export const PROPS = {
  metronome: { prop: 'note', label: 'Fausse note' },
  pia: { prop: 'snowball', label: 'Boule de neige' },
  brioche: { prop: 'croissant', label: 'Croissant volant' },
  ixchel: { prop: 'castanet', label: 'Castagnettes' },
  volt: { prop: 'bulb', label: 'Ampoule grillée' },
  mirela: { prop: 'compact', label: 'Poudrier' },
  toro: { prop: 'horseshoe', label: 'Fer à cheval' },
  constance: { prop: 'rose', label: 'Rose épineuse' },
  kazimir: { prop: 'icecube', label: 'Glaçon' },
  notaire: { prop: 'stamp', label: 'Coup de tampon' },
  amaru: { prop: 'feather', label: 'Plume dard' },
  hana: { prop: 'fan', label: 'Éventail' },
  titan: { prop: 'bolt', label: 'Écrou d’acier' },
  vesper: { prop: 'bat', label: 'Chauve-souris en papier' },
  imperia: { prop: 'gem', label: 'Rubis impérial' },
  sasha: { prop: 'mic', label: 'Micro volant' },
  gus: { prop: 'brick', label: 'Brique' },
  bjorn: { prop: 'log', label: 'Bûche' },
  ada: { prop: 'floppy', label: 'Disquette' },
  rafael: { prop: 'coin', label: 'Pièce d’or' },
  tess: { prop: 'yarn', label: 'Pelote de laine' },
  kiro: { prop: 'glowstick', label: 'Bâton néon' },
  sam: { prop: 'sponge', label: 'Éponge du coin' },
  kiki: { prop: 'candy', label: 'Bonbon collant' },
  zaza: { prop: 'wheel', label: 'Roulette folle' },
  gaspard: { prop: 'boot', label: 'Vieille botte' },
  rex: { prop: 'bone', label: 'Os de dino' },
  pouet: { prop: 'pie', label: 'Tarte à la crème' },
  abraca: { prop: 'card', label: 'Carte magique' },
  mime: { prop: 'invisible', label: 'Objet invisible' },
  taco: { prop: 'pepper', label: 'Piment volant' },
  boo: { prop: 'ghostlet', label: 'Petit fantôme' },
  momie: { prop: 'scarab', label: 'Scarabée' },
  dracoule: { prop: 'tomato', label: 'Tomate bien mûre' },
  rouille: { prop: 'oilcan', label: 'Burette d’huile' },
  flambe: { prop: 'crepe', label: 'Crêpe brûlante' },
  bebe: { prop: 'pacifier', label: 'Tétine' },
  robot: { prop: 'sock', label: 'Chaussette sale' },
  pantoufle: { prop: 'slipper', label: 'Pantoufle volante' },
  capitaine: { prop: 'fish', label: 'Poisson frétillant' },
  scaphandre: { prop: 'starfish', label: 'Étoile de mer' },
  yeti: { prop: 'snowflake', label: 'Flocon géant' },
  cosmo: { prop: 'asteroid', label: 'Petit astéroïde' },
  electron: { prop: 'flask', label: 'Fiole bouillonnante' },
  wub: { prop: 'vinyl', label: 'Disque vinyle' },
  bzzz: { prop: 'bee', label: 'Abeille' },
  nounours: { prop: 'honeypot', label: 'Pot de miel' },
  arbitre: { prop: 'redcard', label: 'Carton rouge' },
};

/** Volley per circuit: objects, gap between throws, flight frames, damage, pattern weight. */
const VOLLEY = {
  bronze: { n: 2, gap: 18, flight: 28, damage: 7, w: 1, lob: false },
  argent: { n: 3, gap: 14, flight: 25, damage: 8, w: 1, lob: false },
  or: { n: 3, gap: 12, flight: 23, damage: 9, w: 2, lob: true },
  platine: { n: 4, gap: 10, flight: 21, damage: 10, w: 2, lob: true },
  legendes: { n: 5, gap: 8, flight: 19, damage: 11, w: 2, lob: true },
  sauvage: { n: 3, gap: 13, flight: 24, damage: 9, w: 1, lob: true },
  foraine: { n: 3, gap: 13, flight: 24, damage: 9, w: 1, lob: true },
  frisson: { n: 4, gap: 11, flight: 22, damage: 10, w: 2, lob: true },
  maison: { n: 4, gap: 10, flight: 21, damage: 10, w: 2, lob: true },
  aventure: { n: 4, gap: 10, flight: 21, damage: 10, w: 2, lob: true },
  bizarre: { n: 4, gap: 9, flight: 20, damage: 11, w: 2, lob: true },
  secret: { n: 5, gap: 8, flight: 19, damage: 11, w: 2, lob: true },
};
const WINDUP = 18;

function throwMove(id, p, v, hand, kind, recovery) {
  const lob = kind === 'lob';
  return {
    id, label: p.label, hand, anim: 'throw', telegraph: WINDUP + v.flight, active: 3, recovery, recoveryOnHit: 10,
    damage: v.damage + (lob ? 2 : 0), avoid: lob ? ['dodgeL', 'dodgeR'] : ['dodgeL', 'dodgeR', 'duck'], blockable: false,
    counterWindow: Math.round((WINDUP * 0.7 / (WINDUP + v.flight)) * 100) / 100, duckPunish: lob ? 1.5 : undefined,
    cue: 'red', sound: 'whirr', thrown: { prop: p.prop, flight: v.flight, lob },
  };
}

/**
 * Adds the throw moves and the volley pattern (in every phase) to an opponent definition.
 * @returns {object} a new definition; the input is not changed
 */
export function addThrows(def) {
  const p = PROPS[def.id];
  if (!p) return def;
  const v = VOLLEY[def.circuit] ?? VOLLEY.bronze;
  const moves = {
    ...def.moves,
    jetG: throwMove('jetG', p, v, 'L', 'jet', 16),
    jetD: throwMove('jetD', p, v, 'R', 'jet', 16),
    jetFin: throwMove('jetFin', p, v, 'L', 'jet', 54),
  };
  if (v.lob) moves.lob = throwMove('lob', p, v, 'R', 'lob', 16);
  const steps = [{ wait: 26 }];
  for (let i = 0; i < v.n; i++) {
    const last = i === v.n - 1;
    steps.push({ move: last ? 'jetFin' : v.lob && i % 2 === 1 ? 'lob' : i % 2 ? 'jetD' : 'jetG' });
    if (!last) steps.push({ wait: v.gap });
  }
  const phases = def.phases.map((ph) => ({ ...ph, patterns: [...ph.patterns, { w: v.w, steps }] }));
  return { ...def, moves, phases };
}
