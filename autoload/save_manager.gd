extends Node
## Persistance de la partie sur le disque de l'appareil.
##
## Écrit du JSON et pas un format binaire : une sauvegarde iOS qu'on ne peut pas
## ouvrir dans un éditeur de texte est une sauvegarde qu'on ne peut pas déboguer
## à distance. Le coût en taille est négligeable pour ce que le chapitre I stocke.
##
## `SaveManager` ne connaît pas le contenu de l'état : il demande à `GameState` de
## se projeter en dictionnaire et lui rend le dictionnaire relu. Ajouter un champ
## sauvegardé ne touche jamais ce fichier.

## `user://` pointe vers le bac à sable de l'application sur iOS comme sur macOS.
const CHEMIN := "user://seuil.save"

## Incrémentée dès que la forme de la charge utile change. Une sauvegarde d'une
## autre version est refusée plutôt que relue de travers.
const VERSION := 1


func existe() -> bool:
	return FileAccess.file_exists(CHEMIN)


func sauvegarder() -> bool:
	var contenu := {
		"version": VERSION,
		"etat": GameState.vers_dictionnaire(),
	}

	var fichier := FileAccess.open(CHEMIN, FileAccess.WRITE)
	if fichier == null:
		push_error("SaveManager : écriture impossible (%s)" % error_string(FileAccess.get_open_error()))
		return false

	fichier.store_string(JSON.stringify(contenu, "\t"))
	fichier.close()
	return true


## Relit la sauvegarde dans `GameState`. Renvoie faux — sans avoir touché à
## l'état en cours — si le fichier est absent, illisible, corrompu ou d'une autre
## version.
func charger() -> bool:
	if not existe():
		return false

	var fichier := FileAccess.open(CHEMIN, FileAccess.READ)
	if fichier == null:
		push_error("SaveManager : lecture impossible (%s)" % error_string(FileAccess.get_open_error()))
		return false

	var brut := fichier.get_as_text()
	fichier.close()

	var contenu = JSON.parse_string(brut)
	if not contenu is Dictionary:
		push_error("SaveManager : sauvegarde illisible, JSON invalide")
		return false

	if int(contenu.get("version", -1)) != VERSION:
		push_error("SaveManager : sauvegarde en version %s, attendue %d" % [contenu.get("version", "?"), VERSION])
		return false

	var etat = contenu.get("etat")
	if not etat is Dictionary:
		push_error("SaveManager : sauvegarde sans état")
		return false

	GameState.depuis_dictionnaire(etat)
	return true


## Supprime la sauvegarde. Renvoie vrai s'il n'en reste plus, y compris quand il
## n'y en avait pas.
func effacer() -> bool:
	if not existe():
		return true
	var erreur := DirAccess.remove_absolute(ProjectSettings.globalize_path(CHEMIN))
	if erreur != OK:
		push_error("SaveManager : suppression impossible (%s)" % error_string(erreur))
		return false
	return true
