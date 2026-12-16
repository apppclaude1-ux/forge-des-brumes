# Orée, pisteur de la Lisière d’ambre

Création originale par maillages générés dans Blender 4.3.2, sans pack,
image, texture ni personnage existants. `blender -b --python construire.py`
reconstruit `heros.glb`; ajouter `-- --preview` pour un contrôle studio.

- Mantelet turquoise `#287772`, écharpe crème `#FFE5AF` et deux pans en relief.
- Bas pétrole `#274A4C`, cheveux espresso `#34292C`, herminette ambrée `#FFBE55`.
- Au sol, environ 1,64 m, Blender avant −Y / haut +Z ; Godot avant +Z / haut +Y.
- Sous `Oree` : `Corps`, `JambeD` (+X), `JambeG` (−X).
- Sous `Corps` : `Tete`, `BrasOutil` (+X, a son nœud `Outil`),
  `BrasLibre` (−X), `Foulard` (les deux pans).
- Course : bascule X opposée des jambes et des bras ; nœud corps pour
  bob/anticipation ; foulard pour inertie. Aucun clip, armature ni collision
  ne sont incorporés. Appliquer les changements par rapport à la pose de repos.
- Contrôle de production du maillage : rendu Blender de trois-quarts et
  structure GLB, 10 564 triangles sources / 50 primitives / 191 572 octets.
