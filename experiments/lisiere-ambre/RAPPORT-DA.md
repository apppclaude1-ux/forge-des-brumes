# Lisière d’Ambre : porte de direction artistique

[Lancer la scène dans le navigateur](https://le-guet-des-marees.ochreforum9.chatgpt.site/lisiere-ambre/) (accès privé du projet). Projet autonome, sans modification des autres jeux.

## Référence réellement consultée

Le lien YouTube fourni n’a pas donné accès aux images de la vidéo : la session de vérification a rencontré la protection antirobot. L’analyse se limite aux [captures officielles de la fiche du jeu](https://play.google.com/store/apps/details?id=com.wispwood.blade) : caméra inclinée, silhouette compacte et arme lisible, contrastes de silhouettes, ombres étirées et accents de ressources localisés. On ne déduit pas de ces images le rythme, l’angle exact, les animations ni la réponse des commandes du jeu de référence. Notre carte, modèles, progression locale et interface sont distincts.

## Audit visuel

L’[avant/après réel à 390 × 844](preuves/Lisiere-d-Ambre-avant-apres.webp) confronte le premier rendu moteur à la capture après corrections. L’audit indépendant a signalé un sol sans chemin (faces inversées), une forge presque hors champ, une tenue trop proche de l’habitante et des hautes lumières écrasées. Corrections : normales et ombres du terrain, sentier plus lisible, forge rapprochée, finesse de l’éclairage, tenue d’Orée passée au turquoise et regroupement des herbes.

[Captures aux trois tailles](preuves/Lisiere-d-Ambre-portraits.webp) : 360 × 740, 390 × 844 et 412 × 915. Restent en dessous du niveau visé : un bord de toit peut masquer les bottes au départ, le héros et le Brumecoque se touchent légèrement en mêlée, les hautes lumières de la canopée et du monstre restent fortes, les bordures d’ombres sont irrégulières et le sol manque de variété. L’audit ne valide pas une finition commerciale. Le modèle de Brumecoque compte 51 740 triangles indexés à la source ; une variante de maillage simplifiée à cette distance ferait passer moins de géométrie à l’écran, mais son gain réel et son rendu restent à mesurer.

[Montage vidéo : 28,96 s de jeu réel](preuves/Lisiere-d-Ambre-jeu-reel.mp4), sans accélération ni insertion de maquette. Quatre extraits montrent déplacement, combat, récolte et gardien ; ce n’est pas une prise continue. L’enregistrement source dure 141,44 s. Autres captures : [combat](preuves/combat.png), [récolte](preuves/recolte.png), [forge](preuves/forge.png), [gardien](preuves/gardien.png), [victoire](preuves/victoire.png).

## Testé

- Test déterministe Godot, pas de 1/60 s : première créature battue, 2 récoltes, paiement exact, puissance doublée et gardien battu. 11,30 secondes **simulées** ; ce chiffre n’est ni le temps de jeu humain ni un test des objectifs de la V1. [Sortie du test](preuves/test-godot.log).
- Trois viewports tactiles Chromium : toile à la taille de l’écran, aucun débordement horizontal ou vertical.
- Parcours automatisé complet à 390 × 844 par événements tactiles Chromium : **133,258 s réelles** sur la machine, 2 créatures battues, 2 récoltes, arme de puissance 2, 3 points de vie restants ; aucune erreur ni alerte console captée. [JSON brut](preuves/mesures-web.json). Ce n’est pas une mesure de temps de jeu humain ni un résultat Android.
- Paquet hébergé : document et ressources PCK/WASM téléchargés avec succès (HTTP 200 sous accès autorisé) ; PCK et WASM correspondent au build local. Essai navigateur automatisé réalisé sur le build local, pas sur l’authentification du Site.

## Mesure de charge

Chromium 158, Linux, ANGLE/SwiftShader (rendu logiciel), viewport 390 × 844 DPR 1. Mode de charge avec 20 Brumecoques animés au repos, sans déplacement ni IA, 20 centres dans le champ caméra (certains modèles se recouvrent). Après 55 callbacks d’échauffement, 300 intervalles de `requestAnimationFrame` : **634,0 ms de moyenne**, **766,6 ms au p95** (rang supérieur). [Capture de charge](preuves/charge-20.png) et [résultats](preuves/mesures-web.json). C’est non fluide dans cet environnement. Débit graphique Android et charge à 30 ennemis non mesurés.

## Non vérifié ou hors périmètre

Vidéo YouTube, comparaison image par image avec la référence, test humain de compréhension en 60 secondes et Android réel. Le jeu complet, les zones suivantes, les trois profils d’ennemis, le boss à patterns, la sauvegarde persistante, les sons et les objectifs 3 min/8–12 min sont hors de cette porte. Aucun déploiement public GitHub Pages n’est revendiqué.
