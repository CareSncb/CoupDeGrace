# Coup de grâce — sprites originaux 16 bits

![Toro : capture du moteur web en combat](bitmap-toro-preview.png)

Les quatre nouvelles planches transparentes de 576 × 432 pixels comprennent 12 poses de 144 × 144 par combattant (48 poses au total). Les personnages sont originaux ; aucun sprite Nintendo n'est repris.

- Champion (vue de dos), Toro, Métronome et Impéria.
- Garde haute/basse, anticipation, coups hauts/bas, crochets/uppercuts, récupération, réactions et esquives selon les états du moteur.
- Le contact utilise les frames actives de la simulation à 60 Hz ; les animations ne modifient ni les dégâts, ni les timings, ni les fenêtres d'esquive.
- Chaque atlas est chargé par Canvas et Godot avec filtrage nearest. Le build web autonome embarque les PNG.
- Les effets de l'ancien moteur restent actifs. Les avatars/équipements personnalisés et les modes avec proportions modifiées restent sur leur rig existant.
- Le roster de 49 adversaires reste jouable. Il reste 46 adversaires à redessiner ; ils utilisent toujours leurs graphismes existants. Les portraits et certaines poses spéciales/KO restent provisoires.

## Captures réelles du moteur web

![Métronome](bitmap-metronome-preview.png)

![Impéria, attaque](bitmap-imperia-preview.png)

## Validation

- `npm test`
- `npm run build`
- `godot --headless --path godot --editor --import --quit`
- `godot --headless --path godot --script res://tests/bitmap_atlas.gd`

Le test Godot est un test headless ; il ne valide pas le rendu graphique sur téléphone.
