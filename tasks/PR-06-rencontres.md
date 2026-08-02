# PR-06 — Rencontres aléatoires et transition de combat

## Objectif

Relier l'overworld au combat, avec la mise en scène qui fait le genre.

## Contenu

- `scripts/overworld/encounter_zone.gd` — sur chaque pas terminé sur une tuile de
  rencontre : 15 % de probabilité, avec **au moins 3 pas de grâce** après un combat.
  Ce garde-fou est ce qui rend le jeu supportable ; ne pas le retirer pour
  « plus d'action ».
- Tirage de l'espèce dans la table pondérée de la zone (une espèce répétée dans
  le tableau est plus fréquente), niveau tiré dans la plage.
- **Ancrage initial de l'instance sauvage tiré entre 30 et 70.** Une instance très
  dérivée est plus facile à stabiliser : c'est un pilier thématique, pas un détail.
- Transition de combat : flash, effet de fondu par bandes, ~0.8 s. `SceneRouter`
  conserve l'état de l'overworld pour le retour.
- Retour au combat terminé : même position, même orientation, compteur de grâce remis à zéro.

## Comment Arthur teste

1. Marcher dans les gravats : rencontres régulières mais jamais deux d'affilée.
2. Marcher sur le sol nu : aucune rencontre, jamais.
3. Vérifier les niveaux par zone : 3-6, 7-11, 12-16.
4. Sortir d'un combat : le personnage est exactement là où il était.

## Limites assumées

Le combat lui-même arrive en PR-07. Ici, la scène de combat peut n'afficher que
les deux sprites et un bouton « fuir ».
