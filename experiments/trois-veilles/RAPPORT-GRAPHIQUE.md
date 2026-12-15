# Les Trois Veilles — passe graphique « Céramique et marée »

Passe visuelle, pas une extension. Les règles, vagues, ressources et coûts sont inchangés. Tous les décors, géométries, textures de lumière et effets sont produits par les scripts ; aucune image ou géométrie externe n’entre dans le jeu.

## Images réelles

| Portrait | Jour | Nuit |
|---|---|---|
| 360×740 | [Capture](preuves/graphismes/360x740-jour.webp) | [Capture](preuves/graphismes/360x740-nuit.webp) |
| 390×844 | [Capture](preuves/graphismes/390x844-jour.webp) | [Capture](preuves/graphismes/390x844-nuit.webp) |
| 412×915 | [Capture](preuves/graphismes/412x915-jour.webp) | [Capture](preuves/graphismes/412x915-nuit.webp) |

[Planche des trois formats](preuves/graphismes/portraits.webp) · [avant/après jour](preuves/graphismes/avant-apres-jour.webp) · [avant/après nuit](preuves/graphismes/avant-apres-nuit.webp). Les deux comparatifs sont des prises réelles par le moteur dans un état contrôlé, pas des maquettes. Les deux versions ont sept constructions identiques, le même emplacement du roi et, la nuit à **3,648 s simulées**, cinq assaillants lancés dont quatre vivants. [État comparé](preuves/graphismes/etat-comparatif.json). Cette fixture visuelle est distincte du parcours au joystick vidéo.

[Prise continue](preuves/graphismes/jeu-continu.mp4), 27,24 s, 390×844, 25 i/s : royaume neuf, construction par interaction réelles, traversée complète du pont principal vers 4 s, quatre bâtiments payés, nuit déclenchée vers 15 s, cinq assaillants repoussés et un bâtiment réparé à l’aube (vers 24 s). Le harnais n’écrit pas l’état de jeu ; il le lit pour piloter de vraies entrées tactiles. Le MP4 est un transcodage, sans coupe. [Pont](preuves/graphismes/390x844-pont.webp) · [Aube réparée](preuves/graphismes/390x844-aube.webp) · [Trace](preuves/graphismes/390x844-prise.json).

## Comparaison d’images avec Thronefall

Trois extraits vidéo de gameplay de la [fiche Steam des éditeurs](https://store.steampowered.com/app/2239150/Thronefall/) ont été téléchargés et décodés, puis inspectés en planches temporelles à une image toutes les 0,5 s. Les temps ci-dessous sont relatifs à chaque extrait, pas au début d’une partie. Rien des extraits n’est redistribué dans le jeu. Les comparaisons entre titres portent sur des fonctions visuelles analogues, pas sur des niveaux ou cadres identiques.

| Extrait observé | Images clés | Lecture de la référence | Comparaison à l’état équivalent et correction |
|---|---|---|---|
| Vallée ocre, transition vers la nuit | 0,0 s ; 1,5 s ; 2,5 s ; 3,5 s | Grands aplats séparés par des escarpements ; un seul vecteur d’ombre très affirmé. Puis grande coupure de valeurs au crépuscule. | L’avant faisait du sol un quadrillage qui concurrençait le roi. Sol, ombres de végétation, champs et chemins sont composés sur deux calques pré-rendus : prairie plus calme, veines de talus concentrées, rivage continu et nuit plus bleue. L’épaisseur des falaises de la référence reste supérieure. |
| Construction verte puis vallée maritime | 0,0 s ; 1,5 s ; 2,0 s ; 3,5 s | Petites enseignes jaunes, masses de toitures simples ; eau et voirie guident vers les ouvrages. Presque pas de panneau en jeu dans cet extrait. | Marques au sol conservées, bandeau plus compact et consigne escamotée en déplacement. Berges avec écume mobile et bandes de reflets, barque et hameau avec des auvents. Le point de vue suit plus doucement l’approche du pont ; la traversée montre ses deux culées. |
| Défense nocturne, impacts puis charges | 0,0 s ; 0,5 s ; 2,0 s ; 3,0 s | Épée et trajectoires dessinées en blanc presque pur ; la séparation des unités tient surtout aux silhouettes et accents jaunes/roses sur fond sombre. | Cavaliers et factions reçoivent des lumières différentes ; les halos des lampes sont plus courts et éclairent aussi le sol. Les flèches ont maintenant une pointe, les arcs un trait épais, les impacts une poussière fine et des éclats. Quand plusieurs unités se recouvrent, le résultat reste moins distinct que dans la référence. |

## Trois itérations et trois contrôles indépendants

1. **Maillage et composition** : bermes et eau surélevées au-dessus du lit creusé, chemins à bords gradués, ombres pré-rendues. Audit : surfaces plus calmes, mais le raccord du pont était toujours coupé et la lisibilité nocturne restait à renforcer.
2. **Hiérarchie** : végétation par groupes, auvents, fenêtres au sol, HUD réduit, bande de lumière plus discrète, filé de flèche et poussière. Audit : amélioration du cavalier et du combat ; extrémité rectangulaire du chemin sud, raccord de pont et micro-copie « 1 assaillant » à corriger.
3. **Finitions et comparaison contrôlée** : chemin prolongé hors cadre, faibles touches de fleurs et d’herbes mobiles, barque et rubans de reflets, caméra guidée par la direction. Relire le pont depuis la [traversée réelle](preuves/graphismes/390x844-pont.webp), car son raccord gauche ne tient pas toujours dans le plan de départ. Le pont secondaire est également tronqué dans certaines prises. L’auditeur a revu les quatre images comparables et la traversée, indépendamment de la construction.

## Tests et performance

- [Quatre tests de simulation](preuves/graphismes/tests-unites.txt). Trois prises tactile jusqu’à l’aube aux formats [360](preuves/graphismes/360x740-prise.json), [390](preuves/graphismes/390x844-prise.json), [412](preuves/graphismes/412x915-prise.json). Zéro erreur console, quatre achats, cinq assaillants repoussés et une réparation dans chacune.
- [Victoire sur les trois nuits et défaite rejouées](preuves/graphismes/parcours-complet.json) en navigateur tactile à 390×844, sans écrire l’état du jeu : 27 assaillants repoussés, huit achats, sept réparations cumulées et 48 PV au donjon ; seconde partie sans construction perdue en première veille. Ce parcours intégral ne fait pas partie de la courte prise.
- Mesure A/B sur la même machine, rendu logiciel, Chromium 390×844, 20 silhouettes animées, sans IA ; 300 intervalles rAF, 1,5 s d’échauffement, deux exécutions successives. [Avant](preuves/graphismes/performance-avant.json) : **17,56 ms de moyenne, 33,20 ms p95**. [Après](preuves/graphismes/performance-apres.json) : **16,67 ms / 16,70 ms**. Pas de régression dans ce scénario. Le sol, ses ombres fixes et les champs sont mémorisés sous deux teintes et la mise à jour du HUD est limitée aux textes modifiés. Ce test n’établit ni un temps GPU isolé, ni la cadence de toutes les scènes.

## Plafond et non vérifié

C’est le plafond de cette passe, pas une parité avec Thronefall : le relief et les ombres restent moins précis dans les grandes masses, et la séparation des unités reste plus fragile sur les mêlées chargées. Le parcours et l’audit n’évaluent pas une horde plus dense que les vagues de ce jeu. Téléphone Android physique, consommation mémoire et à froid, cadence sur GPU mobile et équilibre humain non vérifiés.
