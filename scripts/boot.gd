extends ColorRect
## Première scène du jeu.
##
## Elle ne montre rien : son seul rôle est d'exister le temps que les autoloads
## soient prêts, puis de passer la main au routeur. Conséquence voulue — la
## première chose que le joueur voit est un fondu d'ouverture, jamais une scène
## qui apparaît d'un coup en cours de montage.
##
## `SCENE_SUIVANTE` est le seul point à changer quand l'écran-titre arrivera.
## Tant que la validation matérielle de PR-00 n'est pas faite, elle pointe sur la
## scène de gate pour qu'Arthur puisse encore la lancer sur l'iPhone.

const SCENE_SUIVANTE := "res://scenes/gate.tscn"


func _ready() -> void:
	SceneRouter.va_vers(SCENE_SUIVANTE)
