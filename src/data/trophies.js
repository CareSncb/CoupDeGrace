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
 *  - record {key, min}     a value of the save reaches min (a list or a table: its size)
 *    (tourBest, survieBest, miniBest, dailyStreak, coins, beaten = album cards, gold = gold cards)
 * Fight stats also: hard (fought in Difficile or Expert), expert (fought in Expert), mirror (fought
 * in the mirror), frostHits (ice hits), shocks (lightning shocks), armFreed (shook a locked arm free),
 * oppSlips (he fell on the soap), finishes (record: the KO finishes seen, a list in the save).
 */
export const TROPHIES = [
  { id: 'premier_pas', icon: 'glove', name: 'Premier pas', desc: 'Gagne ton premier combat.', kind: 'wins', n: 1 },
  { id: 'bronze', icon: 'belt', name: 'Ceinture de Bronze', desc: 'Bats tous les boxeurs du circuit Bronze.', kind: 'beatAll', circuit: 'bronze' },
  { id: 'argent', icon: 'belt', name: 'Ceinture d’Argent', desc: 'Bats tous les boxeurs du circuit Argent.', kind: 'beatAll', circuit: 'argent' },
  { id: 'or', icon: 'belt', name: 'Ceinture d’Or', desc: 'Bats tous les boxeurs du circuit Or.', kind: 'beatAll', circuit: 'or' },
  { id: 'champion', icon: 'crown', name: 'Champion du monde', desc: 'Bats l’Impératrice.', kind: 'beat', opp: 'imperia' },
  { id: 'pantheon', icon: 'star', name: 'Panthéon', desc: 'Bats les huit Légendes.', kind: 'beatAll', circuit: 'legendes' },
  { id: 'phare', icon: 'lighthouse', name: 'Lieu de légende', desc: 'Termine le mode histoire : bats l’Arbitre.', kind: 'story', n: 49 },
  { id: 'tableau', icon: 'star', name: 'Tableau de chasse', desc: 'Bats tous les boxeurs du jeu.', kind: 'beatAll', circuit: '*' },
  { id: 'sauvage', icon: 'belt', name: 'Ceinture Sauvage', desc: 'Bats les quatre bagarreurs du circuit Sauvage.', kind: 'beatAll', circuit: 'sauvage' },
  { id: 'boing', icon: 'wind', name: 'Boing boing', desc: 'Bats Kiki le Kangourou.', kind: 'beat', opp: 'kiki' },
  { id: 'freins', icon: 'wind', name: 'Coup de frein', desc: 'Bats Zaza la Roller.', kind: 'beat', opp: 'zaza' },
  { id: 'timber', icon: 'glove', name: 'Timber !', desc: 'Bats Gaspard Grosses Bottes.', kind: 'beat', opp: 'gaspard' },
  { id: 'extinction', icon: 'crown', name: 'Extinction', desc: 'Bats Rex le Dino.', kind: 'beat', opp: 'rex' },
  { id: 'foraine', icon: 'belt', name: 'Roi de la fête', desc: 'Bats les quatre forains de la Fête Foraine.', kind: 'beatAll', circuit: 'foraine' },
  { id: 'pouet', icon: 'duck', name: 'Pouet pouet', desc: 'Bats le Clown Pouet.', kind: 'beat', opp: 'pouet' },
  { id: 'tour_magie', icon: 'star', name: 'Le tour est joué', desc: 'Bats le Grand Abracadabra.', kind: 'beat', opp: 'abraca' },
  { id: 'silence', icon: 'wind', name: 'Silence, on cogne', desc: 'Bats Mime Silence.', kind: 'beat', opp: 'mime' },
  { id: 'piquant', icon: 'fire', name: 'Extra piquant', desc: 'Bats El Taco.', kind: 'beat', opp: 'taco' },
  { id: 'frisson', icon: 'belt', name: 'Même pas peur', desc: 'Bats les quatre monstres du Circuit Frisson.', kind: 'beatAll', circuit: 'frisson' },
  { id: 'fantome', icon: 'wind', name: 'Chasseur de fantôme', desc: 'Bats Boo le Fantôme.', kind: 'beat', opp: 'boo' },
  { id: 'momie', icon: 'target', name: 'Déroulée', desc: 'Bats Bandelette la Momie.', kind: 'beat', opp: 'momie' },
  { id: 'aube', icon: 'heart', name: 'Le lever du jour', desc: 'Bats le Comte Dracoule.', kind: 'beat', opp: 'dracoule' },
  { id: 'huile', icon: 'shield', name: 'Un peu d’huile', desc: 'Bats Sire Rouillé.', kind: 'beat', opp: 'rouille' },
  { id: 'chef', icon: 'fire', name: 'À point', desc: 'Bats le Chef Flambé.', kind: 'beat', opp: 'flambe' },
  { id: 'dodo', icon: 'heart', name: 'Au dodo !', desc: 'Bats Bébé Costaud.', kind: 'beat', opp: 'bebe' },
  { id: 'bug', icon: 'bolt', name: 'Bug fatal', desc: 'Bats le Robot Ménager 3000.', kind: 'beat', opp: 'robot' },
  { id: 'mamie', icon: 'crown', name: 'Au lit, Mamie !', desc: 'Bats Mamie Pantoufle.', kind: 'beat', opp: 'pantoufle' },
  { id: 'maison', icon: 'belt', name: 'Maître de maison', desc: 'Bats les quatre boxeurs d’À la Maison.', kind: 'beatAll', circuit: 'maison' },
  { id: 'aventure', icon: 'belt', name: 'Grand explorateur', desc: 'Bats les quatre aventuriers de la Grande Aventure.', kind: 'beatAll', circuit: 'aventure' },
  { id: 'matelot', icon: 'wind', name: 'Terre en vue', desc: 'Bats le Capitaine Moussaillon.', kind: 'beat', opp: 'capitaine' },
  { id: 'abysses', icon: 'shield', name: 'Remonté à la surface', desc: 'Bats Scaphandre.', kind: 'beat', opp: 'scaphandre' },
  { id: 'atchoum', icon: 'wind', name: 'À tes souhaits !', desc: 'Bats le Yéti Frisquet.', kind: 'beat', opp: 'yeti' },
  { id: 'houston', icon: 'star', name: 'Houston, on a gagné', desc: 'Bats Cosmo.', kind: 'beat', opp: 'cosmo' },
  { id: 'bizarre', icon: 'belt', name: 'Vraiment bizarre', desc: 'Bats les quatre boxeurs du circuit Bizarre-Bizarre.', kind: 'beatAll', circuit: 'bizarre' },
  { id: 'eureka', icon: 'bolt', name: 'Eurêka !', desc: 'Bats le Prof Électron.', kind: 'beat', opp: 'electron' },
  { id: 'disque', icon: 'target', name: 'Fin du set', desc: 'Bats DJ Wub.', kind: 'beat', opp: 'wub' },
  { id: 'reine', icon: 'crown', name: 'Piqûre de rappel', desc: 'Bats la Reine Bzzz.', kind: 'beat', opp: 'bzzz' },
  { id: 'calin', icon: 'heart', name: 'Pas de câlin', desc: 'Bats Gros Nounours.', kind: 'beat', opp: 'nounours' },
  { id: 'arbitre', icon: 'legend', name: 'Le dernier mot', desc: 'Bats l’Arbitre, le boss secret.', kind: 'beat', opp: 'arbitre' },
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
  { id: 'survivant', icon: 'heart', name: 'Survivant', desc: 'Gagne 3 combats de suite en Survie.', kind: 'record', key: 'survieBest', min: 3 },
  { id: 'increvable', icon: 'heart', name: 'Increvable', desc: 'Gagne 10 combats de suite en Survie.', kind: 'record', key: 'survieBest', min: 10 },
  { id: 'globe_trotter', icon: 'star', name: 'Globe-trotter', desc: 'Gagne 10 combats dans une même Tournée.', kind: 'record', key: 'tourBest', min: 10 },
  { id: 'fidele', icon: 'target', name: 'Fidèle au poste', desc: 'Réussis le Défi du jour 7 jours de suite.', kind: 'record', key: 'dailyStreak', min: 7 },
  { id: 'poings_rapides', icon: 'glove', name: 'Poings rapides', desc: 'Marque 20 points au Punching-ball.', kind: 'record', key: 'miniBest', min: 20 },
  { id: 'poings_foudre', icon: 'bolt', name: 'Poings de foudre', desc: 'Marque 50 points au Punching-ball.', kind: 'record', key: 'miniBest', min: 50 },
  { id: 'collectionneur', icon: 'star', name: 'Collectionneur', desc: 'Gagne 10 cartes dans l’album.', kind: 'record', key: 'beaten', min: 10 },
  { id: 'grand_album', icon: 'crown', name: 'Album presque plein', desc: 'Gagne 40 cartes dans l’album.', kind: 'record', key: 'beaten', min: 40 },
  { id: 'or_massif', icon: 'belt', name: 'Or massif', desc: 'Gagne 5 cartes en or.', kind: 'record', key: 'gold', min: 5 },
  { id: 'tresor', icon: 'legend', name: 'Le trésor', desc: 'Gagne 20 cartes en or.', kind: 'record', key: 'gold', min: 20 },
  { id: 'sans_pitie', icon: 'fire', name: 'Sans pitié', desc: 'Gagne un combat en Difficile.', kind: 'fight', stat: 'hard', min: 1, win: true },
  { id: 'gaucher', icon: 'shield', name: 'De l’autre côté', desc: 'Gagne un combat en mode Miroir.', kind: 'fight', stat: 'mirror', min: 1, win: true },
  { id: 'tirelire', icon: 'heart', name: 'Tirelire pleine', desc: 'Aie 1000 pièces en même temps.', kind: 'record', key: 'coins', min: 1000 },
  { id: 'souple', icon: 'shield', name: 'Souple comme un chat', desc: 'Esquive 15 tomates en une partie.', kind: 'record', key: 'dodgeBest', min: 15 },
  { id: 'matador', icon: 'star', name: 'Matador', desc: 'Esquive 40 tomates en une partie.', kind: 'record', key: 'dodgeBest', min: 40 },
  { id: 'ressort', icon: 'bolt', name: 'Monté sur ressorts', desc: 'Marque 30 points à Relève-toi !', kind: 'record', key: 'getupBest', min: 30 },
  { id: 'phenix', icon: 'fire', name: 'Le phénix', desc: 'Marque 70 points à Relève-toi !', kind: 'record', key: 'getupBest', min: 70 },
  { id: 'fashion', icon: 'crown', name: 'Fashion victime', desc: 'Achète 10 choses dans la boutique.', kind: 'record', key: 'owned', min: 10 },
  { id: 'expert', icon: 'crown', name: 'Niveau Expert', desc: 'Gagne un combat en Expert.', kind: 'fight', stat: 'expert', min: 1, win: true },
  { id: 'patron', icon: 'crown', name: 'Le patron, c’est moi', desc: 'Bats l’Arbitre, le boss final.', kind: 'beat', opp: 'arbitre' },
  { id: 'debloque', icon: 'bolt', name: 'Bras libéré', desc: 'Secoue ton bras bloqué jusqu’à le libérer, et gagne.', kind: 'fight', stat: 'armFreed', min: 1, win: true },
  { id: 'banquise', icon: 'star', name: 'Banquise', desc: 'Touche 12 fois avec les gants de glace dans un combat.', kind: 'fight', stat: 'frostHits', min: 12 },
  { id: 'court_jus', icon: 'bolt', name: 'Court-jus', desc: 'Électrocute 3 fois ton adversaire dans un combat.', kind: 'fight', stat: 'shocks', min: 3 },
  { id: 'patinoire', icon: 'star', name: 'Patinoire', desc: 'Fais tomber 3 fois ton adversaire sur le savon.', kind: 'fight', stat: 'oppSlips', min: 3 },
  { id: 'finisseur', icon: 'fire', name: 'Grand finisseur', desc: 'Vois les 6 façons de finir un combat (toupie, glace, foudre…).', kind: 'record', key: 'finishes', min: 6 },
];
