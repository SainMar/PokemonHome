class_name MoveData
extends Resource
## Une capacité. Donnée pure : aucune animation, aucun texte de combat, aucune
## connaissance de qui la lance.
##
## `cout_ancrage` est la particularité du jeu — c'est le prix, en ancrage, que
## l'instance paye pour obéir. Voir `GAME_DESIGN.md` § ancrage : plus une capacité
## est puissante, moins la consigne passe la fois d'après.

enum Categorie {
	PHYSIQUE,
	SPECIALE,
	STATUT,
}

## Nombre de capacités qu'une créature porte simultanément. La constante vit ici
## et non sur `Instance` : `SpeciesData` en a besoin pour tronquer une table
## d'apprentissage, et la faire dépendre d'`Instance` créerait un cycle entre les
## deux classes.
const EMPLACEMENTS := 4

@export var nom: StringName = &""
@export var substrat: Substrat.Type = Substrat.Type.AUCUN
@export var categorie: Categorie = Categorie.PHYSIQUE

## Zéro pour une capacité de statut, qui n'inflige rien.
@export_range(0, 250) var puissance: int = 0

## En pourcentage. 100 = ne rate jamais.
@export_range(1, 100) var precision: int = 100

## Nombre d'utilisations avant épuisement.
@export_range(1, 64) var pp: int = 15

## Ce que lancer la capacité coûte à l'ancrage de l'instance.
@export_range(0, 100) var cout_ancrage: int = 0

## Au-dessus de zéro, la capacité passe avant les autres quelle que soit la
## vitesse. En dessous, elle passe après.
@export_range(-7, 7) var priorite: int = 0

## Statistique que la capacité modifie sur son lanceur, et de combien de paliers.
## `paliers_effet` à zéro signifie qu'il n'y a pas d'effet — AFFUTAGE vaut +1 ATK,
## BLINDAGE +1 DEF.
@export var stat_affectee: Stats.Type = Stats.Type.ATK
@export_range(-3, 3) var paliers_effet: int = 0

## Probabilité que l'effet se déclenche, en pourcentage. 100 pour une capacité de
## statut, plus bas pour un effet secondaire greffé sur une attaque.
@export_range(0, 100) var chance_effet: int = 100

@export_multiline var description: String = ""


## Vrai si la capacité inflige des dégâts. Une capacité de statut à puissance nulle
## n'entre jamais dans la formule de dégâts.
func inflige_des_degats() -> bool:
	return categorie != Categorie.STATUT and puissance > 0


## La paire de statistiques que la capacité oppose. Une capacité physique confronte
## ATK à DEF, une spéciale ATK_SPE à DEF_SPE — c'est tout ce que la distinction
## entre les deux catégories veut dire.
func stats_opposees() -> Array:
	if categorie == Categorie.SPECIALE:
		return [Stats.Type.ATK_SPE, Stats.Type.DEF_SPE]
	return [Stats.Type.ATK, Stats.Type.DEF]
