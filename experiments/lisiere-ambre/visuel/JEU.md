# La Veine bleue : une première aventure jouable

## Ce que la recherche change dans le jeu

- [La fiche de Wispwood sur Google Play](https://play.google.com/store/apps/details?id=com.wispwood.blade) confirme le combat en vue du dessus, le bois, les gemmes, la fonderie, la progression d’armes et de statistiques, les boss et les zones à déverrouiller.
- [Le prestataire de test](https://lollipoprobot.com/game/ravenblade/) a testé la version Android et situe le jeu en 3D cartoon. Ses illustrations sont issues de la même sélection promotionnelle que la fiche officielle. Elles ne démontrent ni les commandes, ni l’économie, ni l’existence d’une attaque automatique.
- La capture de minage accessible et le rapport horodaté fourni montrent lisibilité du croissant, réactions rapides des ressources et continuité entre course, frappe et butin. Le mouvement exact, le temps de préparation, le déclenchement de la frappe et les coûts du jeu original n’ont pas été vérifiés indépendamment. Aucun modèle, son, HUD ou code de Ravenblade utilisé.

## Cette version originale

Joystick à gauche, **Frapper** à droite (possible en mouvement), **Esquive** plus haut. Une écaille du petit Rochepince, deux bois et deux minerais suffisent à la forge : la recette consomme exactement ce stock et l’outil passe de 1 à 2 dégâts. En se trompant, on garde le butin. Les ressources récompensent un premier trajet sans réapparition obligatoire. Le gardien annonce ses attaques par des zones visibles et sa défaite termine la boucle. Le bouton **Son** coupe les sons synthétisés. Le bouton **Rejouer** demande confirmation avant d’effacer la progression.

Ce n’est ni le jeu commercial ni la V1 complète initialement définie. Une seule clairière : pas de deuxième zone, de fonderie séparée, de trois familles d’ennemis ou d’arbre complet de compétences. Aucune durée novice ou performance Android réelle n’est revendiquée.

## Démarrer et vérifier

Lancer `res://visuel/jeu.tscn` dans le projet pour jouer ; `res://visuel/minage.tscn` reste la galerie distincte. `sh visuel/assembler-web.sh jeu` exporte le jeu indépendamment et `sh visuel/assembler-web.sh minage` exporte la comparaison des rochers. En Web, le jeu ne charge rien des autres jeux.

Test logique natif à partir de la racine du projet :
```sh
XDG_DATA_HOME="$(mktemp -d /tmp/veine-isolated.XXXXXX)" godot --headless --path . --script res://visuel/tests/parcours.gd
```
Le [journal natif](../preuves/jeu-veine/parcours-natif.log) teste les événements tactiles Godot, la recette, le télégraphe du gardien, la victoire, la relecture du fichier v1 et les choix du reset. Les 14,48 s sont des secondes simulées, pas un temps de jeu humain. Les sons originaux sont générés par `sound_game()`, au premier événement de jeu ; aucun asset audio externe.

## Affichage et scénario de charge

Le build Web a rendu les trois [viewports portrait](../preuves/jeu-veine/Veine-bleue-jeu-portrait.webp) sans débordement en émulation. L’audit visuel indépendant à 360 × 740 n’a pas constaté de chevauchement avec le HUD, mais certains libellés de monde sont petits et le gardien distant est partiellement masqué par un rocher.

Le scénario `?audit&charge=30` est isolé, sans sauvegarde : 30 Rochepinces **supplémentaires** animés sur place, dont les 30 centres sont restés dans le cadre. Mesure : 120 intervalles `requestAnimationFrame` après 30 callbacks d’échauffement, viewport 390 × 844, DPR 1, Chromium 141, ANGLE/SwiftShader. **303,88 ms de moyenne ; 366,60 ms au p95 ; aucune erreur console collectée.** Le rendu logiciel n’est pas fluide à cette charge. [Mesures](../preuves/jeu-veine/charge-30.json) et [capture](../preuves/jeu-veine/charge-30.png). Pas de comparaison de vitesse avec l’ancienne démo (scènes et noyaux Chromium différents), ni d’extrapolation vers Android physique.

[Version à essayer sur téléphone](https://le-guet-des-marees.ochreforum9.chatgpt.site/veine-bleue-jeu/) et [comparatif visuel sans HUD](https://le-guet-des-marees.ochreforum9.chatgpt.site/veine-bleue-ab/?still).

[Extrait continu de jeu réel](../preuves/jeu-veine/Veine-bleue-jeu-reel.mp4) : déplacement, combat contre le petit Rochepince et récolte de bois, capturés sur le build Web au rythme du rendu. Il ne montre ni la forge ni la victoire. Le premier bot tout tactile a vaincu le petit Rochepince et récolté le bois, mais a tenté de frapper hors de portée du filon. Le test natif est la preuve de la boucle complète et de la sauvegarde ; cet essai Web ne valide pas à lui seul ces deux points.

## Vérification de la victoire et correctif de sauvegarde

Une seconde partie Chromium (déplacement au clavier, frappe et forge tactiles CDP) a [ouvert la forge](../preuves/jeu-veine/forge.png) et [vaincu le gardien](../preuves/jeu-veine/victoire.png). À ce moment-là, le test a échoué au rechargement sur l’ancienne persistance Web. La version déployée utilise désormais une clé `localStorage` versionnée, tandis que le natif garde `ConfigFile`. Pour le correctif Web, [un déplacement tactile réel a été enregistré](../preuves/jeu-veine/sauvegarde-web.json) : état retrouvé après rechargement puis fermeture et réouverture de l’onglet du même navigateur ; remise à zéro confirmée et clé effacée ; aucune erreur console collectée. La restauration d’une **victoire** est validée de bout en bout côté natif. Elle n’a pas été rejouée jusqu’au bout sur le Web après ce correctif. Le test natif peut émettre un avertissement de nettoyage ObjectDB à la fermeture ; toutes ses assertions passent.
