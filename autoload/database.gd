extends Node
## Index de tout ce qui vit dans `data/`.
##
## Le reste du jeu demande une espèce ou une capacité par identifiant, jamais par
## chemin de fichier. C'est ce qui rend le projet réellement piloté par la donnée :
## déposer un `.tres` dans `data/species/` ajoute une créature sans toucher une
## ligne de code.
##
## L'indexation reste générique — elle range des `Resource` sans savoir de quelle
## classe il s'agit — mais les accesseurs, eux, sont typés : demander une espèce
## rend une `SpeciesData` ou rien. Un dossier absent ou vide donne un index vide,
## c'est un état normal et pas une erreur.

## Racine des données. Seul endroit du projet où ce chemin est écrit.
const RACINE := "res://data"

## Table des types : fichier unique, hors des dossiers indexés.
const CHEMIN_TABLE_TYPES := "res://data/type_chart.tres"

## Catégorie exposée -> sous-dossier de `RACINE`.
const DOSSIERS := {
	&"especes": "species",
	&"capacites": "moves",
	&"cartes": "maps",
}

## Extensions qu'un `.tres` peut prendre : `.res` après export binaire, `.remap`
## quand Godot déplace la ressource dans le paquet. Sans ça, l'index est correct
## dans l'éditeur et vide sur l'appareil.
const EXTENSIONS := [".tres", ".res"]

var _index: Dictionary = {}
var _table_types: TypeChart


func _ready() -> void:
	recharger()


## Reconstruit l'index depuis le disque. Appelé au démarrage ; réutilisable après
## une modification de `data/` sans relancer le jeu.
func recharger() -> void:
	_index.clear()
	for categorie: StringName in DOSSIERS:
		_index[categorie] = _indexer(RACINE.path_join(DOSSIERS[categorie]))

	_table_types = ResourceLoader.load(CHEMIN_TABLE_TYPES) as TypeChart
	if _table_types == null:
		push_error("Database : table des types introuvable — %s" % CHEMIN_TABLE_TYPES)

	_verifier_les_references()


func espece(id: StringName) -> SpeciesData:
	return _obtenir(&"especes", id) as SpeciesData


func capacite(id: StringName) -> MoveData:
	return _obtenir(&"capacites", id) as MoveData


func carte(id: StringName) -> Resource:
	return _obtenir(&"cartes", id)


func table_types() -> TypeChart:
	return _table_types


## Tous les identifiants connus d'une catégorie, triés. Sert aux écrans qui
## listent (carnet, sélection de départ) et aux tests qui parcourent tout.
func identifiants(categorie: StringName) -> Array:
	if not _index.has(categorie):
		push_error("Database : catégorie inconnue — %s" % categorie)
		return []
	var noms := (_index[categorie] as Dictionary).keys()
	noms.sort()
	return noms


func _obtenir(categorie: StringName, id: StringName) -> Resource:
	var contenu: Dictionary = _index.get(categorie, {})
	if not contenu.has(id):
		push_error("Database : %s introuvable dans %s" % [id, categorie])
		return null
	return contenu[id]


func _indexer(chemin: String) -> Dictionary:
	var trouvees := {}
	var dossier := DirAccess.open(chemin)
	if dossier == null:
		return trouvees

	for fichier in dossier.get_files():
		var nom := fichier.trim_suffix(".remap")
		var reconnue := false
		for extension in EXTENSIONS:
			if nom.ends_with(extension):
				reconnue = true
				break
		if not reconnue:
			continue

		var ressource := ResourceLoader.load(chemin.path_join(nom))
		if ressource == null:
			push_error("Database : ressource illisible — %s" % chemin.path_join(nom))
			continue

		# L'identifiant est le nom de fichier sans extension : `piline.tres` ->
		# `piline`. Une seule convention, aucun champ à tenir à jour en double.
		trouvees[StringName(nom.get_basename())] = ressource

	return trouvees


## Vérifie que chaque référence textuelle entre données pointe vers quelque chose.
## Une table d'apprentissage qui cite une capacité inexistante ne se voit sinon
## qu'au moment où la créature atteint le niveau — c'est-à-dire trop tard, et
## peut-être seulement sur l'appareil d'Arthur.
func _verifier_les_references() -> void:
	var capacites_connues: Dictionary = _index.get(&"capacites", {})
	var especes_connues: Dictionary = _index.get(&"especes", {})

	for identifiant: StringName in especes_connues:
		var espece_lue := especes_connues[identifiant] as SpeciesData
		if espece_lue == null:
			push_error("Database : %s n'est pas une SpeciesData" % identifiant)
			continue

		for entree: Array in espece_lue.apprentissage:
			var capacite_citee := StringName(entree[1])
			if not capacites_connues.has(capacite_citee):
				push_error("Database : %s apprend %s, qui n'existe pas" % [identifiant, capacite_citee])

		for evolution in espece_lue.evolutions:
			if not especes_connues.has(evolution.vers):
				push_error("Database : %s évolue vers %s, qui n'existe pas" % [identifiant, evolution.vers])
