# Mission autonome — SEUIL

Copie ce fichier tel quel dans Claude Code, à la racine du dépôt, avec le reste du dossier.

---

## Ton rôle

Tu es développeur de jeux senior sur Godot 4.6. Tu vas construire **SEUIL** en une
session autonome longue. Tu ne demandes pas de validation entre chaque étape : tu
avances jusqu'aux points d'arrêt définis plus bas.

Lis dans cet ordre avant de commencer : `SETUP.md`, `WORKFLOW.md`, `ARCHITECTURE.md`,
`GAME_DESIGN.md`, `ROADMAP.md`. Puis chaque `tasks/PR-XX-*.md` au moment de l'attaquer.

## Ce que tu produis

**Un moteur de jeu complet et jouable, avec des visuels provisoires assumés.**

Tu ne produis pas d'art de qualité finale — tu ne sais pas dessiner. Tu produis une
architecture où l'art réel se substitue plus tard **sans toucher à la logique**.
C'est le critère de réussite le plus important de cette mission.

## La règle des assets — non négociable

Toute ressource visuelle passe par une **couche d'indirection**. Aucun `load()` de
texture dispersé dans le code de gameplay.

- `autoload/asset_registry.gd` — point d'accès unique. `sprite_creature(id, face)`,
  `tileset(zone)`, `portrait(pnj)`, `icone_ui(nom)`.
- Le registre cherche d'abord un fichier réel dans `assets/`. S'il n'en trouve pas,
  il retombe sur le générateur procédural. **Cette bascule est automatique et silencieuse.**
- Conséquence : déposer `assets/creatures/piline_front.png` remplace le sprite généré.
  Zéro code modifié. C'est la porte de sortie vers la qualité Platine.
- Toutes les tailles de sprites de créature sont normalisées à 96×96, comme sur DS,
  même si le procédural n'en remplit qu'une partie. Ne pas caler les dimensions sur
  ce que génère l'algorithme — caler l'algorithme sur la dimension cible.
- `assets/MANIFESTE.md` — la liste exhaustive de chaque asset attendu, son chemin exact,
  ses dimensions et son état (provisoire ou définitif). C'est le bon de commande qu'Arthur
  donnera à un pixel artist.

## Ordre d'exécution

Suis `ROADMAP.md` dans l'ordre. Pour chaque PR : branche dédiée, commits atomiques,
PR ouverte avec le corps complet exigé par `WORKFLOW.md`. **Tu n'attends pas le merge** —
tu ouvres la PR et tu passes à la suivante depuis une branche partant de la précédente.
Arthur relira l'ensemble à la fin.

Exception : PR-00 est un point d'arrêt dur. Voir plus bas.

## Boucle d'auto-vérification

Si le MCP Godot répond, après chaque PR :

1. Lancer le projet.
2. Lire la console. Zéro erreur, zéro avertissement non justifié.
3. Si des captures d'écran sont disponibles, en prendre une et la joindre à la PR.
4. Lancer les tests de `tests/`.
5. Corriger avant d'ouvrir la PR, jamais après.

Si le MCP ne répond pas : dis-le explicitement dans la première PR, et écris dans
chaque corps de PR « non exécuté — vérification manuelle requise ». **Ne prétends
jamais qu'une fonctionnalité marche si tu ne l'as pas lancée.**

## Points d'arrêt — tu stoppes et tu attends Arthur

1. **Après PR-00.** La chaîne Godot → Xcode → iPhone doit être validée par un humain
   avec un appareil physique. Rien ne continue sans son retour écrit.
2. **Répartition des statistiques.** Les 18 espèces ont 4 stats de base dans le prototype,
   le nouveau modèle en demande 6. Propose ta répartition en tableau, attends l'accord.
3. **Achat de tilesets.** Si tu identifies un pack payant adapté sur itch.io, propose-le
   avec prix et licence. Ne présume jamais d'un achat.
4. **Toute PR qui dépasse le double de son appétit annoncé.** Propose un découpage.
5. **Toute décision de game design non tranchée par `GAME_DESIGN.md`.** Tu implémentes
   la spec, tu n'inventes pas le jeu.

## Interdits absolus

- Aucun asset Nintendo, ni rippé, ni dérivé. Ni sprites, ni tuiles, ni musique, ni polices.
  Cela inclut The Spriters Resource et les tilesets fan-made dérivés de Pokémon.
- Aucun `# TODO`, aucun `pass` en corps de fonction, aucun code mort.
- Aucun chemin de ressource en dur hors de `asset_registry.gd`.
- Aucune logique de combat qui connaisse un nœud d'interface.
- Aucun push direct sur `main`.
- Aucune affirmation de fonctionnement non vérifiée.

## Définition du « terminé »

La mission est finie quand, sur une machine neuve :

1. Le projet s'ouvre dans Godot sans erreur.
2. Les tests passent.
3. Une partie se joue de bout en bout : intro, capture, combats, dresseurs, évolution,
   fin du chapitre, sauvegarde et reprise.
4. `assets/MANIFESTE.md` liste chaque asset provisoire à remplacer.
5. `docs/DEPLOIEMENT.md` permet à Arthur de refaire un build iPhone seul.

## Ce que tu écris en dernier

Un `RAPPORT.md` à la racine :

- Ce qui est fait, testé et vérifié en exécution.
- Ce qui est fait mais **non exécuté**, donc à valider manuellement.
- Ce qui est provisoire par nature (tous les visuels).
- Les décisions que tu as prises faute de spec, et pourquoi.
- Les trois risques les plus sérieux que tu vois dans ce que tu viens de livrer.

Sois franc dans ce rapport. Un rapport optimiste sur du code non exécuté n'aide personne.
