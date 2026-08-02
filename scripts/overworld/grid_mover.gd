class_name GridMover
extends Node2D
## Déplacement case par case. Composant réutilisable : le joueur et les PNJ s'en
## servent tous les deux, avec des sources d'intention différentes.
##
## Le nœud parent porte l'apparence, ce composant porte la position. Il n'écoute
## aucune entrée — on lui **demande** d'aller quelque part, et il refuse ou
## accepte. C'est ce qui permet à un PNJ scripté et à un joueur au pouce d'utiliser
## le même code.
##
## Deux règles non négociables pour que le déplacement reste lisible à l'écran :
## on n'est jamais entre deux cases du point de vue de la logique — `case` change
## d'un coup au départ du mouvement — et une seule intention est mise en file.
## Sans cette file d'une seule entrée, marteler une direction accumulerait des
## déplacements que le joueur n'a plus l'intention de faire.

## Durée d'une case, en secondes. 0,16 s tient le rythme d'un déplacement continu
## sans donner l'impression de glisser.
const DUREE_CASE := 0.16

const TAILLE_TUILE := 16

## Émis quand le personnage se pose sur une case. C'est là que se branchent les
## rencontres (PR-06), les passages et les tuiles Ancre.
signal case_atteinte(case: Vector2i)

## Émis quand un déplacement est refusé par un obstacle. Sert au retour visuel ou
## sonore du blocage — sans lui, foncer dans un mur ne produit rien du tout.
signal deplacement_bloque(direction: Vector2i)

## Case occupée. Change dès le début du mouvement, pas à son terme : la logique de
## jeu doit pouvoir répondre « il est là » sans attendre la fin de l'animation.
var case: Vector2i = Vector2i.ZERO

## Dernière direction demandée, même refusée. C'est elle qui oriente le sprite —
## se cogner contre un mur fait quand même tourner le personnage.
var direction: Vector2i = Vector2i.DOWN

## Ce que le composant interroge pour savoir si une case est franchissable.
## Assigné par la scène qui l'accueille ; sans lui, tout est franchissable.
var carte: MapData

## Consulté avant chaque pas pour les obstacles que la carte ne connaît pas —
## les autres personnages. Prend une case, renvoie vrai si elle est occupée.
var occupation: Callable = Callable()

var _en_mouvement := false
var _prochaine_direction: Vector2i = Vector2i.ZERO
var _animation: Tween


## Place le personnage sans animation. Pour l'apparition initiale et les arrivées
## de passage, où un glissement n'aurait aucun sens.
func poser_sur(nouvelle_case: Vector2i) -> void:
	_annuler_le_mouvement()
	case = nouvelle_case
	position = _vers_les_pixels(nouvelle_case)
	case_atteinte.emit(case)


## Demande un pas. Pendant un mouvement, la demande est mise en file — une seule,
## la plus récente — et jouée à l'arrivée. C'est ce qui rend un déplacement
## maintenu continu et régulier au lieu de saccadé.
func demander(vers: Vector2i) -> void:
	if vers == Vector2i.ZERO:
		return
	if _en_mouvement:
		_prochaine_direction = vers
		return
	_avancer(vers)


func est_en_mouvement() -> bool:
	return _en_mouvement


func franchissable(destination: Vector2i) -> bool:
	if carte != null and carte.est_solide(destination):
		return false
	if occupation.is_valid() and bool(occupation.call(destination)):
		return false
	return true


func _avancer(vers: Vector2i) -> void:
	direction = vers
	var destination := case + vers

	if not franchissable(destination):
		deplacement_bloque.emit(vers)
		return

	# La case change maintenant : le personnage « est » arrivé du point de vue de
	# la logique, l'animation ne fait que rattraper.
	case = destination
	_en_mouvement = true

	_animation = create_tween()
	_animation.tween_property(self, "position", _vers_les_pixels(destination), DUREE_CASE)
	_animation.finished.connect(_sur_arrivee, CONNECT_ONE_SHOT)


func _sur_arrivee() -> void:
	_en_mouvement = false
	_animation = null
	case_atteinte.emit(case)

	var suivante := _prochaine_direction
	_prochaine_direction = Vector2i.ZERO
	if suivante != Vector2i.ZERO:
		_avancer(suivante)


func _annuler_le_mouvement() -> void:
	if _animation != null and _animation.is_valid():
		_animation.kill()
	_animation = null
	_en_mouvement = false
	_prochaine_direction = Vector2i.ZERO


func _vers_les_pixels(depuis_case: Vector2i) -> Vector2:
	return Vector2(depuis_case * TAILLE_TUILE)
