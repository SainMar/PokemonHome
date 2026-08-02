# PR-04 — Contrôles tactiles et cadrage portrait

## Objectif

Rendre le jeu jouable au pouce sur un iPhone tenu à une main. C'est la PR qui
décide si le jeu est agréable ou pénible, bien plus que le moteur de combat.

## Contenu

- `scenes/ui/dpad.tscn` — croix directionnelle virtuelle, ancrée en bas, dans le
  tiers inférieur de l'écran (zone atteignable au pouce). Cibles tactiles d'au
  moins 44×44 points, conformément aux repères d'accessibilité tactile.
- Support de l'appui maintenu avec répétition, et du glissement d'une direction à
  l'autre sans relâcher.
- Bouton d'action contextuel (parler / valider) à droite, bouton menu en haut.
- `SafeArea` : marges respectant l'encoche et la barre d'accueil de l'iPhone.
  Utiliser `DisplayServer.get_display_safe_area()`, ne pas coder les marges en dur.
- Retour haptique léger sur validation si l'API est disponible, silencieux sinon.
- Les touches fléchées du clavier restent actives : indispensable pour tester
  vite dans l'éditeur sans passer par le téléphone.

## Comment Arthur teste

Sur l'appareil, pas dans l'éditeur :

1. Jouer 2 minutes à une main. Aucun bouton ne doit demander de repositionner la main.
2. Maintenir une direction : déplacement fluide et continu.
3. Glisser du haut vers la gauche sans relâcher : la direction suit.
4. Vérifier qu'aucun élément d'UI n'est masqué par l'encoche ou la barre d'accueil.
5. Rotation de l'appareil : reste en portrait.

## Piège à éviter

Ne pas placer le D-pad trop haut « pour que ça rentre ». En jeu réel, le pouce ne
monte pas. Si l'espace manque, réduire la zone de carte, pas les contrôles.
