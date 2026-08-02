class_name SpeciesData
extends Resource
## Une espèce. Donnée pure : ajouter une créature au jeu, c'est déposer un `.tres`
## dans `data/species/`, sans toucher une ligne de code.
##
## L'espèce décrit ce qui est commun à tous les individus. Ce qui les distingue —
## IV, EV, nature, bonheur, ancrage — appartient à `Instance`.

@export var nom: StringName = &""

@export var substrat_primaire: Substrat.Type = Substrat.Type.SIGNAL

## Optionnel. `AUCUN` signifie mono-substrat, ce qui est le cas des 18 espèces du
## chapitre I : le pentagone est déjà assez serré à cinq.
@export var substrat_secondaire: Substrat.Type = Substrat.Type.AUCUN

## Six valeurs dans l'ordre de `Stats.Type` : PV, ATK, DEF, ATK_SPE, DEF_SPE, VIT.
@export var stats_base: PackedInt32Array = PackedInt32Array([1, 1, 1, 1, 1, 1])

## Plus le taux est haut, plus la créature se stabilise facilement. 255 est le
## maximum, 3 le minimum d'un légendaire.
@export_range(3, 255) var taux_capture: int = 150

## Base du gain d'expérience que la créature rapporte quand elle est battue.
@export_range(1, 400) var xp_base: int = 60

@export var courbe: ExpCurve.Courbe = ExpCurve.Courbe.MOYENNE_RAPIDE

## Points d'effort rapportés à l'adversaire qui la bat, dans l'ordre de
## `Stats.Type`. C'est ce qui rend l'entraînement dirigeable : on choisit qui on
## affronte en fonction de la statistique qu'on veut monter.
@export var evs_rapportes: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])

@export_range(0, 255) var bonheur_depart: int = 70

## Réservé : la reproduction n'est pas au programme du chapitre I. Le champ existe
## pour que les fichiers de données n'aient pas à être repris le jour où elle arrive.
@export var groupe_oeuf: StringName = &"indetermine"

@export var evolutions: Array[EvolutionData] = []

## Table d'apprentissage. Chaque entrée est un couple `[niveau: int,
## capacite: StringName]`, l'identifiant renvoyant à un fichier de `data/moves/`.
## Un tableau de couples plutôt qu'une sous-ressource par ligne : 18 espèces ×
## 5 capacités feraient 90 fichiers pour deux champs chacun.
@export var apprentissage: Array = []

## Morphologie utilisée par le générateur procédural de PR-05 : `round`, `tall`,
## `wide`, `spiky`, `blocky` ou `wisp`. Reprise telle quelle du prototype.
@export var forme: StringName = &"round"

@export_multiline var carnet: String = ""


## Identifiant d'index : le nom de fichier sans extension, exactement la
## convention de `Database`. C'est ce qui part en sauvegarde, et non `nom`, qui
## est un libellé affichable et peut être retraduit.
func identifiant() -> StringName:
	return StringName(resource_path.get_file().get_basename())


func stat_base(stat: Stats.Type) -> int:
	if int(stat) >= stats_base.size():
		push_error("SpeciesData : %s sans statistique %s" % [nom, Stats.nom(stat)])
		return 1
	return stats_base[int(stat)]


## Vrai si l'espèce bénéficie du bonus de substrat pour une capacité donnée.
func partage_le_substrat(substrat: Substrat.Type) -> bool:
	if substrat == Substrat.Type.AUCUN:
		return false
	return substrat == substrat_primaire or substrat == substrat_secondaire


## Capacités apprises exactement en atteignant `niveau`.
func capacites_du_niveau(niveau: int) -> Array[StringName]:
	var apprises: Array[StringName] = []
	for entree: Array in apprentissage:
		if int(entree[0]) == niveau:
			apprises.append(StringName(entree[1]))
	return apprises


## Les quatre dernières capacités connues à `niveau` : c'est l'équipement de
## départ d'une créature sauvage ou d'une instance de dresseur.
func capacites_a_la_rencontre(niveau: int) -> Array[StringName]:
	var connues: Array[StringName] = []
	for entree: Array in apprentissage:
		if int(entree[0]) <= niveau:
			var capacite := StringName(entree[1])
			if not connues.has(capacite):
				connues.append(capacite)

	if connues.size() > MoveData.EMPLACEMENTS:
		connues = connues.slice(connues.size() - MoveData.EMPLACEMENTS)
	return connues


## Première évolution dont la condition est remplie, ou `null`. L'ordre du tableau
## fait donc la priorité entre deux branches simultanément ouvertes.
func evolution_disponible(niveau: int, bonheur: int, objet_utilise: StringName) -> EvolutionData:
	for evolution in evolutions:
		if evolution.est_remplie(niveau, bonheur, objet_utilise):
			return evolution
	return null
