extends Node
## Banc de tests du projet, lancé sans interface :
##
##     godot --headless res://tests/tests.tscn
##
## Sort en code 0 si tout passe, 1 sinon — de quoi le brancher sur une CI le jour
## où il y en aura une. Les tests s'exécutent dans une vraie arborescence de jeu :
## les autoloads sont donc les vrais, pas des doublures.
##
## Chaque PR qui ajoute de la logique pure ajoute sa suite ici. Ce fichier reste
## le seul point d'entrée.

var _echecs := 0
var _total := 0


func _ready() -> void:
	_suite_game_state()
	_suite_save_manager()

	print("\n%d test(s), %d échec(s)" % [_total, _echecs])
	get_tree().quit(1 if _echecs > 0 else 0)


func _suite_game_state() -> void:
	print("\n-- GameState --")
	GameState.nouvelle_partie()

	_verifier(GameState.sac.is_empty(), "une partie neuve part sac vide")
	_verifier(not GameState.a_flag(&"ch1_intro"), "un flag jamais levé vaut faux")

	GameState.ajoute_objet(&"prisme", 8)
	GameState.ajoute_objet(&"prisme", 2)
	_verifier(GameState.quantite(&"prisme") == 10, "les ajouts d'un même objet s'additionnent")

	_verifier(not GameState.consomme_objet(&"prisme", 11), "on ne consomme pas plus que le stock")
	_verifier(GameState.quantite(&"prisme") == 10, "une consommation refusée ne touche pas au stock")

	_verifier(GameState.consomme_objet(&"prisme", 10), "on consomme tout le stock")
	_verifier(not GameState.sac.has(&"prisme"), "un stock épuisé quitte le sac")

	GameState.leve_flag(&"ch1_intro")
	_verifier(GameState.a_flag(&"ch1_intro"), "un flag levé vaut vrai")


func _suite_save_manager() -> void:
	print("\n-- SaveManager --")
	SaveManager.effacer()

	_verifier(not SaveManager.charger(), "charger sans sauvegarde échoue proprement")

	GameState.nouvelle_partie()
	GameState.ajoute_objet(&"baume", 4)
	GameState.leve_flag(&"beat_ferrant")
	GameState.zone = &"ferme"
	GameState.position_grille = Vector2i(7, 3)

	_verifier(SaveManager.sauvegarder(), "la sauvegarde s'écrit")
	_verifier(SaveManager.existe(), "le fichier de sauvegarde existe")

	GameState.nouvelle_partie()
	_verifier(GameState.quantite(&"baume") == 0, "une partie neuve efface bien l'état précédent")

	_verifier(SaveManager.charger(), "la sauvegarde se relit")
	_verifier(GameState.quantite(&"baume") == 4, "le sac survit à l'aller-retour")
	_verifier(GameState.a_flag(&"beat_ferrant"), "les flags survivent à l'aller-retour")
	_verifier(GameState.zone == &"ferme", "la zone survit à l'aller-retour")
	_verifier(GameState.position_grille == Vector2i(7, 3), "la position survit à l'aller-retour")

	_verifier(SaveManager.effacer(), "la sauvegarde s'efface")
	_verifier(not SaveManager.existe(), "le fichier a bien disparu")


func _verifier(condition: bool, libelle: String) -> void:
	_total += 1
	if condition:
		print("  ok   %s" % libelle)
	else:
		_echecs += 1
		printerr("  ECHEC %s" % libelle)
