# Workflow Git — règles strictes

## Branches

- `main` est la branche de production. **Interdiction absolue de push direct sur `main`.**
- Une PR = une brique logique. Nommage : `feat/PR-03-overworld`, `fix/PR-07-degats`.
- Une seule branche active à la fois.

## Commits

Atomiques, en français, format Conventional Commits :

```
feat: ajoute la détection des obstacles par RayCast
fix: corrige le calcul de dégâts quand la défense est modifiée
refactor: extrait le calcul du multiplicateur de type
docs: documente le format des ressources SpeciesData
chore: ajoute les templates d'export web
```

Un commit = un changement compréhensible isolément. Pas de commit fourre-tout
« avancement PR-03 ».

## Pull Requests

Corps de PR obligatoire :

- **Objectif** : ce que la PR apporte, en deux phrases.
- **Contenu** : liste des fichiers créés/modifiés et leur rôle.
- **Comment tester** : les étapes exactes qu'Arthur doit suivre dans l'éditeur Godot
  pour vérifier que ça marche. Non négociable — Claude Code ne peut pas exécuter Godot,
  donc la validation est manuelle et humaine.
- **Limites connues** : ce qui n'est volontairement pas traité.
- **Risques** : ce qui peut casser ailleurs.

Après ouverture de la PR : **stop**. Attends le merge d'Arthur.

## Releases

Après merge dans `main`, taguer :

- `v0.X.0-alpha` pour chaque PR fonctionnelle mergée.
- `v1.0.0-beta` quand le chapitre I est jouable de bout en bout.

Notes de release en français, orientées joueur, pas développeur.

## Interdits

- Pas de placeholder, pas de `# TODO`, pas de `pass` en corps de fonction.
- Pas de code mort ni de fonction jamais appelée.
- Pas d'assets Nintendo, ni rippés, ni dérivés. Voir `GAME_DESIGN.md` § Assets.
- Ne jamais affirmer qu'une fonctionnalité marche : tu ne peux pas lancer Godot.
  Écris « à vérifier dans l'éditeur » et liste la procédure.
