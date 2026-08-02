class_name Stats
extends RefCounted
## Les six statistiques, et le calcul qui transforme base + IV + EV + nature en
## une valeur de combat.
##
## Tout est statique et sans effet de bord : ce fichier ne connaît ni instance,
## ni nœud, ni scène. C'est ce qui le rend testable seul, et c'est la raison pour
## laquelle `tests/` peut affirmer qu'une créature à IV 31 est mesurablement plus
## forte qu'à IV 0 sans monter un combat.

enum Type {
	PV,
	ATK,
	DEF,
	ATK_SPE,
	DEF_SPE,
	VIT,
}

const NOMBRE := 6

const NOMS := {
	Type.PV: "PV",
	Type.ATK: "ATTAQUE",
	Type.DEF: "DEFENSE",
	Type.ATK_SPE: "ATT. SPE",
	Type.DEF_SPE: "DEF. SPE",
	Type.VIT: "VITESSE",
}

## Bornes du modèle. `EV_MAX_TOTAL` est ce qui force un choix : on ne peut pas
## maximiser les six, il faut décider laquelle de l'équipe compte.
const IV_MAX := 31
const EV_MAX_PAR_STAT := 252
const EV_MAX_TOTAL := 510

## Bornes des paliers de combat (AFFUTAGE, BLINDAGE), de `GAME_DESIGN.md`.
const PALIER_MIN := -3
const PALIER_MAX := 3


static func nom(stat: Type) -> String:
	return NOMS.get(stat, "?")


## Valeur d'une statistique à un niveau donné.
##
## Les PV suivent une formule à part — pas de nature, et un socle qui garantit
## qu'une créature de niveau 5 n'a pas trois points de vie.
static func calculer(stat: Type, base: int, iv: int, ev: int, niveau: int, multiplicateur_nature := 1.0) -> int:
	var socle := int(floor(float((2 * base + iv + int(floor(ev / 4.0))) * niveau) / 100.0))

	if stat == Type.PV:
		return socle + niveau + 10

	return int(floor(float(socle + 5) * multiplicateur_nature))


## Multiplicateur d'un palier de combat, de `GAME_DESIGN.md` :
## `1 + 0.5p` en positif, `1 / (1 - 0.5p)` en négatif. Symétrique — trois crans
## d'attaque doublent et demi, trois crans de défense divisent d'autant.
static func multiplicateur_palier(palier: int) -> float:
	var borne := clampi(palier, PALIER_MIN, PALIER_MAX)
	if borne >= 0:
		return 1.0 + 0.5 * float(borne)
	return 1.0 / (1.0 - 0.5 * float(borne))


## Tire un jeu d'IV complet. Passer un générateur explicite plutôt que le hasard
## global : c'est ce qui rend une génération reproductible dans les tests.
static func tirer_ivs(hasard: RandomNumberGenerator) -> PackedInt32Array:
	var ivs := PackedInt32Array()
	for index in NOMBRE:
		ivs.append(hasard.randi_range(0, IV_MAX))
	return ivs


## Ramène un jeu d'EV dans les bornes du modèle : 252 par statistique, 510 au
## total. Le dépassement global est rogné en partant de la fin, pour que l'ordre
## d'entraînement décide de ce qui est conservé.
static func borner_evs(evs: PackedInt32Array) -> PackedInt32Array:
	var bornes := PackedInt32Array()
	for index in NOMBRE:
		var valeur := evs[index] if index < evs.size() else 0
		bornes.append(clampi(valeur, 0, EV_MAX_PAR_STAT))

	var total := 0
	for valeur in bornes:
		total += valeur

	var index_retrait := NOMBRE - 1
	while total > EV_MAX_TOTAL and index_retrait >= 0:
		var retrait := mini(bornes[index_retrait], total - EV_MAX_TOTAL)
		bornes[index_retrait] -= retrait
		total -= retrait
		index_retrait -= 1

	return bornes
