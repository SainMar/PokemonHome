class_name TouchBouton
extends Control
## Bouton tactile rond, qui injecte une action comme le fait `TouchDpad`.
##
## Même principe : rien ne lui est branché, il produit l'action et le reste du jeu
## ne sait pas d'où elle vient. Le clavier continue donc de fonctionner à
## l'identique dans l'éditeur.

const HAPTIQUE_MS := 18

const COULEUR_FOND := Color(0.11, 0.11, 0.14, 0.55)
const COULEUR_BORD := Color(0.66, 0.69, 0.75, 0.75)
const COULEUR_ACTIVE := Color(0.28, 0.66, 0.85, 0.95)

## Action injectée à l'appui et relâchée au relâchement.
@export var action: StringName = &"ui_accept"

## Lettre affichée au centre. Une lettre plutôt qu'une icône : le jeu n'a pas
## encore de police ni d'atlas d'interface, et un rond vide ne dit rien.
@export var libelle: String = "A"

var _appuye := false
var _doigt := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
	var centre := size * 0.5
	var rayon := minf(size.x, size.y) * 0.5
	draw_circle(centre, rayon, COULEUR_ACTIVE if _appuye else COULEUR_FOND)
	draw_arc(centre, rayon - 1.0, 0.0, TAU, 24, COULEUR_BORD, 1.0)

	var police := ThemeDB.fallback_font
	var taille := ThemeDB.fallback_font_size
	var mesure := police.get_string_size(libelle, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	draw_string(
		police,
		centre + Vector2(-mesure.x * 0.5, mesure.y * 0.32),
		libelle,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		taille,
		COULEUR_BORD,
	)


func _gui_input(evenement: InputEvent) -> void:
	if evenement is InputEventScreenTouch:
		var toucher := evenement as InputEventScreenTouch
		if toucher.pressed:
			_doigt = toucher.index
			_basculer(true)
		elif toucher.index == _doigt:
			_doigt = -1
			_basculer(false)
		accept_event()

	elif evenement is InputEventMouseButton:
		var clic := evenement as InputEventMouseButton
		if clic.button_index == MOUSE_BUTTON_LEFT:
			_basculer(clic.pressed)
			accept_event()


func _basculer(appuye: bool) -> void:
	if appuye == _appuye:
		return
	_appuye = appuye

	var evenement := InputEventAction.new()
	evenement.action = action
	evenement.pressed = appuye
	Input.parse_input_event(evenement)

	if appuye:
		Input.vibrate_handheld(HAPTIQUE_MS)

	queue_redraw()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_EXIT_TREE and _appuye:
		_basculer(false)
