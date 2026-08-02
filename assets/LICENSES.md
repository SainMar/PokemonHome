# Provenance et licence de chaque asset

Obligatoire : aucun fichier de `assets/` n'entre dans le dépôt sans une ligne ici.
`GAME_DESIGN.md` § Assets fixe la règle — pas d'asset Nintendo, ni rippé, ni dérivé,
y compris pour un usage privé.

Colonnes : chemin · auteur · licence · source · date de récupération.

## Tuiles

| Chemin | Auteur | Licence | Source | Récupéré le |
|---|---|---|---|---|
| `tiles/gate_atlas.png` | généré par `tools/make_gate_atlas.py` | CC0 (production du projet) | ce dépôt | 2026-08-01 |
| `tiles/overworld_atlas.png` | généré par `tools/make_overworld_assets.py` | CC0 (production du projet) | ce dépôt | 2026-08-02 |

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
