# Les Trois Veilles : le pont des salines

**Nouvelle passe : [Vermeil](VERMEIL.md).** Prototype alternatif, l’ancienne adresse continue de servir la version mesurée ci-dessous.

[Prototype jouable](https://les-trois-veilles.ochreforum9.chatgpt.site/pont/) : un seul passage en vraie 3D orthographique Godot, pas un portage des Trois Veilles. Le jeu Canvas reste intact. Joystick à gauche, bascule jour/nuit en bas à droite. En mêlée, le roi attaque automatiquement ; les défenseurs et la tour l’assistent. Clavier : flèches ou ZQSD, puis N.

## Prouvé par test
- À 360 × 740, 390 × 844 et 412 × 915, dans le moteur natif et dans Chromium émulé : traversée du pont au joystick, passage à la nuit et 3 impacts à chaque point de contrôle. Le test Web ne détecte ni défilement, ni avertissement, ni erreur de console. Le pilote du moteur natif signale que le réglage de la V-Sync n’est pas pris en charge, sans erreur applicative.
- Charge native à 390 × 844 : **43,93 ms en moyenne, 58,57 ms au p95** sur 300 intervalles entre débuts d’images, après 1,3 s d’échauffement. Vingt acteurs animés, centres dans le champ de caméra, en éclairage nocturne. Pas d’IA ni de charge de combat dans ce scénario. Godot 4.7.2 Compatibility, Xvfb/Mesa llvmpipe : rendu logiciel, pas un chiffre Android ni un comparatif Canvas.
- Les fichiers du Web exporté servis par l’hébergement ont été comparés aux fichiers testés. La racine du jeu existant conserve son script de rendu.

## Preuves visuelles
[Portraits jour et nuit](preuves/portraits-jour-nuit.webp), [avant/après](preuves/avant-apres.webp), [charge](preuves/charge-20.webp), [prise continue de 12 secondes](preuves/pont-gameplay.mp4). Sortie du moteur à pas fixe pour la vidéo, pas une mesure de fluidité.

Audit indépendant : le sol surexposé et le texte du bouton ont été corrigés. Les unités de droite ne sortent plus du cadre ; le roi se détache sur le pont mais son arrivée est encore partiellement masquée par les arbres. Au contact, des troupes et impacts se confondent encore. Les abords manquent de composition. Ce n’est pas une finition commerciale.

## Non vérifié
Fluidité et autonomie sur un téléphone Android physique, parité avec le Canvas sur le même appareil et validation du style. Les systèmes de progression et les trois nuits restent dans la version existante.

## Reproduire
Ouvrir cette racine dans Godot 4.7.2. Les exports GLB sont inclus. Sources Blender : `art/paysage.py` et `art/acteurs.py`. Voir [CREDITS.md](CREDITS.md).
- Natif : `bash tests/lancer-preuves.sh /tmp/pont-preuves`.
- Web : installer les modèles d’export, puis `godot --headless --path . --export-release "Web (portrait)" /chemin/export/index.html`. Pour un hébergement statique, `tests/preparer_hebergement.py` adapte le conditionnement du WASM.
- Servir l’export sur HTTP local ; `JEU_URL=http://127.0.0.1:8898/pont/ node tests/web.cjs` (Playwright et Chromium requis). `?audit=1` expose seulement l’état lu par le test, sans déclencher d’action.
