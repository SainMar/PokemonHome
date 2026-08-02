extends Node2D
## Scène de validation de la chaîne d'export iOS (PR-00).
##
## Ne contient aucun gameplay et n'a pas vocation à survivre au chapitre I.
## Son unique but est de rendre visibles, sur l'appareil réel, les quatre choses
## qui peuvent invalider tout le reste du plan :
##   - le rendu du pixel art est-il net après mise à l'échelle ?
##   - le tactile répond-il sans latence perceptible ?
##   - la zone sûre (encoche, barre d'accueil) masque-t-elle du contenu ?
##   - le framerate tient-il ?

## Vitesse de suivi du marqueur, en pixels de la résolution de base par seconde.
const VITESSE := 90.0

## Damier de validation : 9x9 tuiles, soit exactement le cadrage de caméra visé
## par GAME_DESIGN.md. Voir la carte des tuiles dans gate_tileset.tres.
const COTE_DAMIER := 9
const NB_COULEURS := 4

@onready var _damier: TileMapLayer = $Damier
@onready var _marqueur: Sprite2D = $Marqueur
@onready var _infos: Label = $Interface/Infos

## Position que le marqueur cherche à rejoindre, en coordonnées du monde.
var _cible: Vector2


func _ready() -> void:
	_remplir_damier()
	_cible = _marqueur.position
	_rafraichir_infos()


func _process(delta: float) -> void:
	_marqueur.position = _marqueur.position.move_toward(_cible, VITESSE * delta)
	_rafraichir_infos()


func _unhandled_input(event: InputEvent) -> void:
	# Le tactile sur l'appareil, la souris sur le poste de développement : les
	# deux visent la même chose, on les traite au même endroit.
	if event is InputEventScreenTouch:
		var toucher := event as InputEventScreenTouch
		if toucher.pressed:
			_cible = _vers_le_monde(toucher.position)
	elif event is InputEventScreenDrag:
		_cible = _vers_le_monde((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton:
		var clic := event as InputEventMouseButton
		if clic.pressed:
			_cible = _vers_le_monde(clic.position)
	elif event is InputEventMouseMotion:
		var mouvement := event as InputEventMouseMotion
		if mouvement.button_mask != 0:
			_cible = _vers_le_monde(mouvement.position)


## Convertit une position d'événement (repère du viewport, après étirement) en
## coordonnées du monde. Sans cette conversion, le marqueur dérive dès que la
## fenêtre n'est pas exactement à la résolution de base.
func _vers_le_monde(position_ecran: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * position_ecran


func _remplir_damier() -> void:
	for y in COTE_DAMIER:
		for x in COTE_DAMIER:
			# Alternance diagonale : chaque tuile touche des voisines de couleur
			# différente, ce qui fait ressortir tout lissage entre deux aplats.
			var couleur := (x + y) % NB_COULEURS
			_damier.set_cell(Vector2i(x, y), 0, Vector2i(couleur, 0))


func _rafraichir_infos() -> void:
	var fenetre := DisplayServer.window_get_size()
	var sure := DisplayServer.get_display_safe_area()
	var marge_haute := sure.position.y
	var marge_basse := fenetre.y - (sure.position.y + sure.size.y)

	_infos.text = "\n".join([
		"%d IPS" % Engine.get_frames_per_second(),
		"fenêtre %d x %d" % [fenetre.x, fenetre.y],
		"base %d x %d" % [
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"),
		],
		"zone sûre %d x %d" % [sure.size.x, sure.size.y],
		"marges h/b %d / %d" % [marge_haute, marge_basse],
	])
