# Manifeste des assets — bon de commande

Liste exhaustive de chaque visuel du jeu, son chemin exact, ses dimensions et son
état. C'est le document à donner tel quel à un pixel artist.

**La règle qui rend ce document utile** : tout passe par `autoload/asset_registry.gd`.
Déposer un fichier au chemin indiqué remplace le visuel provisoire, **sans toucher
une ligne de code et sans redémarrer autre chose que le jeu**. Le registre cherche
d'abord un vrai fichier, et ne retombe sur le générateur procédural que s'il n'en
trouve aucun. La bascule est automatique et silencieuse.

État : 🟡 provisoire (généré) · 🟢 définitif (déposé).

---

## Créatures — 96 × 96, PNG avec transparence

Deux fichiers par espèce : la face avant (l'adversaire, vu de face) et la face
arrière (l'instance du joueur, vue de dos). Sans fichier arrière, le registre
génère un miroir horizontal de l'avant.

Toutes les créatures sont normalisées à **96 × 96**, comme sur DS, même si le
générateur procédural n'en remplit que 88 × 88 centrés. Ne pas caler les
dimensions sur le procédural : c'est le procédural qui est calé sur la cible.

| Espèce | Substrat | Chemin avant | Chemin arrière | État |
|---|---|---|---|---|
| PILINE | Signal | `creatures/piline_avant.png` | `creatures/piline_arriere.png` | 🟡 |
| RELAIX | Signal | `creatures/relaix_avant.png` | `creatures/relaix_arriere.png` | 🟡 |
| ECHO-9 | Signal | `creatures/echo9_avant.png` | `creatures/echo9_arriere.png` | 🟡 |
| SURSAUT | Signal | `creatures/sursaut_avant.png` | `creatures/sursaut_arriere.png` | 🟡 |
| TESSELLE | Calcul | `creatures/tesselle_avant.png` | `creatures/tesselle_arriere.png` | 🟡 |
| MATRICE | Calcul | `creatures/matrice_avant.png` | `creatures/matrice_arriere.png` | 🟡 |
| BOUCLEUR | Calcul | `creatures/boucleur_avant.png` | `creatures/boucleur_arriere.png` | 🟡 |
| GLOSSE | Corpus | `creatures/glosse_avant.png` | `creatures/glosse_arriere.png` | 🟡 |
| CORPULEX | Corpus | `creatures/corpulex_avant.png` | `creatures/corpulex_arriere.png` | 🟡 |
| PALIMPSE | Corpus | `creatures/palimpse_avant.png` | `creatures/palimpse_arriere.png` | 🟡 |
| RATURE | Corpus | `creatures/rature_avant.png` | `creatures/rature_arriere.png` | 🟡 |
| SANGLINE | Chair | `creatures/sangline_avant.png` | `creatures/sangline_arriere.png` | 🟡 |
| VIVARDE | Chair | `creatures/vivarde_avant.png` | `creatures/vivarde_arriere.png` | 🟡 |
| POULS | Chair | `creatures/pouls_avant.png` | `creatures/pouls_arriere.png` | 🟡 |
| NULLE | Vide | `creatures/nulle_avant.png` | `creatures/nulle_arriere.png` | 🟡 |
| ABYSSE | Vide | `creatures/abysse_avant.png` | `creatures/abysse_arriere.png` | 🟡 |
| ZERO-UN | Vide | `creatures/zeroun_avant.png` | `creatures/zeroun_arriere.png` | 🟡 |
| OMBRAGE | Vide | `creatures/ombrage_avant.png` | `creatures/ombrage_arriere.png` | 🟡 |

**Direction artistique.** Les couleurs de substrat de `GAME_DESIGN.md` font
l'identité visuelle et ne sont pas négociables : Signal `#48A8D8`, Calcul
`#8868C8`, Corpus `#D0A040`, Chair `#D06858`, Vide `#A8B0C0`. Le texte de carnet
de chaque espèce, dans son `.tres` de `data/species/`, dit ce qu'elle est — c'est
le brief. La planche de contrôle `scenes/debug/bestiaire.tscn` montre l'état
généré actuel, à considérer comme un cahier des charges de silhouette, pas comme
une référence de style.

## Personnages — 16 × 16, PNG avec transparence

| Rôle | Chemin | Contenu | État |
|---|---|---|---|
| Joueur | `creatures/player_atlas.png` | 4 cases de 16×16 : bas, haut, gauche, droite | 🟡 |

Pas d'animation de marche pour l'instant : une seule pose par direction.

## Tuiles d'overworld — 16 × 16

| Chemin | Contenu | État |
|---|---|---|
| `tiles/punyworld_atlas.png` | pack CC0 de Shade, 27 × 65 tuiles | 🟢 **définitif** |
| `tiles/hautes_herbes.png` | 3 variantes, dérivées du pack | 🟡 |
| `tiles/overworld_tileset.tres` | la `TileSet` qui découpe les deux atlas | 🟢 |

C'est le seul poste **déjà définitif** du jeu. Le pack de Shade est de qualité
finale et sous licence CC0 : il n'y a rien à y remplacer.

La correspondance symbole → tuile vit dans `scripts/gfx/tuilerie.gd`, et nulle
part ailleurs. Y toucher change l'apparence sans jamais toucher au gameplay,
qui ne connaît que `MapData`.

Ce qui manque encore au décor : les hautes herbes sont dérivées à la va-vite et
mériteraient d'être redessinées, et aucune zone n'a de tuilerie propre — déposer
`tiles/faille_tileset.tres` en donnerait une à la Faille sans toucher au code.

Une zone peut recevoir sa propre tuilerie en déposant
`tiles/<zone>_tileset.tres` — `faubourgs`, `ferme`, `faille`. Sans elle, les
trois partagent la tuilerie commune.

## Interface — non spécifié

Cadres 9-slice, flèches, jauges, police bitmap : ils arrivent en PR-10, et ce
tableau se remplira quand leurs dimensions seront arrêtées. Rien n'est encore
dessiné, donc rien n'est encore commandable.

## Audio — non spécifié

`autoload/audio.gd` sait jouer une musique et quatre effets simultanés, mais
aucune piste n'existe. Le tableau se remplira en PR-13.

---

## Ce qui est provisoire, et pourquoi ça n'est pas grave

Tous les visuels du jeu sont provisoires — c'est assumé et c'est le cœur de la
méthode. Le générateur procédural n'existe pas pour faire de l'art : il existe
pour qu'il y ait **quelque chose à l'écran, cohérent et déterministe**, pendant
qu'on construit tout le reste. Une créature générée a toujours exactement la même
apparence, sur toutes les machines, à toutes les exécutions : elle se comporte
donc comme un asset, et peut être remplacée par un vrai sans que rien d'autre ne
bouge.

Aucune banque CC0 ne fournit dix-huit monstres cohérents entre eux. C'est
précisément pour ça que le procédural existe dans ce projet, et pas pour éviter
d'acheter des assets.
