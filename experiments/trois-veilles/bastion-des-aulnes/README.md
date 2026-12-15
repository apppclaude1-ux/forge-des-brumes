# Les Trois Veilles · Bastion des Aulnes

Variante graphique isolée. Aucun asset externe : les bâtiments, végétaux, unités, effets et terrains sont des formes/dessins originaux construits en Canvas 2D. La référence du demandeur sert au niveau de contraste et à la hiérarchie des masses, pas au tracé de la carte. Pas de modification des règles, de l’économie, des vagues, des commandes ni des autres versions du jeu.

[Essayer sur téléphone (lien privé)](https://les-trois-veilles.ochreforum9.chatgpt.site/bastion/).

## Direction artistique

- L’écran d’arrivée est dessiné autour de trois masses : falaises au nord, village autour du donjon, forêt et rivière qui ouvrent vers le sud. Crêtes, pieds de falaise, bosquets, routes, champs et maisons sont placés explicitement dans `vue.mjs`. Aucun semis aléatoire de décor structurant.
- La veille baisse la valeur du terrain et de la rivière ; seules les fenêtres, les torches, l’impact et les couleurs du cavalier restent prioritaires.
- Le premier audit indépendant a relevé un mur de falaise trop continu, le raccord du pont à gauche peu lisible et un mélange entre le cavalier et les lueurs nocturnes. Corrections : crêtes éclatées, cadrage vers l’ouest à l’approche du pont, espace libéré près de la sortie et couleurs chaudes réservées au roi et aux assaillants. Le contre-audit constate ces améliorations dans les captures.

## Preuves

- **Vu :** [six captures à taille portrait](preuves/bastion-portraits.webp), [avant/après à même état de jeu](preuves/bastion-avant-apres.webp), [prise continue de 34,96 s](preuves/bastion-jeu-continu.mp4). Le comparatif utilise sept constructions, le même placement du roi, puis quatre assaillants encore à repousser et 54 PV au donjon après environ 3,16 s simulées. Dans la prise continue, pas de préconstruction ni de coupe : le roi part à neuf, traverse le pont, construit quatre bâtiments, lance la première veille, repousse cinq assaillants et retrouve un bâtiment réparé à l’aube.
- **Testé :** [4 tests de simulation](preuves/tests-unites.txt). Trois parcours tactile émulés ([360×740](preuves/360x740-prise.json), [390×844](preuves/390x844-prise.json), [412×915](preuves/412x915-prise.json)) sans défilement, sans zoom et sans erreur console, chacun jusqu’à l’aube du deuxième jour. Un [second parcours tactile](preuves/parcours-complet.json) en 390×844 rejoue les trois veilles (27 assaillants repoussés, sept réparations) et la défaite sans défense, sans erreur console.
- **Mesuré :** deux exécutions Chromium headless, portrait 390×844, DPR 1, même machine cloud, 20 ennemis en mouvement sans IA, 300 intervalles `requestAnimationFrame` après 1,5 s de chauffe. [Escarpement](preuves/mesure-escarpement.json) : 23,11 ms de moyenne, 33,40 ms au p95. [Bastion](preuves/mesure-bastion.json) : 23,17 ms de moyenne, 33,40 ms au p95. La différence de moyenne est de +0,06 ms sur cet essai ; il ne démontre ni stabilité statistique ni cadence sur Android physique.
- **Reste en dessous de la référence :** trame du sol visible par endroits et pointes de falaises encore trop géométriques. Les unités se lisent par couleur et par impact, mais on ne distingue pas tous les contacts de mêlée sans rapprocher la caméra. Le pont nord est coupé dans certains plans. Non vérifié : confort de jeu et performance sur téléphone physique.

## Reproduire localement

Servir ce dossier en HTTP. Aucune compilation ni dépendance au runtime. Les scripts de preuve utilisent Node, Chromium et le module Playwright (option `PLAYWRIGHT_MODULE` pour indiquer son chemin). Fournir l’URL complète du dossier avec `JEU_URL`, un chemin exécutable avec `CHROMIUM` au besoin, et utiliser `node --test tests.mjs`, `node prise-continue.cjs` ou `node mesure-da.cjs` depuis le dossier. Avec `VIDEO=1`, la prise tactile à 390×844 enregistre le flux d’écran en continu.
