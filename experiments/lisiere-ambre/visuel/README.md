# La Veine bleue : plan de direction artistique

Un seul plan portrait Godot 4.7.2, distinct du jeu de la PR. Il n’implémente pas de combat, HUD, contrôle tactile ou récolte. L’étincelle, le balayage, la pose et la fumée sont animés sur une boucle de présentation. Aucun visuel tiers incorporé.

## Construction et vérification

Chemin de scène : `res://visuel/minage.tscn`. Ouvrir dans le projet existant puis lancer la scène courante. `sh visuel/assembler-web.sh` produit un export indépendant sans changer la scène principale. La variable `RUNTIME` désigne le répertoire du moteur Web Godot 4.7.2 du Guet et de sa licence. Déployer l’export sous un chemin séparé. Sur Web, `?still` fige la pose de comparaison.

Le script de capture joue la scène sous Chromium/SwiftShader. Servir l’export par HTTP local, puis lancer `DEST=/tmp/veine-preuves ROOT=http://127.0.0.1:8956/ ALL=1 CHROMIUM=/chemin/chromium node visuel/capturer.cjs`. Node, Playwright et son FFmpeg sont nécessaires. Le clip diffusé coupe uniquement le chargement du début ; les mouvements restants sont à vitesse réelle.

## Audit et limites

- **Vu dans la référence :** une image extraite à 8,5 s montre un centre très lisible : rochers ardoise aux contours nets, plan de sol vert peu chargé, foyers orangés et balayage clair. Le héros représente environ 5–6,5 % de la hauteur d’après l’analyse horodatée fournie ; le MP4 brut n’a pas été accessible dans ce fil. C’est une cible de cadrage, pas une mesure du moteur de Ravenblade.
- **Rendu dans le moteur :** scène originale avec rochers à profils biseautés et contours, terrasse, chemin, petits fours bleus, héros Orée et arbre-miel du projet, lumière nocturne/verts contrastés et geste lumineux. Un audit indépendant de deux captures a repéré des silhouettes rocheuses noires, une terrasse sans assise et des fours trop proches de tourelles. Entre les versions, correction du sens des faces, ajout d’ombres sur la terrasse, séparation héros/rochers et détail du foyer.
- **Testé :** démarrage Godot en mode headless, puis scène Web à 360 × 740, 390 × 844 et 412 × 915. Toile sans débordement, aucune erreur console collectée par le test. [Journal](../preuves/minage/verification.log).
- **Preuves :** [trois captures portrait](../preuves/minage/Veine-bleue-trois-formats.webp), [comparaison avec l’ancienne démo](../preuves/minage/Veine-bleue-avant-apres.webp), [enregistrement réel du moteur](../preuves/minage/Veine-bleue-plan-moteur.mp4), [premier rendu avant corrections](../preuves/minage/avant-audit.png). L’avant/après compare la version jouable précédente et ce plan visuel, pas deux scripts de gameplay équivalents.
- **Écart restant :** la paroi lit encore comme un rempart trop régulier et les ombres d’assise sont moins naturelles que dans la référence. La densité d’animation, les effets de contact et le degré de finition ne sont pas ceux du jeu de référence. Aucun test de performance Android, d’ergonomie ni de gameplay n’est revendiqué.
