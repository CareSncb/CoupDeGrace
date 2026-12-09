# 03 — Mécaniques : l'original, puis notre version

Étiquettes de source :
- **[ROM]** vérifié dans le fichier (voir `02-analyse-rom.md`).
- **[OBS]** connaissance générale du jeu original, **non vérifiée** dans la ROM (à mesurer en émulateur).
- **[CDG]** décision de conception de *Coup de Grâce* (notre jeu).

## 1. Principes de l'original (le « pourquoi c'est bon »)

| Principe | Source |
|---|---|
| Vue frontale : le joueur est vu de dos, transparent ou décalé pour ne pas masquer l'adversaire | [OBS] |
| Attaque : poing gauche / droit, au corps par défaut, au visage avec Haut | [OBS] |
| Défense : esquive gauche / droite, garde, se baisser | [OBS] |
| Chaque attaque adverse est **annoncée** par un signal (pose, clignotement, son) : le combat est un jeu de lecture | [OBS] |
| Certaines attaques ne se bloquent pas, il faut les esquiver du bon côté | [OBS] |
| Après une esquive réussie, l'adversaire est ouvert : la **contre-attaque** est la source principale de dégâts | [OBS] |
| Frapper un adversaire en garde fait rebondir le coup et l'adversaire riposte : marteler est puni | [OBS] |
| Une jauge spéciale se remplit en frappant et se vide quand on est touché ; pleine, elle permet un coup spécial | [OBS] |
| Knock-down avec compte ; le joueur au sol se relève en martelant les boutons | [OBS] |
| Un combat = un round chronométré ; plusieurs knock-downs mettent fin au combat | [OBS], valeurs exactes incertaines |
| Quatre circuits de quatre adversaires, difficulté croissante | [OBS] |
| Records de temps sauvegardés | [OBS], cohérent avec la SRAM sur pile [ROM] |
| Logique cadencée à l'image (60 Hz) | [ROM] (NMI ; la cadence exacte de la logique reste à confirmer) |

## 2. Notre système de combat  [CDG]

Toute la logique tourne à **60 images/seconde fixes** ; les durées sont en images. Les valeurs sont dans
`src/data/tuning.js` et `src/data/opponents/*.js`, jamais dans le moteur.

### Commandes (clavier AZERTY / QWERTY, manette)
| Action | Clavier | Manette |
|---|---|---|
| Esquive gauche / droite | ← / → | croix ou stick ← / →, ou L1 / R1 |
| Garde (maintenir) | ↓ | croix ou stick ↓ |
| Se baisser | Espace | Y ou L2 |
| Poing gauche / droit (corps) | X / C | X / A |
| … au visage | ↑ maintenu + X / C | ↑ maintenu + X / A |
| Coup spécial | V | B ou R2 |
| Pause | Échap / P | Start |
| Abandonner (en pause) | Q | Select |
| Menus : valider / retour | Entrée / Échap | A / B |

Dès qu'une manette sert, les textes d'aide affichent ses boutons au lieu des touches. Sur Android (AYN Odin 3
et autres consoles portables), l'appli lit les commandes intégrées elle-même et les passe au jeu
(`window.__nativePad`) : le bouton B ne se transforme jamais en « retour » Android, et le geste retour met en pause.

Les ordres sont **mémorisés 8 images** : appuyer un peu trop tôt (pendant la fin d'une esquive) exécute
l'action dès que possible. C'est ce qui rend les commandes « collantes » et réactives.

### Le joueur
| État | Images | Effet |
|---|---|---|
| Coup de poing | 4 démarrage, 2 actif, 10 récupération | Annulable en esquive pendant la récupération si le coup a touché |
| Coup bloqué | 24 de recul | **Vulnérable** ; l'adversaire peut riposter |
| Esquive | 22 (protégé images 2 à 16) | Annulable en coup de poing à partir de l'image 12 (contre rapide) |
| Se baisser | 24 (protégé images 2 à 18) | Évite les attaques hautes, pas les uppercuts ni les coups au corps |
| Garde | dès 2 images | Divise les dégâts des attaques blocables ; coûte de l'endurance |
| Touché | 18 d'étourdissement | Vide un tiers de la jauge spéciale |

**Endurance** (anti-martelage) : un coup qui touche ne coûte rien, un coup dans le vide coûte 4, un coup
bloqué 10, une garde qui encaisse 6. À zéro, le joueur est **essoufflé** 90 images : il ne peut plus frapper.
Elle remonte quand on ne frappe pas.

**Jauge spéciale** : 3 charges. Coup normal +8, contre +25, esquive parfaite +6. Coup spécial = 1 charge,
dégâts élevés, 10 images de démarrage : l'adversaire en garde peut encore le bloquer → il faut le placer
pendant une ouverture.

### L'adversaire (piloté par les données)
États : garde haute / garde basse / télégraphe / attaque / récupération (**ouvert**) / feinte / touché /
**sonné** / provocation (ouvert) / au sol / se relève.

- **Garde** : haute ou basse, elle alterne selon son style ; frapper la zone non protégée touche.
- **Contre** : toucher l'adversaire pendant la première partie de son télégraphe interrompt l'attaque,
  dégâts ×2, jauge +25, et peut le **sonner** (longue ouverture).
- **Protection anti-enchaînement** : après N coups d'affilée (donnée par adversaire), il se couvre et
  riposte immédiatement.
- **Lisibilité** : chaque attaque a un signal ; lueur **blanche** = blocable, **rouge** = à esquiver.

### Knock-down, rounds, décision
- Santé de l'adversaire à zéro → **knock-down**, compte jusqu'à 10. Il se relève à un compte prévu par ses
  données, avec une santé de plus en plus faible. **3 knock-downs dans un round = KO technique.**
- Joueur au sol : marteler les poings remplit une jauge de relevage, plus lourde à chaque chute.
- 3 rounds de 2 minutes. Au terme : **décision aux points** (coups portés, contres, knock-downs).

### Ressenti
Arrêt sur image à l'impact (4 images normal, 8 contre, 12 spécial, 24 knock-down), tremblement de caméra
proportionné, ralenti au knock-down, étincelles, lignes de vitesse. Les effets ne masquent jamais
l'adversaire ni ses signaux.
