# 02 — Analyse de la ROM

Outil : `tools/rom-analysis/analyze_rom.py` (lecture seule ; aucun graphisme, son ou texte n'est extrait).
Commande : `python -I tools/rom-analysis/analyze_rom.py "<chemin>.sfc"`

## 1. Ce qui est vérifié dans le fichier  [ROM]

| Champ | Valeur | Signification |
|---|---|---|
| Taille | 2 097 152 octets (2 Mio, 16 Mbit) | Pas d'en-tête de copieur (512 o) |
| CRC32 | `E2F92F84` | |
| SHA-1 | `3604c855790f37db567e9b425252625045f86697` | |
| En-tête interne | à `$7FC0` | Le jeu est en **LoROM** (en-tête HiROM vide) |
| Mode de carte | `$20` | LoROM, SlowROM (2.68 MHz) |
| Puce | `$02` | ROM + RAM + pile : **sauvegarde sur pile** |
| SRAM | `$03` | 8 Kio de sauvegarde |
| Région | `$01` | Amérique du Nord |
| Somme de contrôle | `$FE90` / complément `$016F` | **Correspond** à la somme calculée : dump intègre |

Vecteurs (banque `$00`) : RESET `$8005`, NMI natif `$A299`, IRQ `$A06D`, COP `$88C4`, BRK `$8000`.

### Démarrage (désassemblé)
- RESET : `SEI / CLC / XCE` (passage en mode natif 65816), puis copie de 256 octets de `$00:897E`
  vers la RAM `$7E:4100` par `MVN`, puis `JML $7E4100` : **le jeu exécute une routine d'amorçage depuis la RAM**.
- Une branche alternative de RESET saute vers `$0D:803D` → `JMP $B66D`.

### NMI (interruption de fin d'image, 60 Hz)
- `$A299` sauvegarde tous les registres, lit `$4210`, puis **saute par une table indexée** :
  `JMP ($A2B0,X)` avec X = contenu de `$0040`. Les 5 premières entrées de la table sont plausibles
  (`$A2BE, $A2C4, $A478, $A478, $A2BA`). → `$0040` est vraisemblablement **le mode du traitement
  d'image** (machine à états globale). *Interprétation, non prouvée.*

### Carte des banques (entropie)
- 64 banques de 32 Kio. Banques `$02`, `$05`, `$06` : entropie > 7.5 bits/octet → probablement des
  données **compressées** (graphismes) ou audio. Banques `$14`–`$18`, `$1C`–`$20`, `$23`–`$25` :
  entropie moyenne → probablement **code et tables**. `$3E`–`$3F` : remplissage.
- Classement *heuristique* : l'entropie ne distingue pas avec certitude code, tables et graphismes.

### Recensement heuristique des appels longs (`JSL`)
Cibles les plus fréquentes : `$01:8006` (62×), `$01:EC00` (19×), `$20:F81C` (15×), `$00:9EC5` (13×).
Ce sont des **candidats** de routines utilitaires (décompression, DMA, sons…), à confirmer en traçage :
l'octet `$22` apparaît aussi dans des données.

## 2. Ce qui n'a PAS pu être établi  [INCERTAIN]

Je ne fabrique pas ces résultats. Les éléments suivants **ne sont pas** reconstruits depuis la ROM :

- L'emplacement et le format des **scripts d'IA** des adversaires.
- Les **valeurs exactes** : dégâts, nombre d'images des télégraphes, fenêtres d'invulnérabilité.
- Les formules de la jauge spéciale et du relevage après knock-down.
- L'organisation des animations (métasprites, tables de poses).

Raison : le code est réparti sur des dizaines de banques avec des sauts indirects (tables de pointeurs
indexées par des variables RAM). Un désassemblage statique sans émulateur donne du code sans sens.
Il faut une **analyse dynamique**.

## 3. Méthode recommandée pour aller plus loin

1. Installer **Mesen 2** (gratuit, débogueur SNES complet) — à toi de le télécharger depuis son site officiel.
2. Pendant un combat, chercher dans la RAM (`$7E0000`–`$7FFFFF`) les octets qui changent quand
   l'adversaire prend un coup (santé), quand il attaque (état/animation), chaque image (compteurs).
3. Poser des points d'arrêt en écriture sur ces adresses → remonter aux routines de combat.
4. Mesurer image par image (avance image) : durée des télégraphes, fenêtres d'esquive, récupération.
5. Consigner chaque mesure dans `03-mecaniques.md` avec l'étiquette **[ROM]** ou **[MESURE]**.

Je peux écrire les scripts Lua de Mesen pour automatiser ces mesures dès que l'émulateur est installé.
