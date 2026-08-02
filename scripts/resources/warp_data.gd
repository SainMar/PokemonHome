class_name WarpData
extends Resource
## Un passage d'une zone vers une autre.
##
## Le passage peut être conditionné à un flag de quête. Dans ce cas il ne
## disparaît pas : il refuse, avec un message. Un passage invisible laisserait le
## joueur croire qu'il n'y a rien là — or il faut qu'il sache qu'il y a une porte
## avant de chercher la clé.

## Case qui déclenche le passage, en coordonnées de grille.
@export var depuis: Vector2i = Vector2i.ZERO

## Identifiant de la carte d'arrivée, tel qu'il apparaît dans `data/maps/`.
@export var vers: StringName = &""

## Case d'arrivée dans la carte de destination.
@export var arrivee: Vector2i = Vector2i.ZERO

## Flag que `GameState` doit porter pour que le passage s'ouvre. Vide = libre.
@export var flag_requis: StringName = &""

@export_multiline var message_refus: String = ""


## Vrai si le passage exige un flag. La ressource ne va pas le chercher
## elle-même : une donnée pure n'a pas à connaître `GameState`. C'est la scène
## d'overworld qui interroge l'état de la partie.
func est_conditionne() -> bool:
	return flag_requis != &""
