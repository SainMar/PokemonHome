# PR-08 — Mécanique d'ancrage et dérive

## Objectif

Implémenter le cœur thématique du jeu. **Cette PR ne peut pas être coupée ni
simplifiée pour gagner du temps.** Sans elle, SEUIL est un clone générique.

## Contenu

**`scripts/core/anchor.gd`** — fonctions statiques et pures :

- `cout(move_id) -> int` — lu depuis `MoveData`, jamais codé en dur.
- `probabilite_desobeissance(ancrage) -> float` — `0.0` si ancrage ≥ 40,
  sinon `(40 − ancrage) / 55`.
- `resoudre_desobeissance(instance, rng) -> Dictionary` — 35 % `{action: "inerte"}`,
  sinon `{action: "capacite_aleatoire", move_id: ...}`.
- `reancrer(ancrage) -> int` — `min(ancrage + 20, 100)`.
- `bonus_capture(ancrage) -> float` — `1 + (100 − ancrage) / 160`.

**Intégration au moteur de combat** : le test de désobéissance a lieu **avant**
la résolution du tour, et uniquement si le joueur a choisi une capacité. Réancrer
ne peut jamais échouer — c'est ce qui rend le choix intéressant plutôt que frustrant.

**Action « RÉANCRER »** dans le menu principal de combat, au même niveau qu'« ATTAQUE ».
Elle consomme le tour : l'adversaire attaque quand même. Le joueur troque explicitement
un tour d'attaque contre du contrôle.

**Coût à l'évolution** : −25 d'ancrage, avec les deux messages du prototype :
« franchit un palier... » puis « Plus forte. Elle t'entend moins bien. »

**Retour visuel** : jauge d'ancrage sous la barre de PV, bleue au-dessus de 60,
jaune entre 40 et 60, rouge en dessous. Sous 40, le sprite de la créature clignote
et se décale légèrement, et la mention « DÉRIVE » apparaît.

## Comment Arthur teste

1. Enchaîner les capacités à coût 8 : l'ancrage descend, le signal visuel apparaît à 40.
2. Sous 30 d'ancrage, jouer 10 tours : la désobéissance survient plusieurs fois, avec
   les deux formes (inerte et capacité aléatoire).
3. Réancrer : +20, et l'adversaire attaque bien dans le même tour.
4. Faire évoluer une instance à 50 d'ancrage : elle tombe à 25 et passe en dérive.
5. Capturer une instance sauvage à 30 d'ancrage puis une à 70 : la première doit
   sensiblement mieux réussir à PV égaux.
6. Toucher une Ancre : retour à 100.

## Vérification d'équilibrage

Ces chiffres viennent du prototype mais **n'ont pas été validés sur une partie longue**.
Après cette PR, demander explicitement à Arthur si le seuil de 40 et le gain de 20
sont trop punitifs ou trop indolores. Ce sont deux constantes à ajuster en un endroit.
