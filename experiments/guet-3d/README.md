# Le Guet des Marées
Une vigie au ciré safran protège un hameau de pêcheurs. Deux Rochepinces émergent de la grève. Le sabre de sel interrompt leurs attaques si le coup arrive à temps.

Ce test 3D est autonome : il ne modifie aucun fichier du jeu 2D et n’en réutilise ni les sources ni les assets.

## Jouer
- Ouvrir ce dossier comme projet dans **Godot 4.7.2**, puis lancer **F6 depuis `scenes/guet.tscn`** ou **F5**. Les quatre GLB générés sont inclus. Au clavier : flèches ou ZQSD / WASD et Espace. À l’écran : joystick à gauche, frappe à droite.
- Pour jouer dans un navigateur, installer les modèles d’export **Godot 4.7.2** puis exporter avec le preset **Web (portrait)** :
  ```sh
  mkdir -p build
  godot --headless --path . --editor --import --quit
  godot --headless --path . --export-release "Web (portrait)" build/index.html
  python3 -m http.server 8760 --directory build
  ```
  Sur la même connexion locale, ouvrir l’adresse du serveur depuis le téléphone (pas `file://`). Le preset Compatibility/WebGL 2 ne demande pas les en-têtes COOP/COEP, car les threads Web sont désactivés. Le Web a été testé en portrait tactile émulé, pas sur un téléphone physique.
- Les modèles, textures procédurales, poses et décor sont créés ici. `blender -b --python art/construire.py` régénère les quatre GLB avec Blender 4.3.2. Aucun pack, modèle, décor, bruitage ni texture externe. Le texte utilise la police par défaut du moteur et la scène utilise des formes de HUD dessinées par le script.

## Contrôle
[Audit indépendant, résultats et limites](RAPPORT.md) · [vidéo de jeu Godot](preuves/gameplay-godot.mp4) · [avant/après](preuves/avant-apres.png).
