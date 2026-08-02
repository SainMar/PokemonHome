class_name TouchDpad
extends Control
## Croix directionnelle tactile.
##
## Elle n'est branchée sur rien : elle **injecte** les mêmes actions que le
## clavier, par `Input.parse_input_event()`. Conséquence directe — `player.gd`
## ignore complètement son existence, les flèches restent actives, et le jour où
## une manette arrive elle n'aura rien à changer non plus.
##
## Le comportement est celui d'un pavé analogique et non de quatre boutons
## juxtaposés : on prend le vecteur du centre vers le doigt, on garde l'axe
## dominant. C'est ce qui fait qu'un glissement du haut vers la gauche suit le
## doigt sans qu'il faille relâcher, et qu'un pouce approximatif ne rate jamais.

## Actions injectées, par direction.
const ACTIONS := {
	Vector2i.UP: &"ui_up",
	Vector2i.DOWN: &"ui_down",
	Vector2i.LEFT: &"ui_left",
	Vector2i.RIGHT: &"ui_right",
}

## Part du rayon sous laquelle le doigt ne commande rien. Sans elle, poser le
## pouce pile au centre produirait une direction au hasard.
const ZONE_MORTE := 0.28

## Durée de la vibration de changement de direction, en millisecondes. Assez court
## pour être perçu comme un cran, pas comme une alerte.
const HAPTIQUE_MS := 12

## Couleurs du rendu. Dessiné en code plutôt que peint : la croix doit rester
## nette à toute échelle entière, et un aplat semi-transparent ne masque pas la
## carte qui défile dessous.
const COULEUR_FOND := Color(0.11, 0.11, 0.14, 0.55)
const COULEUR_BRANCHE := Color(0.66, 0.69, 0.75, 0.75)
const COULEUR_ACTIVE := Color(0.28, 0.66, 0.85, 0.95)

## Direction commandée en ce moment, `ZERO` au repos.
var _direction: Vector2i = Vector2i.ZERO

## Doigt qui tient la croix. −1 quand personne ne la touche. Suivre l'index évite
## qu'un second doigt posé ailleurs à l'écran vienne perturber le déplacement.
var _doigt := -1


func _ready() -> void:
	# Le pavé occupe une zone franche, sans quoi il faudrait viser : tout ce qui
	# arrive dans le rectangle est pour lui.
	mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
	var centre := size * 0.5
	var rayon := minf(size.x, size.y) * 0.5
	draw_circle(centre, rayon, COULEUR_FOND)

	var longueur := rayon * 0.72
	var epaisseur := maxf(rayon * 0.26, 3.0)
	for direction: Vector2i in ACTIONS:
		var vers := Vector2(direction)
		var active := _direction == direction
		var couleur := COULEUR_ACTIVE if active else COULEUR_BRANCHE
		draw_line(centre + vers * (rayon * 0.22), centre + vers * longueur, couleur, epaisseur)


func _gui_input(evenement: InputEvent) -> void:
	if evenement is InputEventScreenTouch:
		var toucher := evenement as InputEventScreenTouch
		if toucher.pressed:
			_doigt = toucher.index
			_viser(toucher.position)
		elif toucher.index == _doigt:
			_relacher()
		accept_event()

	elif evenement is InputEventScreenDrag:
		var glissement := evenement as InputEventScreenDrag
		if glissement.index == _doigt:
			_viser(glissement.position)
		accept_event()

	# La souris double le tactile pour pouvoir juger la disposition dans
	# l'éditeur, sans passer par le téléphone à chaque retouche.
	elif evenement is InputEventMouseButton:
		var clic := evenement as InputEventMouseButton
		if clic.button_index == MOUSE_BUTTON_LEFT:
			if clic.pressed:
				_doigt = 0
				_viser(clic.position)
			else:
				_relacher()
			accept_event()

	elif evenement is InputEventMouseMotion and _doigt == 0:
		_viser((evenement as InputEventMouseMotion).position)
		accept_event()


## Convertit une position locale en direction, et ne commande que si elle change.
func _viser(position_locale: Vector2) -> void:
	var rayon := minf(size.x, size.y) * 0.5
	var ecart := position_locale - size * 0.5

	if ecart.length() < rayon * ZONE_MORTE:
		_commander(Vector2i.ZERO)
		return

	# Axe dominant : sur une grille, une diagonale n'a aucun sens, et laisser le
	# joueur en produire une donnerait un déplacement imprévisible.
	if absf(ecart.x) > absf(ecart.y):
		_commander(Vector2i.RIGHT if ecart.x > 0.0 else Vector2i.LEFT)
	else:
		_commander(Vector2i.DOWN if ecart.y > 0.0 else Vector2i.UP)


func _relacher() -> void:
	_doigt = -1
	_commander(Vector2i.ZERO)


func _commander(nouvelle: Vector2i) -> void:
	if nouvelle == _direction:
		return

	if _direction != Vector2i.ZERO:
		_injecter(ACTIONS[_direction], false)

	_direction = nouvelle

	if _direction != Vector2i.ZERO:
		_injecter(ACTIONS[_direction], true)
		# Silencieux là où l'appareil ne vibre pas — l'appel ne coûte rien et
		# n'a pas besoin d'être conditionné à la plateforme.
		Input.vibrate_handheld(HAPTIQUE_MS)

	queue_redraw()


func _injecter(action: StringName, appuyee: bool) -> void:
	var evenement := InputEventAction.new()
	evenement.action = action
	evenement.pressed = appuyee
	Input.parse_input_event(evenement)


func _notification(quoi: int) -> void:
	# Quitter la scène en tenant une direction laisserait l'action pressée pour
	# toujours : le personnage suivant partirait tout seul.
	if quoi == NOTIFICATION_EXIT_TREE:
		_commander(Vector2i.ZERO)
