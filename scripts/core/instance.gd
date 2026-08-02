class_name Instance
extends RefCounted
## Une créature vivante : l'espèce plus tout ce qui la distingue des autres
## individus de la même espèce.
##
## `RefCounted` et non `Resource` : une instance est un état de partie, pas un
## fichier. Elle se sérialise vers un dictionnaire que `GameState` transporte, et
## ne pose jamais le pied sur le disque par elle-même.
##
## Elle ne connaît ni combat, ni interface. Elle sait ce qu'elle vaut et ce qu'elle
## a encaissé, rien de plus.

## Nombre de capacités portées simultanément. En apprendre une cinquième force à
## en oublier une : c'est un choix, pas une limite technique.
const CAPACITES_MAX := MoveData.EMPLACEMENTS

## Bornes de l'ancrage, de `GAME_DESIGN.md`. 100 = l'instance entend la consigne.
const ANCRAGE_MAX := 100
const BONHEUR_MAX := 255

var espece: SpeciesData
var surnom: StringName = &""

var niveau := 1
var xp := 0

## Six valeurs chacun, dans l'ordre de `Stats.Type`.
var ivs := PackedInt32Array()
var evs := PackedInt32Array([0, 0, 0, 0, 0, 0])

var nature: NatureData
var bonheur := 70
var ancrage := ANCRAGE_MAX
var pv_courants := 1

## Capacités portées : chaque entrée est `{"id": StringName, "pp": int}`.
var capacites: Array[Dictionary] = []


## Fabrique une créature complète et cohérente : IV et nature tirés, statistiques
## calculées, PV pleins, capacités du niveau. C'est le seul chemin normal vers une
## instance — construire à la main laisserait des champs incohérents entre eux.
static func creer(depuis: SpeciesData, a_niveau: int, hasard: RandomNumberGenerator) -> Instance:
	if depuis == null:
		push_error("Instance : création demandée sans espèce")
		return null

	var creature := Instance.new()
	creature.espece = depuis
	creature.niveau = clampi(a_niveau, 1, ExpCurve.NIVEAU_MAX)
	creature.xp = ExpCurve.total_au_niveau(depuis.courbe, creature.niveau)
	creature.ivs = Stats.tirer_ivs(hasard)
	creature.nature = NatureData.aleatoire(hasard)
	creature.bonheur = depuis.bonheur_depart

	for identifiant in depuis.capacites_a_la_rencontre(creature.niveau):
		creature.apprendre(identifiant)

	creature.pv_courants = creature.pv_max()
	return creature


func nom_affiche() -> String:
	if surnom != &"":
		return String(surnom)
	return String(espece.nom)


func stat(quelle: Stats.Type) -> int:
	var multiplicateur := 1.0
	if nature != null:
		multiplicateur = nature.multiplicateur(quelle)

	return Stats.calculer(
		quelle,
		espece.stat_base(quelle),
		ivs[int(quelle)] if int(quelle) < ivs.size() else 0,
		evs[int(quelle)] if int(quelle) < evs.size() else 0,
		niveau,
		multiplicateur,
	)


func pv_max() -> int:
	return stat(Stats.Type.PV)


func est_hors_combat() -> bool:
	return pv_courants <= 0


## Encaisse des dégâts et renvoie ce qui a réellement été retiré — jamais plus que
## ce qui restait.
func subir(degats: int) -> int:
	var retire := clampi(degats, 0, pv_courants)
	pv_courants -= retire
	return retire


func soigner(points: int) -> int:
	var rendu := clampi(points, 0, pv_max() - pv_courants)
	pv_courants += rendu
	return rendu


## Remet à neuf : PV, PP et ancrage. C'est ce que fait une tuile Ancre.
func restaurer() -> void:
	pv_courants = pv_max()
	ancrage = ANCRAGE_MAX
	for capacite in capacites:
		capacite["pp"] = _pp_max(capacite["id"])


## Fait varier l'ancrage dans ses bornes et renvoie la valeur obtenue. Le coût des
## capacités est négatif, le réancrage positif.
func ajuster_ancrage(variation: int) -> int:
	ancrage = clampi(ancrage + variation, 0, ANCRAGE_MAX)
	return ancrage


func ajuster_bonheur(variation: int) -> int:
	bonheur = clampi(bonheur + variation, 0, BONHEUR_MAX)
	return bonheur


## Ajoute une capacité si la place le permet. Renvoie faux quand les quatre
## emplacements sont pris — c'est à l'appelant de demander laquelle oublier.
func apprendre(identifiant: StringName) -> bool:
	if connait(identifiant):
		return false
	if capacites.size() >= CAPACITES_MAX:
		return false
	capacites.append({"id": identifiant, "pp": _pp_max(identifiant)})
	return true


## Remplace la capacité de l'emplacement donné. C'est le chemin d'un apprentissage
## qui déborde des quatre emplacements.
func remplacer_capacite(emplacement: int, identifiant: StringName) -> bool:
	if emplacement < 0 or emplacement >= capacites.size():
		return false
	capacites[emplacement] = {"id": identifiant, "pp": _pp_max(identifiant)}
	return true


func connait(identifiant: StringName) -> bool:
	for capacite in capacites:
		if capacite["id"] == identifiant:
			return true
	return false


## Consomme un PP. Faux si l'emplacement est vide ou épuisé — le moteur de combat
## doit alors proposer autre chose.
func consommer_pp(emplacement: int) -> bool:
	if emplacement < 0 or emplacement >= capacites.size():
		return false
	if int(capacites[emplacement]["pp"]) <= 0:
		return false
	capacites[emplacement]["pp"] = int(capacites[emplacement]["pp"]) - 1
	return true


## Ajoute des points d'effort dans les bornes du modèle, et renvoie ce qui a
## réellement été retenu.
func gagner_des_evs(gains: PackedInt32Array) -> PackedInt32Array:
	var cumul := PackedInt32Array()
	for index in Stats.NOMBRE:
		var gain := gains[index] if index < gains.size() else 0
		cumul.append(evs[index] + gain)
	evs = Stats.borner_evs(cumul)
	return evs


## Ajoute de l'expérience et renvoie le nombre de niveaux franchis. Les capacités
## nouvellement disponibles ne sont pas apprises ici : c'est une décision de jeu,
## qui revient à PR-09.
func gagner_de_lxp(gain: int) -> int:
	if gain <= 0 or niveau >= ExpCurve.NIVEAU_MAX:
		return 0
	xp += gain
	var avant := niveau
	niveau = ExpCurve.niveau_pour_total(espece.courbe, xp)
	return niveau - avant


func vers_dictionnaire() -> Dictionary:
	return {
		"espece": String(espece.identifiant()),
		"surnom": String(surnom),
		"niveau": niveau,
		"xp": xp,
		"ivs": Array(ivs),
		"evs": Array(evs),
		"nature": String(nature.nom) if nature != null else "",
		"bonheur": bonheur,
		"ancrage": ancrage,
		"pv_courants": pv_courants,
		"capacites": capacites.duplicate(true),
	}


## Reconstruit une instance depuis sa projection. Renvoie `null` — sans rien
## deviner — si l'espèce référencée n'existe plus : une sauvegarde qui pointe vers
## une créature supprimée doit se voir, pas se réparer en silence.
static func depuis_dictionnaire(donnees: Dictionary) -> Instance:
	var espece_lue := Database.espece(StringName(donnees.get("espece", ""))) as SpeciesData
	if espece_lue == null:
		return null

	var creature := Instance.new()
	creature.espece = espece_lue
	creature.surnom = StringName(donnees.get("surnom", ""))
	creature.niveau = clampi(int(donnees.get("niveau", 1)), 1, ExpCurve.NIVEAU_MAX)
	creature.xp = int(donnees.get("xp", 0))
	creature.ivs = PackedInt32Array(donnees.get("ivs", []))
	creature.evs = Stats.borner_evs(PackedInt32Array(donnees.get("evs", [])))
	creature.nature = NatureData.par_nom(StringName(donnees.get("nature", "")))
	creature.bonheur = clampi(int(donnees.get("bonheur", 70)), 0, BONHEUR_MAX)
	creature.ancrage = clampi(int(donnees.get("ancrage", ANCRAGE_MAX)), 0, ANCRAGE_MAX)

	for brute: Dictionary in donnees.get("capacites", []):
		creature.capacites.append({
			"id": StringName(brute.get("id", "")),
			"pp": int(brute.get("pp", 0)),
		})

	# Après les capacités et les EV : les PV maximum en dépendent.
	creature.pv_courants = clampi(int(donnees.get("pv_courants", 1)), 0, creature.pv_max())
	return creature


func _pp_max(identifiant: StringName) -> int:
	var capacite := Database.capacite(identifiant) as MoveData
	if capacite == null:
		return 0
	return capacite.pp
