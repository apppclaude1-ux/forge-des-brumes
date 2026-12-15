# Les Trois Veilles — passe de direction artistique

Vallée cuivre et sauge le jour, bleu d’encre la nuit. Toutes les faces, animations et effets sont produits par vue.mjs, sans asset, pack ni modèle tiers. Aucune quatrième nuit, nouvelle ressource ni modification des coûts ou des vagues.

## Vu dans le jeu, après audit indépendant

| Portrait | Jour, bâtiments payés | Nuit, combat |
|---|---|---|
| 360×740 | [Capture](preuves/360x740-jour-bati.webp) | [Capture](preuves/360x740-nuit.webp) |
| 390×844 | [Capture](preuves/390x844-jour-bati.webp) | [Capture](preuves/390x844-nuit.webp) |
| 412×915 | [Capture](preuves/412x915-jour-bati.webp) | [Capture](preuves/412x915-nuit.webp) |

- [Planche des trois tailles](preuves/portraits-da.webp) · [avant/après jour](preuves/avant-apres-jour.webp) · [avant/après nuit](preuves/avant-apres-nuit.webp). Les anciens et nouveaux royaumes ne sont pas strictement au même instant de la vague ; les comparatifs montrent la direction visuelle.
- **Roi** : encolure et museau en volume, quatre membres articulés, crinière, selle, couronne et cape en panneaux. Le départ de trois-quarts et une lumière propre aux personnages préservent la silhouette de nuit.
- **Terrain et bourg** : le maillage forme crêtes et berges, le chenal a un fond distinct et des lisières d’écume. Champs, haies, arbres de plusieurs formes, habitants, bétail, moulin, fumée et plusieurs façades variées occupent les rives. Les ombres sont portées vers la vallée, plus courtes et douces la nuit ; fenêtres et torches agissent séparément de la lumière générale.
- **Combat** : troupes alliées bleu clair, assaillants chauds, coureurs avec fanion et brise-murs au marteau. Les touches déclenchent flèches en trajet, arcs, éclats, chiffres et chute/fondu. Les réfections à l’aube déclenchent un anneau et des étincelles.
- **Cadrage** : caméra un peu plus proche et suivi amorti. L’audit a relevé un raccord du pont à gauche coupé, une monture nocturne sombre et des silhouettes alliées/ennemies trop voisines. Après réglage, les ennemis et alliés se distinguent mieux et les bâtiments centraux restent cadrés. Le raccord lointain du pont reste parfois hors champ et les silhouettes peuvent encore se fondre brièvement dans les éclats. Le relief et l’animation restent moins finement sculptés que dans [les extraits éditeur de Thronefall](https://store.steampowered.com/app/2239150/Thronefall/).

## La prise continue

[Vidéo à 390×844](preuves/prise-continue.mp4) : une seule session partant d’un état neuf, sans téléportation, préconstruction, accélération ni montage ; seules les entrées tactiles déclenchent les actions. Encodage MP4 à partir de la capture navigateur. Environ trois quarts de seconde : arrivée ; 2 à 11 s : deux murs, la caserne et une tour achetés avec les neuf pièces ; vers 14,5 s : déclenchement de la nuit ; vers 18 s : impacts ; vers 23 s : cinq assaillants repoussés et un bâtiment réparé. [Trace horodatée](preuves/390x844-prise.json) et [aube capturée](preuves/390x844-aube.webp).

## Prouvé par tests

- [Quatre tests Node](preuves/tests-unites.txt) : construction locale sans minuterie, trois nuits et restauration, défaite, et impossibilité de traverser le donjon.
- Parcours via joystick et boutons aux trois profils, sans modification de l’état par le harnais : quatre achats, nuit 1 terminée, cinq assaillants repoussés et une réparation par profil, zéro erreur console. Traces [360](preuves/360x740-prise.json), [390](preuves/390x844-prise.json), [412](preuves/412x915-prise.json).
- [Victoire sur les trois nuits et défaite rejouées](preuves/parcours-complet.json) en navigateur tactile à 390×844 : 27 assaillants repoussés, huit achats, sept réparations cumulées et 48 PV au donjon ; seconde partie sans construction perdue en première veille. Ce parcours intégral ne fait pas partie de la courte prise.
- [Mesure du rendu](preuves/mesure-da.json) : 20 assaillants animés, sans leur IA, Chromium 390×844 en rendu logiciel, 300 intervalles requestAnimationFrame après échauffement : **18,50 ms en moyenne, 33,30 ms au p95**. La nouvelle DA coûte plus de temps que la première passe (17,13 ms / 16,80 ms, sur 180 intervalles). Ce n’est ni une mesure GPU brute ni une cadence Android.

## Non vérifié

Téléphone Android physique, poids des effets sur GPU mobile et perception de l’équilibre par des joueurs. Le mouvement des habitants et du bétail est décoratif ; ils ne changent pas l’économie. L’objectif n’est pas de prétendre à une parité visuelle complète avec Thronefall.
