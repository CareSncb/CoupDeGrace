/**
 * Game modes beyond the story: crazy rules (RÈGLES FOLLES), the run of random fights with bonus
 * cards (LA TOURNÉE) and the challenge of the day (DÉFI DU JOUR).
 *
 * mods (shared by locker items, rules and cards, applied by applyMods to copies of the tuning and
 * difficulty): playerDamage, meterMult, oppSpeed, oppDamage, recoveryMult (multipliers);
 * punchRecovery, perfectWithin, dodgeInvuln, oneCountKO, playerHealth (added); meterStart (the
 * Coup de grâce arrow starts that full, 0..1, read by the fight scene); soap (the slippery ring:
 * tuning.soap, played by the core).
 * fx: what the fight scene draws or changes for a rule (see godot/render/rules_fx.gd).
 */
import { Rng } from '../core/rng.js';

export const RULES = [
  { id: 'savon', name: 'Ring savonneux', desc: 'Tout le monde glisse ! Tes esquives vont plus loin.', fx: 'soap', mods: { dodgeInvuln: 2, oppSpeed: 0.95, soap: 1 } },
  { id: 'trampoline', name: 'Ring trampoline', desc: 'Le ring rebondit : boing, boing !', fx: 'bounce', mods: { meterMult: 1.15 } },
  { id: 'lune', name: 'Sur la Lune', desc: 'Gravité lunaire : tout flotte, il frappe plus lentement.', fx: 'moon', mods: { oppSpeed: 0.85 } },
  { id: 'tetes', name: 'Grosses têtes', desc: 'Des têtes ÉNORMES.', fx: 'bighead', mods: {} },
  { id: 'mini', name: 'Boxeurs riquiquis', desc: 'Deux boxeurs tout petits.', fx: 'mini', mods: {} },
  { id: 'gants', name: 'Gants géants', desc: 'Tes gants sont gigantesques : tu frappes plus fort mais plus lentement.', fx: 'biggloves', mods: { playerDamage: 1.3, punchRecovery: 4 } },
  { id: 'mousse', name: 'Pluie de mousse', desc: 'Des bulles de savon partout : ouvre l’œil !', fx: 'foam', mods: { meterMult: 1.2 } },
  { id: 'cinema', name: 'Ralenti du cinéma', desc: 'Tout le combat au ralenti, comme dans un film.', fx: 'slowmo', mods: {} },
  { id: 'poulet', name: 'Arbitre poulet', desc: 'Un poulet remplace l’arbitre. Cot cot !', fx: 'chicken', mods: {} },
  { id: 'disco', name: 'Soirée disco', desc: 'Les lumières dansent, la flèche se remplit plus vite.', fx: 'disco', mods: { meterMult: 1.25 } },
  { id: 'turbo', name: 'Mode turbo', desc: 'Il va plus vite… et toi tu tapes plus fort.', fx: 'turbo', mods: { oppSpeed: 1.2, playerDamage: 1.25 } },
  { id: 'fragile', name: 'Verre fragile', desc: 'Un coup, et aïe ! Tout le monde frappe deux fois plus fort.', fx: 'glass', mods: { playerDamage: 1.8, oppDamage: 1.8 } },
];

/** The time scale of the slow-motion rule. */
export const SLOWMO = 0.7;

/** Bonus cards of LA TOURNÉE. once: applied when picked, not kept (a life, coins, a rule). */
export const CARDS = [
  { id: 'plomb', name: 'Gants de plomb', desc: 'Tes coups font 15 % de dégâts en plus.', mods: { playerDamage: 1.15 } },
  { id: 'piment', name: 'Piment', desc: 'La flèche se remplit 25 % plus vite.', mods: { meterMult: 1.25 } },
  { id: 'plume', name: 'Plume', desc: 'Esquives parfaites plus faciles.', mods: { perfectWithin: 3, dodgeInvuln: 2 } },
  { id: 'ressort', name: 'Ressorts', desc: 'Tes coups reviennent plus vite.', mods: { punchRecovery: -2 } },
  { id: 'trefle', name: 'Trèfle', desc: 'Il reste plus souvent K.O. au premier compte.', mods: { oneCountKO: 0.12 } },
  { id: 'armure', name: 'Armure en carton', desc: 'Ses coups te font 15 % de dégâts en moins.', mods: { oppDamage: 0.85 } },
  { id: 'vitamine', name: 'Vitamines', desc: '+20 points de vie à chaque combat.', mods: { playerHealth: 20 } },
  { id: 'fusee', name: 'Départ fusée', desc: 'La flèche du Coup de grâce commence à moitié pleine.', mods: { meterStart: 0.5 } },
  { id: 'escargot', name: 'Escargot magique', desc: 'Il frappe un peu moins vite.', mods: { oppSpeed: 0.93 } },
  { id: 'tirelire', name: 'Tirelire', desc: '+50 % de pièces dans cette Tournée.', coinMult: 0.5 },
  { id: 'coeur', name: 'Cœur en or', desc: 'Une vie en plus !', once: true, life: 1, w: 0.7 },
  { id: 'pari', name: 'Pari fou', desc: '+80 pièces tout de suite, mais le prochain combat aura une règle folle.', once: true, coins: 80, rule: true },
];

export const TOUR = {
  lives: 3,
  /** Opponents by tier; the fight n (1-based) draws from tier min(5, 1 + floor((n - 1) / 3)). */
  tiers: [
    ['metronome', 'pia', 'brioche', 'ixchel', 'kiki', 'zaza', 'pouet', 'abraca', 'capitaine'],
    ['volt', 'mirela', 'toro', 'constance', 'gaspard', 'mime', 'boo', 'flambe', 'robot', 'electron'],
    ['kazimir', 'lulu', 'notaire', 'amaru', 'rex', 'taco', 'momie', 'bebe', 'scaphandre', 'yeti', 'wub'],
    ['hana', 'titan', 'vesper', 'imperia', 'sasha', 'gus', 'dracoule', 'pantoufle', 'bzzz'],
    ['bjorn', 'ada', 'rafael', 'tess', 'kiro', 'sam', 'rouille', 'cosmo', 'nounours', 'arbitre'],
  ],
  /** From fight `ruleFrom`, a rule with this chance; every `bossEvery`-th fight always has one. */
  ruleFrom: 3, ruleChance: 0.4, bossEvery: 5,
  /** Past the last tier, each fight makes him this much faster and harder (multiplied). */
  endlessSpeed: 0.03, endlessDamage: 0.05,
  /** Coins when the run ends, per fight won. */
  coinsPerWin: 15,
};

export const DAILY = { coins: 100, rules: 2 };

/** Applies a mods object to copies of a tuning and a difficulty. */
export function applyMods(tuning, difficulty, mods = {}) {
  const t = structuredClone(tuning), d = { ...difficulty }, m = mods;
  for (const k of ['playerDamage', 'oppSpeed', 'oppDamage', 'recoveryMult']) if (m[k]) d[k] *= m[k];
  if (m.meterMult) for (const k of ['onHit', 'onCounter', 'onDodge', 'onPerfectDodge']) t.meter[k] *= m.meterMult;
  if (m.punchRecovery) t.punch.recovery = Math.max(2, t.punch.recovery + m.punchRecovery);
  if (m.perfectWithin) t.dodge.perfectWithin += m.perfectWithin;
  if (m.dodgeInvuln) { t.dodge.invulnTo += m.dodgeInvuln; t.dodge.total += m.dodgeInvuln; }
  if (m.oneCountKO) t.oneCountKO.base += m.oneCountKO;
  if (m.playerHealth) t.player.health += m.playerHealth;
  if (m.meterStart) t.meterStart = Math.min(1, (t.meterStart ?? 0) + m.meterStart);
  if (m.soap) t.soapOn = true;
  return { tuning: t, difficulty: d };
}

/** FNV-1a hash of a string (the day's seed). */
export function hash(s) {
  let h = 0x811c9dc5;
  for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
  return h >>> 0;
}

/** The challenge of a day ("2026-12-10"): an opponent, rules and a fight seed, the same for everyone. */
export function dailyFor(day) {
  const r = new Rng(hash(day));
  const all = TOUR.tiers.flat();
  const opp = all[r.int(0, all.length - 1)];
  const ids = RULES.map((x) => x.id), rules = [];
  while (rules.length < DAILY.rules) { const id = ids[r.int(0, ids.length - 1)]; if (!rules.includes(id)) rules.push(id); }
  return { day, opp, rules, seed: r.int(1, 99999) };
}

/** A new run. */
export function newTour(seed) {
  return { seed, n: 0, lives: TOUR.lives, cards: [], rules: [], next: '', offer: [], coins: 0, coinMult: 1, over: false };
}

/** The tier (0-based) of fight n (1-based). */
export function tierOf(n) { return Math.min(TOUR.tiers.length - 1, Math.floor((n - 1) / 3)); }

/** Chooses the next opponent and its rules (adds to tour.rules, which a Pari fou may have set). */
export function planNext(tour) {
  const n = tour.n + 1, r = new Rng(tour.seed * 31 + n * 977);
  const pool = TOUR.tiers[tierOf(n)].filter((id) => id !== tour.last);
  const next = pool[r.int(0, pool.length - 1)];
  const rules = [...tour.rules];
  const want = n % TOUR.bossEvery === 0 ? 1 : n >= TOUR.ruleFrom && r.next() < TOUR.ruleChance ? 1 : 0;
  if (rules.length < want || (tour.forceRule && rules.length === 0)) {
    const free = RULES.filter((x) => !rules.includes(x.id));
    rules.push(free[r.int(0, free.length - 1)].id);
  }
  return { ...tour, next, rules, forceRule: false };
}

/** Three different cards to choose from after win number n. */
export function drawCards(tour) {
  const r = new Rng(tour.seed * 17 + tour.n * 131);
  const pool = CARDS.map((c) => ({ ...c, w: c.w ?? 1 }));
  const out = [];
  while (out.length < 3) {
    const c = r.weighted(pool.filter((x) => !out.includes(x.id)));
    out.push(c.id);
  }
  return out;
}

/** Takes card id: kept cards stack; once cards act now. */
export function takeCard(tour, id) {
  const c = CARDS.find((x) => x.id === id);
  const t = { ...tour, offer: [], cards: [...tour.cards] };
  if (c.life) t.lives += c.life;
  if (c.coins) t.coins += c.coins;
  if (c.rule) t.forceRule = true;
  if (c.coinMult) t.coinMult += c.coinMult;
  if (!c.once) t.cards.push(id);
  return t;
}

/** The fight is over. */
export function tourResult(tour, won) {
  if (won) return { ...tour, n: tour.n + 1, last: tour.next, rules: [], offer: drawCards({ ...tour, n: tour.n + 1 }) };
  const lives = tour.lives - 1;
  return { ...tour, lives, rules: [], over: lives <= 0 };
}

/** Every mods object of a tour fight: its cards, its rules, and the endless climb. */
export function tourMods(tour) {
  const out = tour.cards.map((id) => CARDS.find((c) => c.id === id).mods ?? {});
  for (const id of tour.rules) out.push(RULES.find((x) => x.id === id).mods);
  const past = tour.n + 1 - TOUR.tiers.length * 3;
  if (past > 0) out.push({ oppSpeed: 1 + TOUR.endlessSpeed * past, oppDamage: 1 + TOUR.endlessDamage * past });
  return out;
}

/**
 * SURVIE: fights in a row against random boxers from every circuit. Your health carries over from
 * one fight to the next (you get back `heal` of it after each win); every win makes the next
 * boxer a bit faster and harder. One defeat ends the run.
 */
export const SURVIVAL = { heal: 0.35, coinsPerWin: 10, speedStep: 0.025, damageStep: 0.04 };

/** A new survival run. hp: the share of your health you start the next fight with. */
export function newSurvival(seed) { return { seed, n: 0, hp: 1, next: '', last: '', over: false }; }

/** Chooses the next boxer (never the same twice in a row). */
export function survivalNext(s) {
  const r = new Rng(s.seed * 53 + (s.n + 1) * 7919);
  const pool = TOUR.tiers.flat().filter((id) => id !== s.last);
  return { ...s, next: pool[r.int(0, pool.length - 1)] };
}

/** The mods of fight n + 1: harder and harder. */
export function survivalMods(s) {
  return [{ oppSpeed: 1 + SURVIVAL.speedStep * s.n, oppDamage: 1 + SURVIVAL.damageStep * s.n }];
}

/** The fight is over; hpLeft is the share of health the player kept (0..1). */
export function survivalResult(s, won, hpLeft) {
  if (!won) return { ...s, over: true };
  return { ...s, n: s.n + 1, last: s.next, next: '', hp: Math.min(1, Math.max(0.1, hpLeft) + SURVIVAL.heal) };
}

/**
 * MODE MIROIR: every boxer is left-handed. Each move comes from the other hand and must be dodged
 * the other way; a predicting boxer guesses the other way too.
 */
export function mirrorDef(def) {
  const d = structuredClone(def);
  const flip = { L: 'R', R: 'L', dodgeL: 'dodgeR', dodgeR: 'dodgeL' };
  for (const mv of Object.values(d.moves)) {
    if (mv.hand) mv.hand = flip[mv.hand] ?? mv.hand;
    if (mv.avoid) mv.avoid = mv.avoid.map((a) => flip[a] ?? a);
  }
  for (const ph of d.phases) for (const p of ph.patterns) for (const st of p.steps) {
    if (st.predict) st.predict = { L: st.predict.R, R: st.predict.L };
    if (st.say && typeof st.say === 'object') st.say = { L: st.say.R, R: st.say.L };
  }
  d.mirrored = true;
  return d;
}

/**
 * LE PUNCHING-BALL (mini-game): pads light up on the left or the right, high or low; punch them
 * with the right fist before they go out. Don't punch the tomatoes! Each hit in a row makes the
 * next pads come faster.
 */
export const MINIGAME = {
  seconds: 30, life: [1.4, 0.55], speedUp: 0.03, tomato: 0.18, tomatoPenalty: 2, coinDiv: 3, coinMax: 40,
  /** Points for a hit with a combo of n hits in a row. */
  points: [1, 1, 2, 2, 3],
};

/** The life (seconds) of the next pad, for a combo of n. */
export function padLife(n) { return Math.max(MINIGAME.life[1], MINIGAME.life[0] - MINIGAME.speedUp * n); }

/** The points for one more hit when the combo was n. */
export function padPoints(n) { return MINIGAME.points[Math.min(MINIGAME.points.length - 1, Math.floor(n / 5))]; }

/** Coins for a score (coinDiv: the game's own divisor, MINIGAMES). */
export function miniCoins(score, coinDiv = MINIGAME.coinDiv) { return Math.min(MINIGAME.coinMax, Math.floor(score / coinDiv)); }

/** The mini-games of the gym, with the save key of their best score. */
export const MINIGAMES = [
  { id: 'punch', name: 'Punching-ball', desc: 'Tape les coussins du bon poing. Pas les tomates !', best: 'miniBest', coinDiv: 3 },
  { id: 'dodge', name: 'Esquive-tomates', desc: 'Le public te bombarde : esquive à gauche, à droite, baisse-toi !', best: 'dodgeBest', coinDiv: 2 },
  { id: 'getup', name: 'Relève-toi !', desc: 'Au tapis ! Tape vite avant que le poulet compte jusqu’à 10 !', best: 'getupBest', coinDiv: 1 },
];

/**
 * ESQUIVE-TOMATES: tomatoes fly at you from the left (dodge right), from the right (dodge left)
 * or straight (duck). Three hearts; each dodge scores and the next one flies faster. The first
 * `hint` throws show which way to go.
 */
export const DODGE = { hearts: 3, flight: [1.6, 0.65], speedUp: 0.035, window: 0.45, hint: 5, gap: 0.35 };

/** What dodges a throw: from the left you go right, from the right you go left, straight you duck. */
export function dodgeNeed(from) { return { L: 'right', R: 'left', C: 'down' }[from]; }

/** The flight time (seconds) of throw n (0-based). */
export function dodgeFlight(n) { return Math.max(DODGE.flight[1], DODGE.flight[0] - DODGE.speedUp * n); }

/**
 * RELÈVE-TOI !: you are on the floor; tap as fast as you can to fill the bar before the chicken
 * counts to 10. The bar drains by itself; each round counts faster, each tap fills less and the
 * bar drains faster. Score: 10 per round got up + the counts left.
 */
export const GETUP = { rounds: 6, count: [0.95, 0.6], perTap: [8, 4], drain: [4, 22] };

/** The numbers of round r (0-based): seconds per count, bar per tap (%), drain per second (%). */
export function getupLevel(r) {
  const k = Math.min(1, r / (GETUP.rounds - 1));
  const lerp = ([a, b]) => a + (b - a) * k;
  return { count: lerp(GETUP.count), perTap: lerp(GETUP.perTap), drain: lerp(GETUP.drain) };
}

/** The crowd throws bouquets on a knockdown you score, tomatoes when you hit the floor. */
export const CROWD = { bouquets: 9, tomatoes: 7 };

/** Fake ads shown between rounds (all invented products). */
export const ADS = [
  { brand: 'GLOUP-GLOUP', line: 'La boisson qui fait des bulles… dans le nez !', small: 'Ne pas boire en faisant le poirier.', color: '#39e6ff', art: 'bottle' },
  { brand: 'CHAUSSETTES TURBO', line: 'Esquive 3 fois plus vite. Sent 10 fois plus fort.', small: 'Lavables une fois par an.', color: '#ff6a3a', art: 'sock' },
  { brand: 'MOUSTACHE-MATIC', line: 'Une moustache de champion en 5 secondes !', small: 'Existe aussi en violet.', color: '#c89aff', art: 'moustache' },
  { brand: 'CÉRÉALES KO', line: 'Le petit-déjeuner qui te met au tapis… de la cuisine.', small: 'Avec un jouet poulet dans chaque boîte.', color: '#ffd23a', art: 'cereal' },
  { brand: 'ASSURANCE NEZ-CASSÉ', line: 'Ton nez est assuré. Tes oreilles, on verra.', small: 'Conditions : aucune. Remboursement : jamais.', color: '#7dffb0', art: 'nose' },
  { brand: 'GANTS FROMAGE', line: 'Ils sentent fort. Ils frappent fort.', small: 'Ne pas donner aux souris.', color: '#ffe14a', art: 'cheese' },
  { brand: 'LA PIZZA DU COIN', line: 'Livrée entre deux rounds, chaude ou presque !', small: 'Le livreur ne monte pas sur le ring.', color: '#ff5a4a', art: 'pizza' },
  { brand: 'DENTIFRICE SOURIRE D’OR', line: 'Pour gagner, montre tes dents !', small: 'Goût piment-banane.', color: '#f4f4f8', art: 'tooth' },
];

/** The ad shown after round r of a fight with this seed. */
export function adFor(seed, round) { return ADS[(seed * 3 + round * 5) % ADS.length]; }
