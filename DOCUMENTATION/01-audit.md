# 01 — Audit initial (2026-12-09)

## 1. Dossier de projet

| Élément | Constat |
|---|---|
| Dossier ouvert au départ | `C:\Users\perce\Documents\FindTheSpace` — un jeu de football pour enfants (HTML/JS + three.js, emballé en app iPhone par Capacitor). **Aucun code de boxe.** |
| Décision | Nouveau projet séparé : `C:\Users\perce\Documents\CoupDeGrace` (nom de travail), son propre dépôt git. FindTheSpace n'est pas modifié. |
| Projet de boxe existant | Aucun : environnement vierge. |

## 2. Technologies disponibles sur la machine

| Outil | Version / état | Usage prévu |
|---|---|---|
| Node.js | 25.6.0 | Serveur local (`tools/serve.mjs`), tests unitaires (`node --test`), aucune dépendance npm |
| Python | 3.12.10 | Analyse statique de la ROM (`tools/rom-analysis/analyze_rom.py`) |
| Git | présent | Versionnage |
| Java (JDK 17) | présent | Permettrait Ghidra (non installé) |
| Désassembleur 65816 (Ghidra + plugin SNES, asar, ca65) | **absent** | Remplacé par un mini-désassembleur Python écrit pour l'audit |
| Émulateur avec débogueur (Mesen 2, bsnes-plus) | **absent** | Indispensable pour l'analyse dynamique ; non téléchargé sans ton accord |

## 3. Choix du moteur

Le seul moteur déjà présent dans ton environnement est le **web** (HTML/JavaScript, comme FindTheSpace).
Je le garde, avec justification :

- Il tourne partout (PC, navigateur, et plus tard iPhone par le même chemin Capacitor que FindTheSpace).
- Aucune installation, aucun build : on ouvre une page et on joue, idéal pour itérer sur le « feel ».
- Un jeu de boxe frontal n'a besoin ni de physique 3D ni de grands décors : **Canvas 2D** avec des
  personnages vectoriels procéduraux (squelette, déformations, éclairage par dégradés) donne des
  animations fluides et expressives sans sprites agrandis.
- La logique de combat est écrite en modules JavaScript **purs** (sans navigateur) : testables avec Node.

three.js reste une option pour la phase 7 (lumières dynamiques réelles) ; l'architecture sépare le rendu
pour pouvoir le remplacer sans toucher au moteur de combat.

## 4. Ressources disponibles

- La ROM fournie (voir `02-analyse-rom.md`).
- Aucune ressource graphique ou sonore réutilisable — et volontairement : **rien n'est extrait de la ROM**.
  Personnages, dessins, sons (synthétisés par Web Audio), noms et textes sont originaux.
