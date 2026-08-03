extends CanvasLayer
## Changement de scène avec fondu au noir.
##
## Autoload de type `CanvasLayer` pour que le voile passe au-dessus de tout, y
## compris de l'interface tactile : c'est le seul moyen d'obtenir un fondu qui ne
## laisse pas apparaître un bouton par-dessus.
##
## Le voile survit au changement de scène — c'est justement ce qui permet de
## masquer le moment où l'ancienne scène est libérée et où la nouvelle se monte.

## Durée d'un demi-fondu, en secondes. Un aller-retour dure donc le double.
const DUREE_DEFAUT := 0.35

## Au-dessus des calques d'interface du jeu, qui restent dans les valeurs basses.
const CALQUE := 128

## Émis quand la scène demandée est en place et le voile de nouveau transparent.
signal transition_finie(chemin: String)

## Nombre de bandes de la transition de combat. Huit sur 320 pixels de haut donne
## des bandes de 40 : assez grosses pour se lire, assez nombreuses pour balayer.
const BANDES := 8

## Durée de la transition de combat, éclair compris.
const DUREE_COMBAT := 0.8

var _voile: ColorRect
var _eclair: ColorRect
var _bandes: Array[ColorRect] = []
var _en_transition := false


func _ready() -> void:
	layer = CALQUE
	_voile = ColorRect.new()
	_voile.color = Color.BLACK
	# Sans ça le voile avalerait les clics pendant toute la durée du fondu, et
	# resterait un mur invisible une fois transparent.
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_voile)
	_regler_opacite(0.0)

	# Les bandes sont créées une fois pour toutes, puis simplement redimensionnées.
	# Les instancier au moment de la transition ferait un à-coup pile là où l'effet
	# doit être net.
	for index in BANDES:
		var bande := ColorRect.new()
		bande.color = Color.BLACK
		bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bande.visible = false
		add_child(bande)
		_bandes.append(bande)

	_eclair = ColorRect.new()
	_eclair.color = Color.WHITE
	_eclair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eclair.visible = false
	add_child(_eclair)


## Fond au noir, remplace la scène courante, puis rouvre. Un appel pendant une
## transition déjà en cours est ignoré : sans ce garde-fou, deux zones de
## rencontre déclenchées le même frame chargeraient deux combats.
func va_vers(chemin: String, duree := DUREE_DEFAUT) -> void:
	if _en_transition:
		return
	_en_transition = true

	await fondu_vers_noir(duree)

	var erreur := get_tree().change_scene_to_file(chemin)
	if erreur != OK:
		push_error("SceneRouter : chargement impossible de %s (%s)" % [chemin, error_string(erreur)])
		# On rouvre quand même : rester sur un écran noir serait pire que de
		# laisser le joueur voir la scène qu'il n'a pas quittée.

	# `change_scene_to_file` libère l'ancienne scène en différé : la nouvelle
	# n'est réellement en place qu'au frame suivant.
	await get_tree().process_frame

	await fondu_depuis_noir(duree)

	_en_transition = false
	transition_finie.emit(chemin)


## Entrée en combat : un éclair, puis des bandes qui se referment en alternance.
##
## C'est la mise en scène qui fait le genre — sans elle, un combat qui commence
## ressemble à un bug d'affichage. L'éclair marque l'instant du déclenchement, les
## bandes couvrent le temps de chargement, et le noir final permet à la scène de
## combat de s'ouvrir en fondu comme n'importe quelle autre.
func va_vers_le_combat(chemin: String) -> void:
	if _en_transition:
		return
	_en_transition = true

	await _eclair_de_combat()
	await _bandes_se_ferment()

	var erreur := get_tree().change_scene_to_file(chemin)
	if erreur != OK:
		push_error("SceneRouter : chargement impossible de %s (%s)" % [chemin, error_string(erreur)])

	await get_tree().process_frame

	_cacher_les_bandes()
	_regler_opacite(1.0)
	await fondu_depuis_noir()

	_en_transition = false
	transition_finie.emit(chemin)


func _eclair_de_combat() -> void:
	_eclair.visible = true
	_eclair.modulate.a = 0.0
	var animation := create_tween()
	animation.tween_property(_eclair, "modulate:a", 1.0, DUREE_COMBAT * 0.14)
	animation.tween_property(_eclair, "modulate:a", 0.0, DUREE_COMBAT * 0.18)
	await animation.finished
	_eclair.visible = false


func _bandes_se_ferment() -> void:
	var ecran := get_viewport().get_visible_rect().size
	var hauteur := ecran.y / float(BANDES)

	var animation := create_tween()
	animation.set_parallel(true)

	for index in BANDES:
		var bande := _bandes[index]
		bande.visible = true
		bande.size = Vector2(0.0, ceilf(hauteur))
		# Une bande sur deux part de la droite : c'est l'alternance qui donne le
		# balayage, deux bandes dans le même sens ne feraient qu'un rideau.
		var depuis_la_droite := index % 2 == 1
		bande.position = Vector2(ecran.x if depuis_la_droite else 0.0, index * hauteur)

		animation.tween_property(bande, "size:x", ecran.x, DUREE_COMBAT * 0.5)
		if depuis_la_droite:
			animation.tween_property(bande, "position:x", 0.0, DUREE_COMBAT * 0.5)

	await animation.finished


func _cacher_les_bandes() -> void:
	for bande in _bandes:
		bande.visible = false


func fondu_vers_noir(duree := DUREE_DEFAUT) -> void:
	await _fondre_vers(1.0, duree)


func fondu_depuis_noir(duree := DUREE_DEFAUT) -> void:
	await _fondre_vers(0.0, duree)


func _fondre_vers(opacite: float, duree: float) -> void:
	if duree <= 0.0:
		_regler_opacite(opacite)
		return
	var animation := create_tween()
	animation.tween_method(_regler_opacite, _voile.color.a, opacite, duree)
	await animation.finished


## L'opacité passe par la couleur et non par `modulate` : un `ColorRect` masqué
## reste dessiné, et le rendre invisible sous zéro évite de le laisser dans la
## liste des choses à composer à chaque frame.
func _regler_opacite(opacite: float) -> void:
	_voile.color.a = opacite
	_voile.visible = opacite > 0.0
