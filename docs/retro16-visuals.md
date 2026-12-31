# Coup de grâce — direction artistique 16 bits

Le nouveau rendu rétro est actif par défaut dans Godot et Web. Il réutilise les silhouettes, les 49 boxeurs originaux, leurs animations et les données de combat du projet. Aucun sprite, décor, graphisme ou code issu d'un autre jeu n'est utilisé.

- Rendu pixelisé sur grille basse résolution (480 × 270 en paysage), palette quantifiée de type RGB555, avec contours et ombres marqués.
- Ring, sol, éclairages et public animés originaux ; 12 palettes correspondant aux circuits.
- Jauges rectangulaires segmentées et police arcade originale `Grace Arcade` ; interfaces conservées à pleine résolution sur Godot pour garder les entrées tactiles lisibles.
- Le rendu précédent demeure disponible via `?vector` sur Web ou l'argument utilisateur `-- --vector` sur Godot.
- La police est livrée compilée ; `tools/make-retro-font.py` permet de la régénérer (Python + fontTools).

## Aperçus du moteur Web

![Toro](retro16-preview.png)

![Imperia](retro16-preview-imperia.png)

Ces captures proviennent du rendu réel du jeu, pas d'une maquette. La démarche convertit les rigs vectoriels originaux en rendu pixelisé ; ce n'est pas encore une nouvelle bibliothèque de sprites peints image par image. Les tests sans interface graphique de Godot ne valident pas le rendu GPU sur un appareil physique.
