# PR-01 — Socle du projet et configuration mobile

## Objectif

Poser une fondation propre sur laquelle les 12 PR suivantes se greffent sans
refactoring. Rien de visible pour le joueur, tout est structurel.

## Contenu

**`project.godot`**
- Résolution de base 240×320, portrait forcé.
- `display/window/stretch/mode = "canvas_items"`, `aspect = "keep"`.
- Filtrage de texture par défaut : Nearest. Aucune interpolation.
- Renderer : Compatibility (imposé par la cible web, voir PR-00).
- `run/max_fps = 60`.

**Autoloads déclarés et fonctionnels** (pas de coquilles vides) :
`Database`, `GameState`, `SaveManager`, `SceneRouter`, `Audio`.
À ce stade chacun expose son API publique et un état par défaut cohérent —
`Database` sait charger un dossier de `.tres` même s'il est vide, `SceneRouter`
sait enchaîner deux scènes avec un fondu.

**Arborescence complète** de `ARCHITECTURE.md`, avec un `.gdignore` dans les
dossiers vides pour qu'ils survivent au commit.

**`.gitignore`** : `.godot/`, `.import/`, `builds/`, `export_presets.cfg` si des
chemins locaux y traînent.

**`SceneRouter`** : transition par fondu au noir, durée configurable, signal
`transition_finie`. C'est ce qui servira au passage overworld → combat en PR-06.

## Comment Arthur teste

1. Ouvrir le projet dans Godot 4.6, vérifier zéro erreur au chargement.
2. Lancer : fenêtre portrait, fond uni, aucune erreur console.
3. Redimensionner la fenêtre : le contenu garde son ratio, bandes noires sur les côtés.
4. Onglet Débogueur → Autoloads : les cinq singletons sont présents.

## Limites assumées

Aucun contenu jouable. C'est normal et voulu.
