# Animation de combat — poses arcade originales

Le moteur de jeu reste déterministe à 60 Hz. Ce changement est limité au rendu : les dégâts, les entrées, les fenêtres de défense, les adversaires et la progression ne changent pas.

- Les animations de combat reçoivent leur frame logique. Les poses critiques sont échantillonnées sur chaque frame ; les phases moins rapides sur des blocs de deux frames. Un événement de contact peut afficher sa pose même si le hit-stop met le delta à zéro.
- Garde haute, basse, fermée et ouverte plus différenciées ; préparation plus lisible, extension rapide et retour de garde. Les bras restent abaissés pendant une ouverture de contre-attaque.
- Esquive et accroupissement atteignent leur pleine silhouette à la première frame invulnérable et la conservent jusqu'à la dernière. La garde se ferme sur le délai de blocage réel.
- Impacts au visage et au corps différenciés, recul après un coup bloqué, préparation de la main suivante entre les frappes spéciales. Les attaques spéciales, les coups de pied et la paralysie du bras existants sont conservés.
- Les mouvements du mode duel bénéficient également des poses synchronisées.
- Les rigs et les 49 boxeurs originaux restent utilisés. Ce n'est pas une nouvelle planche de sprites peinte image par image.

## Démonstration

[Vidéo d'un combat réel du moteur Web (8,4 secondes)](arcade-motion-preview.mp4)

![Préparation, esquive, attaque, ouverture et riposte](arcade-motion-preview.png)

## Vérification

`npm test` : 142 tests, dont 5 nouveaux tests de rendu/combat.
`godot --headless --path godot --script res://tests/arcade_animation.gd` : 107 127 vérifications sur 421 attaques des 49 boxeurs, les défenses et les coups spéciaux.
Le combat de démonstration Godot et le duel local ont démarré et tourné sans erreur de script. Les captures proviennent du rendu Web : le rendu GPU Godot et les performances Android/iOS restent à valider sur matériel physique.
