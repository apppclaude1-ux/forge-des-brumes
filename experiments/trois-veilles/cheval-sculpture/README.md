# Encoche · étude de sculpture équestre

[Ouvrir l’atelier sur téléphone](https://les-trois-veilles.ochreforum9.chatgpt.site/encoche/). Trois vues : **Argile**, **Armure**, **Échelle jeu**. Glisser sur le buste permet de changer l’angle. Cette étude ne remplace ni le cavalier, ni le pont, ni le jeu Canvas.

## Pourquoi cette étude
La [recherche indépendante](RECHERCHES.md) a servi à placer la crête faciale et le masséter, à faire une transition de la joue à l’encolure, et à construire deux lames réellement chevauchantes. La photo envoyée par Claud n’a pas été utilisée. Aucun asset externe.

La peau n’est pas un assemblage de primitives visibles : les volumes et coups d’argile sont fusionnés et creusés dans un champ unique, puis convertis en une surface fermée. Les globes, crins et pièces d’armure sont distincts là où leur construction le demande. Le pelage est peint en couleurs de sommet et reçoit un grain procédural. L’acier noirci, le laiton et le cuir ont des matériaux différents. Le petit relief n’est pas une carte de normales cuite de la sculpture : ce test ne prétend pas avoir réalisé ce transfert.

## Vu dans le moteur
- [Argile, armure et caméra de jeu](preuves/argile-armure-echelle.webp) · [gros plan large des lames](preuves/plan-large-armure.webp) · [avant/après du profil](preuves/profil-avant-apres.webp) · [prise continue Godot](preuves/prise-godot.mp4). Les planches assemblent uniquement des captures réelles. La prise est un mouvement de caméra, pas une animation de l’animal.
- Premier audit : nez trop mince, museau tronqué, gorge en V et décollement de l’armure. Après corrections, le contre-audit lit mieux la continuité du naseau à l’encolure et les deux lames en gros plan. La joue reste ronde, la jugulaire forme encore une courbe trop nette, et la transition vers la future épaule mérite une reprise. À la distance du jeu, la silhouette tient ; les lames se rapprochent d’un seul reflet. Le niveau d’un modèle final n’est pas atteint.

## Testé
- [Topologie](preuves/topologie.json) : une seule composante de peau source, aucune arête ouverte ni non-manifold. [Maillage réduit](preuves/maillage.txt) et douze objets de harnachement (deux lames, deux filets, quatre courroies, quatre anneaux). Les chiffres de triangles ne couvrent que la peau, pas l’ensemble du buste.
- [Chargement et rendus natifs](preuves/test-moteur.txt), [preuves natives](preuves/rendus-natifs.txt). Portrait 390 × 844 et gros plan réel 960 × 640. Pas d’erreur applicative dans la prise ; le pilote logiciel indique que le réglage de la V-Sync est indisponible.
- [Chromium avec entrée tactile émulée](preuves/web.json) : passage de l’argile à l’armure puis à la distance de jeu, sans défilement, avertissement ni erreur console, à 360 × 740, 390 × 844 et 412 × 915.

**Non vérifié :** fluidité sur Android physique, lecture dans le décor du jeu, déformation de l’encolure sous les plaques, animation d’un cheval complet, parité avec un rendu commercial. Movie Maker à pas fixe ne mesure pas les performances. Je garderais ce buste comme étude ; je ne construirais pas le cheval entier sans reprendre la jugulaire et le raccord de l’épaule.

## Reproduire
- La [scène Blender éditable](sources-blender/encoche.blend) et le [GLB exporté](art/buste.glb) sont inclus.
- Avec NumPy, SciPy et scikit-image : `python art/sculpture_champ.py --out /tmp/horse-sculpture.npz` puis `python tests/topologie.py /tmp/horse-sculpture.npz`.
- Blender 4.3.2 : `HORSE_GRID=/tmp/horse-sculpture.npz HORSE_BLEND=/tmp/encoche.blend blender -b -t 4 --python art/assembler.py`.
- Godot 4.7.2 : ouvrir cette racine et lancer la scène. `godot --headless --path . -- mode=test` vérifie le chargement. Options natives après `--` : `mode=proof out=/tmp/encoche` pour les quatre captures ; `mode=movie` avec Movie Maker pour le film.
