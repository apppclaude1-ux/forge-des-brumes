# L’Éperon de sel
Étude isolée pour **Les Trois Veilles**. Ce modèle est une création séparée, pas un remplacement de Vermeil. Aucun décor, personnage, gameplay ou site existant n’a été modifié. [Ouvrir l’atelier](https://les-trois-veilles.ochreforum9.chatgpt.site/eperon/) ; une pression sur l’écran ou sur Espace relance la démonstration.

## Hypothèse
Le style doit se voir avant la couleur. La monture a une nuque, un garrot et une croupe dessinés en sections distinctes, au lieu de volumes génériques empilés. Le cavalier n’a ni couronne royale ni bannière : casque émaillé à visière en bec, cimier court incliné et trois pans de cape. La coupe travaille le bassin, le torse, l’épaule, le coude et le poignet ; son filet lumineux est calculé à partir de la pointe réellement animée.

## Vu dans le moteur
- [Avant/après silhouettes](preuves/silhouettes-avant-apres.webp) : l’ancien GLB Vermeil est importé seulement pour le comparatif, à la même hauteur 3D et au même cadrage. La position des modèles est recentrée et l’ancien est immobile. Aucun morceau de l’ancien modèle n’est utilisé dans la nouvelle création.
- [Planche du studio](preuves/planche-atelier.webp) et [prise continue de 10,83 s](preuves/prise-godot.mp4), sans montage, à 390 × 844. La cadence vidéo est imposée par Movie Maker, pas un benchmark.
- Audit indépendant en images et sur les photogrammes extraits des deux prises : la différence reste visible à petite échelle. Après correction de l’armé, la lame passe au-dessus du casque sur plusieurs images. Elle se confond encore un instant avec l’encolure sombre dans la fin de la coupe. Le dernier plan ne démontre pas à lui seul l’absence de glisse ni la lisibilité contre les bâtiments et les unités du bourg.

## Prouvé par test
- [Godot natif](preuves/test-moteur.txt) : GLB instancié, 30 pivots pilotés disponibles, alternance des pattes, cape articulée, anticipation puis relâché distincts, pose reproductible, points de mesure de la lame. Pas d’erreur applicative sur la [capture ni sur la prise](preuves/prises-natives.txt). Mesa llvmpipe émet un avertissement V-Sync.
- [Chromium avec émulation tactile](preuves/web.json) : séquence chargée puis relancée au toucher à **360 × 740**, **390 × 844** et **412 × 915**, sans défilement, avertissement ou erreur de console.

## Non vérifié
Lisibilité de la nouvelle monture dans une mêlée du jeu, performances sur Android physique, rythme de jeu ou comparaison à une production commerciale. Les appuis sont corrigés en YZ, pas verrouillés latéralement ; l’observation des plans ne suffit pas à démontrer leur stabilité en situation de jeu.

## Reproduire
- Blender 4.3.2 : `blender -b -t 4 --python art/sculpter.py`. Le GLB régénéré est inclus.
- Moteur test et capture : `bash tests/preuves.sh /tmp/eperon` (Godot 4.7.2, affichage graphique pour les captures).
- Comparatif : exporter l’ancien modèle à partir du dépôt parent avec `git show 825fabaef28c191d3fbf672cf0b0e4a2a9b5cc38:experiments/trois-veilles/pont-godot/art/cavalier.glb > /tmp/vermeil.glb`, puis `godot --path . --resolution 390x844 -- mode=compare out=/tmp/eperon compare=/tmp/vermeil.glb`.
- Tests Web : servir l’export Godot sur HTTP local ; définir `ATELIER_URL` vers sa racine et lancer `node tests/web.cjs` avec Chromium et Playwright. `?audit=1` expose des données de lecture, sans déclencher d’action.
