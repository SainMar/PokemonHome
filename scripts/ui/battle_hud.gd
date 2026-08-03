extends Control
## Écran de combat.
##
## À ce stade il ne fait que montrer les deux instances et laisser fuir : le
## moteur de combat arrive en PR-07. Ce qui compte déjà ici, c'est le **chemin
## complet** — l'overworld déclenche, la scène se monte à partir de `GameState`
## seul, et le retour repose le joueur exactement là où il était.
##
## Les sprites passent par `AssetRegistry` : le jour où un vrai visuel de créature
## est déposé dans `assets/creatures/`, cet écran l'affiche sans rien changer.

const SCENE_OVERWORLD := "res://scenes/overworld/world.tscn"

@onready var _sprite_adverse: TextureRect = $Adverse/Sprite
@onready var _nom_adverse: Label = $Adverse/Nom
@onready var _sprite_allie: TextureRect = $Allie/Sprite
@onready var _nom_allie: Label = $Allie/Nom
@onready var _fuir: Button = $Fuir


func _ready() -> void:
	_fuir.pressed.connect(_quitter)

	_montrer(GameState.rencontre, _sprite_adverse, _nom_adverse, SpriteForge.Face.AVANT)
	_montrer(_premier_combattant(), _sprite_allie, _nom_allie, SpriteForge.Face.ARRIERE)


## Première instance de l'équipe encore debout, ou `null`. Le choix de qui
## combat appartiendra au moteur en PR-07 ; ici on prend la première valide.
func _premier_combattant() -> Instance:
	for creature: Instance in GameState.equipe:
		if not creature.est_hors_combat():
			return creature
	return null


func _montrer(creature: Instance, sprite: TextureRect, etiquette: Label, face: SpriteForge.Face) -> void:
	if creature == null:
		sprite.hide()
		etiquette.text = "—"
		return

	sprite.texture = AssetRegistry.sprite_creature(creature.espece.identifiant(), face)
	etiquette.text = "%s  N.%d" % [creature.nom_affiche(), creature.niveau]


func _quitter() -> void:
	# L'instance sauvage ne survit pas au combat : la garder ferait réapparaître
	# la même créature au combat suivant.
	GameState.rencontre = null
	SceneRouter.va_vers(SCENE_OVERWORLD)
