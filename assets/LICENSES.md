# Provenance et licence de chaque asset

Obligatoire : aucun fichier de `assets/` n'entre dans le dépôt sans une ligne ici.
`GAME_DESIGN.md` § Assets fixe la règle — pas d'asset Nintendo, ni rippé, ni dérivé,
y compris pour un usage privé.

Colonnes : chemin · auteur · licence · source · date de récupération.

## Tuiles

| Chemin | Auteur | Licence | Source | Récupéré le |
|---|---|---|---|---|
| `tiles/gate_atlas.png` | généré par `tools/make_gate_atlas.py` | CC0 (production du projet) | ce dépôt | 2026-08-01 |
| `tiles/punyworld_atlas.png` | **Shade** | **CC0** — attribution non requise, usage commercial autorisé | https://opengameart.org/content/16x16-puny-world-tileset | 2026-08-02 |
| `tiles/hautes_herbes.png` | dérivé du fichier ci-dessus par `tools/make_hautes_herbes.py` | CC0 (œuvre dérivée d'une source CC0) | ce dépôt | 2026-08-02 |

L'auteur de Puny World n'exige aucune attribution. Elle figure ici quand même :
un relevé de provenance qui ne mentionne que ce qui est obligatoire ne sert à
rien le jour où il faut prouver qu'un fichier est propre.

`hautes_herbes.png` est une **dérivation** de l'herbe du pack — assombrie, avec
des touffes dessinées par-dessus. Le pack ne fournit pas de hautes herbes, et
sans elles les rangées de rencontre de la Ferme sont indiscernables du chemin.
La licence CC0 autorise explicitement la modification.

## Créatures et personnages

| Chemin | Auteur | Licence | Source | Récupéré le |
|---|---|---|---|---|
| `creatures/player_atlas.png` | généré par `tools/make_overworld_assets.py` | CC0 (production du projet) | ce dépôt | 2026-08-02 |

Les 18 espèces sont générées par `scripts/gfx/sprite_forge.gd` (PR-05) : aucune
banque CC0 ne fournit un bestiaire cohérent, c'est la raison d'être du générateur
procédural. Les fichiers déposés plus tard dans `creatures/` — par un pixel
artist, sur le bon de commande de `assets/MANIFESTE.md` — se listent ici.

## Interface, polices, audio

Aucun asset pour l'instant.
