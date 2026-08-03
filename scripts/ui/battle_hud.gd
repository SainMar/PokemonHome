extends Control
## Écran de combat : la moitié visible de `BattleEngine`.
##
## Le partage est net. **Le moteur décide, l'écran déroule.** Un tour entier se
## calcule au moment où le joueur appuie, et arrive ici sous forme d'une rafale
## de signaux ; cet écran les met en file et les rejoue au rythme des appuis.
##
## Conséquence pratique : les points de vie affichés ne sont pas ceux de
## l'instance. L'instance a déjà encaissé tout le tour quand la première ligne
## s'affiche. On garde donc une valeur d'affichage par créature, qu'on descend
## quand la file atteint le coup correspondant — sans quoi la barre tomberait
## avant que le joueur ait lu qui a frappé.
##
## Les sprites passent par `AssetRegistry` : déposer un vrai visuel de créature
## dans `assets/creatures/` suffit à le voir ici.

const SCENE_OVERWORLD := "res://scenes/overworld/world.tscn"

## Genres d'événements mis en file. Seul `MESSAGE` attend un appui ; les autres
## s'appliquent au passage, parce qu'ils accompagnent toujours une ligne de récit.
enum Evenement {
	MESSAGE,
	DEGATS,
	KO,
	FIN,
}

@onready var _sprite_adverse: TextureRect = $Adverse/Sprite
@onready var _nom_adverse: Label = $Adverse/Nom
@onready var _barre_adverse: ProgressBar = $Adverse/Barre
@onready var _points_adverse: Label = $Adverse/Points

@onready var _sprite_allie: TextureRect = $Allie/Sprite
@onready var _nom_allie: Label = $Allie/Nom
@onready var _barre_allie: ProgressBar = $Allie/Barre
@onready var _points_allie: Label = $Allie/Points

@onready var _avancer: Button = $Boite/Avancer
@onready var _message: Label = $Boite/Message
@onready var _menu_principal: VBoxContainer = $Boite/MenuPrincipal
@onready var _menu_capacites: VBoxContainer = $Boite/MenuCapacites
@onready var _grille_capacites: GridContainer = $Boite/MenuCapacites/Capacites
@onready var _menu_changement: VBoxContainer = $Boite/MenuChangement
@onready var _liste_equipe: VBoxContainer = $Boite/MenuChangement/Equipe

var _moteur: BattleEngine
var _equipe: Array[Instance] = []
var _file: Array[Dictionary] = []

## Points de vie tels qu'ils sont montrés, par instance. Voir l'en-tête : ils
## retardent volontairement sur les points de vie réels.
var _pv_affiches := {}


func _ready() -> void:
	_avancer.pressed.connect(_derouler)
	$Boite/MenuPrincipal/Attaquer.pressed.connect(_ouvrir_les_capacites)
	$Boite/MenuPrincipal/Changer.pressed.connect(_ouvrir_le_changement.bind(false))
	$Boite/MenuPrincipal/Fuir.pressed.connect(_fuir)
	$Boite/MenuCapacites/Retour.pressed.connect(_ouvrir_le_menu_principal)
	$Boite/MenuChangement/Retour.pressed.connect(_ouvrir_le_menu_principal)

	_equipe = _equipe_au_combat()
	if _equipe.is_empty() or GameState.rencontre == null:
		push_error("BattleHUD : combat ouvert sans équipe ou sans adversaire")
		_quitter()
		return

	_moteur = BattleEngine.sauvage(_equipe, GameState.rencontre)
	_moteur.message.connect(_sur_message)
	_moteur.degats_infliges.connect(_sur_degats)
	_moteur.ko.connect(_sur_ko)
	_moteur.tour_termine.connect(_rafraichir)
	_moteur.combat_fini.connect(_sur_fin)

	_montrer(_moteur.actif_adverse(), _sprite_adverse, SpriteForge.Face.AVANT)
	_montrer(_moteur.actif_joueur(), _sprite_allie, SpriteForge.Face.ARRIERE)
	_rafraichir()

	_moteur.demarrer()
	_derouler()


## L'équipe de `GameState` est encore un tableau non typé — c'est ici qu'elle
## reprend son type. L'ordre est conservé tel quel : c'est lui que le moteur et
## le menu de changement désignent par un index.
##
## Une équipe entièrement à terre rend un tableau vide : il n'y a pas de combat
## à ouvrir, et mieux vaut le dire que montrer un écran sans combattant.
func _equipe_au_combat() -> Array[Instance]:
	var combattantes: Array[Instance] = []
	var debout := false
	for creature: Instance in GameState.equipe:
		combattantes.append(creature)
		debout = debout or not creature.est_hors_combat()
	return combattantes if debout else []


# --- File d'événements -------------------------------------------------------


func _sur_message(texte: String) -> void:
	_file.append({"genre": Evenement.MESSAGE, "texte": texte})


func _sur_degats(cible: Instance, montant: int, _efficacite: float) -> void:
	_file.append({"genre": Evenement.DEGATS, "cible": cible, "montant": montant})


func _sur_ko(instance: Instance) -> void:
	_file.append({"genre": Evenement.KO, "instance": instance})


func _sur_fin(resultat: BattleEngine.Resultat) -> void:
	_file.append({"genre": Evenement.FIN, "resultat": resultat})


## Consomme la file jusqu'à la prochaine ligne à lire. Quand elle est vide, la
## main revient au joueur — ou le combat se referme.
func _derouler() -> void:
	while not _file.is_empty():
		var evenement: Dictionary = _file.pop_front()
		match int(evenement["genre"]):
			Evenement.MESSAGE:
				_afficher(String(evenement["texte"]))
				return
			Evenement.DEGATS:
				_encaisser(evenement["cible"], int(evenement["montant"]))
			Evenement.KO:
				_pv_affiches[evenement["instance"]] = 0
				_rafraichir()
			Evenement.FIN:
				_conclure(evenement["resultat"])
				return

	_rendre_la_main()


func _encaisser(cible: Instance, montant: int) -> void:
	_pv_affiches[cible] = maxi(0, _pv_montre(cible) - montant)
	_rafraichir()


func _rendre_la_main() -> void:
	_rafraichir()
	if _moteur.etat() == BattleEngine.Etat.CHANGEMENT:
		_ouvrir_le_changement(true)
		return
	_ouvrir_le_menu_principal()


# --- Actions du joueur -------------------------------------------------------


func _jouer(emplacement: int) -> void:
	if _moteur.jouer_capacite(emplacement):
		_derouler()


func _fuir() -> void:
	if _moteur.fuir():
		_derouler()


func _changer(index: int) -> void:
	if _moteur.changer_pour(index):
		_montrer(_moteur.actif_joueur(), _sprite_allie, SpriteForge.Face.ARRIERE)
		_derouler()


## Fin de combat. La défaite remet l'équipe debout sur place : sans elle, le
## joueur repartirait avec des instances à zéro et rouvrirait un combat perdu au
## premier pas. Le vrai retour à l'ancre appartient à PR-08.
func _conclure(resultat: BattleEngine.Resultat) -> void:
	if resultat == BattleEngine.Resultat.DEFAITE:
		for creature in _equipe:
			creature.restaurer()
	_quitter()


func _quitter() -> void:
	# L'instance sauvage ne survit pas au combat : la garder ferait réapparaître
	# la même créature au combat suivant.
	GameState.rencontre = null
	SceneRouter.va_vers(SCENE_OVERWORLD)


# --- Menus -------------------------------------------------------------------


func _afficher(texte: String) -> void:
	_message.text = texte
	_message.show()
	_avancer.show()
	_menu_principal.hide()
	_menu_capacites.hide()
	_menu_changement.hide()


func _ouvrir_le_menu_principal() -> void:
	_message.hide()
	_avancer.hide()
	_menu_capacites.hide()
	_menu_changement.hide()
	_menu_principal.show()
	$Boite/MenuPrincipal/Changer.disabled = _moteur.remplacants_disponibles().is_empty()
	$Boite/MenuPrincipal/Fuir.disabled = _moteur.contre_un_dresseur()


func _ouvrir_les_capacites() -> void:
	for bouton in _grille_capacites.get_children():
		bouton.queue_free()

	var creature := _moteur.actif_joueur()
	var repli := _moteur.doit_se_replier()

	for emplacement in creature.capacites.size():
		var capacite := Database.capacite(creature.capacites[emplacement]["id"])
		var bouton := Button.new()
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var libelle := String(capacite.nom) if capacite != null else "?"
		bouton.text = "%s\n%d PP" % [libelle, int(creature.capacites[emplacement]["pp"])]
		# En repli, tous les emplacements mènent à IMPULSION : les laisser
		# cliquables évite un menu entièrement grisé dont on ne sort plus.
		bouton.disabled = not repli and not _moteur.capacite_utilisable(emplacement)
		bouton.pressed.connect(_jouer.bind(emplacement))
		_grille_capacites.add_child(bouton)

	_message.hide()
	_avancer.hide()
	_menu_principal.hide()
	_menu_changement.hide()
	_menu_capacites.show()


## `force` est vrai après un KO : il n'y a alors plus de retour possible, il faut
## envoyer quelqu'un.
func _ouvrir_le_changement(force: bool) -> void:
	for bouton in _liste_equipe.get_children():
		bouton.queue_free()

	for index in _moteur.remplacants_disponibles():
		var creature := _equipe[index]
		var bouton := Button.new()
		bouton.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bouton.text = "%s  N.%d  %d/%d" % [
			creature.nom_affiche(), creature.niveau, creature.pv_courants, creature.pv_max(),
		]
		bouton.pressed.connect(_changer.bind(index))
		_liste_equipe.add_child(bouton)

	_message.hide()
	_avancer.hide()
	_menu_principal.hide()
	_menu_capacites.hide()
	_menu_changement.show()
	$Boite/MenuChangement/Retour.visible = not force


# --- Affichage ---------------------------------------------------------------


func _montrer(creature: Instance, sprite: TextureRect, face: SpriteForge.Face) -> void:
	if creature == null:
		sprite.hide()
		return
	sprite.texture = AssetRegistry.sprite_creature(creature.espece.identifiant(), face)
	sprite.show()


func _rafraichir() -> void:
	_montrer(_moteur.actif_adverse(), _sprite_adverse, SpriteForge.Face.AVANT)
	_ecrire(_moteur.actif_adverse(), _nom_adverse, _barre_adverse, _points_adverse, false)
	_ecrire(_moteur.actif_joueur(), _nom_allie, _barre_allie, _points_allie, true)


## Les points chiffrés ne sont montrés que du côté du joueur : on connaît son
## équipe, on estime celle d'en face. C'est la convention du genre, et elle rend
## la jauge adverse lisible sans la rendre calculable.
func _ecrire(creature: Instance, nom: Label, barre: ProgressBar, points: Label, chiffre: bool) -> void:
	if creature == null:
		nom.text = "—"
		points.text = ""
		barre.value = 0.0
		return

	var montres := _pv_montre(creature)
	var maximum := creature.pv_max()
	nom.text = "%s  N.%d" % [creature.nom_affiche(), creature.niveau]
	# La jauge compte en points de vie entiers et non en fraction : c'est ce que
	# le joueur lit à côté, et ça évite qu'un arrondi d'affichage laisse un fond
	# de barre sur une créature à terre.
	barre.max_value = maximum
	barre.value = montres
	if chiffre:
		points.text = "PV %d/%d" % [montres, maximum]
	else:
		points.text = Substrat.nom(creature.espece.substrat_primaire)


## Points de vie affichés d'une créature, calés sur les vrais la première fois
## qu'on la voit — à son entrée en combat, donc avant qu'elle n'encaisse.
func _pv_montre(creature: Instance) -> int:
	if not _pv_affiches.has(creature):
		_pv_affiches[creature] = creature.pv_courants
	return int(_pv_affiches[creature])
