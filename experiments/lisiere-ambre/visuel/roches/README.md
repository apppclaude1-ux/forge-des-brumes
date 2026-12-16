# La Veine bleue : rochers sculptés

Cette passe est indépendante du HUD et de la partie. Caméra orthographique, focale, pose du héros et position des objets sont constantes à 390 × 844. Le préréglage Web `?still&avant` remet l’ancien régime d’éclairage et l’ancien amas ; `?still` montre le nouveau. Les pixels de l’image témoin à 390 × 844 sont identiques à ceux de la capture de la version précédente. [Avant/après moteur](../../preuves/roches/Rochers-avant-apres.webp).

## Fabrication

Le script Blender `blender -b -P visuel/roches/sculpter.py` produit `amas-sculpte.glb`. Six profils d’ardoise et de calcaire sont définis séparément ; les étages décentrés et les lignes de fracture précèdent le biseau, trois segments avec normales pondérées. Aucun asset tiers. Le sol utilise un nouveau shader qui reçoit les ombres d’une même lumière directionnelle, avec un fond de couleur résiduel. Son dégradé est volontairement moins saturé au centre.

## Audit

Le premier après avait des galets cyan trop lumineux et des ombres dures presque noires ; l’audit indépendant a conduit à réduire l’énergie et le spéculaire de la lumière, relever la base du sol et limiter l’opacité des ombres. Le relief des blocs et l’assise des arbres progressent. La paroi reste géométrique et quelques galets concurrencent encore le gisement. La comparaison change à la fois les formes et l’éclairage, elle ne départage pas séparément leurs contributions. Il n’y a pas de validation d’une équivalence avec Ravenblade.

Canevas Web à 360 × 740, 390 × 844 et 412 × 915, comparés sans débordement en émulation portrait ; [sortie brute](../../preuves/roches/verification.log). La machine n’est pas un téléphone physique.
