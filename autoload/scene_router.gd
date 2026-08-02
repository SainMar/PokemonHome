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

var _voile: ColorRect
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
