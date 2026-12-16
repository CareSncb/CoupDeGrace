# Audit des combats • Coup de grâce

Référence `master` 4cf60fa. Les lignes ci-dessous renvoient à cette révision. README lu, aucun AGENTS.md ou CLAUDE.md suivi dans Git. Le moteur de combat existe en JavaScript et en GDScript (Godot 4). Les modules de src/data sont la source des JSON de godot/data via `node tools/export-data.mjs`.

## Fonctionnement observé

- Simulations à 60 Hz par accumulateur (src/main.js:89–105, godot/scenes/fight.gd:381–418). Les touches et boutons sont mémorisés entre deux pas. Godot unifie clavier, manette et tactile. La version web lit clavier, manette et pont Android. Le gel suspend le temps et le vieillissement du tampon de 12 pas.
- src/core/player.js:47–177. Un appui au repos démarre au pas courant, le poing touche quatre pas plus tard. Garde et esquive protègent à partir du deuxième pas. Annulation défensive dès le sixième pas du coup, nouvel enchaînement dès le neuvième si le coup porte. Le recul et la sidération retardent la reprise.
- src/core/match.js:102–241 et hit-resolve.js:12–44. Résolution par zone et état, joueur avant IA. Les bonus de contre pendant la préparation et de riposte après esquive parfaite existent déjà. Santé, jauge spéciale, dégâts de garde, faiblesse et équipement sont distincts.
- src/core/match.js:243–354. Trois rounds de 120 secondes actives, relevé par pressions répétées, KO au compte ou arrêt technique après trois chutes dans le round. Décision à la limite. Le web conserve victoires et meilleurs temps dans localStorage (src/save/save.js:17). Godot enregistre aussi histoire, pièces et trophées (godot/core/trophies.gd:23, game_data.gd:234).
- src/core/opponent-ai.js:90–242. Les 49 fiches ont déjà plusieurs phases, des séquences pondérées, des réactions et une identité. Les 421 mouvements ont au moins une défense possible sur le papier. Quatre n’ont aucun flash de gant. En combat libre, les circuits bonus suivent leurs propres déblocages. Le mode histoire inclut les 49 adversaires.

## Diagnostic par gravité

Mesure initiale en simulation, graine 11, un poing gauche haut toutes les quatre images, y compris au compte. Sur 49 combats en Normal, 26 victoires. Le bot de tools/parity.mjs, qui répond avec une précision parfaite mais sans exploiter toutes les faiblesses, gagne 46/49 sur cette graine.

1. **Bloquant — endurance absente.** src/ui/hud.js:91 et src/main.js:148 lisent T.stamina.max et p.stamina.toFixed alors que src/data/tuning.js:5 et src/core/player.js:9 ne les définissent pas. Le premier affichage du combat web peut lever une exception. Aucun coût au martelage.
2. **Élevé — défense perdue.** src/core/player.js:58–66, godot/core/player.gd:80–93. Un coup ou un spécial indisponible écrase une esquive en attente. src/core/match.js:134,143 et godot/core/match.gd:178,188 vident aussi le tampon au blocage adverse, même pour une défense anticipée.
3. **Élevé — rafales sans issue.** src/core/opponent-ai.js:147,241 et godot/core/opponent_ai.gd:275,286. En Normal, 542 annonces réelles sur 995 durent moins de 15 pas, minimum 8. Dans 19 cas la frappe arrive avant la fin du choc plus les deux pas de mise en défense. En Expert, minimum 6 et 29 cas sur 748. Le gel ne change pas ces écarts.
4. **Élevé — tirages liés au rendu.** src/core/opponent-ai.js:50–54 et godot/core/opponent_ai.gd:85–90. Lire une garde aléatoire depuis l’animation consomme le générateur des schémas. Sauter une période au rendu peut donc modifier le combat.
5. **Moyen — apprentissage.** godot/scenes/fight.gd:946–956, src/ui/hud.js:81. Les spéciaux sont annoncés, mais le nom et la couleur ne disent pas toujours quelle défense fonctionne. La vitesse de phase et les variations des modes difficiles peuvent effacer la progression des temps de lecture.
6. **Bloquant sur le HTML autonome.** tools/build-single.mjs:9–12 omettait des modules. L’exécution échouait dès KIKI dans src/data/roster.js:23.
7. **Moyen — difficulté web.** src/main.js:30,58 plafonnait le curseur au troisième niveau et ignorait les modificateurs de défense et de jauge appliqués dans godot/scenes/fight.gd:101.
8. **Moyen — entrée entre deux pas.** src/main.js:102–105 et src/input/input.js:64–72 rejouaient des touches d’interface avec un coup mais pouvaient perdre sa hauteur si ↑ était relâché avant le pas suivant.

## Corrections et limites

| Point | Changement livré | Reste à vérifier |
|---|---|---|
| 1 | En solo, réserve de 100. Un poing coûte 16, plus 12 si la cible est répétée sans repos. Après 24 pas de repos, récupération de 2 par pas, sortie de fatigue à 36. Un coup épuisé conserve 35 % des dégâts, sans gain de jauge ordinaire ni interruption, sauf ouverture spéciale ou riposte. Défense gratuite. | Tester la compréhension de la jauge sur petit écran. Le duel garde son économie propre. |
| 2 | Esquive latérale puis baisse prioritaires sur spécial et poing. Le spécial sans charge ne vole plus une action. Le recul conserve la défense dans la limite du tampon. | Une seule intention en attente. Un coup pris l’efface encore. Tester les doubles appuis physiques. |
| 3 | Plancher par fiche après accélération et variation, y compris les suites. Après un choc forcé, le joueur doit pouvoir activer sa défense à temps. | Les engagements volontaires, glissades et erreurs de direction restent punissables. La marge théorique ne mesure pas la réaction humaine. |
| 4 | Garde issue de la graine et de la période, indépendante des lectures graphiques. | Vérifier les périphériques à 30, 60 et 120 Hz sur matériel. |
| 5 | Le HUD indique garde, esquive ou baisse. En Facile et pour les coups sans flash, il précise le côté valide. Les feintes silencieuses gardent le silence visuel du signal. | Vérifier les superpositions en jeu tactile. Les autres feintes conservent une part de tromperie. |
| 6 | Les 49 adversaires et les projectiles sont inclus dans le fichier autonome. | Démarrage testé avec navigateur simulé, son et navigateur réels à essayer. |
| 7 | Expert sélectionnable sur le web, mêmes modificateurs et mêmes scénarios de parité. | Mesurer les taux de victoire humains par difficulté. |
| 8 | Seules les commandes de combat sont conservées avec la hauteur du coup. La perte de focus vide les touches en attente. | Un bouton de manette pressé et relâché entre deux sondages peut encore échapper au navigateur. |

## Progression et réglages

Le parcours commence par le contre au corps de Métronome, la provocation de Pia, le soin de Brioche à interrompre au visage et le contre haut d’Ixchel. Les variantes demandent ensuite d’attendre une charge ratée (Toro, au corps), de casser une armure avec la jauge (Titan) ou de reconnaître une feinte. Les cinq familles de points faibles reviennent avec des rythmes et zones différents. L’Arbitre conclut sur la provocation. Les fiches conservent noms, séquences, phases, faiblesses et indices. Aucune hypothèse de difficulté strictement croissante sur les 49 duels.

1. Régler READ_FRAMES dans src/data/roster.js (23 à 15 pas en Normal, exportés en readFrames), puis tellOffset dans src/data/difficulty.js (+6, 0, −1, −2). Ce sont des minima, les longues préparations sont conservées.
2. Ajuster stamina.repeat, delay et tiredMult dans src/data/tuning.js puis dodge.perfectWithin, counter.riposteFrames et riposteMult (6, 45, ×1,6). Garder les fenêtres de riposte distinctes du contre en préparation.
3. Relancer `node tools/export-data.mjs` après édition des modules. Ne pas modifier le JSON généré seul.

## Vérification reproductible

- `node --test "tests/unit/**/*.test.mjs"` (commande de npm test) donne 126 réussites. Les tests comparent les 49 JSON à leur source, vérifient les défenses et les annonces des 421 coups, la fin de chaque combat de référence et les durées des états temporisés.
- `node tools/gameplay-audit.mjs` mesure la stratégie fixe sans équipement ni mods additionnels, comme au départ. En Normal, 4 victoires sur 49 contre 26 avant, minimum 15 pas, 0 annonce sous 15 sur 1 016 et 0 reprise forcée détectée. En Expert sans mods additionnels, 0 victoire, minimum 13, 146 annonces sous 15 sur 630 et 0 reprise forcée. Le nombre d’annonces varie avec la durée des combats.
- Comparer `node tools/parity.mjs` et `godot --headless --path godot --script res://tests/parity.gd` hors bannière. 11 997 lignes identiques. Les 163 simulations par moteur se terminent. Normal donne 98 victoires sur 98 (49 adversaires, graines 11 et 12345). Expert avec ses mods donne 43/49, plus 13 combats sur savon et 3 duels simulés. Le bot connaît les états et les durées. Ces résultats prouvent la faisabilité en Normal sur ces graines, pas l’absence de tout blocage possible.
- Essai manuel avec `node tools/build-single.mjs` puis dist/coup-de-grace.html ou avec godot/project.godot. Maintenir ↑ et frapper X contre la garde haute, préparer → juste avant le blocage, puis comparer une rafale haute à une alternance visage/corps. Laisser les gants au repos une seconde. En Facile, suivre la direction puis riposter. Essayer aussi Expert. Aucun test réseau réel ni mesure de latence physique.
