# Le Guet des Marées — bilan du test 3D

Cette création est distincte de la porte DA 2D et n’étend pas sa progression.

## Tests

| Taille physique de la capture | Godot natif, événements tactiles injectés | Export Web puis Chromium, événements tactiles CDP |
|---|---|---|
| 360×740 | 5,61 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact vérifiés, 0 erreur console |
| 390×844 | 5,94 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact vérifiés, 0 erreur console |
| 412×915 | 8,33 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact vérifiés, 0 erreur console |

Les dimensions ont été vérifiées sur les PNG bruts. Le test Web a également comparé la taille CSS du canvas et du document au viewport, sans défilement aux trois dimensions. Voir [journal Web](preuves/web.json) et journaux natifs [360](preuves/360x740.log), [390](preuves/390x844.log), [412](preuves/412x915.log). Les journaux natifs ne contiennent pas d’erreur applicative. **Ils contiennent un avertissement de pilote X11 sur VSync** : ce n’est donc pas un journal natif entièrement silencieux. Le premier essai headless carré sans affichage ne testait pas correctement l’entrée ; un essai 360 a aussi révélé une conversion manquante des coordonnées de test. La conversion a été corrigée et la série native relancée.

## Mesure de charge

[Capture](preuves/20-ennemis.webp) et [journal](preuves/charge.log). Godot 4.7.2 natif, 390×844, Mesa llvmpipe logiciel, lumière et ombres actives. Les 20 instances sont animées (pattes et pinces), leurs 20 centres sont dans le frustum, quelques silhouettes se chevauchent. Après échauffement : **300 intervalles entre images, moyenne 34,85 ms (~28,7 i/s), médiane 32,78 ms, p95 43,05 ms**. Mesure par horloge monotone de la boucle, sans enregistrement ni pas de simulation forcé ; ce n’est ni un test GPU isolé, ni un combat à 20 IA, ni une garantie Android.

## Preuves visuelles Godot

- Portrait 360×740 : [village](preuves/360x740-01-village.webp), [impact](preuves/360x740-02-impact.webp).
- Portrait 390×844 : [village](preuves/390x844-01-village.webp), [menace](preuves/390x844-01b-menace.webp), [impact](preuves/390x844-02-impact.webp), [jetée](preuves/390x844-03-jetee.webp), [victoire](preuves/390x844-04-apres.webp).
- Portrait 412×915 : [village](preuves/412x915-01-village.webp), [impact](preuves/412x915-02-impact.webp).
- [14,67 s de jeu](preuves/gameplay-godot.mp4), capturé depuis Godot Movie Maker à 30 i/s : pas, pivots, pinces, impact, recul et réactions ; 6 touches, 2 ennemis vaincus, 1 blessure à la vigie dans cette prise. Le taux de capture imposé n’est pas le résultat de performance.
- [Comparatif avant/après](preuves/avant-apres.webp). L’auditeur distinct a signalé un éclairage surexposé, des silhouettes déjà superposées, un impact masqué et un sol trop contrasté. Après correction et recapture : lumière et terrain adoucis, deux entrées ennemies écartées, chapeau relevé, arc d’impact et chiffres visibles sur les images et les extraits vidéo. Son second contrôle confirme les corrections et relève encore des maisons coupées au bord du cadre et des recouvrements au contact.

## Limites / non vérifié

Android physique, navigation système et cadence GPU mobile non vérifiés. Pas d’animation faciale, pas de capture de mouvement, et quelques silhouettes se mêlent en mêlée. Le cadrage serré en largeur coupe des toitures ; le rivage présente une limite géométrique visible tout en bas de certains plans. Le sabre et le Rochepince se lisent, mais le jeu d’acteur et le décor n’ont pas la densité d’une production commerciale. Pas de son dans cette scène. La scène est conçue uniquement comme exercice autonome de création 3D.
