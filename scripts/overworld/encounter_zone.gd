class_name EncounterZone
extends RefCounted
## Décide si un pas déclenche une rencontre, et fabrique l'instance sauvage.
##
## Ne connaît ni scène, ni nœud, ni transition : on lui donne une carte et une
## case, il rend une créature ou rien. C'est ce qui permet de vérifier les taux
## par simulation, sans monter d'overworld.

## Probabilité par pas terminé sur une tuile de rencontre.
const PROBABILITE := 0.15

## Pas d'immunité après un combat. **Ce garde-fou est ce qui rend le jeu
## supportable** : sans lui, deux combats d'affilée sur la même touffe d'herbe
## sont non seulement possibles mais fréquents, et traverser une zone devient une
## corvée. Ne pas le retirer pour « plus d'action ».
const PAS_DE_GRACE := 3

## Ancrage d'une instance sauvage. Une instance très dérivée se laisse plus
## facilement stabiliser — c'est un pilier thématique de `GAME_DESIGN.md`, pas un
## détail d'équilibrage : monter en puissance, c'est se faire moins entendre.
const ANCRAGE_MIN := 30
const ANCRAGE_MAX := 70

var _pas_restants := PAS_DE_GRACE
var _hasard := RandomNumberGenerator.new()


func _init(graine := 0) -> void:
	# Graine explicite pour les tests, tirage au sort pour une vraie partie : deux
	# parties ne doivent pas rencontrer les mêmes créatures aux mêmes endroits.
	if graine == 0:
		_hasard.randomize()
	else:
		_hasard.seed = graine


## Remet le compteur de grâce à zéro. Appelé au retour d'un combat.
func apres_un_combat() -> void:
	_pas_restants = PAS_DE_GRACE


## Consomme un pas et rend une instance sauvage, ou `null`. Le pas de grâce est
## décompté même hors zone de rencontre : sortir d'un combat et longer un chemin
## compte comme s'être éloigné.
func tester(carte: MapData, case: Vector2i) -> Instance:
	if _pas_restants > 0:
		_pas_restants -= 1
		return null

	var table := carte.rencontre_sur(case)
	if table.is_empty():
		return null

	if _hasard.randf() >= PROBABILITE:
		return null

	return _fabriquer(table)


func _fabriquer(table: Dictionary) -> Instance:
	var pool: Array = table.get("especes", [])
	if pool.is_empty():
		push_error("EncounterZone : table de rencontre sans espèce")
		return null

	# Le tirage est uniforme sur le tableau, pas sur les espèces : une espèce
	# répétée y est simplement plus fréquente. C'est la pondération du prototype,
	# et elle se lit directement dans le `.tres`.
	var identifiant: StringName = pool[_hasard.randi_range(0, pool.size() - 1)]
	var espece := Database.espece(identifiant)
	if espece == null:
		return null

	var niveau := _hasard.randi_range(int(table.get("niveau_min", 1)), int(table.get("niveau_max", 1)))
	var creature := Instance.creer(espece, niveau, _hasard)
	if creature == null:
		return null

	creature.ancrage = _hasard.randi_range(ANCRAGE_MIN, ANCRAGE_MAX)
	_pas_restants = PAS_DE_GRACE
	return creature
