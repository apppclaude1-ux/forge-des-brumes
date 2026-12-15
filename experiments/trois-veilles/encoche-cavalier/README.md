# Le Garde des Passes · cheval et chevalier

[Atelier 3D sur téléphone](https://les-trois-veilles.ochreforum9.chatgpt.site/garde/). Quatre vues : **Argile**, **Monture**, **Monté**, **En jeu**. Glisser sur l’image tourne autour du sujet. Cette étude ne modifie aucun des jeux ou ateliers précédents.

## Sculpture
- Monture entière originale. Les équations de tête et d’encolure validées dans Encoche ont été recalées et fusionnées avec le poitrail, le tronc, la croupe et les quatre membres dans un seul champ signé ; elles n’ont pas été exportées puis collées comme un élément séparé. Les muscles, articulations et angles de membres sont construits autour de repères anatomiques. Crins, yeux, corne, tissus, crinet et cuir sont des matières et pièces distinctes là où ils le sont réellement.
- Chevalier original : volumes d’étude en position d’assise, casque ouvert, cuir sous les protections, cape et armure suivant la pose. Le drap de selle est projeté sur le flanc, le crinet sur l’encolure, et les rênes joignent le mors aux repères des mains dans la scène équipée. Aucun asset externe, et la photo de Claud n’a pas été utilisée. Les sources documentaires sont dans [REFERENCES.md](REFERENCES.md).
- Cette sculpture est une **pose**, pas une monture animée, prête à jouer ou validée en mêlée.

## Ce qui a été reproduit
- [Monture et chevalier : quatre vues réelles](preuves/garde-planche.webp) · [avant/après harnachement](preuves/harnachement-avant-apres.webp) · [prise continue Godot](preuves/prise-godot.mp4). Les grands plans sont capturés à 960 × 640, les portraits à 390 × 844. Dans le film, seule la caméra bouge.
- L’audit indépendant a relevé un jour sous le bassin en argile, un étrier mal placé, une chabraque qui traversait le flanc et une queue trop découpée. Les captures suivantes confirment l’assise abaissée, l’étrier rapproché de l’avant-pied, la chabraque au contact et la queue traitée en masse. Le poitrail reste rond, l’appui du postérieur éloigné est ambigu en image fixe, et les détails du harnais disparaissent à distance.
- [Topologie](preuves/topologie.json) : une seule surface source de peau, fermée, sans arête non-manifold. [Export et chargement](preuves/maillage.txt), [test Godot](preuves/test-moteur.txt) et [Chromium avec tactile émulé](preuves/web.json) : quatre vues aux formats 360 × 740, 390 × 844 et 412 × 915, sans défilement ni erreur console. Le rendu natif signale une V-Sync non réglable, sans erreur applicative.
- [Contrôle du futur banc comparatif](preuves/controle-banc.txt) : le même GLB donné comme A et B produit quatre paires d’images pixel à pixel identiques sous les mêmes lumières. Ce test contrôle le banc, il ne compare pas le modèle indépendant.

**Non vérifié :** appuis en mouvement, déformation de la cape et des protections avec une animation, lisibilité pendant un combat, fluidité sur Android physique ou niveau de finition commercial. La vidéo à pas fixe ne mesure pas les performances.

## Fichiers et reproduction
- [Scène Blender éditable](sources-blender/garde-des-passes.blend) et [GLB](art/ensemble.glb). Les scripts originaux sont dans `art/`.
- Avec NumPy, SciPy et scikit-image : `python art/monture_champ.py --out /tmp/encoche-monture.npz` puis `python tests/topologie.py /tmp/encoche-monture.npz`.
- Blender 4.3.2 : `MONTURE_CHAMP=/tmp/encoche-monture.npz ENC_BLEND=/tmp/garde-des-passes.blend blender -b --python art/assembler.py`. Le script utilise le module original de crinet du voisin `cheval-sculpture`.
- Godot 4.7.2 : ouvrir cette racine et lancer la scène. Chargement : `godot --headless --path . -- mode=test`. Captures avec affichage graphique : `godot --path . --resolution 960x640 -- mode=proof out=/tmp/garde`, dossier créé au préalable.
- Banc : `godot --path . --resolution 960x640 res://scenes/comparer.tscn -- a=/chemin/a.glb b=/chemin/b.glb out=/tmp/comparatif`. L’origine et la hauteur globale des deux duos sont normalisées, sans modifier leurs proportions. Une vue garde la couleur, une emploie la même argile, la vue lointaine conserve la même hauteur orthographique.
