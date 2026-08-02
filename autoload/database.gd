extends Node
## Index de tout ce qui vit dans `data/`.
##
## Le reste du jeu demande une espèce ou une capacité par identifiant, jamais par
## chemin de fichier. C'est ce qui rend le projet réellement piloté par la donnée :
## déposer un `.tres` dans `data/species/` ajoute une créature sans toucher une
## ligne de code.
##
## L'index est volontairement typé `Resource` et pas `SpeciesData` : les classes
## de ressources n'arrivent qu'en PR-02, et l'indexation n'a aucune raison de les
## connaître pour fonctionner. Un dossier absent ou vide donne un index vide —
## c'est un état normal, pas une erreur.

## Racine des données. Seul endroit du projet où ce chemin est écrit.
const RACINE := "res://data"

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


func _ready() -> void:
	recharger()


## Reconstruit l'index depuis le disque. Appelé au démarrage ; réutilisable après
## une modification de `data/` sans relancer le jeu.
func recharger() -> void:
	_index.clear()
	for categorie: StringName in DOSSIERS:
		_index[categorie] = _indexer(RACINE.path_join(DOSSIERS[categorie]))


func espece(id: StringName) -> Resource:
	return _obtenir(&"especes", id)


func capacite(id: StringName) -> Resource:
	return _obtenir(&"capacites", id)


func carte(id: StringName) -> Resource:
	return _obtenir(&"cartes", id)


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
