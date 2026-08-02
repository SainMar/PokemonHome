class_name EvolutionData
extends Resource
## Une condition d'évolution. Une espèce peut en porter plusieurs — c'est ce qui
## permet à une même créature d'avoir une branche par niveau et une par pierre.
##
## La condition ne connaît pas l'instance qui l'évalue : on lui passe des nombres.
## Elle reste ainsi vérifiable sans monter de créature.

enum Condition {
	NIVEAU,
	PIERRE,
	BONHEUR,
}

@export var condition: Condition = Condition.NIVEAU

## Identifiant de l'espèce d'arrivée, tel qu'il apparaît dans `data/species/`.
@export var vers: StringName = &""

## Niveau minimum, pour une évolution par niveau.
@export_range(1, 100) var niveau: int = 16

## Objet à utiliser, pour une évolution par pierre.
@export var objet: StringName = &""

## Bonheur minimum, pour une évolution par bonheur. 220 est le seuil usuel :
## atteignable en jouant normalement, pas par accident.
@export_range(0, 255) var bonheur_minimum: int = 220


## Vrai si la condition est remplie. `objet_utilise` vaut la chaîne vide partout
## sauf au moment précis où le joueur emploie une pierre — sans quoi une évolution
## par pierre se déclencherait toute seule.
func est_remplie(niveau_actuel: int, bonheur_actuel: int, objet_utilise: StringName) -> bool:
	match condition:
		Condition.NIVEAU:
			return niveau_actuel >= niveau
		Condition.PIERRE:
			return objet_utilise == objet and objet != &""
		Condition.BONHEUR:
			return bonheur_actuel >= bonheur_minimum

	push_error("EvolutionData : condition inconnue (%d)" % condition)
	return false
