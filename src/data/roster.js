import { METRONOME } from './opponents/metronome.js';
import { PIA, BRIOCHE, IXCHEL } from './opponents/bronze.js';
import { VOLT, MIRELA, TORO, CONSTANCE } from './opponents/argent.js';
import { KAZIMIR, LULU, NOTAIRE, AMARU } from './opponents/or.js';
import { HANA, TITAN, VESPER, IMPERIA } from './opponents/platine.js';
import { SASHA, GUS, BJORN, ADA, RAFAEL, TESS, KIRO, SAM } from './opponents/legendes.js';
import { KIKI, ZAZA, GASPARD, REX } from './opponents/sauvage.js';
import { POUET, ABRACA, MIME, TACO } from './opponents/foraine.js';
import { BOO, MOMIE, DRACOULE, ROUILLE } from './opponents/frisson.js';
import { FLAMBE, BEBE, ROBOT, PANTOUFLE } from './opponents/maison.js';
import { CAPITAINE, SCAPHANDRE, YETI, COSMO } from './opponents/aventure.js';
import { ELECTRON, WUB, BZZZ, NOUNOURS } from './opponents/bizarre.js';
import { ARBITRE } from './opponents/secret.js';
import { addThrows } from './throws.js';

/**
 * Circuits and their opponents, in fight order. A new boxer = a new definition plus one line here.
 * A bonus circuit is not in the story; `after` names the bonus circuit to clear before it opens.
 */
const RAW = [
  { id: 'bronze', name: 'Circuit Bronze', color: '#d08a4c', opponents: [METRONOME, PIA, BRIOCHE, IXCHEL] },
  /** No rules here: they kick. Open from the start in free fight (a bonus circuit, not in the story). */
  { id: 'sauvage', name: 'Circuit Sauvage', color: '#7ed957', bonus: true, opponents: [KIKI, ZAZA, GASPARD, REX] },
  { id: 'foraine', name: 'Fête Foraine', color: '#ff5fa8', bonus: true, opponents: [POUET, ABRACA, MIME, TACO] },
  { id: 'frisson', name: 'Circuit Frisson', color: '#9a6cff', bonus: true, after: 'foraine', opponents: [BOO, MOMIE, DRACOULE, ROUILLE] },
  { id: 'maison', name: 'À la Maison', color: '#ffb03a', bonus: true, after: 'frisson', opponents: [FLAMBE, BEBE, ROBOT, PANTOUFLE] },
  { id: 'aventure', name: 'Grande Aventure', color: '#3ac8c0', bonus: true, after: 'maison', opponents: [CAPITAINE, SCAPHANDRE, YETI, COSMO] },
  { id: 'bizarre', name: 'Bizarre-Bizarre', color: '#b8ff3a', bonus: true, after: 'aventure', opponents: [ELECTRON, WUB, BZZZ, NOUNOURS] },
  /** The secret boss: shown as a dark silhouette until Bizarre-Bizarre is cleared. */
  { id: 'secret', name: 'Boss secret', color: '#ffffff', bonus: true, secret: true, after: 'bizarre', opponents: [ARBITRE] },
  { id: 'argent', name: 'Circuit Argent', color: '#c9d2dc', opponents: [VOLT, MIRELA, TORO, CONSTANCE] },
  { id: 'or', name: 'Circuit Or', color: '#f2c14e', opponents: [KAZIMIR, LULU, NOTAIRE, AMARU] },
  { id: 'platine', name: 'Circuit Platine', color: '#b8f0ff', opponents: [HANA, TITAN, VESPER, IMPERIA] },
  { id: 'legendes', name: 'Circuit Légendes', color: '#ff5a3c', opponents: [SASHA, GUS, BJORN, ADA, RAFAEL, TESS, KIRO, SAM] },
];

/**
 * Toughness: champions resist the knockout. Each point cuts his chance to stay down at the first
 * count (tuning.oneCountKO) by 35 %, and on the hard levels he gets up from one more knockdown.
 */
export const TOUGH = {
  ixchel: 1, rex: 1, constance: 1, taco: 1, amaru: 1, rouille: 1, imperia: 2, pantoufle: 1, cosmo: 1, nounours: 1,
  sasha: 1, gus: 1, bjorn: 1, ada: 1, rafael: 1, tess: 1, kiro: 1, sam: 2, arbitre: 3,
};

/** Every boxer also gets his thrown-object volley (data/throws.js) and his toughness. */
// Minimum real wind-up in Normal, in story order within each circuit.
// Exported on the fighter, so no combat rule depends on an opponent ID.
const READ_FRAMES = {
  bronze: [23, 22, 21, 20], sauvage: [20, 20, 20, 19], argent: [19, 19, 19, 18],
  foraine: [18, 18, 18, 18], or: [18, 18, 17, 17], frisson: [17, 17, 17, 17],
  platine: [17, 17, 17, 16], maison: [16, 16, 16, 16], aventure: [16, 16, 16, 16],
  bizarre: [16, 16, 16, 15], legendes: [15, 15, 15, 15, 15, 15, 15, 15], secret: [15],
};
export const CIRCUITS = RAW.map(c => ({ ...c, opponents: c.opponents.map((o, i) => ({
  ...addThrows(o), tough: TOUGH[o.id] ?? 0, readFrames: READ_FRAMES[c.id][i],
})) }));

/** @returns {object|undefined} the opponent with this id */
export function findOpponent(id) {
  for (const c of CIRCUITS) for (const o of c.opponents) if (o.id === id) return o;
  return undefined;
}

/** A circuit opens when every boxer of the previous one is beaten. */
export function circuitUnlocked(index, beaten) {
  const c = CIRCUITS[index];
  if (c.bonus && c.after) return CIRCUITS.find((x) => x.id === c.after).opponents.every((o) => beaten[o.id]);
  if (index === 0 || c.bonus) return true;
  let k = index - 1;
  while (k > 0 && CIRCUITS[k].bonus) k--; // a bonus circuit does not stand in the way
  const prev = CIRCUITS[k];
  return prev.opponents.length > 0 && prev.opponents.every((o) => beaten[o.id]);
}

/** Inside an open circuit, a boxer opens when the one before is beaten. */
export function opponentUnlocked(ci, oi, beaten) {
  if (!circuitUnlocked(ci, beaten)) return false;
  return oi === 0 || !!beaten[CIRCUITS[ci].opponents[oi - 1].id];
}
