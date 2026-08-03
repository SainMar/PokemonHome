extends ColorRect
## Banc d'essai du combat : arme une rencontre et ouvre l'écran de combat.
##
##     godot res://scenes/debug/duel.tscn
##
## Traverser les Faubourgs jusqu'à tomber sur une créature prend une minute à
## chaque essai ; juger un combat en demande dix. Cette scène raccourcit le
## chemin, et rien d'autre — c'est le vrai moteur, la vraie interface et une
## vraie table de rencontre qui s'ouvrent derrière.
##
## Elle ne boucle pas : une fois le combat fini, on ressort dans l'overworld
## comme d'habitude. Relancer la scène recommence.

const SCENE_COMBAT := "res://scenes/battle/battle.tscn"

## Zone dont la table de rencontre est tirée. Passer à `ferme` ou `faille` donne
## des adversaires de niveau 7-11 ou 12-16.
const ZONE := &"faubourgs"


func _ready() -> void:
	var carte := Database.carte(ZONE) as MapData
	if carte == null:
		push_error("Duel : zone introuvable — %s" % ZONE)
		return

	var sauvage := _tirer_une_sauvage(carte)
	if sauvage == null:
		push_error("Duel : aucune rencontre possible dans %s" % ZONE)
		return

	GameState.rencontre = sauvage
	# Le changement de scène ne peut pas avoir lieu pendant qu'on monte celle-ci.
	call_deferred("_ouvrir_le_combat")


## Première table de rencontre de la zone, jouée jusqu'à ce qu'elle produise une
## créature. `EncounterZone` reste seul juge de ce qui peut apparaître et à quel
## niveau : ce banc ne recopie aucune règle.
func _tirer_une_sauvage(carte: MapData) -> Instance:
	var zone := EncounterZone.new()
	for y in carte.hauteur():
		for x in carte.largeur():
			var case := Vector2i(x, y)
			if carte.rencontre_sur(case).is_empty():
				continue
			for essai in 200:
				var sauvage := zone.tester(carte, case)
				if sauvage != null:
					return sauvage
			return null
	return null


func _ouvrir_le_combat() -> void:
	get_tree().change_scene_to_file(SCENE_COMBAT)
