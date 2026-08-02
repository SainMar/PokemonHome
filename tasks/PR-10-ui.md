# PR-10 — Interface rétro

## Objectif

L'habillage qui fait que le jeu ressemble à un jeu et pas à un prototype.
**Aucune image empruntée : les cadres sont dessinés en code ou générés.**

## Contenu

- **Boîtes 9-slice** — fond crème, double bordure sombre. Générées par code en
  `ImageTexture` puis découpées en `NinePatchRect`, ou dessinées via `_draw()`.
- **Boîte de dialogue** — texte affiché caractère par caractère (~40 par seconde),
  flèche ▼ clignotante en attente d'appui, appui pendant l'affichage → texte complet
  immédiatement. Cette dernière règle est ce qui rend les longs dialogues supportables.
- **Menu de combat** — grille 2×2 : ATTAQUE, RÉANCRER, SAC, ÉQUIPE, plus RECULER
  en pleine largeur. Sous-menu des capacités avec substrat, PP, coût d'ancrage et
  indicateur ×2 / ×0.5 contre l'adversaire en face.
- **HUD de combat** — plaques de stats, jauges de PV à paliers de couleur avec
  animation par crans (`steps()`, pas d'interpolation continue : c'est ce qui donne
  la sensation rétro), jauge d'ancrage.
- **Police bitmap** — une police pixel libre de droits, avec les **glyphes accentués**.
  Ce point est important : le prototype web a dû retirer tous les accents faute de
  glyphes. Ici, on veut du français correctement accentué. Vérifier la couverture
  avant de choisir.
- Mise à l'échelle entière uniquement.

## Comment Arthur teste

1. Sur iPhone, lire un dialogue long : lisible sans plisser les yeux.
2. Appuyer pendant l'écriture : le texte se complète immédiatement.
3. Vérifier les accents : é è ê à ç ô û s'affichent correctement partout.
4. Jauge de PV : descente par crans visibles, pas de glissement continu.
5. Aucun élément coupé par l'encoche.
