# Audit des combats • Coup de grâce

Référence `master` 4cf60fa. Les lignes ci-dessous renvoient à cette révision. README lu, aucun AGENTS.md ou CLAUDE.md suivi dans Git. Le moteur de combat existe en JavaScript et en GDScript (Godot 4). Les modules de src/data sont la source des JSON de godot/data via `node tools/export-data.mjs`.

## Fonctionnement observé

- Simulations à 60 Hz par accumulateur (src/main.js:89–105, godot/scenes/fight.gd:381–418). Les touches et boutons sont mémorisés entre deux pas. Godot unifie clavier, manette et tactile. La version web lit clavier, manette et pont Android. Le gel suspend le temps et le vieillissement du tampon de 12 pas.
- src/core/player.js:47–177. Un appui au repos démarre au pas courant, le poing touche quatre pas plus tard. Garde et esquive protègent à partir du deuxième pas. Annulation défensive dès le sixième pas du coup, nouvel enchaînement dès le neuvième si le coup porte. Le recul et la sidération retardent la reprise.
- src/core/match.js:102–241 et hit-resolve.js:12–44. Résolution par zone et état, joueur avant IA. Les bonus de contre pendant la préparation et de riposte après esquive parfaite existent déjà. Santé, jauge spéciale, dégâts de garde, faiblesse et équipement sont distincts.
- src/core/match.js:243–354. Trois rounds de 120 secondes actives, relevé par pressions répétées, KO au compte ou arrêt technique après trois chutes dans le round. Décision à la limite. Le web conserve victoires et meilleurs temps dans localStorage (src/save/save.js:17). Godot enregistre aussi histoire, pièces et trophées (godot/core/trophies.gd:23, game_data.gd:234).
- src/core/opponent-ai.js:90–242. Les 49 fiches ont déjà plusieurs phases, des séquences pondérées, des réactions et une identité. Les 421 mouvements ont au moins une défense possible sur le papier. Quatre n’ont aucun flash de gant. Les circuits bonus sont parallèles à la campagne.

## Diagnostic par gravité

Mesure initiale en simulation, graine 11, un poing gauche haut toutes les quatre images, y compris au compte. Sur 49 combats en Normal, 26 victoires. Le bot de tools/parity.mjs, qui répond avec une précision parfaite mais sans exploiter toutes les faiblesses, gagne 46/49 sur cette graine.

1. **Bloquant — endurance absente.** src/ui/hud.js:91 et src/main.js:148 lisent T.stamina.max et p.stamina.toFixed alors que src/data/tuning.js:5 et src/core/player.js:9 ne les définissent pas. Le premier affichage du combat web peut lever une exception. Aucun coût au martelage.
2. **Élevé — défense perdue.** src/core/player.js:58–66, godot/core/player.gd:80–93. Un coup ou un spécial indisponible écrase une esquive en attente. src/core/match.js:134,143 et godot/core/match.gd:178,188 vident aussi le tampon au blocage adverse, même pour une défense anticipée.
3. **Élevé — rafales sans issue.** src/core/opponent-ai.js:147,241 et godot/core/opponent_ai.gd:275,286. En Normal, 542 annonces réelles sur 995 durent moins de 15 pas, minimum 8. Dans 19 cas la frappe arrive avant la fin du choc plus les deux pas de mise en défense. En Expert, minimum 6 et 29 cas sur 748. Le gel ne change pas ces écarts.
4. **Élevé — tirages liés au rendu.** src/core/opponent-ai.js:50–54 et godot/core/opponent_ai.gd:85–90. Lire une garde aléatoire depuis l’animation consomme le générateur des schémas. Sauter une période au rendu peut donc modifier le combat.
5. **Moyen — apprentissage.** godot/scenes/fight.gd:946–956, src/ui/hud.js:81. Les spéciaux sont annoncés, mais le nom et la couleur ne disent pas toujours quelle défense fonctionne. La vitesse de phase et les variations des modes difficiles peuvent effacer la progression des temps de lecture.
