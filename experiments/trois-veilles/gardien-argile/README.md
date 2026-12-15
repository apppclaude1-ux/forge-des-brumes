# Le gardien · étude d’argile

[Voir les quatre vues dans l’atelier](https://les-trois-veilles.ochreforum9.chatgpt.site/argile/). Étude humaine neutre, complètement séparée du jeu : ni cheval, ni textile, ni casque, ni armure. Rien n’est intégré au jeu ni promu comme nouveau chevalier final.

On part de l’assise, des grandes masses anatomiques et de gestes différents pour les deux mains. Le corps est un champ continu, les doigts se raccordent aux paumes, et le crâne a sa propre étude de plans. L’union Blender au cou donne un volume principal ; les globes et les oreilles restent séparés de cette peau. Aucun asset externe ni photo du demandeur. [Références indépendantes](REFERENCES.md).

## Preuves et verdict
[Quatre vues du moteur](preuves/assise-visage-mains.webp) · [comparatif des corrections](preuves/corrections-argile.webp) · [prise continue Godot](preuves/argile-prise.mp4). Les panoramas sont des captures du jeu de vues ; le film bouge la caméra, pas le corps.

L’audit a relevé un cou trop long et raccordé comme un col, un thorax bombé et une main gauche masquée par la cuisse. Après correction, le cou est plus court, le raccord plus continu, et plusieurs doigts sont visibles à gauche au-dessus du genou. Le pouce et les jointures manquent encore de définition, les doigts se masquent à droite et le thorax garde un côté mannequin. La forme de l’orbite, des lèvres et de l’oreille ne permet pas de valider un visage réaliste. **L’armure n’a donc pas été commencée.**

## Prouvé et non vérifié
- [Topologie du corps source](preuves/topologie.json) : une seule composante fermée ; [assemblage](preuves/assemblage.txt) : union tête–cou exécutée. Le contrôle des arêtes documente le champ du corps source, pas le maillage final avec oreilles et yeux distincts.
- [Chargement Godot](preuves/test-moteur.txt), [rendus natifs](preuves/rendus-natifs.txt), [test tactile Chromium](preuves/web.json) : assise, visage et deux mains aux trois formats portrait, sans défilement, avertissement ni erreur console Web. Mesa logiciel signale en natif le réglage de la V-Sync non disponible.
- Non vérifié : préhension, gestes, déformations articulées, rendu de peau et d’expression, Android physique, parité avec un personnage commercial. L’étude reste immobile.

## Reproduire
- [Scène Blender éditable](sources-blender/gardien-argile.blend) et [GLB](art/argile.glb) fournis.
- Avec NumPy, SciPy et scikit-image : `python art/corps_champ.py --out /tmp/argile-corps.npz` puis `python tests/topologie.py /tmp/argile-corps.npz`.
- Blender 4.3.2 : `ARGILE_CORPS=/tmp/argile-corps.npz ARGILE_BLEND=/tmp/gardien-argile.blend blender -b --python art/assembler.py`.
- Godot 4.7.2 : lancer cette racine, ou `godot --path . --resolution 960x640 -- mode=proof out=/tmp/argile` avec le dossier de sortie créé et un affichage graphique.
