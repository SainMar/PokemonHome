class_name NatureData
extends Resource
## Une nature : +10 % sur une statistique, −10 % sur une autre.
##
## Les 25 natures ne sont pas 25 fichiers `.tres`. Elles sont l'ensemble complet
## des couples (statistique augmentée, statistique diminuée) parmi les cinq
## statistiques hors PV — une grille 5×5 dont la diagonale donne les 5 natures
## neutres. Les écrire à la main serait 25 occasions de se tromper pour zéro
## liberté de conception gagnée : le catalogue est donc engendré depuis la grille,
## et les tests vérifient qu'il en sort bien 25 dont 5 neutres.
##
## Seuls les noms relèvent d'un choix. `GAME_DESIGN.md` ne les fixe pas ; ils sont
## écrits pour décrire une disposition d'instance, pas un caractère humain.

## Grille des noms. Rangée = statistique augmentée, colonne = diminuée, dans
## l'ordre ATK, DEF, ATK_SPE, DEF_SPE, VIT. La diagonale est neutre.
const GRILLE := [
	["STABLE", "IMPRUDENTE", "DIRECTE", "TRANCHANTE", "LOURDE"],
	["PASSIVE", "EGALE", "OBTUSE", "BLINDEE", "ANCREE"],
	["ABSTRAITE", "EXPOSEE", "SOBRE", "AIGUE", "METHODIQUE"],
	["REFLECHIE", "POREUSE", "SOURDE", "CONSTANTE", "PATIENTE"],
	["FUYANTE", "NERVEUSE", "PRESSEE", "VOLATILE", "REGULIERE"],
]

## Les statistiques concernées, dans l'ordre de la grille. Les PV en sont exclus :
## une nature ne touche jamais aux points de vie.
const STATS_MODULEES := [
	Stats.Type.ATK,
	Stats.Type.DEF,
	Stats.Type.ATK_SPE,
	Stats.Type.DEF_SPE,
	Stats.Type.VIT,
]

const HAUSSE := 1.1
const BAISSE := 0.9

@export var nom: StringName = &""
@export var augmentee: Stats.Type = Stats.Type.ATK
@export var diminuee: Stats.Type = Stats.Type.ATK

static var _catalogue: Array[NatureData] = []


## Vrai quand la nature ne modifie rien — les cinq de la diagonale.
func est_neutre() -> bool:
	return augmentee == diminuee


func multiplicateur(stat: Stats.Type) -> float:
	if est_neutre():
		return 1.0
	if stat == augmentee:
		return HAUSSE
	if stat == diminuee:
		return BAISSE
	return 1.0


## Les 25 natures, engendrées une fois puis conservées.
static func catalogue() -> Array[NatureData]:
	if _catalogue.is_empty():
		for ligne in STATS_MODULEES.size():
			for colonne in STATS_MODULEES.size():
				var nature := NatureData.new()
				nature.nom = StringName(GRILLE[ligne][colonne])
				nature.augmentee = STATS_MODULEES[ligne]
				nature.diminuee = STATS_MODULEES[colonne]
				_catalogue.append(nature)
	return _catalogue


static func par_nom(recherche: StringName) -> NatureData:
	for nature in catalogue():
		if nature.nom == recherche:
			return nature
	push_error("NatureData : nature inconnue — %s" % recherche)
	return null


## Tire une nature. Générateur explicite, pour que les tests et la génération
## d'une rencontre puissent être rejoués à l'identique.
static func aleatoire(hasard: RandomNumberGenerator) -> NatureData:
	var toutes := catalogue()
	return toutes[hasard.randi_range(0, toutes.size() - 1)]
