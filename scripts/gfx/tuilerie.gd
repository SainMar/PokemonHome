class_name Tuilerie
extends RefCounted
## Traduit un symbole de carte en coordonnées d'atlas.
##
## C'est ici, et nulle part ailleurs, que le jeu décide de quoi une case a l'air.
## `MapData` ne dit que ce qu'une case **est** — franchissable, de rencontre,
## d'ancrage. Les deux sont séparés pour qu'un changement de tuilerie ne puisse
## jamais changer le gameplay.
##
## ## L'autotuilage, qui est tout l'intérêt
##
## Un symbole ne donne pas une tuile mais un **bloc de neuf**, dans lequel on
## choisit selon les quatre voisines : coin, bord ou intérieur. C'est ce qui
## arrondit les lisières et fait disparaître le damier — et c'est structurel, pas
## graphique. Aucun jeu de tuiles, si beau soit-il, ne le donne tout seul.

## Sources de tuiles déclarées par `overworld_tileset.tres`. La seconde ne
## contient que ce que le pack ne fournit pas.
const SOURCE_PACK := 0
const SOURCE_SEUIL := 1

## Hautes herbes, dérivées de l'herbe du pack faute d'équivalent. Posées en
## carrés et non autotuilées : dans un jeu de ce genre, un carré d'herbes hautes
## est un carré, et son bord franc est précisément ce qui prévient le joueur.
##
## **Les trois terrains de rencontre partagent cette forme**, et ne diffèrent que
## par la teinte. C'est délibéré : le joueur doit apprendre une seule règle —
## herbe haute, créatures sauvages — et non trois signaux qu'il confondra. La
## couleur ne dit que le lieu.
##
## Trois variantes par zone, dans l'ordre où `tools/make_hautes_herbes.py` les
## peint : les deux listes doivent rester alignées.
const RENCONTRES := {
	":": 0,   # Faubourgs — vert éteint
	"c": 3,   # Ferme — violacé, teinté Calcul
	"v": 6,   # Faille — cendré, teinté Vide
}
const VARIANTES_HERBES := 3

## Neuf variantes d'herbe. Le sol n'est jamais uniforme : sans variantes, la
## répétition d'une seule tuile se voit à dix mètres.
const HERBE := [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
	Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
]

## Coin haut-gauche du bloc 3×3 de chaque terrain autotuilé, et sa tuile de
## remplissage pleine — celle qui n'a aucun bord et qu'on emploie au cœur des
## grandes surfaces pour casser la régularité du centre du bloc.
const BLOCS := {
	"A": {"bloc": Vector2i(0, 7), "plein": Vector2i(4, 8)},     # arbres
	"p": {"bloc": Vector2i(4, 0), "plein": Vector2i(8, 1)},     # chemin de terre
	"r": {"bloc": Vector2i(11, 4), "plein": Vector2i(12, 5)},   # rochers, décor seul
	"~": {"bloc": Vector2i(1, 10), "plein": Vector2i(2, 11)},   # eau, décor seul
}

## Terrains posés d'une seule tuile, sans voisinage à consulter.
const SIMPLES := {
	"H": Vector2i(3, 29),     # ancre : un monument de pierre, repérable de loin
}

## Symboles qui, pour l'autotuilage seulement, comptent comme un autre. Un
## passage `W` est une trouée dans un chemin : le traiter comme un terrain à part
## le détacherait du chemin qui y mène, avec une couture visible en plein milieu
## de la route. Le gameplay, lui, continue de les distinguer.
const EQUIVALENCES := {"W": "p"}

## Segments de bâtiment, empilés selon la hauteur. Le pack ne fournit pas de
## maison toute faite : il donne des morceaux de mur conçus pour se répéter, et
## c'est en les assemblant qu'on obtient une bâtisse.
##
## Une maison doit être plus grande qu'un personnage — une cabane d'une seule
## case ferait la taille du héros, ce qui n'a aucun sens à l'échelle. Le rendu
## dépend donc de ce qu'il y a au-dessus et au-dessous : toit en haut,
## rez-de-chaussée en bas, mur entre les deux.
## Une maison fait une case de large et **deux de haut** : toit dessus, façade à
## porte dessous. Deux fois la hauteur du héros, ce qui est l'échelle du pack —
## une case unique lui donnerait la taille d'une personne. Les maisons voisines
## forment un hameau, chacune gardant sa porte.
const BATIMENT_TOIT := Vector2i(4, 26)
const BATIMENT_FACADE := Vector2i(4, 29)

## Le bord de carte est une lisière d'arbres : une zone se ferme visuellement au
## lieu de s'arrêter sur un mur noir.
const BORD := "A"


## Tuile de sol, toujours posée. Le choix est déterministe : la même case rend
## toujours la même variante, sinon l'herbe scintillerait à chaque redessin.
static func sol(case: Vector2i) -> Vector2i:
	return HERBE[_graine(case) % HERBE.size()]


## Tuile de décor à poser par-dessus le sol, ou `Vector3i(-1, -1, -1)` s'il n'y
## en a pas. Le sol reste visible sous les bords arrondis : c'est ce qui les fond.
##
## Les composantes `x` et `y` sont les coordonnées d'atlas, `z` la source. Un
## `Vector3i` plutôt qu'un type dédié : trois entiers ne méritent pas une classe,
## et l'appelant n'en fait qu'une chose — les passer à `set_cell()`.
static func decor(carte: MapData, case: Vector2i) -> Vector3i:
	var symbole := _symbole(carte, case)

	if symbole == ".":
		return Vector3i(-1, -1, -1)

	if RENCONTRES.has(symbole):
		var colonne: int = RENCONTRES[symbole] + _graine(case) % VARIANTES_HERBES
		return _pack(Vector2i(colonne, 0), SOURCE_SEUIL)

	if symbole == "B":
		var toit := _symbole(carte, case + Vector2i.UP) != "B"
		return _pack(BATIMENT_TOIT if toit else BATIMENT_FACADE, SOURCE_PACK)

	if SIMPLES.has(symbole):
		return _pack(SIMPLES[symbole], SOURCE_PACK)

	var terrain: String = EQUIVALENCES.get(symbole, symbole)
	if BLOCS.has(terrain):
		var definition: Dictionary = BLOCS[terrain]
		var coin := _coin(carte, case, terrain)
		if coin == Vector2i.ONE and _graine(case) % 2 == 0:
			return _pack(definition["plein"], SOURCE_PACK)
		return _pack(definition["bloc"] + coin, SOURCE_PACK)

	return Vector3i(-1, -1, -1)


static func _pack(atlas: Vector2i, source: int) -> Vector3i:
	return Vector3i(atlas.x, atlas.y, source)


## Case du bloc 3×3 à employer : 0 quand le voisin manque de ce côté, 2 quand
## c'est l'autre côté qui manque, 1 quand les deux sont là.
static func _coin(carte: MapData, case: Vector2i, symbole: String) -> Vector2i:
	var gauche := _terrain(carte, case + Vector2i.LEFT) == symbole
	var droite := _terrain(carte, case + Vector2i.RIGHT) == symbole
	var haut := _terrain(carte, case + Vector2i.UP) == symbole
	var bas := _terrain(carte, case + Vector2i.DOWN) == symbole

	var x := 1 if (gauche and droite) else (0 if not gauche else 2)
	var y := 1 if (haut and bas) else (0 if not haut else 2)
	return Vector2i(x, y)


## Hors carte, on lit le bord : la lisière d'arbres se referme donc d'elle-même
## sur les quatre côtés, sans cas particulier.
static func _symbole(carte: MapData, case: Vector2i) -> String:
	if not carte.contient(case):
		return BORD
	var lu := carte.symbole(case)
	return BORD if lu == "#" else lu


## Symbole vu par l'autotuilage, équivalences appliquées.
static func _terrain(carte: MapData, case: Vector2i) -> String:
	var lu := _symbole(carte, case)
	return EQUIVALENCES.get(lu, lu)


## Bruit déterministe à partir d'une case. Les mêmes constantes que partout
## ailleurs dans le projet, pour que deux systèmes ne tirent pas le même motif.
static func _graine(case: Vector2i) -> int:
	return absi((case.x * 73856093) ^ (case.y * 19349663))
