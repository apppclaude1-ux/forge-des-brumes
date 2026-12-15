# Les Trois Veilles

Défends un petit royaume construit entre les deux ponts de la rivière. Tout le décor, les personnages et les bâtiments sont dessinés par le code avec des faces 3D projetées en orthographique. Aucun pack, texture, police importée ni modèle tiers.

- Joystick tactile (flèches ou ZQSD au clavier). Place-toi sur une parcelle et appuie sur le bouton de construction (E).
- De jour, tu peux prendre ton temps. Maison 2 or, caserne 4, tour 3, mur 1. Mise de départ : 9. À chaque aube : 3 or + 2 par maison, bâtiments restaurés et 14 PV de réparation au donjon.
- « Veille » montre la prochaine vague ; « Allumer les torches » la déclenche. Le roi frappe automatiquement, les archers des tours et les soldats combattent seuls. Le donjon doit survivre à trois veilles (5, 9 puis 13 ennemis). Les murs attirent les assaillants proches. La perte du donjon entraîne la défaite.

## Passe graphique « Céramique et marée »

[Rapport, comparatif et audits des trois itérations](RAPPORT-GRAPHIQUE.md) · [Prise continue](preuves/graphismes/jeu-continu.mp4). Aucun changement de règles : le travail porte sur les volumes, la matière, la lumière, la lecture du combat et la cadence.

## Passe DA : cuivre le jour, bleu d’encre la nuit

[Rapport, comparatifs et six portraits](RAPPORT-DA.md) · [Prise continue de la première veille](preuves/prise-continue.mp4). Le rendu est désormais dans vue.mjs, sans dépendance d’exécution. La boucle des trois veilles, les coûts, l’or et les vagues ne changent pas. Le départ a été déplacé sur la route et le corps du donjon bloque la monture comme son apparence le suggère.

## Faire tourner
Servir ce dossier en HTTP, par exemple `python3 -m http.server 8778`. Aucune compilation ou dépendance pour jouer.
`node --test tests.mjs` pour la simulation. Les captures, la vidéo et la mesure Web sont sous `preuves/`.

## Référence visuelle et comparaison
J’ai décodé le [microtrailer 1.0 publié sur Steam](https://store.steampowered.com/app/2239150/Thronefall/) et examiné ses images réparties sur les 8,63 s. Les premières secondes montrent le sol bleu pétrole et la rivière claire, un angle plongeant stable, une route lisible et le cavalier réduit à quelques pixels à côté des maisons. Le montage passe ensuite à une vallée ocre, à la défense d’une enceinte sombre animée par des unités, puis à une victoire et un plateau nocturne bleu. Les images du trailer montrent très peu de HUD hors bilan ; elles ne suffisent pas à chronométrer une partie ni à établir les gestes précis des commandes. Le cycle construction/défense est également décrit par l’éditeur.

Repris : échelle du cavalier, orthographie, grand territoire visible, préparation libre puis bataille, contraste jour/nuit. Original : vallée étroite de sauge et de pierre rose, ponts et parcelles propres, toits ardoise et prune, trois vagues conçues pour ce test, adaptation tactile portrait. Un premier rendu montrait le bord de la carte et une trame de sol trop nette ; le cadre a été prolongé, les couleurs des facettes rapprochées et des affleurements ajoutés. La lecture de la carte reste plus douce et moins tranchée que les crêtes rocheuses de la référence. La caméra suit le cavalier partiellement afin de garder le donjon visible.

## Non vérifié
Aucun test Android physique. Le prototype ne rend pas les sons, la diversité de stratégie ou les transitions d’une production commerciale. Les résultats d’un émulateur logiciel ne garantissent pas la cadence sur téléphone.

## Audit et corrections de la première passe
Un agent distinct a inspecté le premier jour et la première nuit et a réexécuté les 3 tests de logique. Il a relevé un fond vide au bord de la carte, le roi difficile à isoler et des impacts nocturnes trop ténus. Corrections : terrain prolongé pour couvrir le portrait, marque de lecture au-dessus du cavalier, parcelles en pictogrammes, ombres étirées et éclats nocturnes renforcés. La vidéo prouve le joystick, une construction réelle par bouton, l’aperçu et le déclenchement de la première veille ; le complément de bâtiments de la scène vidéo est préparé par le harnais de preuve. Le parcours des trois nuits, la restauration à l’aube, la victoire et la défaite sont testés par le moteur de simulation, pas montrés intégralement sur la courte vidéo. La faune visuelle et le comportement tactique restent limités.

**Mesure de la première passe** : Chromium en portrait 390×844, environnement cloud, rendu Canvas ; 180 intervalles requestAnimationFrame avec 20 assaillants en mouvement dans une scène de charge dédiée (pas une IA à 20). Moyenne **17,13 ms**, p95 **16,80 ms**. Quelques intervalles longs tirent la moyenne au-dessus du p95. Trois sessions tactiles (360×740, 390×844 et 412×915) : déplacement, construction par bouton, aperçu et première nuit ; zéro erreur console. La vidéo réelle dure 11,8 s.
