# Arborescence du dépôt

```
seuil/
├─ project.godot
├─ export_presets.cfg
├─ README.md
├─ .gitignore                  # .godot/, .import/, builds/, *.tmp
│
├─ autoload/                   # singletons, déclarés dans project.godot
│  ├─ game_state.gd            # partie en cours : équipe, sac, flags, position
│  ├─ database.gd              # charge et indexe toutes les ressources de data/
│  ├─ save_manager.gd          # sérialisation user://
│  ├─ scene_router.gd          # transitions overworld <-> combat
│  └─ audio.gd
│
├─ data/                       # DONNÉES PURES — aucune logique
│  ├─ species/                 # 18 fichiers .tres (SpeciesData)
│  ├─ moves/                   # 14 fichiers .tres (MoveData)
│  ├─ type_chart.tres
│  ├─ maps/                    # définitions de zones : tables de rencontre, warps
│  └─ dialogue/                # dialogues au format JSON, un fichier par PNJ
│
├─ scripts/
│  ├─ resources/               # classes de ressources custom (class_name)
│  │  ├─ species_data.gd
│  │  ├─ move_data.gd
│  │  ├─ type_chart.gd
│  │  └─ map_data.gd
│  ├─ core/
│  │  ├─ instance.gd           # une créature vivante (niveau, PV, ancrage)
│  │  ├─ battle_engine.gd      # machine à états du combat, sans UI
│  │  ├─ damage.gd             # formules pures et testables
│  │  ├─ anchor.gd             # ancrage, coûts, dérive, désobéissance
│  │  └─ capture.gd
│  ├─ overworld/
│  │  ├─ grid_mover.gd         # déplacement case par case
│  │  ├─ player.gd
│  │  ├─ npc.gd
│  │  └─ encounter_zone.gd
│  ├─ gfx/
│  │  └─ sprite_forge.gd       # génération procédurale des créatures
│  └─ ui/
│     ├─ touch_dpad.gd
│     ├─ dialogue_box.gd
│     ├─ battle_hud.gd
│     └─ menu_equipe.gd
│
├─ scenes/
│  ├─ boot.tscn
│  ├─ title.tscn
│  ├─ overworld/  world.tscn, player.tscn, npc.tscn
│  ├─ battle/     battle.tscn, battle_slot.tscn
│  └─ ui/         dpad.tscn, dialogue_box.tscn, menu.tscn, hud.tscn
│
├─ assets/
│  ├─ tiles/                   # tuiles 16x16 CC0 — voir LICENSES.md
│  ├─ ui/                      # cadres 9-slice, flèches, jauges
│  ├─ fonts/                   # police bitmap
│  ├─ audio/
│  └─ LICENSES.md              # OBLIGATOIRE : source + licence de chaque asset
│
└─ tests/
   └─ test_damage.gd           # tests des formules pures (GUT ou scène de test)
```

## Principes non négociables

**Data-driven strict.** Ajouter une créature = ajouter un `.tres` dans `data/species/`.
Zéro ligne de code à toucher. Idem pour les capacités et les dialogues.

**Logique séparée du rendu.** `battle_engine.gd` ne connaît aucun nœud d'UI. Il émet
des signaux, l'UI les écoute. Cela permet de tester le combat sans l'afficher.

**Formules pures.** Tout ce qui est dans `scripts/core/damage.gd` et `anchor.gd` est
constitué de fonctions statiques sans effet de bord, donc testables dans `tests/`.

**Aucun chemin en dur.** Les ressources se chargent via `database.gd`, jamais par
`load("res://data/species/piline.tres")` dispersé dans le code.
