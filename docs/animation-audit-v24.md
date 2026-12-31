# Coup de Grâce HD — audit des 49 adversaires, version 2.4

Contrôle visuel du moteur Godot : 343 poses avant modification (7 × 49), 441 poses après (9 × 49). Les images montrent les poses réelles de BoxerView, pas des maquettes. Les signatures sont liées aux états de combat et aux vrais instants de contact à 60 Hz. Les règles et dégâts sont conservés.

## Contrôle par adversaire

| # | Adversaire | Attaque | Retouche individuelle |
|---:|---|---|---|
| 1 | Métronome | Tac | Pauses métronomiques puis crochet sec; raccorder les bas de short bleus. |
| 2 | Fjord | Marée | Appui ramassé, attaque corps descendante; mollets plus fins. |
| 3 | Pâtissier | Rouleau | Lever le rouleau, engager les deux épaules et amortir sur les genoux. |
| 4 | Tacón | Remate | Pivot dansant et uppercut ascendant; supprimer les écarts de teint. |
| 5 | Kangourou | Super Boing | Chambre du genou, bond court et jambe déjà dessinée conservée. |
| 6 | Roller | Coup de patin | Glissement latéral sur les patins, vraie silhouette de patin à roues. |
| 7 | Grosses Bottes | Coup de botte | Grosse botte à l'impact, soutien stable et chaussures lourdes. |
| 8 | Dino | Météorite | Coup de semelle verte; pas de tissu marron incohérent. |
| 9 | Nez Rouge | Grosse godasse | Chambre haute, rebond burlesque et chaussure rouge constante. |
| 10 | Magicien | Le tour de la Scie | Retrait illusionniste, glissade des épaules et pantalon violet cohérent. |
| 11 | Chut | Vitre invisible | Arrêt net façon mime; mains levées puis frapper sans glissement de jambe. |
| 12 | Extra Piquant | Piment fort | Montée du genou peinte puis ruée des deux gants; appuis chauds. |
| 13 | Le Fantôme | Traversée | Lévitation lisible, tissu de fantôme uniforme; aucun mollet couleur chair. |
| 14 | La Momie | Sarcophage | Préparation croisée et chute raide des gants; bandages sur les deux jambes. |
| 15 | Croc | Morsure | Piqué de cape, peau lavande stable et chaussures noires. |
| 16 | Le Chevalier | Masse d’armes | Jambes d'armure bronze et inertie lourde de masse. |
| 17 | Trois Étoiles | Au flambé ! | Montée des deux poings puis véritable écrasement vers le bas. |
| 18 | Gros Bébé | Roulade | Repli en boule puis roulement avant; jambes moins sculptées. |
| 19 | Aspirator | Aspiration | Sortie télescopique nette et métal gris uniforme dans chaque pose. |
| 20 | La Savate | La savate | Coup de pantoufle fouetté; chaussure rose et jambe de soutien visible. |
| 21 | Mal de Mer | Coup d’ancre | Roulis puis frappe d'ancre, pieds séparés, peau uniforme. |
| 22 | Bulle | Semelle de plomb | Lourde combinaison bronze, amortissement et appui massif. |
| 23 | Bonhomme des Neiges | Avalanche | Armement des deux poings puis avalanche descendante, fourrure blanche uniforme. |
| 24 | Apesanteur | Comète | Saut léger, entrée orbitale et descente; mêmes bottes argentées. |
| 25 | Court-Circuit | Bobine Tesla | Bobine à deux temps, flexion électrique et fin de frappe lisible. |
| 26 | Boum-Boum | LE DROP | Temps fort et double drop, appuis symétriques et peau marron stable. |
| 27 | Miel | Essaim | Petits battements avant la ruée d'essaim; mollets de sportive cohérents. |
| 28 | Câlin | Gros câlin | Bras ouverts, fermeture des gants et retour lent, fourrure stable. |
| 29 | Le Patron | Clé de bras réglementaire | Main ouverte puis saisie des deux bras; signal clair de prise. |
| 30 | Doc Volt | Décharge | Montée en tension progressive sur longue préparation puis arc vertical. |
| 31 | Reflet | Riposte | Jab éclair sans grand appel; même teinte des deux jambes. |
| 32 | Toro | Charge | Corps bas, ruée directe puis freinage marqué. |
| 33 | La Parade | Estocade | Estocade précise sur appui étroit, pas de muscles surdimensionnés. |
| 34 | Banquise | Stalactite | Ralentissement d'appel puis ascension glacée, teint nordique stable. |
| 35 | Boomerang | Boomerang | Rotation du crochet, retour circulaire visible et chaussures orange. |
| 36 | Le Notaire | Tampon | Tampon brutal vertical, jambes chair et chaussures sobres. |
| 37 | Cóndor | Piqué | Vrai piqué aérien: genoux déjà dessinés, jambes repliées et atterrissage. |
| 38 | Éclair | Tonnerre | Charge basse puis éclair vertical; deux jambes ton chair identique. |
| 39 | Titan | Conteneur | Déplacement pesant et double gant, appuis plus larges et inertie. |
| 40 | Vesper | Minuit | Retrait discret, attaque minuit glissée, pas de jambe décolorée. |
| 41 | L’Impératrice | Couronne | Appel royal haut puis véritable frappe couronne descendante. |
| 42 | Paillettes | Coup de projecteur | Déhanchement spectaculaire et projection lumineuse; jambes sans dorure. |
| 43 | Bulldozer | Démolition | Accélération lourde depuis garde basse et arrêt net. |
| 44 | Avalanche | Avalanche | Deux poings levés et avalanche vers le bas, appuis larges. |
| 45 | Algorithme | Calcul | Appel précis en deux temps, uppercut rapide sans tremblement inutile. |
| 46 | Fils du Roi | Héritage | Grand appel au-dessus de la tête, impact en diagonale, chaussures rouges. |
| 47 | Grand-Mère | Rouleau à pâtisserie | Balancier de grand-mère, moulinet descendant et posture stable. |
| 48 | Néon Rouge | Aube | Charge nerveuse, frappe ascendante explosive et appui ferme. |
| 49 | Le Vieux Lion | Crinière d’acier | Double frappe en puissance, garde digne, genoux amortissant le retour. |

## Risques et vérifications

- 49 profils, 45 modes de mouvement, 421 attaques contrôlées par les tests existants.
- Dix nouvelles poses illustrées : Métronome, Toro, Impératrice, Trois Étoiles, Bonhomme des Neiges. Les autres poses existantes sont conservées et animées avec les nouveaux profils.
- Les deux disparitions de certains personnages pendant l’armement sont une mécanique existante (attaque de téléportation), pas un sprite manquant.
- Le rendu de bureau ne remplace pas un essai sur AYN Odin 3 ou Android. Les jambes sont encore un ensemble articulé généré en temps réel, pas une planche entièrement dessinée à la main.
- Aucun sprite ni personnage de Nintendo n’est incorporé. Les inspirations sont les principes de lisibilité, anticipation et contre-attaque des jeux de boxe arcade.
