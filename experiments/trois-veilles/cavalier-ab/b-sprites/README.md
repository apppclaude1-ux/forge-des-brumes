# Méthode B · Cavalier en poses peintes, 2,5D

Même source de poses et même cadrage que l’essai de sculpture. Aucun pack : les entrées sont les PNG transparents du nouveau cavalier original. Pas de changement de vitesse ni de trajectoire. Les atlas sont des images, le lecteur est Godot 2D ; aucun maillage n’est réimporté dans la méthode B.

1. Recevoir les 72 PNG RGBA 0000.png à 0071.png, 390×844, 12 i/s.
2. Exécuter python peinture.py ENTREE build --fps 12. retouches.json contient les traits et aplats tracés à la main aux poses clés. Leurs positions sont interpolées localement entre clés et découpées par le masque réel du personnage.
3. Ouvrir ce dossier dans Godot et lancer la scène. Avec les arguments utilisateur frame=30 out=/chemin/rendu.png, une pose est figée et le viewport capturé si un affichage GPU ou logiciel est disponible. La lecture sans arguments boucle les poses. Le lecteur peint trois glacis en guise d’ombre sous les sabots.
4. Capturer la scène avec le mode Movie Maker, 12 i/s et 72 images pour une boucle non ralentie.

## Ce qui est peint, ce qui ne l’est pas

- Dessin auteur : traits et plages de couleur localisés (coordonnées de canevas des poses clés). Ils ne sont pas un filtre global. Les positions des traits intermédiaires sont calculées.
- Automatique : contours de pente à partir du bord alpha, mélange léger des bleus, vermillons, ors et ivoires selon leur famille et leur luminance, découpage et atlas. Ce n’est pas une animation dessinée image par image à la main. Le profil, les mouvements, les grandes ombres de volume et le cadrage viennent du rendu 3D original d’entrée.
- Format : 12 poses de référence par seconde. Une éventuelle vidéo à plus haute fréquence affiche des duplications, non des poses nouvelles. Le procédé ne produit pas de nouveaux angles de caméra ni un personnage 2D orientable arbitrairement.

Pour réexécuter les preuves : lancer un serveur d’affichage X11 (physique ou virtuel) et appeler sh preuves.sh. Les captures viennent du viewport de Godot. Le shell s’arrête si les journaux contiennent une erreur applicative.

## Preuves réelles
Départ (pose 0), marche (22), armé (51) et coupe (56) sont des captures du viewport à **390×844**, fond mesuré sur A : **#e1c8a4**. Le MP4 contient **72 images à 12 i/s (6,00 s)** ; un doublon de fin ajouté par la fermeture du Movie Maker est supprimé à l’encodage. Aucun modèle importé par le lecteur B. Les journaux du rendu natif ne montrent pas d’erreur applicative ; X11/llvmpipe affiche un avertissement de pilote VSync.

### Deuxième passe visuelle
Dix retouches tracées sur coordonnées de poses (photos de marche et de coupe) : trois grands pans de robe bleutés à bords francs sur l’encolure, l’épaule et la croupe, chanfrein et crinière repris par traits locaux, pli vermillon explicite, arête claire du casque, ourlet et deux arêtes du fer. Les contours calculés restent cantonnés aux pentes ombrées. Le caractère facetté n’est pas effacé : la base reste la projection de la sculpture A, et les bords peints interpolés ne sont pas re-dessinés entre chaque paire de poses.
