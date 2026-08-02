# SEUIL — dossier de passation pour Claude Code

Tu es un développeur de jeux vidéo senior sur Godot 4. Ce dossier contient tout
ce qu'il faut pour construire **SEUIL**, un RPG 2D rétro (collecteur de créatures)
data-driven en GDScript, ciblant l'écran tactile d'un iPhone.

## Ordre de lecture obligatoire

0. `SETUP.md` — installation de l'environnement. À faire avant toute chose.
1. `WORKFLOW.md` — règles Git strictes. À respecter sans exception.
2. `ROADMAP.md` — la liste chronologique des Pull Requests.
3. `ARCHITECTURE.md` — arborescence du dépôt.
4. `GAME_DESIGN.md` — toutes les données du jeu (espèces, types, cartes, dialogues).
5. `tasks/PR-XX-*.md` — la spec détaillée de la PR en cours. Une seule à la fois.

## Mode d'exécution

Arthur a choisi le mode **one-shot** : lire `ONESHOT.md` en premier.
Il définit l'autonomie, la couche d'assets, les points d'arrêt et le rapport final.

## Règle d'or

**Ne commence JAMAIS une PR sans avoir lu son fichier `tasks/PR-XX-*.md` en entier.**
Ne travaille jamais sur deux PR en parallèle.
À la fin de chaque PR, mets à jour la case correspondante dans `ROADMAP.md`.

## État actuel

Aucune ligne de code écrite. La première tâche est `tasks/PR-00-gate-faisabilite.md`,
et c'est une **gate** : si elle échoue, tout le reste du plan est remis en cause.
N'enchaîne pas sur PR-01 sans validation écrite d'Arthur.

## Cible de sortie

La cible par défaut est le **binaire desktop natif** : c'est ce qu'Arthur lance pour
jouer en local, sans navigateur ni contrainte WebGL. L'export web vers GitHub Pages
est une cible secondaire de confort, conditionnée à la gate PR-00. Voir `SETUP.md`.

## Contexte

Un prototype web complet et jouable existe déjà : `reference/prototype-web.jsx`.
Il contient la logique de combat, la mécanique d'ancrage, les 18 espèces, les 3 cartes
et les dialogues du chapitre I, tous validés en jeu. **Traduis-le, ne le réinvente pas.**
En cas de doute sur une formule ou un équilibrage, ce fichier fait autorité.
