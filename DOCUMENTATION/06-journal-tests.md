# 06 — Journal des tests et décisions (phase 3)

## 2026-12-09 — Prototype « Métronome »

### Tests automatiques (`npm test`) : 12/12 réussis
Esquive du bon / mauvais côté, crochet non blocable, garde, rebond du coup bloqué et essoufflement à force
de marteler, contre pendant l'appel (sonné), coup trop tard (bras engagé = bloqué), garde alternée
haut/bas, mémoire des commandes, protection anti-enchaînement, knock-down / compte / relevage / KO
technique, relevage du joueur en martelant, déterminisme (même graine = même combat), combat complet
d'un robot jusqu'à la fin.

### Vérifié dans le navigateur (captures prises pendant la session)
Écran titre, fiche de l'adversaire, combat, signal rouge du crochet, contre avec « CONTRE ! » et public
debout, knock-down et compte, relevage avec 70 % de santé, KO technique, écran de résultat. Console sans erreur.

### Bugs trouvés et corrigés
1. La mémoire des commandes vieillissait pendant l'arrêt sur image : une esquive pressée pendant
   l'impact était perdue. → Elle ne vieillit plus pendant l'arrêt sur image.
2. Le boxeur au sol restait figé (son horloge d'animation ne tournait pas pendant le compte). → Corrigé.
3. Plantage du rendu si l'adversaire récupérait sans attaque en cours. → Pose par défaut.
4. Signal rouge trop discret. → Halo + anneau qui se resserre jusqu'à l'impact.
5. Coudes de l'adversaire pliés vers l'intérieur ; joueur masquant trop le ventre adverse. → Corrigés.

### Reste à faire / connu
- Valeurs de l'original non mesurées (voir `02-analyse-rom.md`).
- Le bras du joueur qui frappe est un peu long quand il vise le visage.
- Pas encore de commandes tactiles.

## 2026-12-09 — Restylage « arcade »

Demande : se rapprocher de la sensation visuelle des jeux de boxe arcade des années 90, sans reprendre
ni personnage, ni sprite, ni le look d'un jeu existant.

Ce qui a changé (`src/render/`) :
- **Aplats de couleur** : une teinte de base, une ombre dure (lumière en haut à gauche), reflets blancs,
  contours noirs épais. Plus aucun dégradé sur les corps.
- **Grosse tête expressive** (`look.headScale`) : sourcils en biseau, paupières lourdes, gros nez, bouche
  qui montre les dents ; la tête s'écrase sous l'impact (`squish`).
- **Animation pose par pose** : ressorts très raides qui dépassent légèrement leur cible, et adversaire
  affiché « en deux » (chaque pose tenue deux images), comme une animation dessinée.
- **Anticipations exagérées** : élan plus large pour chaque coup (crochet armé très loin, uppercut plongeant).
- **Traînées** derrière les gants rapides (gants fantômes).
- **Réaction aux coups = pose-clé tenue** ~0,12 s puis relâchée : tête rejetée et écrasée, ou corps plié.
- **Cadrage** : adversaire géant (échelle 1,35, tête au tiers haut), joueur plus grand en silhouette
  semi-transparente dessinée hors écran puis posée à 62 % d'opacité ; jauge déplacée en bas à gauche.

Vérifié dans le navigateur : garde, armé du crochet (signal rouge), coup au visage et réaction. Tests 12/12.

## Circuits Bronze et Argent (8 boxeurs) et techniques spéciales

**Nouvelles mécaniques adverses** (`opponent-ai.js`, `match.js`) :
- garde `random` (Fjord) et `adaptive` (Reflet : protège la zone la plus visée de tes 3 derniers coups) ;
- motifs conditionnels `if: { playerGuarding: n }` (La Parade n'attaque que si tu restes en garde) ;
- étape `mirror` (Reflet renvoie ton dernier coup) ;
- étape `taunt` + `heal` (Pâtissier se soigne ; frappé pendant, il est sonné) ;
- `counterMult` (Décharge de Doc Volt : contre ×3,5), `dodgeWindow` (Charge de Toro : esquive au dernier moment), `whiffOpen` (Toro dans les cordes) ;
- `feintsSilent` (Tacón : seules les vraies attaques claquent du talon).

**Techniques du joueur** :
- Coup de grâce à 3 niveaux (I : 1 coup ; II : 2 coups qui traversent la garde ; III : 4 coups qui traversent la garde), qui consomme toutes les charges ;
- Riposte : après une esquive parfaite, le coup suivant fait ×1,6 pendant 45 images.

**Bug d'équilibrage trouvé par le bot** : en martelant un adversaire en état `hit`, il n'y avait pas de limite → combos infinis (KO en 16 s). Corrigé : après `maxCombo` coups, il se couvre. Le bot qui ne fait que marteler perd désormais ; le bot parfait gagne en 30 à 60 s.

**Tests** : 32 tests (`roster.test.mjs` : cohérence des 8 définitions, progression, une mécanique par boxeur, niveaux de super, riposte, combat complet par bot contre chacun).

**Vérification visuelle** : écran des circuits, sélection (silhouettes verrouillées), Pâtissier (toque raccourcie, elle touchait l'horloge), Doc Volt (halo bleu de charge), Toro (charge), Reflet.

## Circuit Or (4 boxeurs)

**Nouvelles mécaniques** :
- `def.stoic` + `cue: 'none'` (Banquise) : pas de halo, élan à 40 %, visage impassible ; seul le souffle (son `breath`) annonce l'attaque ;
- `move.chill` : un coup gelé allonge la récupération de tes poings (`punch.chillRecovery`) ; gants givrés et « GELÉ ! » ;
- `move.chain` (Boomerang) : le coup revient aussitôt de l'autre côté ; esquiver l'aller et le retour la laisse ouverte longtemps ;
- `step.predict` (Le Notaire) : il vise le côté où tu as le plus esquivé (3 dernières esquives, `memory.lastDodges`) et l'annonce dans une bulle ;
- `move.airborne` + anim `dive` (Cóndor) : hors de portée pendant l'envol, le Piqué ne s'évite qu'en se baissant.

**Le Notaire** : le plan prévoyait « adapte sa garde à tes trois derniers coups », mais Reflet (Argent) fait déjà ça ; il lit donc tes esquives à la place.

**Corrections visuelles** : le saut du Cóndor sortait de l'écran (réduit) ; l'horloge masquait les têtes hautes (plus petite, translucide) ; la bulle s'adapte à la longueur du texte.

**Tests** : 41 tests passent. Le bot parfait bat les 12 boxeurs. Une simulation de joueur imparfait (temps de réaction 14 à 26 images, 25 % d'erreurs) donne une courbe irrégulière (Fjord plus dur que Métronome, Toro / La Parade / Cóndor rarement battus). Ce bot est trop grossier pour conclure : une passe d'équilibrage avec de vraies parties est à faire.

## Circuit Platine (4 boss)

**Nouvelles mécaniques** :
- `move.vanish` (Éclair) : pendant les 60 premiers % de l'élan, elle a disparu (intouchable, pas de halo) ; elle réapparaît du côté du gant qui frappe, avec un claquement électrique (son `blink`). Il faut attendre pour réagir ;
- `move.armored` (Titan) : l'élan encaisse les coups (30 % des dégâts, `tuning.armor.chipMult`) sans s'arrêter ; un Coup de grâce brise le blindage (sonné 1,5 × plus longtemps). Halo acier sur le gant qui frappe ;
- `move.quake` + `avoid: []` (Séisme du Titan) : ne s'esquive pas, se pare en garde ; l'écran tremble ;
- `step.dark` (Vesper) : la salle s'éteint ; seuls ses gants phosphorescents (`look.glowGloves`) et les halos restent visibles. La lumière revient quand elle tombe ;
- `move.drain` (Éclipse de Vesper) : un coup reçu vole une charge de jauge de grâce ;
- `step.parry` + `react.parryRiposte` (Impératrice) : gants dorés croisés ; frapper dedans = coup détourné et riposte immédiate (« PARÉ ! ») ; attendre = elle s'ouvre (« OUVERTE ! »). Un Coup de grâce de niveau II ou III traverse la parade.

**Corrections visuelles** : le halo acier couvrait d'abord les deux gants (on ne savait plus de quel côté esquiver) ; la couronne de l'Impératrice touchait l'horloge et ses gants croisés cachaient son visage (taille et pose corrigées).

**Tests** : 50 tests passent (5 nouveaux : disparition, blindage + Coup de grâce, Séisme, noir + vol de jauge, parade). Le bot parfait bat les 16 boxeurs. L'équilibrage avec de vraies parties reste à faire.

## Manette et Android (AYN Odin 3)

- Manette (API Gamepad du navigateur) : L2 se baisser, R2 Coup de grâce, Select abandonner ; A valide et B revient dans les menus. Les textes d'aide passent aux boutons dès qu'une manette sert.
- Appli Android : Capacitor 9 (`android/`), appli plein écran, paysage, écran toujours allumé, déclarée comme jeu. `MainActivity` lit les boutons, la croix, le stick et les gâchettes, et les passe au jeu par `window.__nativePad(nom, appuyé)` ; les événements sont consommés (B ne ferme pas l'appli, pas de double comptage). Le geste retour du système met en pause.
- Construction : `npm run android:apk` (fichier unique → `www/index.html` → `cap sync` → Gradle), avec `JAVA_HOME` sur le JDK d'Android Studio. APK de débogage : `android/app/build/outputs/apk/debug/app-debug.apk`.
- Vérifié : les boutons natifs simulés (`__nativePad`) font avancer les menus dans le navigateur. **Pas encore vérifié sur une vraie Odin 3** (pas d'appareil ici).
