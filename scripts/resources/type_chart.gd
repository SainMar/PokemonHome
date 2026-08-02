class_name TypeChart
extends Resource
## Table des efficacités entre substrats.
##
## Stockée en donnée et non en code — `data/type_chart.tres` — pour qu'un
## rééquilibrage ne demande pas de toucher au moteur de combat. Le pentagone
## cyclique de `GAME_DESIGN.md` reste vérifié par les tests : si quelqu'un
## déséquilibre la table, le banc le dit.
##
## Rangée = substrat de l'attaque, colonne = substrat du défenseur. Une attaque
## sans substrat (`Substrat.Type.AUCUN`) est toujours neutre et ne consulte pas
## la table.

## 25 valeurs à plat, lues par `ligne * Substrat.NOMBRE + colonne`. Un tableau
## plat plutôt qu'imbriqué : c'est ce que `.tres` sérialise le plus lisiblement.
@export var multiplicateurs: PackedFloat32Array = PackedFloat32Array()


## Efficacité de `attaquant` contre `defenseur`. Renvoie 1.0 — neutre — pour tout
## ce qui sort de la table, plutôt que d'annuler des dégâts sur une donnée douteuse.
func multiplicateur(attaquant: Substrat.Type, defenseur: Substrat.Type) -> float:
	if attaquant == Substrat.Type.AUCUN or defenseur == Substrat.Type.AUCUN:
		return 1.0

	var index := int(attaquant) * Substrat.NOMBRE + int(defenseur)
	if index < 0 or index >= multiplicateurs.size():
		push_error("TypeChart : table incomplète, %d valeurs pour %d attendues" % [
			multiplicateurs.size(), Substrat.NOMBRE * Substrat.NOMBRE,
		])
		return 1.0

	return multiplicateurs[index]
