# PR-07 — Moteur de combat au tour par tour

## Objectif

Un combat complet et correct, entièrement découplé de son affichage.

## Contenu

**`scripts/core/battle_engine.gd`** — machine à états explicite :
`DEBUT → CHOIX_JOUEUR → RESOLUTION → VERIF_KO → (CHANGEMENT | FIN)`.

Le moteur **n'accède à aucun nœud d'UI**. Il émet des signaux, l'interface écoute :
`message(texte)`, `degats_infliges(cible, montant, efficacite)`, `ko(instance)`,
`tour_termine()`, `combat_fini(resultat)`.

Règles :
- Ordre de tour par vitesse. Égalité tranchée aléatoirement.
- Application des formules de `damage.gd` (PR-02), jamais recalculées ici.
- Consommation de PP. À zéro PP sur toutes les capacités, repli sur IMPULSION.
- Paliers de modification bornés à [−3, +3], réinitialisés au changement d'instance.
- Messages d'efficacité : « Le substrat encaisse mal ! » (×2),
  « Le substrat absorbe presque tout... » (×0.5).

**IA adverse** : 60 % de chance de choisir une capacité super-efficace si elle en a
une utilisable, sinon tirage aléatoire parmi les capacités à PP restants.

**Dresseurs** : équipes de 1 à 3 instances, envoi automatique de la suivante,
fuite interdite.

## Comment Arthur teste

1. Combattre 10 instances sauvages : aucun blocage, aucun message incohérent.
2. Vérifier l'ordre de tour avec une créature rapide puis lente.
3. Épuiser tous les PP d'une capacité : elle devient inutilisable.
4. Vérifier les multiplicateurs sur les 5 substrats, dans les deux sens.
5. Battre FERRANT : sa seconde instance entre bien en jeu.

## Piège à éviter

Ne pas mettre `await` sur des animations dans le moteur. Le moteur calcule un tour
entier d'un coup et émet ses signaux ; c'est l'UI qui les déroule au rythme des
appuis du joueur. Sinon la logique devient impossible à tester.
