/**
 * The locker (VESTIAIRE): gloves to wear and one special item to equip.
 * Gloves only change the look. An item changes the fight a little (mods, applied by applyItem to
 * copies of the tuning and difficulty before the fight starts; the combat core is not touched).
 *
 * unlock: { wins: n } career wins, { trophy: id }, { beat: opponent id }; none = open from the start.
 */
export const GLOVES = [
  { id: 'classique', name: 'Classiques', color: '#16b59a', trim: '#f4f1e8', desc: 'Les gants du Phare.' },
  { id: 'flammes', name: 'Flammes', color: '#d8232f', trim: '#ffd23a', pattern: 'flames', patternColor: '#ffb02e', desc: 'Rouges, avec des flammes.', unlock: { wins: 3 } },
  { id: 'etoiles', name: 'Étoiles', color: '#1d2f7a', trim: '#ffffff', pattern: 'stars', patternColor: '#ffffff', desc: 'La nuit étoilée.', unlock: { trophy: 'bronze' } },
  { id: 'bonbon', name: 'Bonbon', color: '#ff6fb5', trim: '#ffffff', pattern: 'dots', patternColor: '#ffffff', desc: 'Roses à pois.', unlock: { trophy: 'premiere_grace' } },
  { id: 'leopard', name: 'Léopard', color: '#e8b04a', trim: '#3a2410', pattern: 'leopard', patternColor: '#f6d58a', desc: 'Pour griffer.', unlock: { wins: 10 } },
  { id: 'neon', name: 'Néon', color: '#1a1a2a', trim: '#39e6ff', pattern: 'bolt', patternColor: '#39e6ff', desc: 'Ça brille dans le noir.', unlock: { beat: 'zaza' } },
  { id: 'dino', name: 'Dino', color: '#3d9a3a', trim: '#ffd23a', pattern: 'dots', patternColor: '#ffd23a', desc: 'Des écailles de dinosaure.', unlock: { beat: 'rex' } },
  { id: 'zebre', name: 'Zèbre', color: '#f4f1e8', trim: '#18121c', pattern: 'stripes', patternColor: '#18121c', desc: 'Rayés noir et blanc.', unlock: { trophy: 'argent' } },
  { id: 'or', name: 'Or massif', color: '#f2c14e', trim: '#fff3c0', pattern: 'bolt', patternColor: '#fff8e0', desc: 'Des gants de champion.', unlock: { trophy: 'or' } },
  { id: 'diamant', name: 'Diamant', color: '#bfefff', trim: '#ffffff', pattern: 'stars', patternColor: '#ffffff', desc: 'Les gants de l’Impératrice.', unlock: { trophy: 'champion' } },
];

/**
 * mods: playerDamage (x your punch damage), meterMult (x the arrow gained), punchRecovery (frames
 * added to a punch's recovery, negative is faster), perfectWithin and dodgeInvuln (frames added
 * to the perfect-dodge window and to the dodge's safe frames), oneCountKO (added to the chance
 * that he stays down). wire: barbed wire drawn on the gloves.
 */
export const ITEMS = [
  { id: 'aucun', name: 'Rien', desc: 'Juste tes poings.', mods: {} },
  { id: 'barbele', name: 'Barbelé', desc: 'Du fil barbelé sur les gants : tes coups font 25 % de dégâts en plus.', mods: { playerDamage: 1.25 }, wire: true, unlock: { wins: 2 } },
  { id: 'piment', name: 'Piment rouge', desc: 'La flèche du Coup de grâce se remplit 40 % plus vite.', mods: { meterMult: 1.4 }, unlock: { trophy: 'premiere_grace' } },
  { id: 'ressort', name: 'Ressorts', desc: 'Tes poings reviennent plus vite : enchaîne !', mods: { punchRecovery: -4 }, unlock: { beat: 'kiki' } },
  { id: 'plume', name: 'Plume légère', desc: 'Esquives plus longues, esquive parfaite plus facile.', mods: { perfectWithin: 4, dodgeInvuln: 3 }, unlock: { beat: 'zaza' } },
  { id: 'trefle', name: 'Trèfle à 4 feuilles', desc: 'Plus de chances qu’il reste au tapis pour le compte.', mods: { oneCountKO: 0.2 }, unlock: { beat: 'rex' } },
];

/** @returns {boolean} whether a glove or item is open in this save ({wins, trophies, beaten}) */
export function gearUnlocked(g, save) {
  const u = g.unlock;
  if (!u) return true;
  if (u.wins != null) return (save.wins ?? 0) >= u.wins;
  if (u.trophy) return (save.trophies ?? []).includes(u.trophy);
  if (u.beat) return !!(save.beaten ?? {})[u.beat];
  return false;
}

/**
 * Applies an item's mods to copies of the tuning and difficulty.
 * @returns {{tuning:object, difficulty:object}}
 */
export function applyItem(tuning, difficulty, item) {
  const t = structuredClone(tuning), d = { ...difficulty }, m = item?.mods ?? {};
  if (m.playerDamage) d.playerDamage *= m.playerDamage;
  if (m.meterMult) for (const k of ['onHit', 'onCounter', 'onDodge', 'onPerfectDodge']) t.meter[k] *= m.meterMult;
  if (m.punchRecovery) t.punch.recovery = Math.max(2, t.punch.recovery + m.punchRecovery);
  if (m.perfectWithin) t.dodge.perfectWithin += m.perfectWithin;
  if (m.dodgeInvuln) { t.dodge.invulnTo += m.dodgeInvuln; t.dodge.total += m.dodgeInvuln; }
  if (m.oneCountKO) t.oneCountKO.base += m.oneCountKO;
  return { tuning: t, difficulty: d };
}
