class_name SafeArea
extends Control
## Conteneur qui garde ses enfants hors de l'encoche et de la barre d'accueil.
##
## Les marges ne sont **jamais** codées en dur : elles viennent de
## `DisplayServer.get_display_safe_area()`, qui change d'un modèle d'iPhone à
## l'autre et selon l'orientation. Un chiffre en dur serait juste sur un appareil
## et faux sur tous les autres.
##
## La conversion est le vrai travail. La zone sûre est donnée en pixels d'écran,
## alors que l'interface vit dans le repère du viewport 240×320 étiré par
## `canvas_items` + `keep`. Il faut donc défaire cet étirement — l'échelle **et**
## les bandes noires — sinon les marges sont appliquées à la mauvaise dimension et
## le résultat est absurde dès que la fenêtre n'est pas à la taille de base.

## Marge minimale appliquée partout, même sans encoche. Un bouton collé au bord
## physique de la dalle est inconfortable à atteindre au pouce.
const MARGE_MINIMALE := 4.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_appliquer)
	_appliquer()


func _appliquer() -> void:
	var marges := _marges_sures()
	offset_left = marges.position.x
	offset_top = marges.position.y
	offset_right = -marges.size.x
	offset_bottom = -marges.size.y


## Marges à retirer de chaque côté, en unités du viewport.
## `position` porte les marges gauche et haute, `size` les marges droite et basse —
## c'est le seul moyen de rendre quatre nombres dans un `Rect2` sans inventer un type.
func _marges_sures() -> Rect2:
	var minimale := Vector2(MARGE_MINIMALE, MARGE_MINIMALE)
	var base := Vector2(get_viewport_rect().size)
	var fenetre := Vector2(DisplayServer.window_get_size())
	var sure := DisplayServer.get_display_safe_area()

	# Sur macOS et en headless, la zone sûre couvre toute la fenêtre : il ne reste
	# que la marge de confort. Une zone vide ou incohérente donne le même résultat
	# plutôt qu'une division par zéro.
	if base.x <= 0.0 or base.y <= 0.0 or fenetre.x <= 0.0 or fenetre.y <= 0.0 or sure.size.x <= 0:
		return Rect2(minimale, minimale)

	# `keep` : une seule échelle pour les deux axes, celle qui fait tout tenir.
	var echelle := minf(fenetre.x / base.x, fenetre.y / base.y)
	# Le reste part en bandes noires, réparties également de part et d'autre.
	var bande := (fenetre - base * echelle) * 0.5

	var gauche := (float(sure.position.x) - bande.x) / echelle
	var haut := (float(sure.position.y) - bande.y) / echelle
	var droite := (fenetre.x - bande.x - float(sure.position.x + sure.size.x)) / echelle
	var bas := (fenetre.y - bande.y - float(sure.position.y + sure.size.y)) / echelle

	return Rect2(
		Vector2(maxf(gauche, MARGE_MINIMALE), maxf(haut, MARGE_MINIMALE)),
		Vector2(maxf(droite, MARGE_MINIMALE), maxf(bas, MARGE_MINIMALE)),
	)
