# PR-03 — Overworld : tilemap, déplacement à la grille, collisions

## Objectif

Un personnage qui se déplace case par case dans une zone chargée depuis les données,
avec caméra suivie et obstacles bloquants.

## Contenu

- `scripts/overworld/grid_mover.gd` — composant réutilisable : déplacement d'une case
  en `TWEEN` sur ~0.16 s, file d'entrée d'une seule case (pas d'accumulation si on
  spamme), signal `case_atteinte(coords)`. Utilisé par le joueur ET les PNJ.
- Détection d'obstacle par **RayCast2D** orienté selon la direction, plus vérification
  du type de tuile dans `MapData`. Les deux, car le RayCast gère les entités mobiles
  et la table gère le décor.
- `world.tscn` — construit le `TileMapLayer` **par code** depuis la grille ASCII de
  `MapData`. Ne jamais peindre une carte à la main dans l'éditeur : elles doivent
  rester modifiables depuis les données.
- Caméra 2D limitée aux bords de la zone, fenêtre de 9×9 tuiles, `position_smoothing`
  désactivé (le lissage brouille le pixel art).
- Warps entre les 3 zones, avec gate sur flag (`acces_faille`) et message de refus.
- Tuile Ancre : restaure PV, PP et ancrage à 100, définit le point de réapparition.

## Comment Arthur teste

1. Le personnage avance case par case, jamais entre deux cases.
2. Maintenir une direction : déplacement continu et régulier.
3. Foncer dans un bâtiment, un pylône, un bord : blocage net, pas de tremblement.
4. Passer sur un `W` : changement de zone, position d'arrivée correcte.
5. Tenter la Faille sans le jeton : message de refus, aucun changement de zone.
6. Passer sur l'Ancre : les jauges de l'équipe repartent au maximum.

## Limites assumées

Pas d'animation de marche (PR-05), pas de rencontre aléatoire (PR-06),
pas de PNJ interactif (PR-11).
