class_name MapData
extends Resource
## Une zone : sa grille, ses passages, ses tables de rencontre, ses personnages.
##
## La grille est stockée en ASCII, une chaîne par rangée, exactement comme dans le
## prototype — c'est lisible dans le `.tres`, éditable dans n'importe quel éditeur
## de texte, et cela reste la forme la plus dense pour décrire 24×16 cases.
## `world.tscn` construit le `TileMapLayer` à partir de là ; **aucune carte n'est
## peinte à la main dans l'éditeur Godot**, sous peine de ne plus être modifiable
## depuis les données.
##
## Légende, étendue par rapport à `GAME_DESIGN.md` pour tirer parti de
## l'autotuilage — ni arbres ni chemins n'existaient dans le prototype :
## `.` herbe · `A` arbres · `p` chemin · `:` `c` `v` herbes hautes (rencontres)
## `r` rochers · `~` eau · `B` bâtiment
## `#` bord · `H` ancre (soin complet) · `W` passage entre zones.
##
## Le pylône `T` du prototype a disparu : le jeu de tuiles n'en propose aucun, et
## lui donner l'allure d'un arbre l'aurait rendu indiscernable d'un arbre.
##
## Ce fichier ne dit que ce qu'une case **est**. De quoi elle a l'air appartient
## à `scripts/gfx/tuilerie.gd` : les deux sont séparés pour qu'un changement de
## jeu de tuiles ne puisse jamais changer le gameplay.
const SYMBOLES := [".", "A", "p", ":", "c", "v", "r", "~", "B", "H", "W"]

## Ce qui arrête le joueur. Le bord `#` en fait partie : une carte est close.
const SOLIDES := ["#", "B", "A", "r", "~"]

const SYMBOLE_ANCRE := "H"
const SYMBOLE_PASSAGE := "W"

@export var nom: String = ""

## Une chaîne par rangée, toutes de la même longueur.
@export var grille: PackedStringArray = PackedStringArray()

## Case où le joueur apparaît en arrivant sans passer par un warp — début de
## partie, ou reprise de sauvegarde sur une position devenue invalide.
@export var depart: Vector2i = Vector2i.ONE

@export var warps: Array[WarpData] = []

## Symbole de tuile -> table de rencontre.
## Forme : `{"niveau_min": int, "niveau_max": int, "especes": Array[StringName]}`.
## Une espèce répétée dans le tableau est simplement plus fréquente — c'est ainsi
## que le prototype pondère, et c'est assez pour trois zones.
## Consommée par PR-06.
@export var rencontres: Dictionary = {}

## Personnages et caches posés sur la carte : `{"case": Vector2i, "id": StringName}`.
## Consommée par PR-11.
@export var entites: Array = []


func largeur() -> int:
	if grille.is_empty():
		return 0
	return grille[0].length()


func hauteur() -> int:
	return grille.size()


func contient(case: Vector2i) -> bool:
	return case.x >= 0 and case.y >= 0 and case.x < largeur() and case.y < hauteur()


## Symbole d'une case. Hors grille, renvoie le bord : ce qui est en dehors de la
## carte se comporte comme un mur, sans cas particulier à écrire ailleurs.
func symbole(case: Vector2i) -> String:
	if not contient(case):
		return "#"
	return grille[case.y][case.x]


func est_solide(case: Vector2i) -> bool:
	return SOLIDES.has(symbole(case))


func est_ancre(case: Vector2i) -> bool:
	return symbole(case) == SYMBOLE_ANCRE


## Passage déclenché par une case, ou `null`. Une carte a peu de passages : la
## recherche linéaire est plus lisible qu'un index, et ne coûte rien.
func warp_sur(case: Vector2i) -> WarpData:
	for passage in warps:
		if passage.depuis == case:
			return passage
	return null


## Table de rencontre de la case, ou un dictionnaire vide si le sol n'en déclenche
## aucune. Consommée par PR-06.
func rencontre_sur(case: Vector2i) -> Dictionary:
	return rencontres.get(symbole(case), {})
