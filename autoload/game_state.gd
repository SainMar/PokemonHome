extends Node
## État de la partie en cours : équipe, sac, flags de progression, position.
##
## Ne contient que de la donnée et les opérations qui la font évoluer. Aucune
## connaissance des scènes, de l'interface, ni du disque — la persistance est le
## travail de `SaveManager`, qui vient chercher l'état ici.

## Zone dans laquelle commence le chapitre I.
const ZONE_DEPART := &"faubourgs"

## Instance confiée au joueur au lancement, et son niveau.
##
## **Provisoire.** `GAME_DESIGN.md` fait de CASSIANE le tutoriel narratif : c'est
## elle qui doit remettre la première instance, en PR-11. En attendant, une partie
## sans équipe ne permet même pas de vérifier qu'un combat démarre — donc on en
## donne une, et on le dit.
const STARTER_PROVISOIRE := &"piline"
const NIVEAU_STARTER := 5

## Les instances possédées. Le type reste large tant que `Instance` n'existe pas
## (PR-07) ; c'est aussi pourquoi l'équipe n'entre pas encore dans la sauvegarde.
var equipe: Array = []

## Identifiant d'objet -> quantité. Une quantité tombée à zéro quitte le
## dictionnaire : le sac ne liste que ce qu'on possède. Le joueur part les mains
## vides, c'est CASSIANE qui lui donne ses premiers prismes.
var sac: Dictionary = {}

## Flags de progression du chapitre I (`ch1_intro`, `beat_ferrant`, ...).
## Un flag absent vaut « pas encore franchi ».
var flags: Dictionary = {}

## Où se trouve le joueur, en coordonnées de grille et non en pixels, et dans
## quel sens il regarde. L'orientation est mémorisée pour qu'un retour de combat
## repose le personnage exactement comme il était — se retrouver tourné vers le
## nord après un combat est un des petits défauts qui donnent l'impression que le
## jeu perd le fil.
var zone: StringName = ZONE_DEPART
var position_grille: Vector2i = Vector2i.ZERO
var orientation: Vector2i = Vector2i.DOWN

## Instance sauvage du combat en cours, `null` hors combat. C'est le seul canal
## entre l'overworld et l'écran de combat : changer de scène ne transporte rien
## d'autre.
var rencontre: Instance = null

## Temps de jeu cumulé, en secondes.
var temps_de_jeu: float = 0.0


func _ready() -> void:
	nouvelle_partie()


func _process(delta: float) -> void:
	temps_de_jeu += delta


## Remet l'état à celui d'un premier lancement. Appelé au démarrage pour garantir
## un état cohérent même sans sauvegarde, et sur « Nouvelle partie ».
func nouvelle_partie() -> void:
	equipe.clear()
	sac.clear()
	flags.clear()
	zone = ZONE_DEPART
	position_grille = Vector2i.ZERO
	orientation = Vector2i.DOWN
	rencontre = null
	temps_de_jeu = 0.0
	_donner_le_starter()


## Voir `STARTER_PROVISOIRE` : ce don disparaît quand CASSIANE arrive.
func _donner_le_starter() -> void:
	var espece := Database.espece(STARTER_PROVISOIRE)
	if espece == null:
		return
	var hasard := RandomNumberGenerator.new()
	hasard.randomize()
	var creature := Instance.creer(espece, NIVEAU_STARTER, hasard)
	if creature != null:
		equipe.append(creature)


func a_flag(nom: StringName) -> bool:
	return bool(flags.get(nom, false))


func leve_flag(nom: StringName) -> void:
	flags[nom] = true


func quantite(objet: StringName) -> int:
	return int(sac.get(objet, 0))


func ajoute_objet(objet: StringName, nombre: int) -> void:
	if nombre <= 0:
		push_error("GameState : ajout d'une quantité non positive de %s" % objet)
		return
	sac[objet] = quantite(objet) + nombre


## Retire `nombre` exemplaires si le sac les contient. Renvoie faux et ne touche
## à rien sinon — l'appelant décide quoi dire au joueur.
func consomme_objet(objet: StringName, nombre: int) -> bool:
	if nombre <= 0 or quantite(objet) < nombre:
		return false
	var reste := quantite(objet) - nombre
	if reste == 0:
		sac.erase(objet)
	else:
		sac[objet] = reste
	return true


## Projection de l'état vers des types que JSON sait écrire.
##
## L'équipe en est volontairement absente : sérialiser une instance suppose que
## `Instance` sache le faire, ce qui arrive en PR-07. Elle entre dans la charge
## utile en PR-12, avec la montée de version de `SaveManager` qui va avec.
func vers_dictionnaire() -> Dictionary:
	return {
		"sac": _sac_serialisable(),
		"flags": _flags_serialisables(),
		"zone": String(zone),
		"position_grille": [position_grille.x, position_grille.y],
		"temps_de_jeu": temps_de_jeu,
	}


## Inverse de `vers_dictionnaire()`. Toute clé absente ou mal typée retombe sur la
## valeur d'une partie neuve : une sauvegarde tronquée dégrade la partie, elle ne
## fait pas planter le jeu.
func depuis_dictionnaire(donnees: Dictionary) -> void:
	nouvelle_partie()

	var sac_brut: Dictionary = donnees.get("sac", {})
	for objet: String in sac_brut:
		var nombre := int(sac_brut[objet])
		if nombre > 0:
			sac[StringName(objet)] = nombre

	for nom: String in donnees.get("flags", []):
		leve_flag(StringName(nom))

	zone = StringName(donnees.get("zone", String(ZONE_DEPART)))

	var coordonnees: Array = donnees.get("position_grille", [])
	if coordonnees.size() == 2:
		position_grille = Vector2i(int(coordonnees[0]), int(coordonnees[1]))

	temps_de_jeu = float(donnees.get("temps_de_jeu", 0.0))


func _sac_serialisable() -> Dictionary:
	var brut := {}
	for objet: StringName in sac:
		brut[String(objet)] = sac[objet]
	return brut


## Seuls les flags levés sont écrits : un flag absent vaut faux, inutile de
## stocker la liste des choses qui n'ont pas eu lieu.
func _flags_serialisables() -> Array:
	var leves := []
	for nom: StringName in flags:
		if flags[nom]:
			leves.append(String(nom))
	leves.sort()
	return leves
