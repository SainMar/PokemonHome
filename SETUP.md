# Installation de l'environnement de développement

À faire une seule fois, sur l'ordinateur d'Arthur, avant PR-00.

## 1. Godot 4.6 — obligatoire

Télécharger sur https://godotengine.org/download

**Prendre la version standard, PAS la version .NET / mono.** La build mono ne fournit
pas les templates d'export web, et les projets C# de Godot 4 ne peuvent de toute façon
pas être exportés vers le web. Le projet est en GDScript : la version standard est la bonne.

Après installation, dans l'éditeur : `Éditeur → Gérer les modèles d'exportation →
Télécharger`. Sans ces templates, aucun export ne fonctionne.

Godot n'existe pas sur iPhone. Tout le développement se fait sur l'ordinateur.

## 2. VS Code — optionnel mais recommandé

Extension `godot-tools` pour la coloration, l'autocomplétion et le débogueur GDScript.
Dans Godot : `Éditeur → Préférences → Text Editor → External`, cocher « Use External
Editor » et pointer vers VS Code.

**Xcode n'est nécessaire que pour produire un `.ipa` iOS.** Pour tout le reste —
écrire, lancer, exporter en desktop, exporter en web — VS Code et Godot suffisent.

## 3. Godot MCP — recommandé

Permet à Claude Code de lancer le projet, lire les erreurs de la console et, selon
le serveur, prendre des captures d'écran. Sans MCP, Claude Code écrit du GDScript
sans jamais savoir s'il tourne.

Deux options open source repérées, par ordre croissant de surface fonctionnelle :

- `Coding-Solo/godot-mcp` — le plus simple. Lance l'éditeur, exécute le projet,
  récupère la sortie de debug. Installable via `npx @coding-solo/godot-mcp`.
- `mkdevkit/godot-mcp` — plus complet : inspection de l'arbre de scène en cours
  d'exécution, simulation d'entrées, captures d'écran, intégration à la pile d'annulation.

**Aucune de ces deux options n'a été testée dans le cadre de ce projet.** Installer
la plus simple d'abord, vérifier qu'elle répond, ne monter en complexité qu'en cas
de besoin réel.

Limites connues de l'écosystème : plus jeune que celui d'Unreal, surfaces d'outils
plus réduites, et le typage souple de GDScript fait échouer les appels d'agent plus
souvent qu'ailleurs. Le MCP accélère la boucle, il ne remplace pas le jugement visuel
d'Arthur.

## 4. Git

Déjà présent sur la plupart des systèmes. Dépôt : `SainMar/PokemonHome`.

**À renommer.** « Pokémon HOME » est un service Nintendo existant. Un dépôt public
portant ce nom et hébergeant un collecteur de créatures est une invitation au
signalement automatique. Le jeu s'appelle SEUIL : renommer en `seuil` ou `seuil-game`.

## 5. Ce qui n'est PAS nécessaire

- **Xcode** — sauf décision explicite d'un build iOS natif après PR-00.
- **Un compte développeur Apple** — même chose.
- **Une toolchain GBA / émulateur** — Godot ne peut pas produire de ROM de console.
  Cette route existe (Butano, C++), mais elle signifie abandonner Godot et l'intégralité
  de cette roadmap. Décision hors périmètre.

## Cibles de sortie, par ordre de priorité

| Cible | Coût | Usage |
|---|---|---|
| **Desktop natif** (macOS/Windows/Linux) | nul | **Défaut pour le développement et le jeu local.** Aucune contrainte WebGL, aucun navigateur. |
| Web + GitHub Pages | faible | Confort : jouer sur iPhone via Safari. Soumis à la gate PR-00. |
| iOS natif `.ipa` | élevé | Uniquement si la gate web échoue et qu'Arthur a un Mac. |
