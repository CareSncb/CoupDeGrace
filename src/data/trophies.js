/**
 * Trophies to unlock. Checked after each fight (and story step) against the saved career and the
 * stats of the fight just played (godot/core/trophies.gd).
 *
 * kind:
 *  - beat {opp}            beat this boxer once
 *  - beatAll {circuit}     beat every boxer of a circuit ('*' = all of them)
 *  - story {n}             story mode: n fights won
 *  - wins {n}              career wins
 *  - fight {stat, min, win} one fight reaches stat >= min (win: only if the player won)
 *  - fightMax {stat, max, win, method} one won fight keeps stat <= max (method: 'KO' = by knockout)
 *  - total {stat, min}     career sum of a fight stat
 *  - distinctGags {min}    different wacky incidents seen
 *
 * Fight stats: hitsTaken, counters, perfectDodges, maxCombo, weakSpots, supers, superKO, fireHits,
 * litUp (the arrow caught fire), recovered (health won back on the floor), knockedDown (player),
 * seconds, round, gags, spins (Coup de grâce knockdowns that sent him spinning), oneCountKO.
 *  - gear {what, min}      unlocked gloves or items (data/gear.js) reach min
 */
export const TROPHIES = [
  { id: 'premier_pas', icon: 'glove', name: 'Premier pas', desc: 'Gagne ton premier combat.', kind: 'wins', n: 1 },
  { id: 'bronze', icon: 'belt', name: 'Ceinture de Bronze', desc: 'Bats tous les boxeurs du circuit Bronze.', kind: 'beatAll', circuit: 'bronze' },
  { id: 'argent', icon: 'belt', name: 'Ceinture d’Argent', desc: 'Bats tous les boxeurs du circuit Argent.', kind: 'beatAll', circuit: 'argent' },
  { id: 'or', icon: 'belt', name: 'Ceinture d’Or', desc: 'Bats tous les boxeurs du circuit Or.', kind: 'beatAll', circuit: 'or' },
  { id: 'champion', icon: 'crown', name: 'Champion du monde', desc: 'Bats l’Impératrice.', kind: 'beat', opp: 'imperia' },
  { id: 'pantheon', icon: 'star', name: 'Panthéon', desc: 'Bats les huit Légendes.', kind: 'beatAll', circuit: 'legendes' },
  { id: 'phare', icon: 'lighthouse', name: 'Lieu de légende', desc: 'Termine le mode histoire.', kind: 'story', n: 24 },
  { id: 'tableau', icon: 'star', name: 'Tableau de chasse', desc: 'Bats les 28 boxeurs du jeu.', kind: 'beatAll', circuit: '*' },
  { id: 'sauvage', icon: 'belt', name: 'Ceinture Sauvage', desc: 'Bats les quatre bagarreurs du circuit Sauvage.', kind: 'beatAll', circuit: 'sauvage' },
  { id: 'boing', icon: 'wind', name: 'Boing boing', desc: 'Bats Kiki le Kangourou.', kind: 'beat', opp: 'kiki' },
  { id: 'freins', icon: 'wind', name: 'Coup de frein', desc: 'Bats Zaza la Roller.', kind: 'beat', opp: 'zaza' },
  { id: 'timber', icon: 'glove', name: 'Timber !', desc: 'Bats Gaspard Grosses Bottes.', kind: 'beat', opp: 'gaspard' },
  { id: 'extinction', icon: 'crown', name: 'Extinction', desc: 'Bats Rex le Dino.', kind: 'beat', opp: 'rex' },
  { id: 'toupie', icon: 'fire', name: 'Quelle toupie !', desc: 'Fais tournoyer un boxeur autour du ring avec un Coup de grâce.', kind: 'fight', stat: 'spins', min: 1 },
  { id: 'un_compte', icon: 'bolt', name: 'Il ne se relève pas', desc: 'Gagne par K.-O. dès le premier knock-down.', kind: 'fight', stat: 'oneCountKO', min: 1, win: true },
  { id: 'armoire', icon: 'glove', name: 'Garde-robe', desc: 'Débloque 4 paires de gants.', kind: 'gear', what: 'gloves', min: 4 },
  { id: 'bricoleur', icon: 'target', name: 'Bricoleur', desc: 'Débloque 3 objets spéciaux.', kind: 'gear', what: 'items', min: 3 },
  { id: 'habitue', icon: 'glove', name: 'Habitué du ring', desc: 'Gagne 25 combats.', kind: 'wins', n: 25 },
  { id: 'eclair', icon: 'bolt', name: 'Éclair', desc: 'Gagne par K.-O. en moins de 30 secondes.', kind: 'fightMax', stat: 'seconds', max: 30, win: true, method: 'KO' },
  { id: 'intouchable', icon: 'shield', name: 'Intouchable', desc: 'Gagne un combat sans prendre un seul coup.', kind: 'fightMax', stat: 'hitsTaken', max: 0, win: true },
  { id: 'premiere_grace', icon: 'fire', name: 'Premier Coup de grâce', desc: 'Place un Coup de grâce.', kind: 'fight', stat: 'supers', min: 1 },
  { id: 'grace_finale', icon: 'fire', name: 'Le coup de grâce', desc: 'Envoie un boxeur au tapis avec un Coup de grâce.', kind: 'fight', stat: 'superKO', min: 1 },
  { id: 'gants_feu', icon: 'fire', name: 'Gants en feu', desc: 'Remplis la flèche du Coup de grâce.', kind: 'fight', stat: 'litUp', min: 1 },
  { id: 'pyromane', icon: 'fire', name: 'Pyromane', desc: 'Touche 50 fois avec les gants en feu.', kind: 'total', stat: 'fireHits', min: 50 },
  { id: 'contre', icon: 'bolt', name: 'Maître du contre', desc: 'Réussis 8 contres dans un même combat.', kind: 'fight', stat: 'counters', min: 8 },
  { id: 'esquive', icon: 'wind', name: 'Comme une ombre', desc: 'Réussis 5 esquives parfaites dans un même combat.', kind: 'fight', stat: 'perfectDodges', min: 5 },
  { id: 'combo', icon: 'glove', name: 'Rafale', desc: 'Enchaîne 8 coups sans être interrompu.', kind: 'fight', stat: 'maxCombo', min: 8 },
  { id: 'chirurgien', icon: 'target', name: 'Chirurgien', desc: 'Touche 3 fois le point faible dans un même combat.', kind: 'fight', stat: 'weakSpots', min: 3 },
  { id: 'remontada', icon: 'heart', name: 'Remontada', desc: 'Gagne après être allé au tapis.', kind: 'fight', stat: 'knockedDown', min: 1, win: true },
  { id: 'second_souffle', icon: 'heart', name: 'Second souffle', desc: 'Récupère 25 points de vie pendant que l’adversaire est au sol.', kind: 'fight', stat: 'recovered', min: 25 },
  { id: 'marathon', icon: 'clock', name: 'Marathon', desc: 'Gagne un combat au troisième round.', kind: 'fight', stat: 'round', min: 3, win: true },
  { id: 'cirque', icon: 'duck', name: 'Quel cirque !', desc: 'Assiste à 10 incidents loufoques.', kind: 'total', stat: 'gags', min: 10 },
  { id: 'collection', icon: 'duck', name: 'Collectionneur de gags', desc: 'Assiste à 12 incidents loufoques différents.', kind: 'distinctGags', min: 12 },
  { id: 'rideau', icon: 'legend', name: 'Rideau !', desc: 'Bats Paillettes, le showman.', kind: 'beat', opp: 'sasha' },
  { id: 'demolisseur', icon: 'legend', name: 'Démolisseur démoli', desc: 'Bats le Bulldozer.', kind: 'beat', opp: 'gus' },
  { id: 'montagne', icon: 'legend', name: 'Déplacer la montagne', desc: 'Bats l’Avalanche.', kind: 'beat', opp: 'bjorn' },
  { id: 'calcul', icon: 'legend', name: 'Erreur de calcul', desc: 'Bats l’Algorithme.', kind: 'beat', opp: 'ada' },
  { id: 'heritier', icon: 'legend', name: 'Héritier détrôné', desc: 'Bats le Fils du Roi.', kind: 'beat', opp: 'rafael' },
  { id: 'the', icon: 'legend', name: 'Thé renversé', desc: 'Bats la Grand-Mère.', kind: 'beat', opp: 'tess' },
  { id: 'lumiere', icon: 'legend', name: 'Lumière !', desc: 'Bats Néon Rouge.', kind: 'beat', opp: 'kiro' },
  { id: 'lion', icon: 'crown', name: 'Cœur de lion', desc: 'Bats le Vieux Lion.', kind: 'beat', opp: 'sam' },
];
