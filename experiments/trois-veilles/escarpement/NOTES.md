# Les Trois Veilles — Escarpement de sel

Direction graphique autonome pour le jeu Canvas, sans images ni assets importés. Les modules `monde.mjs`, `jeu.mjs`, `style.css` et le HTML proviennent sans modification du build Canvas servant de base ; seules les formes, la palette et la caméra dans `vue.mjs` divergent. L’économie, les trois nuits et l’IA restent intactes.

Servir ce dossier avec `python3 -m http.server 8898`, puis ouvrir le port 8898 dans un navigateur. Les deux scripts de test de navigateur emploient Playwright et un exécutable Chromium (défaut : /tmp/chromium, configurable par CHROMIUM).

**Vérifié** : quatre tests de logique (construction, trois nuits et réparation, défaite, collision du donjon) ; joystick et transition vers la nuit via interface, zéro erreur console, à 360×740, 390×844 et 412×915. Les captures nocturnes contrôlées emploient une ville préparée via l’API de test avant déclenchement tactile de la nuit. Le film est une courte prise de jeu, pas trois nuits complètes.

**Vu** : masse du fleuve renforcée par des gradins calcaires, arbres en bosquets et ombres longues cohérentes, une halle salinière à trois arches et deux portes asymétriques, palette plus distincte jour/nuit. Après première capture, des traits traversant les canopées ont été remplacés par des contours projetés et atténués. Des terrasses de salines ont aussi été mises au sud. Au téléphone, les accents lumineux sont davantage hiérarchisés, mais la figurine reste petite et le pont secondaire au nord est parfois coupé ; la profondeur des masses et le détail des silhouettes ne sont pas ceux d’un jeu commercial mûr.

Contre-audit : palette nocturne du fleuve assourdie, reflets et traits riverains réduits, grandes faces calcaires un peu plus hautes et palette de prairie resserrée. Réauditée dans les mêmes trois formats. Le fleuve reste présent mais n’est plus l’accent saturé de la scène ; le roi et les torches du village attirent davantage le regard.

**Non vérifié** : appareil Android physique, performances sur appareils d’entrée de gamme, partie de trois nuits complète rejouée manuellement après cette variante purement graphique.
