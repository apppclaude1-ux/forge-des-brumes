# Le Guet des Marées — deuxième passe 3D

Cette création est distincte du jeu 2D et n’étend pas sa progression. Les modèles et animations viennent uniquement des scripts de ce projet.

## Prouvé par tests

| Portrait | Godot natif, événements tactiles injectés | Export Web puis Chromium, événements tactiles CDP |
|---|---|---|
| 360×740 | 8,77 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact, 0 erreur console |
| 390×844 | 8,62 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact, 0 erreur console |
| 412×915 | 8,57 m, 6 touches, 2 Rochepinces vaincus | déplacement et impact, 0 erreur console |

Les dimensions physiques sont vérifiées dans les PNG. Dans les trois parcours natifs, chaque villageois a marché ; la distance mesurée entre les centres au sol reste ≥ **1,350 unité** aux contacts échantillonnés et **36 sommets d’enveloppe** (six toitures) restent dans la zone de cadrage mesurée. Ce sont des indicateurs de géométrie, pas un test de tous les pixels. [Journal Web](preuves/web.json), journaux natifs [360](preuves/360x740.log), [390](preuves/390x844.log), [412](preuves/412x915.log). Les journaux natifs contiennent un avertissement VSync du pilote X11, aucune erreur applicative.

[Charge](preuves/20-ennemis.webp) : Godot 4.7.2 natif, 390×844, Mesa llvmpipe logiciel, lumière et ombres actives. Les centres des 20 instances Rochepince animées sont dans le champ ; les silhouettes de la foule peuvent se superposer. Sur 300 intervalles de la boucle, **37,01 ms de moyenne, 36,13 ms de médiane, 43,55 ms au p95** ([journal](preuves/charge.log)). Ni un combat avec 20 IA ni une mesure Android. À la passe précédente, la moyenne de ce même scénario était de 34,85 ms.

## Vu dans le moteur, après audit indépendant

- [Vidéo réelle Godot, 16,30 s](preuves/gameplay-godot.mp4), 390×844, capture fixe à 30 i/s : pas, pivots, montée de l’épée, réaction à la pince, impact, ondulation de cape et retour devant les habitations. Six frappes, deux Rochepinces vaincus, deux blessures pendant la prise.
- [Comparatif avant/après](preuves/avant-apres.png) en PNG. Ancien problème confirmé dans l’image précédente : le È était remplacé par un caractère manquant. Nouveau libellé construit en Unicode U+00C8 et dessiné avec une police qui contient le glyphe. L’auditeur a vérifié l’accent grave visible dans le fichier final.
- Visage articulé (clignements, sourcils, ouverture de bouche), deux déformations continues dans le maillage de la cape, appuis avec rotation des genoux et transfert des hanches, attaque avec préparation, passage et retour. Plus lisible et moins rigide ; le clignement reste discret au cadrage de jeu.
- Six bâtiments et trois habitants animés près de la place et des tables. Le premier audit a signalé un versant droit encore coupé. La maison orange a été rapprochée du centre et son débord réduit ; le second contrôle ne voit plus de toiture coupée par le cadre aux trois tailles. Derrière la place, certaines couronnes et toitures se masquent naturellement par perspective.
- Les torses vigie/Rochepince restent distincts dans l’attaque contrôlée. Les pinces, l’épée et les effets peuvent se croiser. Le garde-fou de séparation et l’audit des captures ne prouvent pas toutes les trajectoires possibles.

| Portrait natif | Village | Impact |
|---|---|---|
| 360×740 | [Capture](preuves/360x740-01-village.webp) | [Capture](preuves/360x740-02-impact.webp) |
| 390×844 | [Capture](preuves/390x844-01-village.webp) | [Capture](preuves/390x844-02-impact.webp) |
| 412×915 | [Capture](preuves/412x915-01-village.webp) | [Capture](preuves/412x915-02-impact.webp) |

## Non vérifié

Android physique, mémoire réelle et cadence GPU mobile. Le test Web émulé ne démontre ni les gestes système ni la fluidité de tous les navigateurs mobiles. Pas d’interactions de dialogue ou de simulation sociale des habitants : leurs parcours et occupations restent scénarisés.
