extends Node2D
## La scène d'overworld : une seule, qui se recharge de zone en zone.
##
## Le `TileMapLayer` est **construit par code** depuis la grille ASCII de
## `MapData`. Aucune carte n'est peinte à la main dans l'éditeur : une carte
## peinte cesse d'être modifiable depuis les données, et `ARCHITECTURE.md`
## l'interdit.
##
## Passer d'une zone à l'autre ne change pas de scène — on reconstruit la
## tuilerie et on repose le joueur, sous le fondu de `SceneRouter`. Recharger la
## scène entière ferait repayer l'instanciation du joueur et de la caméra pour
## rien, et ferait clignoter la caméra à l'arrivée.

const TAILLE_TUILE := 16

## Zoom de caméra. Deux et pas 1,67 : `GAME_DESIGN.md` annonce une fenêtre de 9×9
## tuiles, mais 9 tuiles dans 240 pixels demanderaient un facteur fractionnaire,
## qui détruit le pixel art. À zoom 2 on voit 7,5 × 10 tuiles — le cadrage le plus
## proche que la contrainte d'échelle entière autorise en portrait.
const ZOOM := Vector2(2, 2)

## Durée d'affichage d'un message de refus, en secondes.
const DUREE_MESSAGE := 2.5

const SCENE_COMBAT := "res://scenes/battle/battle.tscn"

## Deux calques : le sol est toujours peint, le décor se pose par-dessus avec sa
## transparence. C'est ce qui laisse voir l'herbe sous les bords arrondis des
## lisières et des chemins — un seul calque donnerait des bords découpés au carré.
@onready var _sol: TileMapLayer = $Sol
@onready var _decor: TileMapLayer = $Decor
@onready var _joueur: GridMover = $Joueur
@onready var _camera: Camera2D = $Joueur/Camera
@onready var _message: Label = $Interface/SafeArea/Message

var _carte: MapData

## Le tirage des rencontres vit ici et non dans `GridMover` : marcher et se faire
## surprendre sont deux choses différentes, et un PNJ qui se déplace ne doit
## déclencher aucune rencontre.
var _rencontres := EncounterZone.new()

## Vrai pendant un changement de zone. Poser le joueur à l'arrivée réémet
## `case_atteinte` : sans ce garde-fou, une case d'arrivée qui serait elle-même un
## passage renverrait aussitôt d'où l'on vient.
var _change_de_zone := false


func _ready() -> void:
	_message.hide()
	_joueur.case_atteinte.connect(_sur_case_atteinte)
	_charger(GameState.zone, GameState.position_grille)


## Le bouton d'action et la touche de validation examinent la case regardée.
##
## Provisoire, et assumé comme tel : c'est le branchement qui permet de juger le
## bouton au pouce dès maintenant, avant que PR-11 ne lui donne de vrais
## dialogues à ouvrir. Ce qui reste, c'est le chemin — savoir quelle case on
## regarde et ce qui s'y trouve.
func _unhandled_input(evenement: InputEvent) -> void:
	if evenement.is_action_pressed(&"ui_accept"):
		_examiner(_joueur.case + _joueur.direction)
		get_viewport().set_input_as_handled()


func _examiner(case: Vector2i) -> void:
	if _carte == null:
		return

	for entite: Dictionary in _carte.entites:
		if entite["case"] == case:
			_afficher(String(entite["id"]).to_upper())
			return

	if _carte.est_ancre(case):
		_afficher("UNE ANCRE. L'ÉQUIPE Y REPART À NEUF.")
	elif _carte.est_solide(case):
		_afficher("RIEN À FAIRE DE CE CÔTÉ.")
	else:
		_afficher(_carte.nom)


## Monte une zone et y pose le joueur. `arrivee` hors carte — ou sur une case
## solide — retombe sur le point de départ de la zone : une sauvegarde d'une
## version antérieure ne doit pas coincer le joueur dans un mur.
func _charger(identifiant: StringName, arrivee: Vector2i) -> void:
	var carte := Database.carte(identifiant) as MapData
	if carte == null:
		push_error("World : zone introuvable — %s" % identifiant)
		return

	_carte = carte
	_joueur.carte = carte
	# La tuilerie passe par le registre et non par la scène : déposer un
	# `faille_tileset.tres` donnerait à la Faille ses propres tuiles sans toucher
	# une ligne d'ici.
	var tuilerie := AssetRegistry.tileset(identifiant)
	_sol.tile_set = tuilerie
	_decor.tile_set = tuilerie
	_peindre()
	_cadrer_la_camera()

	var case := arrivee
	if not carte.contient(case) or carte.est_solide(case):
		case = carte.depart

	GameState.zone = identifiant
	_joueur.poser_sur(case)
	# Retour de combat : le personnage se repose exactement comme il était, sans
	# quoi il se retrouverait tourné vers le sud à chaque sortie.
	_joueur.direction = GameState.orientation
	_joueur.orienter()


## Reporte la grille ASCII sur les deux calques, case par case. C'est `Tuilerie`
## qui décide de l'apparence : ce script ne connaît aucune coordonnée d'atlas.
func _peindre() -> void:
	_sol.clear()
	_decor.clear()

	for y in _carte.hauteur():
		for x in _carte.largeur():
			var case := Vector2i(x, y)
			_sol.set_cell(case, 0, Tuilerie.sol(case))

			var dessus := Tuilerie.decor(_carte, case)
			if dessus.z >= 0:
				_decor.set_cell(case, dessus.z, Vector2i(dessus.x, dessus.y))


## Borne la caméra aux bords de la zone, pour qu'aucun hors-carte n'apparaisse.
func _cadrer_la_camera() -> void:
	_camera.zoom = ZOOM
	# Le lissage brouille le pixel art : la caméra se pose sur des positions
	# fractionnaires et les tuiles se mettent à baver d'un pixel.
	_camera.position_smoothing_enabled = false
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = _carte.largeur() * TAILLE_TUILE
	_camera.limit_bottom = _carte.hauteur() * TAILLE_TUILE


func _sur_case_atteinte(case: Vector2i) -> void:
	if _carte == null or _change_de_zone:
		return

	GameState.position_grille = case
	GameState.orientation = _joueur.direction

	if _carte.est_ancre(case):
		_restaurer_lequipe(case)

	var passage := _carte.warp_sur(case)
	if passage != null:
		_emprunter(passage)
		return

	var sauvage := _rencontres.tester(_carte, case)
	if sauvage != null:
		_engager(sauvage)


## Bascule vers le combat. Rien n'est transporté d'autre que `GameState` : la
## scène d'overworld est libérée, et c'est l'état de partie qui la remonte à
## l'identique au retour.
func _engager(sauvage: Instance) -> void:
	GameState.rencontre = sauvage
	SceneRouter.va_vers_le_combat(SCENE_COMBAT)


## La tuile Ancre remet l'équipe à neuf. C'est le seul endroit du jeu où
## l'ancrage revient à 100 sans consommer un tour.
func _restaurer_lequipe(_case: Vector2i) -> void:
	for creature: Instance in GameState.equipe:
		creature.restaurer()


func _emprunter(passage: WarpData) -> void:
	if passage.est_conditionne() and not GameState.a_flag(passage.flag_requis):
		_afficher(passage.message_refus)
		return

	_change_de_zone = true
	await SceneRouter.fondu_vers_noir()
	_charger(passage.vers, passage.arrivee)
	GameState.position_grille = _joueur.case
	# Changer de zone éloigne autant qu'un combat : on repart avec des pas de
	# grâce, sinon on tombe sur une rencontre au premier pas dans la zone d'arrivée.
	_rencontres.apres_un_combat()
	_change_de_zone = false
	await SceneRouter.fondu_depuis_noir()


## Affichage provisoire : un simple Label. PR-10 apporte la vraie boîte de
## dialogue rétro, et ce nœud disparaîtra avec elle.
func _afficher(texte: String) -> void:
	if texte.is_empty():
		return
	_message.text = texte
	_message.show()
	await get_tree().create_timer(DUREE_MESSAGE).timeout
	_message.hide()
