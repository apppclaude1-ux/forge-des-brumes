# Le pont des salines · Vermeil

[Jouer à la passe Vermeil](https://les-trois-veilles.ochreforum9.chatgpt.site/pont-vermeil/) · [Comparer avec le premier pont](https://les-trois-veilles.ochreforum9.chatgpt.site/pont/). Le jeu Canvas, sa progression et ses trois nuits ne changent pas. Les deux prototypes restent séparés.

## Intentions et choix
- Guider le regard par le pont et la porte asymétrique. Faire de la monture ivoire, de la cape vermillon et du fanion à losange les accents du joueur. Les couleurs des toits et des arbres sont plus calmes. Les salines s’encastrent dans leurs digues basses. Les restanques et les joncs occupent des endroits choisis, sans remplissage uniforme de la pente.
- Régler le cadrage en couleur et en valeurs de gris. Le premier combat commence seul ; les renforts entrent ensuite. Le premier coup n’utilise aucun chiffre de dégâts : l’annonce au pied, la frappe, le recul et le flash doivent suffire. Les lumières de façade restent chaudes, la frappe est claire et froide et le lampadaire du débouché a été déplacé.
- Aucun asset extérieur. Décor et cavalier sont de nouveaux exports des scripts Blender. Les mouvements, la lumière et les effets proviennent du moteur. Voir [CREDITS.md](CREDITS.md).

## Preuves visuelles
[Portraits, jour et premier impact](preuves/vermeil/portraits.webp) · [comparatif avant/après](preuves/vermeil/avant-apres.webp) · [contrôle en gris](preuves/vermeil/valeurs.webp) · [prise continue](preuves/vermeil/combat-en-continu.mp4). Les planches assemblent des sorties réelles du moteur. La prise à 390 × 844 est issue de Movie Maker à pas fixe, sans coupure, environ 12 s. Le débit vidéo de 30 images/s n’est pas une mesure de fluidité.

Audit 1 : le recadrage rapproche l’action du centre, mais un garde et la torche de porte se disputaient le cavalier. Audit à froid : le pont, la monture et la porte étaient reconnus ; de nuit, le testeur désignait la cible, sans pouvoir distinguer sûrement arme, torche et effet. Dernière correction : éclairage de la frappe refroidi, lampadaire écarté et gardes déplacés. En contre-audit, la cible et le coup ont été distingués sans les chiffres ; la main et l’arme restent en partie cachées. Quelques aplats du terrain et facettes du rendu sont encore visibles ; cette passe n’est pas une certification de qualité commerciale.

## Vérification
Les mesures et relevés sont dans le [dossier de preuves](preuves/vermeil/). Le scénario tactile traverse le pont, bascule de jour à nuit et vérifie au moins deux impacts. Le test Web tourne dans Chromium avec un écran tactile émulé et vérifie aussi le canvas plein écran, sans scroll ni erreur console. La charge native mesure 300 intervalles d’image après échauffement, éclairage de nuit avec 20 acteurs animés dans le champ, sans IA ; Mesa llvmpipe sur la même machine pour les deux versions. Sur cette paire de mesures : **46,98 ms / p95 87,68 ms** avant ; **41,05 ms / p95 48,60 ms** après. Pas de régression observée sur cette paire ; aucun verdict de fluidité portable. Le pilote de test ne permet pas de régler la V-Sync.

**Non vérifié :** fluidité sur ton téléphone, autonomie et jugement d’une personne qui n’a jamais vu le projet. Un audit interne, même à froid, n’est pas un test utilisateur.
