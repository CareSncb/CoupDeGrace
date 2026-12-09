# 04 — Architecture technique

Web, sans bundler ni dépendance : modules ES servis par `tools/serve.mjs` (Node), ouverts dans un navigateur.

```
CoupDeGrace/
├── index.html               page unique, un <canvas> 1280×720 mis à l'échelle
├── src/
│   ├── core/                MOTEUR DE COMBAT — pur JavaScript, aucun accès au navigateur
│   │   ├── rng.js             aléatoire à graine (combats rejouables, tests déterministes)
│   │   ├── hit-resolve.js     « hitboxes » d'un jeu de boxe frontal : attaque × défense → résultat
│   │   ├── player.js          machine à états du joueur (frappes, esquives, garde, endurance, jauge)
│   │   ├── opponent-ai.js     IA pilotée par les données : phases, motifs, feintes, réactions
│   │   └── match.js           le combat : horloge, dégâts, knock-downs, rounds, décision, statistiques, événements
│   ├── data/                DONNÉES — ajouter un boxeur ne touche pas le moteur
│   │   ├── tuning.js          valeurs du joueur et du ressenti
│   │   ├── difficulty.js      niveaux de difficulté (multiplicateurs)
│   │   ├── roster.js          circuits et adversaires
│   │   └── opponents/*.js     une fiche par boxeur : apparence, attaques, phases, faiblesse
│   ├── render/              RENDU — lit l'état du combat, ne le modifie jamais
│   │   ├── rig.js             personnage vectoriel procédural (torse, bras à 2 segments, tête, visage)
│   │   ├── animator.js        poses-clés par état + ressorts (inertie de la tête, du torse)
│   │   ├── arena.js           ring, cordes, public animé, projecteurs
│   │   ├── fx.js              impacts, particules, lignes de vitesse, flash, tremblement
│   │   └── renderer.js        composition, caméra, ralenti
│   ├── ui/                  HUD et écrans (titre, présentation, résultat)
│   ├── audio/sfx.js         sons synthétisés (Web Audio)
│   ├── input/input.js       clavier + manette → actions abstraites, par image
│   ├── save/save.js         progression et records (localStorage)
│   └── main.js              boucle : logique à pas fixe 60 Hz, rendu à la fréquence de l'écran
├── tests/unit/              tests Node (`npm test`) du moteur et de l'IA
└── tools/                   serveur local, analyse de ROM
```

## Règles

1. **Le moteur ne connaît ni le canvas ni le clavier.** Il reçoit une structure d'actions par image et
   émet des *événements* (`hit`, `blocked`, `dodge`, `counter`, `knockdown`…). Le rendu et le son
   s'abonnent aux événements. On peut donc tester tout le combat sans navigateur.
2. **Déterminisme** : pas de `Math.random` dans `core/` ; l'aléatoire passe par `rng.js` avec une graine.
3. **Données** : une fiche adversaire décrit ses attaques (télégraphe, actif, récupération, dégâts,
   défenses qui l'évitent, signal), ses phases (seuils de santé, vitesse, motifs pondérés), ses réactions
   (riposte, protection anti-enchaînement) et son apparence. Voir `src/data/opponents/metronome.js`.
4. **Le rendu peut changer** (Canvas 2D → WebGL/three.js) sans toucher `core/` ni `data/` (sauf la partie
   `look` des fiches).
5. **Lisibilité d'abord** : tout effet visuel est dessiné de façon à ne jamais masquer les signaux.
