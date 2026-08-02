class_name Substrat
extends RefCounted
## Les cinq substrats, leurs noms affichables et leurs couleurs.
##
## Le pentagone cyclique de `GAME_DESIGN.md` — SIGNAL → CALCUL → CORPUS → CHAIR →
## VIDE → SIGNAL — n'est pas codé ici : il vit dans `data/type_chart.tres`, pour
## qu'Arthur puisse le retoucher sans passer par le code. Ce fichier ne fournit
## que le vocabulaire commun.
##
## `AUCUN` existe pour les capacités neutres (IMPULSION, DECHARGE, AFFUTAGE,
## BLINDAGE), qui ne bénéficient d'aucun bonus de substrat et ne subissent aucune
## faiblesse.

enum Type {
	AUCUN = -1,
	SIGNAL,
	CALCUL,
	CORPUS,
	CHAIR,
	VIDE,
}

## Nombre de substrats réels, `AUCUN` exclu. C'est le côté de la table des types.
const NOMBRE := 5

const NOMS := {
	Type.AUCUN: "NEUTRE",
	Type.SIGNAL: "SIGNAL",
	Type.CALCUL: "CALCUL",
	Type.CORPUS: "CORPUS",
	Type.CHAIR: "CHAIR",
	Type.VIDE: "VIDE",
}

## Couleurs de `GAME_DESIGN.md`. Le neutre reprend le gris de fond du prototype.
const COULEURS := {
	Type.AUCUN: Color("#606878"),
	Type.SIGNAL: Color("#48A8D8"),
	Type.CALCUL: Color("#8868C8"),
	Type.CORPUS: Color("#D0A040"),
	Type.CHAIR: Color("#D06858"),
	Type.VIDE: Color("#A8B0C0"),
}


static func nom(substrat: Type) -> String:
	return NOMS.get(substrat, NOMS[Type.AUCUN])


static func couleur(substrat: Type) -> Color:
	return COULEURS.get(substrat, COULEURS[Type.AUCUN])
