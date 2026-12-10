/**
 * Difficulty levels: multipliers applied by the combat engine, never by opponent data.
 * specialEvery: at least one pattern in this many is a special (a big red move, a combination or a
 * trick), Super Punch-Out style, so every boxer shows his signature moves and they can be learned.
 */
export const DIFFICULTY = {
  facile: { label: 'Facile', oppSpeed: 0.85, oppDamage: 0.7, playerDamage: 1.2, recoveryMult: 1.25, getupBonus: 1, specialEvery: 4 },
  normal: { label: 'Normal', oppSpeed: 1, oppDamage: 1, playerDamage: 1, recoveryMult: 1, getupBonus: 0, specialEvery: 3 },
  difficile: { label: 'Difficile', oppSpeed: 1.15, oppDamage: 1.3, playerDamage: 0.9, recoveryMult: 0.85, getupBonus: -1, specialEvery: 2 },
};
export const DIFFICULTY_ORDER = ['facile', 'normal', 'difficile'];
