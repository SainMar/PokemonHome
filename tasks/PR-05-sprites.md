# PR-05 — Générateur de sprites procédural

## Objectif

18 créatures visuellement distinctes sans dessiner une seule d'entre elles, et sans
emprunter d'assets. C'est la solution retenue au problème identifié dans
`GAME_DESIGN.md` § Assets.

## Algorithme — porter fidèlement `buildSprite()` du prototype

1. Grille 22×22, on ne travaille que la moitié gauche.
2. Masque elliptique bruité selon la morphologie de l'espèce : `round`, `tall`,
   `wide`, `blocky`, `spiky`, `wisp` — chacune avec ses rayons, son biais et son
   niveau de bruit.
3. Trois passes d'automate cellulaire : une case pleine si au moins 5 voisines
   pleines, vide si 2 ou moins, inchangée sinon. L'axe de symétrie compte comme
   son propre miroir.
4. Symétrie verticale.
5. Suppression des pixels isolés (aucun voisin orthogonal).
6. Passe d'éclairage : lumière si pas de voisin en haut ni à gauche, ombre si pas
   de voisin en bas ou à droite, base sinon, contour sur les cases vides adjacentes.
7. Yeux : première ligne du tiers supérieur dont la largeur dépasse 42 % — deux
   pixels symétriques, blanc avec pupille en dessous.

Palette dérivée de la couleur du substrat : base, ombre (−34 %), lumière (+34 %),
contour (−72 %).

**Le générateur doit être déterministe** : graine dérivée de l'identifiant d'espèce.
Une créature a toujours exactement la même apparence.

## Contenu

- `scripts/gfx/sprite_forge.gd` — génère une `ImageTexture`, avec cache en mémoire.
- Génération au démarrage pour les 18 espèces, jamais en plein combat.
- Sprite du joueur et des PNJ 16×16, dessinés en code, 4 directions.
- Tuiles CC0 importées dans `assets/tiles/`, avec `assets/LICENSES.md` rempli.

## Comment Arthur teste

1. Scène de debug affichant les 18 créatures en grille.
2. Recharger 3 fois : rigoureusement identique à chaque fois.
3. Juger à l'œil : signaler toute espèce informe ou trop trouée. Le correctif se fait
   en ajustant ses paramètres de morphologie, sans toucher à l'algorithme.

## Critère de qualité

Une créature ratée est acceptable si elle reste identifiable et cohérente avec les
autres. Une créature qui ressemble à du bruit ne l'est pas.
