# Les Trois Veilles · Escarpement de sel

[Variante jouable sur téléphone](https://les-trois-veilles.ochreforum9.chatgpt.site/escarpement/) · [Jeu existant](https://les-trois-veilles.ochreforum9.chatgpt.site/). Variante graphique autonome du jeu Canvas ; l’original reste en place. Pas de reproduction de la carte, des bâtiments ou d’assets de la référence. Tous les décors de ce rendu sont originaux.

**Choix visuels.** Grandes masses de calcaire, fleuve bleu, bosquets en groupes et longues ombres. Halle salinière à trois arches et portes dissymétriques, avec des terrasses propres à cette carte. La nuit, le fleuve recule pour laisser les fenêtres et bâtiments utiles guider la lecture. Le cadre reste adapté au portrait, pas transposé à l’identique depuis l’image horizontale.

**Preuves réelles.** [Six captures jour/nuit](preuves/portraits-escarpement.webp), [correction nocturne](preuves/corrections-escarpement.webp), [prise tactile continue](preuves/escarpement-jeu.mp4), environ 19 s avec deux placements réels de murs, aperçu et combat nocturne. Les captures nocturnes contrôlées emploient une ville préparée via l’API de test avant déclenchement tactile ; le film n’est pas un parcours de trois nuits.

**Testé.** [Quatre tests de logique](preuves/tests-logique.txt) ; [joystick et entrée en veille](preuves/parcours-ui.txt) sans erreur de console aux trois formats 360 × 740, 390 × 844 et 412 × 915. Les fichiers jeu.mjs, monde.mjs, index.html et style.css sont identiques au build Canvas de référence : économie, IA et règles des trois nuits inchangées.

**Limites visuelles.** Le contre-audit repère mieux le royaume quand l’eau est désaturée, mais certaines falaises se lisent encore comme un terrain en facettes plutôt que comme de grands pans continus. Le cavalier est petit et un pont secondaire sort parfois du cadre. Pas encore la finition de la référence.

**Non vérifié.** Android physique, performances mobiles et trois nuits complètes rejouées manuellement dans cette variante. Aucun pack ni service tiers.
