/**
 * Difficulty levels: multipliers applied by the combat engine, never by opponent data.
 * learnable: stable, ordered pattern rotation and no random wait jitter for rehearsable fights.
 * punishWindow: minimum active frames available after a successful defense and earliest punch.
 * specialEvery: at least one pattern in this many is a special (a big red move, a combination or a
 * trick), Super Punch-Out style, so every boxer shows his signature moves and they can be learned.
 */
/*
 * Optional, for the hard levels: safeDowns (he always gets up from his first n knockdowns), koMult
 * (times the one-count KO chance), oppHealth (times his health), dodgeWindow (dodge more than this
 * many frames before the impact and he follows you, every move), feint (chance that a move is first
 * faked, then thrown for real), tellJitter (wind-ups last up to this much longer or shorter, so the
 * rhythm cannot be learnt by heart), punish (chance he swaps a move to catch a dodge repeated three
 * times), followUp (chance of one more attack straight after one), rageAt / rageSpeed (under this share of his health he gets
 * angry and faster), mods (tuning mods, as in data/modes.js applyMods).
 */
export const DIFFICULTY = {
  facile: { coach: true, learnable: true, punishWindow: 18, tellOffset: 6, label: 'Facile', oppSpeed: 0.85, oppDamage: 0.7, playerDamage: 1.2, recoveryMult: 1.25, getupBonus: 1, specialEvery: 4,
    mods: { dodgeInvuln: 3, perfectWithin: 2 } },
  normal: { learnable: true, punishWindow: 13, tellOffset: 0, label: 'Normal', oppSpeed: 1, oppDamage: 1, playerDamage: 1, recoveryMult: 1, getupBonus: 0, specialEvery: 3 },
  difficile: { punishWindow: 9, tellOffset: -1, label: 'Difficile', oppSpeed: 1.12, oppDamage: 1.3, playerDamage: 0.9, recoveryMult: 0.8, getupBonus: -1, specialEvery: 2,
    safeDowns: 1, koMult: 0.5, oppHealth: 1.1, dodgeWindow: 20, feint: 0.12, tellJitter: 0.12, punish: 0.5, followUp: 0.15, rageAt: 0.3, rageSpeed: 1.1,
    mods: { perfectWithin: -1 } },
  legende: { punishWindow: 6, tellOffset: -2, label: 'Expert', oppSpeed: 1.22, oppDamage: 1.6, playerDamage: 0.85, recoveryMult: 0.6, getupBonus: -1, specialEvery: 2,
    safeDowns: 2, koMult: 0, oppHealth: 1.25, dodgeWindow: 14, feint: 0.22, tellJitter: 0.2, punish: 0.85, followUp: 0.35, rageAt: 0.4, rageSpeed: 1.15,
    mods: { perfectWithin: -3, dodgeInvuln: -3, meterMult: 0.8 } },
};
export const DIFFICULTY_ORDER = ['facile', 'normal', 'difficile', 'legende'];
