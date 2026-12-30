# Coup de grâce — tous les boxeurs en sprites originaux 16 bits

![Les 49 adversaires du jeu](boxers-roster.png)

## Couverture

Le champion, Métronome, Toro et Impéria conservent leurs 12 vues originales au format 576 × 432. Les 46 autres adversaires ont chacun un atlas indépendant de 16 poses au format 576 × 576 (4 × 4 cases de 144 × 144). Le total est de **50 atlas et 784 poses**, toutes originales pour Coup de grâce.

Les silhouettes, costumes, proportions, gardes, expressions, impacts et gestes signature sont dessinés séparément pour chaque personnage. Aucun sprite d'un autre jeu n'est repris.

![Attaques signatures propres à chaque combattant](boxers-signature.png)

## Jeu réel et animation

Les captures suivantes proviennent du rendu Canvas du moteur réel, lors de véritables impacts calculés par la simulation. Les coups du robot, les bottes de Gaspard, les rollers de Zaza et les charges de Titan utilisent les cases signature de leur atlas.

![Captures du moteur de combat](boxers-gameplay.png)

[Vidéo silencieuse des animations en combat](boxers-combat-preview.mp4)

Pour les nouvelles planches :

| Case | Action |
|---|---|
| 0–1 | Garde haute et basse |
| 2–3 | Préparation et impact du direct |
| 4–5 | Préparation et impact du crochet |
| 6–7 | Préparation et impact de l'uppercut |
| 8–9 | Réaction à un impact tête / corps |
| 10–11 | Ouverture après attaque, étourdissement et chute |
| 12–13 | Préparation et impact de l'attaque signature |
| 14 | Lancer / geste de bras haut |
| 15 | Provocation / victoire spécifique |

Les règles du combat, les attaques et leurs timings à 60 Hz sont inchangés. Les poses sont choisies par le moteur au moment du télégraphe, du contact et de la récupération, avec miroir selon le côté. Les mouvements de caméra, effets, hitstop, étourdissements et KO existants restent actifs. Plusieurs variantes d'un même mouvement peuvent réutiliser une paire de poses, notamment les coups de pied bas et hauts, et la chute utilise la pose d'étourdissement et la transformation existante. Il ne s'agit pas de séquences dessinées image par image à 60 FPS.

- Le moteur web charge les textures du combat à la demande et conserve un cache de cinq textures (le joueur et jusqu’à quatre cartes visibles).
- Godot charge les atlases importés en nearest et utilise les sprites sur le portrait adverse dans le HUD, la sélection, l'album, les modes et les dialogues des boxeurs. Les portraits de personnages hors roster conservent le dessin existant.
- La sélection et le versus web affichent les mêmes sprites que le combat ; les adversaires verrouillés restent des silhouettes et le texte reste net.
- L'ancien rig reste disponible pour les avatars/équipements personnalisés et les règles qui modifient artificiellement les proportions ; le versus personnalisable utilise encore ce rig.
- Le HTML autonome embarque les 50 PNG.

![Sélection des adversaires](boxers-menu-preview.png)

![Présentation avant combat](boxers-versus-preview.png)

## Outils et validation

`tools/boxer-atlas-plan.json` décrit les 46 identités, leurs attaques signature, leurs poses orientées et leur taille. `tools/pack-boxer-atlas.mjs source.png destination.png 4` transforme la planche source en 16 cases transparentes. Les PNG normalisés constituent les ressources d'exécution.

`node tools/sync-boxer-atlases.mjs` actualise les manifestes Godot et web à partir des ressources présentes. `node tools/review-boxer-atlases.mjs` contrôle les cases (alpha, contenu, doublons) et compose les deux planches d'ensemble. `node tools/capture-bitmap-combat.mjs` simule les attaques signature avec le renderer web et produit les images de démonstration ; FFmpeg assemble la vidéo. Les outils de composition requièrent facultativement `@napi-rs/canvas`.

`npm test`, `npm run build`, l'import Godot et le test headless `godot --headless --path godot --script res://tests/bitmap_atlas.gd` valident les ressources et les poses d'attaque reliées aux règles. Les 784 poses non vides et distinctes au sein de leur atlas sont contrôlées. L'affichage réel sur Android ou iPhone reste à tester sur appareil.
