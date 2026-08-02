# PR-02 — Modèle de données complet

## Objectif

Reproduire la profondeur statistique des jeux Pokémon de génération 3 et suivantes.
C'est la couche qui fait qu'une équipe se construit au lieu de se subir : deux
créatures de la même espèce et du même niveau doivent être différentes.

## Le modèle

**6 statistiques** : PV, Attaque, Défense, Attaque Spéciale, Défense Spéciale, Vitesse.
Chaque capacité est **physique** ou **spéciale**, et utilise le couple correspondant.
C'est le changement le plus structurant par rapport au prototype.

**IV (valeurs individuelles)** — entier 0-31 par statistique, tiré à la génération de
l'instance, invisible pour le joueur, immuable. Source principale de la variation
entre deux individus.

**EV (points d'effort)** — gagnés en battant des créatures, chacune rapportant des EV
dans une statistique donnée. Plafond de 252 par statistique, 510 au total. C'est la
couche d'optimisation volontaire.

**Natures** — 25 possibles. Chacune augmente une statistique de 10 % et en diminue
une autre de 10 %, sauf les 5 natures neutres. Tirée à la génération.

**Formules**

```
PV      = floor( (2*base + IV + floor(EV/4)) * niveau / 100 ) + niveau + 10
Autres  = floor( ( floor( (2*base + IV + floor(EV/4)) * niveau / 100 ) + 5 ) * nature )
```

**Courbes d'expérience** par espèce : rapide, moyenne-rapide, moyenne-lente, lente.
Chacune sa formule de total cumulé au niveau N. Fini la formule unique du prototype.

**Bonheur** — 0 à 255, monte en combattant et en soignant, baisse en cas de KO.
Support des évolutions par bonheur.

**Évolutions** — par niveau, par pierre, par bonheur. Une même espèce peut avoir
plusieurs conditions d'évolution.

## Contenu

Ressources custom dans `scripts/resources/` :

- `SpeciesData` — 6 stats de base, type primaire et secondaire optionnel, taux de
  capture, EV rapportés, courbe d'XP, xp de base, bonheur de départ, groupe d'œuf
  (réservé pour plus tard), tableau d'évolutions, table d'apprentissage, texte de carnet.
- `MoveData` — puissance, précision, PP, catégorie (physique / spéciale / statut),
  substrat, coût d'ancrage, effet secondaire et sa probabilité, priorité.
- `NatureData`, `TypeChart`, `ExpCurve`.
- `Instance` — espèce, niveau, xp, IV, EV, nature, bonheur, PV courants, ancrage,
  statut, 4 capacités avec PP, surnom éventuel.

`autoload/database.gd` indexe tout, erreur bloquante et nommée si une référence manque.

`scripts/core/stats.gd` et `damage.gd` — fonctions **statiques et pures**.

`tests/` — vérifier au minimum : une créature à IV 31 partout est mesurablement plus
forte qu'à IV 0 ; une nature +Atk/−Déf donne bien ±10 % ; les 4 courbes d'XP donnent
les bons paliers aux niveaux 10, 50 et 100 ; le plancher de dégâts à 1.

## Comment Arthur teste

1. Générer 20 PILINE de niveau 20 : les statistiques varient d'un individu à l'autre.
2. Afficher IV et nature en mode debug, vérifier la cohérence avec les stats calculées.
3. Battre 50 créatures avec la même instance : les EV s'accumulent et plafonnent bien.
4. Comparer une créature entraînée en EV et une créature vierge de même niveau :
   l'écart doit être net et sensible en combat.

## Note d'équilibrage

Les 18 espèces du prototype n'ont que 4 statistiques de base. Il faut les répartir
sur 6 : scinder l'Attaque en physique/spéciale et la Défense de même, selon l'identité
de chaque espèce. CALCUL et SIGNAL penchent vers le spécial, CHAIR et FER vers le
physique. Proposer la répartition à Arthur avant de la figer.
