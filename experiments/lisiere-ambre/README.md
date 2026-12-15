# Lisière d’Ambre

Porte de direction artistique : action-RPG tactique original, portrait, dans une clairière autour d’une forge. Ce prototype est indépendant du Guet et des Trois Veilles.

Sur téléphone : joystick à gauche, frappe contextuelle et esquive à droite. Sur clavier : flèches / ZQSD / WASD, Espace pour frapper ou récolter, Maj pour esquiver, E pour valider la forge.

La boucle introduit les actions une à une. Repousser le Brumecoque, couper au pied de l’arbre marqué, frapper le filon, puis retourner à la forge. Une frappe de récolte donne deux unités de sa ressource. L’amélioration coûte **2 bois + 2 ambres** ; les dégâts passent de 1 à 2. Le gardien est accessible ensuite. Les monnaies laissées par les créatures ne bloquent pas cette boucle.

## Lancer et vérifier

- Ouvrir `project.godot` avec Godot 4.7.2, mode Compatibilité, puis exécuter la scène principale.
- Test déterministe : `godot --headless --path . --editor --import --quit` puis `godot --headless --path . -- mode=test`.
- Export : installer les modèles d’export Web de la même version dans Godot et choisir le préréglage **Web (portrait)**. Pour le déploiement d’audit, `tests/assembler-web.sh` exporte le PCK et reprend le moteur HTML/JS/WASM du Guet (Godot 4.7.2 sans threads, chemin `RUNTIME`).
- Test Web : installer Playwright, servir l’export par HTTP local, puis `CHROMIUM=/chemin/chromium LISIERE_URL=http://127.0.0.1:8952/ node tests/web.cjs`. Option `ENREGISTRER=1` avec le FFmpeg de Playwright pour la vidéo.
- Détails et limites : [rapport de la porte DA](RAPPORT-DA.md). Sources et licences : [CREDITS](CREDITS.md).
