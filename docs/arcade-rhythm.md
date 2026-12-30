# Rythme arcade — révision originale Coup de grâce

Base : `feature/gameplay-improvements` (3d5c741). Cette révision conserve le moteur frontal à 60 Hz, les 49 boxeurs originaux, leurs coups, phases et points faibles, les 13 Coups de grâce, l'endurance, les éléments et les règles spéciales. Aucun code, sprite, combat ou timing d'un jeu tiers n'est importé.

## Combat solo
- **Facile / Normal** : parcours répétable des motifs définis pour chaque phase, dans l'ordre de la fiche. Une condition non satisfaite est sautée. Le curseur reprend au premier motif lors du changement de phase, d'un round ou d'une chute adverse. Les attentes ne reçoivent plus de jitter aléatoire sur ces niveaux. Les comportements réactifs (parade, miroir, riposte au blocage, garde) ainsi que les incidents comiques existants restent possibles : un combat complet n'est pas forcément identique après des entrées différentes.
- **Difficile / Expert** : tirage pondéré, feintes, variations de vitesse, lecture des habitudes et combos supplémentaires restent actifs.
- **Défense précise** : un évitement réussi avec un mouvement récent, y compris en se baissant, donne la riposte rapide si le coup est le dernier de sa chaîne. Le retour offensif est possible à partir de la 7e image de l'esquive latérale ou de la 9e de la baisse (à 60 Hz, hors glissade). Les animations ordinaires ont gardé leurs timings. Une esquive parfaite empêche le suivi aléatoire ajouté par la difficulté, mais ne supprime jamais une chaîne inscrite dans la fiche.
- **Ouvertures** : après un coup final évité, la récupération prend en compte l'état réel du joueur et la préparation du poing. La marge de riposte supplémentaire est de 18, 13, 9 ou 6 images selon la difficulté. Un suivi aléatoire après une défense non parfaite demeure possible en Difficile/Expert. La garde garde son coût en santé et sa fenêtre réduite.
- **Feedback** : RIPOSTE ! s'affiche pendant la fenêtre effectivement ouverte, sur Godot et le web. Cette opportunité est perdue lors d'une attaque adverse suivante, d'une nouvelle défense, d'une frappe manquée/bloquée, d'une activation spéciale ou d'une chute.
- **Combos** : une série expire après 36 images actives sans touche, ne vieillit pas pendant le hit-stop et s'interrompt lors d'une frappe manquée/bloquée, d'un impact adverse ou d'une chute. Ce compteur n'est plus une accumulation arbitraire entre les échanges.
- Le mode duel utilise toujours les mêmes fenêtres de cancel qu'avant. Le rythme solo est activé dans Match, pas dans Duel.

## Réglages
`src/data/difficulty.js` : learnable, punishWindow. `src/data/tuning.js` : counter.quickDodge, quickDuck, comboGap. Les JSON Godot sont générés par `node tools/export-data.mjs`.

## Vérifications du 30/12/2026
- `npm test` : 137 tests réussis, dont 7 nouveaux.
- `node tools/gameplay-audit.mjs` : 196/196 victoires du bot tactique dans chacun des quatre niveaux, 784 au total. Martelage simple : 6/49 en Normal, 0/49 en Expert. Aucun impact forcé détecté après hit-stun par cet audit.
- `node tools/parity.mjs` et Godot 4.8 headless `--script res://tests/parity.gd` : 12 369 lignes identiques sur 163 scénarios (98 Normal, 49 Expert, 13 savon, 3 duels). Godot a été testé dans un projet temporaire contenant exactement les scripts et données du cœur, sans la scène ou les ressources graphiques.
- Les bots connaissent les attaques et le moment de l'impact : ce n'est pas une mesure de la difficulté humaine. Le ressenti et le HUD n'ont pas encore été vérifiés sur un appareil iOS/Android, ni avec une manette physique. Pas de compilation IPA/APK dans cette révision.

## Essai à la manette
Commencer par Métronome (Normal), attendre le signal de préparation, esquiver tard, puis frapper immédiatement; comparer avec une esquive précoce ou une garde. Tester ensuite des chaînes explicites sur les adversaires avancés, et Expert pour les feintes. Vérifier la lisibilité de l'indication de riposte sur téléphone avant fusion.
