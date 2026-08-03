class_name BattleEngine
extends RefCounted
## Le combat au tour par tour, sans une ligne d'affichage.
##
## Le moteur ne connaît ni nœud, ni scène, ni texture. Il reçoit deux équipes, il
## rend des signaux. C'est ce qui permet de simuler mille combats dans le banc de
## tests sans monter d'interface, et de changer entièrement l'habillage sans
## toucher à une règle.
##
## **Aucun `await` ici.** Un tour se calcule d'un seul bloc et part en signaux ;
## c'est l'interface qui les met en file et les déroule au rythme des appuis du
## joueur. Un moteur qui attendrait ses propres animations serait intestable.
##
## Les formules viennent de `Damage` et de `Stats`, jamais recalculées ici : le
## moteur se contente de leur présenter les bonnes valeurs.

## Machine à états. Le joueur n'a la main qu'en `CHOIX_JOUEUR` et `CHANGEMENT` ;
## `RESOLUTION` et `VERIF_KO` sont traversés à l'intérieur d'un même appel et ne
## sont jamais observables de l'extérieur — ils existent pour que la lecture du
## code suive la lecture de la spec.
enum Etat {
	DEBUT,
	CHOIX_JOUEUR,
	RESOLUTION,
	VERIF_KO,
	CHANGEMENT,
	FIN,
}

enum Resultat {
	VICTOIRE,
	DEFAITE,
	FUITE,
}

enum Camp {
	JOUEUR,
	ADVERSE,
}

## Ligne de récit à afficher. Le moteur ne dit jamais *comment* l'afficher.
signal message(texte: String)

## `efficacite` est le multiplicateur de substrat déjà appliqué : l'interface s'en
## sert pour teinter le coup, pas pour le recalculer.
signal degats_infliges(cible: Instance, montant: int, efficacite: float)

signal ko(instance: Instance)

## Fin d'un tour complet, les deux camps ayant agi. Sert de repère de rythme à
## l'interface ; il ne part pas quand le combat se termine dans le tour.
signal tour_termine()

signal combat_fini(resultat: Resultat)

## Capacité de repli quand plus aucun PP ne reste. Elle ne consomme rien : c'est
## le plancher qui empêche un combat de se figer.
const CAPACITE_DE_REPLI := &"impulsion"

## Chance que l'IA saisisse une capacité super-efficace quand elle en a une.
## En dessous de 1.0 volontairement : une IA parfaite n'est pas une IA lisible,
## et le joueur doit pouvoir prendre un risque calculé.
const IA_CHOIX_OPTIMAL := 0.6

## Seuils de lecture du multiplicateur de substrat.
const EFFICACITE_FORTE := 1.5
const EFFICACITE_FAIBLE := 0.75

## Chance de fuir quand l'adversaire est au moins aussi rapide.
const CHANCE_DE_FUITE := 0.6

var _equipe: Array[Instance] = []
var _adverse: Array[Instance] = []
var _index_joueur := 0
var _index_adverse := 0

var _est_dresseur := false
var _nom_dresseur := ""

var _etat: Etat = Etat.DEBUT
var _resultat: Resultat = Resultat.VICTOIRE

## Paliers de combat par camp : `Stats.Type` -> entier borné à [−3, +3]. Un camp
## qui change d'instance repart de zéro, sinon empiler les AFFUTAGE puis changer
## transformerait chaque changement en gain net.
var _paliers := {Camp.JOUEUR: {}, Camp.ADVERSE: {}}

var _hasard := RandomNumberGenerator.new()


## Combat contre une instance sauvage : un seul adversaire, fuite autorisée.
static func sauvage(equipe: Array[Instance], creature: Instance, graine := 0) -> BattleEngine:
	var adverse: Array[Instance] = [creature]
	return BattleEngine.new(equipe, adverse, false, "", graine)


## Combat de dresseur : une à trois instances, envoi automatique de la suivante,
## fuite interdite.
static func dresseur(equipe: Array[Instance], equipe_adverse: Array[Instance], nom: String, graine := 0) -> BattleEngine:
	return BattleEngine.new(equipe, equipe_adverse, true, nom, graine)


func _init(
	equipe: Array[Instance],
	equipe_adverse: Array[Instance],
	contre_un_dresseur: bool,
	nom: String,
	graine := 0,
) -> void:
	_equipe = equipe
	_adverse = equipe_adverse
	_est_dresseur = contre_un_dresseur
	_nom_dresseur = nom

	# Graine explicite pour les tests, tirage au sort en partie : deux combats
	# identiques ne doivent pas se dérouler à l'identique.
	if graine == 0:
		_hasard.randomize()
	else:
		_hasard.seed = graine

	_index_joueur = _premier_debout(_equipe)
	_index_adverse = _premier_debout(_adverse)


func etat() -> Etat:
	return _etat


func resultat() -> Resultat:
	return _resultat


func actif_joueur() -> Instance:
	return _equipe[_index_joueur] if _index_joueur >= 0 else null


func actif_adverse() -> Instance:
	return _adverse[_index_adverse] if _index_adverse >= 0 else null


func contre_un_dresseur() -> bool:
	return _est_dresseur


## Palier courant d'une statistique pour un camp. L'interface s'en sert pour
## afficher les flèches ; les tests s'en servent pour vérifier les bornes.
func palier(camp: Camp, quelle: Stats.Type) -> int:
	return int(_paliers[camp].get(quelle, 0))


## Ouvre le combat : annonce les deux camps et rend la main au joueur. Séparé de
## la construction pour que l'interface soit branchée sur les signaux avant que
## la première ligne ne parte.
func demarrer() -> void:
	if _etat != Etat.DEBUT:
		return

	if actif_joueur() == null or actif_adverse() == null:
		push_error("BattleEngine : combat démarré sans instance valide des deux côtés")
		_terminer(Resultat.DEFAITE if actif_joueur() == null else Resultat.VICTOIRE)
		return

	if _est_dresseur:
		message.emit("%s envoie %s !" % [_nom_dresseur, actif_adverse().nom_affiche()])
	else:
		message.emit("Une instance sauvage se manifeste : %s !" % actif_adverse().nom_affiche())

	message.emit("En avant, %s !" % actif_joueur().nom_affiche())
	_etat = Etat.CHOIX_JOUEUR


## Vrai quand l'emplacement peut être lancé. Un emplacement épuisé reste visible
## mais se refuse : le joueur doit voir ce qu'il a perdu, pas le voir disparaître.
func capacite_utilisable(emplacement: int) -> bool:
	var creature := actif_joueur()
	if creature == null or emplacement < 0 or emplacement >= creature.capacites.size():
		return false
	return int(creature.capacites[emplacement]["pp"]) > 0


## Vrai quand toutes les capacités de l'instance active sont épuisées : le tour
## suivant partira sur IMPULSION quel que soit l'emplacement choisi.
func doit_se_replier() -> bool:
	var creature := actif_joueur()
	if creature == null:
		return false
	for emplacement in creature.capacites.size():
		if capacite_utilisable(emplacement):
			return false
	return true


## Joue un tour complet : la capacité choisie, celle de l'IA, dans l'ordre des
## vitesses. Renvoie faux si l'action est impossible — l'interface n'a alors rien
## à dérouler et laisse le joueur rechoisir.
func jouer_capacite(emplacement: int) -> bool:
	if _etat != Etat.CHOIX_JOUEUR:
		return false

	var repli := doit_se_replier()
	if not repli and not capacite_utilisable(emplacement):
		return false

	# Emplacement −1 : le coup part du repli et ne consomme aucun PP.
	var emplacement_joue := -1 if repli else emplacement
	var capacite_joueur := Database.capacite(CAPACITE_DE_REPLI) if repli \
		else Database.capacite(actif_joueur().capacites[emplacement]["id"])

	_etat = Etat.RESOLUTION
	var emplacement_adverse := _choix_de_lia()
	var capacite_adverse := _capacite_adverse(emplacement_adverse)

	for camp in _ordre_du_tour(capacite_joueur, capacite_adverse):
		if _un_camp_est_tombe():
			break
		if camp == Camp.JOUEUR:
			_lancer(Camp.JOUEUR, capacite_joueur, emplacement_joue)
		else:
			_lancer(Camp.ADVERSE, capacite_adverse, emplacement_adverse)

	_conclure_le_tour()
	return true


## Change d'instance active. Consomme le tour en combat normal — l'adversaire
## frappe quand même — mais pas après un KO, où le joueur n'a pas eu de tour à
## dépenser.
func changer_pour(index: int) -> bool:
	if _etat != Etat.CHOIX_JOUEUR and _etat != Etat.CHANGEMENT:
		return false
	if index < 0 or index >= _equipe.size() or index == _index_joueur:
		return false
	if _equipe[index].est_hors_combat():
		return false

	var force := _etat == Etat.CHANGEMENT
	_installer(Camp.JOUEUR, index)
	message.emit("En avant, %s !" % actif_joueur().nom_affiche())

	if force:
		_etat = Etat.CHOIX_JOUEUR
		return true

	_etat = Etat.RESOLUTION
	var emplacement_adverse := _choix_de_lia()
	_lancer(Camp.ADVERSE, _capacite_adverse(emplacement_adverse), emplacement_adverse)
	_conclure_le_tour()
	return true


## Tente la fuite. Impossible face à un dresseur, et jamais garantie face à plus
## rapide que soi : le tour est alors perdu, ce qui donne son poids à la décision.
func fuir() -> bool:
	if _etat != Etat.CHOIX_JOUEUR:
		return false

	# Le refus est une réponse comme une autre : il y a une ligne à afficher, et
	# le tour n'est pas consommé pour autant.
	if _est_dresseur:
		message.emit("Impossible de fuir un adversaire qui t'attendait.")
		return true

	if _vitesse(Camp.JOUEUR) >= _vitesse(Camp.ADVERSE) or _hasard.randf() < CHANCE_DE_FUITE:
		message.emit("Tu recules hors de portée.")
		_terminer(Resultat.FUITE)
		return true

	message.emit("La distance ne se creuse pas !")
	_etat = Etat.RESOLUTION
	var emplacement_adverse := _choix_de_lia()
	_lancer(Camp.ADVERSE, _capacite_adverse(emplacement_adverse), emplacement_adverse)
	_conclure_le_tour()
	return true


## Instances de l'équipe encore capables de se battre, hors instance active.
## L'interface en fait sa liste de changement.
func remplacants_disponibles() -> Array[int]:
	var disponibles: Array[int] = []
	for index in _equipe.size():
		if index != _index_joueur and not _equipe[index].est_hors_combat():
			disponibles.append(index)
	return disponibles


# --- Résolution d'un tour ----------------------------------------------------


## Ordre de passage : la priorité de la capacité d'abord, la vitesse effective
## ensuite, le hasard pour départager. Comparer les vitesses *effectives* et non
## brutes est ce qui donnera son sens à un futur palier de vitesse.
func _ordre_du_tour(capacite_joueur: MoveData, capacite_adverse: MoveData) -> Array[Camp]:
	var priorite_joueur := capacite_joueur.priorite if capacite_joueur != null else 0
	var priorite_adverse := capacite_adverse.priorite if capacite_adverse != null else 0

	if priorite_joueur != priorite_adverse:
		return [Camp.JOUEUR, Camp.ADVERSE] if priorite_joueur > priorite_adverse else [Camp.ADVERSE, Camp.JOUEUR]

	var vitesse_joueur := _vitesse(Camp.JOUEUR)
	var vitesse_adverse := _vitesse(Camp.ADVERSE)
	if vitesse_joueur != vitesse_adverse:
		return [Camp.JOUEUR, Camp.ADVERSE] if vitesse_joueur > vitesse_adverse else [Camp.ADVERSE, Camp.JOUEUR]

	return [Camp.JOUEUR, Camp.ADVERSE] if _hasard.randi() % 2 == 0 else [Camp.ADVERSE, Camp.JOUEUR]


## Exécute une capacité de bout en bout : PP, annonce, précision, effet.
func _lancer(camp: Camp, capacite: MoveData, emplacement: int) -> void:
	var lanceur := _actif(camp)
	var cible := _actif(_adversaire_de(camp))
	if capacite == null or lanceur == null or cible == null:
		return

	# Le repli ne consomme rien : c'est ce qui l'empêche de bloquer à son tour.
	if emplacement >= 0:
		lanceur.consommer_pp(emplacement)
	else:
		message.emit("%s n'a plus rien sous la main." % lanceur.nom_affiche())

	message.emit("%s utilise %s !" % [lanceur.nom_affiche(), capacite.nom])

	if _hasard.randi_range(1, 100) > capacite.precision:
		message.emit("%s manque sa cible." % lanceur.nom_affiche())
		return

	if capacite.inflige_des_degats():
		_frapper(camp, capacite)
	else:
		_appliquer_les_paliers(camp, capacite)


func _frapper(camp: Camp, capacite: MoveData) -> void:
	var lanceur := _actif(camp)
	var camp_cible := _adversaire_de(camp)
	var cible := _actif(camp_cible)

	var opposees := capacite.stats_opposees()
	var stat_attaque: Stats.Type = opposees[0]
	var stat_defense: Stats.Type = opposees[1]

	var efficacite := _efficacite(capacite.substrat, cible)
	var degats := Damage.calculer(
		lanceur.niveau,
		capacite.puissance,
		_stat_de_combat(camp, stat_attaque),
		_stat_de_combat(camp_cible, stat_defense),
		efficacite,
		lanceur.espece.partage_le_substrat(capacite.substrat),
		Damage.tirer_alea(_hasard),
	)

	var retire := cible.subir(degats)
	degats_infliges.emit(cible, retire, efficacite)

	if efficacite >= EFFICACITE_FORTE:
		message.emit("Le substrat encaisse mal !")
	elif efficacite <= EFFICACITE_FAIBLE and efficacite > 0.0:
		message.emit("Le substrat absorbe presque tout...")
	elif is_zero_approx(efficacite):
		message.emit("Le substrat n'est même pas effleuré.")

	if cible.est_hors_combat():
		message.emit("%s décroche !" % cible.nom_affiche())
		ko.emit(cible)


## Applique l'effet de palier d'une capacité de statut, sur son propre lanceur.
func _appliquer_les_paliers(camp: Camp, capacite: MoveData) -> void:
	var lanceur := _actif(camp)
	if capacite.paliers_effet == 0:
		message.emit("Rien ne change.")
		return

	if _hasard.randi_range(1, 100) > capacite.chance_effet:
		message.emit("L'effet ne prend pas.")
		return

	var avant := palier(camp, capacite.stat_affectee)
	var apres := clampi(avant + capacite.paliers_effet, Stats.PALIER_MIN, Stats.PALIER_MAX)
	_paliers[camp][capacite.stat_affectee] = apres

	if apres == avant:
		message.emit("%s de %s ne bouge plus." % [
			Stats.nom(capacite.stat_affectee), lanceur.nom_affiche(),
		])
		return

	message.emit("%s de %s %s !" % [
		Stats.nom(capacite.stat_affectee),
		lanceur.nom_affiche(),
		"en hausse" if apres > avant else "en baisse",
	])


## Après que les deux camps ont agi : qui est tombé, et ce que ça change.
func _conclure_le_tour() -> void:
	_etat = Etat.VERIF_KO

	if actif_adverse().est_hors_combat():
		_apres_ko_adverse()
		return

	if actif_joueur().est_hors_combat():
		_apres_ko_joueur()
		return

	_etat = Etat.CHOIX_JOUEUR
	tour_termine.emit()


func _apres_ko_adverse() -> void:
	var suivant := _premier_debout(_adverse)
	if suivant < 0:
		if _est_dresseur:
			message.emit("%s n'a plus d'instance." % _nom_dresseur)
		_terminer(Resultat.VICTOIRE)
		return

	_installer(Camp.ADVERSE, suivant)
	message.emit("%s envoie %s !" % [_nom_dresseur, actif_adverse().nom_affiche()])
	_etat = Etat.CHOIX_JOUEUR
	tour_termine.emit()


func _apres_ko_joueur() -> void:
	if remplacants_disponibles().is_empty():
		message.emit("Tes instances ont décroché.")
		_terminer(Resultat.DEFAITE)
		return

	message.emit("Qui prend le relais ?")
	_etat = Etat.CHANGEMENT


func _terminer(issue: Resultat) -> void:
	_resultat = issue
	_etat = Etat.FIN
	combat_fini.emit(issue)


# --- Intelligence adverse ----------------------------------------------------


## Emplacement que l'IA décide de lancer, ou −1 pour le repli quand elle n'a plus
## un seul PP. 60 % de chance de saisir une capacité super-efficace quand elle en
## a une d'utilisable, sinon tirage uniforme parmi celles à PP restants.
func _choix_de_lia() -> int:
	var adverse := actif_adverse()
	var cible := actif_joueur()
	if adverse == null or cible == null:
		return -1

	var utilisables: Array[int] = []
	for emplacement in adverse.capacites.size():
		if int(adverse.capacites[emplacement]["pp"]) > 0:
			utilisables.append(emplacement)

	if utilisables.is_empty():
		return -1

	var tranchantes: Array[int] = []
	for emplacement in utilisables:
		var capacite := Database.capacite(adverse.capacites[emplacement]["id"])
		if capacite == null or not capacite.inflige_des_degats():
			continue
		if _efficacite(capacite.substrat, cible) > 1.0:
			tranchantes.append(emplacement)

	if not tranchantes.is_empty() and _hasard.randf() < IA_CHOIX_OPTIMAL:
		return tranchantes[_hasard.randi_range(0, tranchantes.size() - 1)]

	return utilisables[_hasard.randi_range(0, utilisables.size() - 1)]


## Capacité portée par un emplacement adverse, ou le repli pour −1.
func _capacite_adverse(emplacement: int) -> MoveData:
	var adverse := actif_adverse()
	if adverse == null or emplacement < 0 or emplacement >= adverse.capacites.size():
		return Database.capacite(CAPACITE_DE_REPLI)
	return Database.capacite(adverse.capacites[emplacement]["id"])


# --- Accès et petits calculs -------------------------------------------------


## Multiplicateur de substrat contre une créature, ses deux substrats compris.
## Le secondaire n'existe pas au chapitre I, mais le laisser au moteur évite de
## découvrir le trou le jour où une espèce à deux substrats arrive.
func _efficacite(substrat: Substrat.Type, cible: Instance) -> float:
	var table := Database.table_types()
	var multiplicateur := table.multiplicateur(substrat, cible.espece.substrat_primaire)
	if cible.espece.substrat_secondaire != Substrat.Type.AUCUN:
		multiplicateur *= table.multiplicateur(substrat, cible.espece.substrat_secondaire)
	return multiplicateur


## Vrai dès qu'une des deux instances au front est tombée : le camp survivant ne
## doit pas frapper un adversaire déjà à terre dans la seconde moitié du tour.
func _un_camp_est_tombe() -> bool:
	return actif_joueur().est_hors_combat() or actif_adverse().est_hors_combat()


func _actif(camp: Camp) -> Instance:
	return actif_joueur() if camp == Camp.JOUEUR else actif_adverse()


func _adversaire_de(camp: Camp) -> Camp:
	return Camp.ADVERSE if camp == Camp.JOUEUR else Camp.JOUEUR


## Statistique après paliers, telle que la formule de dégâts l'attend.
func _stat_de_combat(camp: Camp, quelle: Stats.Type) -> int:
	return Damage.stat_efficace(_actif(camp).stat(quelle), palier(camp, quelle))


func _vitesse(camp: Camp) -> int:
	return _stat_de_combat(camp, Stats.Type.VIT)


## Met une instance au front et remet les paliers du camp à zéro.
func _installer(camp: Camp, index: int) -> void:
	if camp == Camp.JOUEUR:
		_index_joueur = index
	else:
		_index_adverse = index
	_paliers[camp] = {}


func _premier_debout(equipe: Array[Instance]) -> int:
	for index in equipe.size():
		if not equipe[index].est_hors_combat():
			return index
	return -1
