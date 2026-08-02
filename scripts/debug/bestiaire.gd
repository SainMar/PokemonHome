extends Control
## Planche de contrôle des 18 créatures.
##
##     godot res://scenes/debug/bestiaire.tscn
##
## Scène d'outillage, pas de jeu : elle sert à juger à l'œil si une espèce est
## informe ou trop trouée. Le correctif se fait alors en ajustant sa morphologie
## dans `data/species/`, jamais en touchant à l'algorithme — c'est ce qui garantit
## que les 17 autres ne bougent pas.
##
## Elle passe par `AssetRegistry` et non par `SpriteForge` : c'est aussi le moyen
## de vérifier qu'un fichier déposé dans `assets/creatures/` prend bien la place
## du sprite généré.

const COLONNES := 3
const COTE_VIGNETTE := 76
const ESPACEMENT := 4


func _ready() -> void:
	var grille := GridContainer.new()
	grille.columns = COLONNES
	grille.add_theme_constant_override("h_separation", ESPACEMENT)
	grille.add_theme_constant_override("v_separation", ESPACEMENT)

	for identifiant: StringName in Database.identifiants(&"especes"):
		grille.add_child(_vignette(identifiant))

	var defilement := ScrollContainer.new()
	defilement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	defilement.add_child(grille)
	add_child(defilement)


func _vignette(identifiant: StringName) -> Control:
	var espece := Database.espece(identifiant)

	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(COTE_VIGNETTE, 0)

	var image := TextureRect.new()
	image.texture = AssetRegistry.sprite_creature(identifiant)
	image.custom_minimum_size = Vector2(COTE_VIGNETTE, COTE_VIGNETTE)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Nearest, comme partout : un sprite lissé ne dirait rien de sa vraie netteté.
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	colonne.add_child(image)

	var etiquette := Label.new()
	etiquette.text = String(espece.nom)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# ZERO-UN et SANGLINE débordent d'une colonne de 76 : on les laisse passer à
	# la ligne plutôt que de les tronquer, une planche de contrôle doit se lire.
	etiquette.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	etiquette.custom_minimum_size = Vector2(COTE_VIGNETTE, 0)
	colonne.add_child(etiquette)

	return colonne
