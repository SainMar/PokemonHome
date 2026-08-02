extends Node
## Point d'accès unique aux ressources visuelles.
##
## C'est la règle non négociable d'`ONESHOT.md` : aucun `load()` de texture
## dispersé dans le code de gameplay. Le registre cherche d'abord un **vrai
## fichier** dans `assets/`. S'il n'en trouve pas, il retombe sur le générateur
## procédural — et cette bascule est automatique et silencieuse.
##
## Conséquence, qui est tout l'intérêt de la couche : déposer
## `assets/creatures/piline_avant.png` remplace le sprite généré de PILINE. Zéro
## code modifié, zéro redémarrage de logique. C'est la porte de sortie vers de
## l'art de qualité finale, et `assets/MANIFESTE.md` en est le bon de commande.

## Où l'on cherche un vrai fichier avant de générer.
const DOSSIER_CREATURES := "res://assets/creatures"
const DOSSIER_TUILES := "res://assets/tiles"

## Extensions acceptées pour un asset déposé à la main, dans l'ordre d'essai.
const EXTENSIONS := [".png", ".webp"]

## Suffixe de fichier par orientation. `piline_avant.png`, `piline_arriere.png`.
const SUFFIXES := {
	SpriteForge.Face.AVANT: "avant",
	SpriteForge.Face.ARRIERE: "arriere",
}

## Tuilerie par zone, avec repli sur la tuilerie commune. Une zone qui recevrait
## un jour ses propres tuiles n'aurait qu'un fichier à déposer.
const TUILERIE_COMMUNE := "overworld_tileset"

var _sprites: Dictionary = {}
var _tuileries: Dictionary = {}


## Sprite d'une créature. Un fichier déposé l'emporte toujours sur le procédural.
## Le résultat est gardé en mémoire : la génération est bon marché mais n'a aucune
## raison de retomber au milieu d'un combat.
func sprite_creature(id: StringName, face: SpriteForge.Face = SpriteForge.Face.AVANT) -> Texture2D:
	var cle := "%s/%d" % [id, face]
	if _sprites.has(cle):
		return _sprites[cle]

	var depose := _charger_fichier(DOSSIER_CREATURES, "%s_%s" % [id, SUFFIXES[face]])
	if depose != null:
		_sprites[cle] = depose
		return depose

	var espece := Database.espece(id)
	if espece == null:
		return null

	var genere := SpriteForge.fabriquer(espece, face)
	_sprites[cle] = genere
	return genere


## Tuilerie d'une zone. Cherche `<zone>_tileset.tres`, retombe sur la tuilerie
## commune — c'est le cas de toutes les zones du chapitre I.
func tileset(zone: StringName) -> TileSet:
	if _tuileries.has(zone):
		return _tuileries[zone]

	var propre := _charger_tuilerie("%s_tileset" % zone)
	var choisie := propre if propre != null else _charger_tuilerie(TUILERIE_COMMUNE)
	if choisie == null:
		push_error("AssetRegistry : aucune tuilerie pour %s" % zone)
		return null

	_tuileries[zone] = choisie
	return choisie


## Vide le cache. Sert à voir l'effet d'un fichier déposé sans relancer le jeu.
func oublier() -> void:
	_sprites.clear()
	_tuileries.clear()


func _charger_fichier(dossier: String, base: String) -> Texture2D:
	for extension in EXTENSIONS:
		var chemin := dossier.path_join(base + extension)
		if ResourceLoader.exists(chemin):
			return ResourceLoader.load(chemin) as Texture2D
	return null


func _charger_tuilerie(base: String) -> TileSet:
	var chemin := DOSSIER_TUILES.path_join(base + ".tres")
	if not ResourceLoader.exists(chemin):
		return null
	return ResourceLoader.load(chemin) as TileSet
