extends GridMover
## Le joueur sur l'overworld : un `GridMover` dont l'intention vient des entrées.
##
## Tout ce qui touche au déplacement lui-même — file d'attente, obstacles, durée
## d'une case — appartient à `GridMover` et n'est pas redit ici. Ce script ne fait
## que traduire des touches en directions, et orienter le sprite.
##
## Les entrées passent par les actions `ui_*` de Godot, donc les flèches et une
## manette. PR-04 les remplacera par des actions nommées portant aussi les
## événements tactiles : la traduction ci-dessous sera le seul point à changer.

## Ordre des orientations dans `assets/creatures/player_atlas.png`.
## `tools/make_overworld_assets.py` peint dans le même ordre.
const ORIENTATIONS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

const ACTIONS := {
	&"ui_up": Vector2i.UP,
	&"ui_down": Vector2i.DOWN,
	&"ui_left": Vector2i.LEFT,
	&"ui_right": Vector2i.RIGHT,
}

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	orienter()


func _process(_delta: float) -> void:
	var voulue := _direction_demandee()
	if voulue == Vector2i.ZERO:
		return
	demander(voulue)
	orienter()


## Une seule direction à la fois, et la dernière pressée l'emporte n'est pas
## nécessaire ici : sur une grille, deux touches simultanées doivent donner un
## déplacement orthogonal, jamais une diagonale. On prend donc la première trouvée.
func _direction_demandee() -> Vector2i:
	for action: StringName in ACTIONS:
		if Input.is_action_pressed(action):
			return ACTIONS[action]
	return Vector2i.ZERO


## Publique : la scène d'overworld s'en sert pour restituer l'orientation
## mémorisée au retour d'un combat.
func orienter() -> void:
	var index := ORIENTATIONS.find(direction)
	if index >= 0:
		_sprite.frame = index
