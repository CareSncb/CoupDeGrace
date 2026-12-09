# 05 — Plan de développement

| Phase | Contenu | Validation |
|---|---|---|
| 1 | Audit du projet et de la ROM | `01-audit.md`, `02-analyse-rom.md` — **fait** |
| 2 | Documentation des mécaniques | `03-mecaniques.md` — **fait** (valeurs originales à mesurer en émulateur) |
| 3 | Prototype : moteur de combat + 1 adversaire (Métronome) | Tests unitaires + partie jouée — **en cours** |
| 4 | Validation du ressenti | Tu joues ; on règle `tuning.js` ensemble (réactivité, fenêtres, dégâts) |
| 5 | IA : motifs avancés, adaptation au joueur (s'il esquive toujours du même côté…) | Tests d'IA déterministes |
| 6 | Les 16 boxeurs et les boss | 1 fiche de données + poses par boxeur ; tests de chaque mécanique unique |
| 7 | Direction artistique et animations | Captures d'écran de chaque boxeur, de chaque état |
| 8 | Menus, circuits, progression, sauvegarde, difficultés | Parcours complet titre → champion |
| 9 | Optimisation (60 i/s sur téléphone), tests de régression | Mesures de temps d'image |
| 10 | Version finale (navigateur, puis iPhone par Capacitor si souhaité) | Partie complète |

## Proposition de roster (phase 6, à valider)

Aucun n'est un équivalent d'un boxeur de l'original : chaque personnage part d'une **mécanique**.

### Circuit Bronze — apprendre à lire
1. **Basile « Métronome » Ondrak** (Valdorie) — compte ses coups en rythme ; attaques sur le temps,
   ouvert après sa mesure de trois. *Prototype.*
2. **Pia Lunde** (îles de Skarre) — gauchère rapide, alterne gardes ; il faut regarder quel pied avance.
3. **« Pâtissier » Gaëtan Brioche** (Bourg-Fondant) — lent, lourd, gourmand ; s'arrête pour souffler : chaque
   souffle est une ouverture, mais son coup de rouleau est dévastateur.
4. **Ixchel Rayo** (Sierra Ámbar) — boxeuse-danseuse, feintes de pas ; ses vraies attaques ont toujours un
   battement de talon.

### Circuit Argent — rythme et feintes
5. **Doc Volt** (Cité Néon) — ex-ingénieur, attaques en charge électrique : plus il attend, plus le coup frappe fort.
6. **Mirela Saphir** (Port-Corail) — miroir : elle copie le dernier coup du joueur avec une demi-seconde de retard.
7. **Toro Bakkali** (Haut-Atlas fictif) — charges en ligne droite qui traversent la garde ; esquive tardive obligatoire.
8. **Constance « La Parade » Ferrand (ex-escrimeuse ; remplace l'idée de la religieuse, pour éviter la caricature)** (Abbaye de Montroc) — patiente, ne frappe qu'en contre : il faut la provoquer par des feintes.

### Circuit Or — adaptation
9. **Kazimir Gel** (Toundra Blanche) — impassible ; aucun signal visuel, uniquement sonore (souffle givré).
10. **Lulu Boomerang** (Outback Rouge) — crochets qui « reviennent » : esquiver une fois ne suffit pas.
11. **Le Notaire** (Grand-Duché de Paraphe) — note de quel côté tu esquives et y envoie son crochet en l'annonçant (fait).
12. **Amaru Cóndor** (Altiplano) — saute, frappe de haut : attaques plongeantes qu'il faut esquiver en se baissant.

### Circuit Platine — boss
13. **Hana « Éclair » Shiden** (Monts du Tonnerre) — disparaît pendant son élan et réapparaît au dernier moment (fait).
14. **Titan Oduya** (Port de Lagune) — élans blindés que seul un Coup de grâce arrête ; Séisme à parer en garde (fait ;
    les « deux barres de santé » du plan sont abandonnées : le blindage enseigne mieux à placer le Coup de grâce).
15. **Vesper** (Cité Nocturne) — éteint la lumière, seuls ses gants brillent ; son Éclipse vole la jauge de grâce (fait).
16. **Imperia Vax, l'Impératrice** (champion) — garde parée (frapper dedans = riposte immédiate), Décret en trois coups,
    garde adaptative ; trois phases (fait).
