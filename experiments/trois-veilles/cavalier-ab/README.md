# Les Trois Veilles · A/B : sculpture et sprites peints

[Voir le comparateur sur téléphone](https://les-trois-veilles.ochreforum9.chatgpt.site/atelier-ab/). Deux prises réelles du moteur, même cavalier, même angle et même mouvement : marche, arrêt, armé et coupe. Les boutons conservent le temps du film. Le jeu et les ateliers déjà publiés ne sont pas modifiés.

## A · Dessiner, puis modeler en 3D

L’[épure d’origine](a-sculpture/art/etude.svg) fixe le chanfrein, l’arcade et la ganache, ainsi que l’arête du casque et sa visière. Les nouveaux contours, points et faces sont placés explicitement dans [les plans](a-sculpture/art/plans.py), puis assemblés en maillage Blender par le script. Ce n’est ni le lissage automatique de l’ensemble du cavalier, ni une sculpture libre au pinceau dans l’interface Blender. La tête et le casque sont remodelés ; le corps, les articulations et l’animation de l’atelier sont conservés. [Avant/après en valeurs de gris](preuves/tete-avant-apres.webp), au même cadre et même lumière. [Prise 3D du moteur](preuves/sculpture-a-godot.mp4).

À taille téléphone, la visière et quelques plans du chanfrein se détachent mieux. Les volumes ronds restent perceptibles sur le corps, qui n’a pas été repris pour ce test. Les lumières et l’ombre portée restent calculées par Godot.

## B · Rendre le même modèle, puis repeindre en 2,5D

Les 72 poses transparentes sortent de la même scène et du même cadre à 12 images/s. La [palette et les contours](b-sprites/peinture.py) sont traités, puis dix retouches localisées, réellement tracées aux poses clés et interpolées, renforcent en particulier le flanc, l’encolure, le bord du casque et le pli de la cape. Ce n’est pas une animation dessinée image par image. Le lecteur Godot 2D charge des planches de sprites, sans maillage du cavalier ; son ombre est peinte. [Prise 2D du moteur](b-sprites/preuves/methode-b.mp4).

Les aplats bleus et les accents donnent un rendu plus graphique, mais le modèle et la perspective restent reconnaissables. Un nouvel angle ou un changement d’éclairage ne se calcule plus directement : il faut de nouvelles poses ou d’autres sprites.

## Verdict et preuves

[Armé au même instant](preuves/comparatif-ab.webp), [vidéo synchronisée, 6 secondes](preuves/ab-synchronise.mp4). Les titres et la juxtaposition sont les seuls ajouts à cette vidéo ; chaque moitié provient de son moteur. L’audit indépendant a examiné les captures et des séries de photogrammes : A lui paraît plus fin, notamment au niveau de l’encolure et de la crinière ; l’ombre directionnelle ancre mieux les appuis. B est plus contrasté mais ses grands aplats ne créent pas, à eux seuls, un gain de détail. Les deux montrent la marche et la coupe ; l’audit n’a pas départagé leur fluidité.

Je garderais **A pour le jeu**, et j’emprunterais à B ses accents peints plutôt que de convertir le jeu entier en sprites. Il s’agit d’un résultat sur ce personnage et sous cet angle, pas d’une règle générale sur la 2,5D.

- **Testé :** modèle A chargé, 30 pivots disponibles et action scriptée ; lecture native des 72 poses B ; les deux prises réelles à 390 × 844. Dans Chromium émulé : bascule avec temps conservé, boutons tactiles et zéro erreur console à 360 × 740, 390 × 844 et 412 × 915. [Test A](preuves/test-moteur-a.txt) · [relevé Web](preuves/web.json).
- **Non vérifié :** fluidité sur Android physique, variation des angles, intégration en mêlée et performance à l’échelle de la carte. La vidéo A est à 30 i/s et B contient 12 poses uniques/s : ces cadences de production ne mesurent pas la performance des moteurs.

## Reproduire

- Depuis ce dossier, l’ancien GLB se trouve à `../cavalier-atelier/art/eperon.glb`. `EPERON_BASE="$(realpath ../cavalier-atelier/art/eperon.glb)" EPERON_BLEND=/tmp/sculpture.blend blender -b --python a-sculpture/art/assembler.py` produit le fichier éditable Blender et son export Godot.
- Ouvrir `a-sculpture` dans Godot 4.7.2. Pour régénérer les entrées de B dans un moteur graphique, créer le dossier et lancer `godot --path a-sculpture --resolution 390x844 -- mode=atlas out=/tmp/poses-ab`. Voir [B](b-sprites/README.md) pour les retouches, les atlas et le lecteur.
- Les sources du comparateur sont sous `lecteur`. Y placer les clips WebM `a.webm`, `b.webm` et leurs arrêts sur image `pose-a.webp`, `pose-b.webp` si on veut le servir localement. Les deux petits films sont chargés entièrement dans le lecteur : la bascule au même temps fonctionne même sans requêtes HTTP partielles.
- Aucun asset externe. Modèle de référence, épure, sculpture et retouches produits pour le projet ; moteurs et polices de secours sont ceux de Godot. Le comparateur Web affiche seulement les preuves et ne charge pas de moteur ni de service tiers.
