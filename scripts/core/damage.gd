class_name Damage
extends RefCounted
## La formule de dégâts, et rien d'autre.
##
## Ne prend que des nombres : ni instance, ni capacité, ni nœud. C'est délibéré —
## une formule qui ne connaît que des entiers se teste par table de valeurs, et
## se relit sans dérouler le reste du jeu. Le moteur de combat (PR-07) est chargé
## de lui présenter les bonnes valeurs.
##
## Formule de `GAME_DESIGN.md`, à la distinction physique/spéciale près : le
## couple ATK/DEF ou ATK_SPE/DEF_SPE est choisi en amont, ici on ne voit qu'une
## attaque efficace contre une défense efficace.

## Bonus quand la capacité partage le substrat de son lanceur.
const STAB := 1.5

## Un coup qui touche fait toujours au moins un point. Sans ce plancher, une
## créature très défensive deviendrait littéralement invincible.
const DEGATS_MINIMUM := 1

## Bornes de l'aléa final. L'écart est assez large pour qu'un même échange ne
## donne pas deux fois le même résultat, assez étroit pour qu'un calcul de survie
## reste possible.
const ALEA_MIN := 0.85
const ALEA_MAX := 1.00


## Dégâts avant modificateurs : la part de la formule qui ne dépend que du niveau,
## de la puissance et du rapport de force.
static func base(niveau: int, puissance: int, attaque: int, defense: int) -> int:
	if puissance <= 0 or defense <= 0:
		return 0
	var facteur_niveau := float(int(floor(2.0 * float(niveau) / 5.0)) + 2)
	var brut := facteur_niveau * float(puissance) * float(attaque) / float(defense)
	return int(floor(brut / 50.0)) + 2


## Dégâts finaux. `alea` est passé et non tiré ici pour que la formule reste pure :
## les tests la vérifient à aléa fixé, le combat lui donne `tirer_alea()`.
static func calculer(
	niveau: int,
	puissance: int,
	attaque: int,
	defense: int,
	multiplicateur_type: float,
	meme_substrat: bool,
	alea: float,
) -> int:
	var brut := base(niveau, puissance, attaque, defense)
	if brut <= 0:
		return 0

	# Une immunité complète — multiplicateur nul — ne passe pas le plancher :
	# ne rien encaisser doit rester possible, le plancher ne protège que d'un
	# arrondi malheureux, pas d'une résistance totale.
	if is_zero_approx(multiplicateur_type):
		return 0

	var stab := STAB if meme_substrat else 1.0
	var total := float(brut) * multiplicateur_type * stab * alea
	return maxi(DEGATS_MINIMUM, int(floor(total)))


static func tirer_alea(hasard: RandomNumberGenerator) -> float:
	return hasard.randf_range(ALEA_MIN, ALEA_MAX)


## Attaque ou défense après application des paliers de combat. Le moteur passe le
## résultat à `calculer()`, qui n'a pas à savoir qu'un AFFUTAGE a eu lieu.
static func stat_efficace(valeur: int, palier: int) -> int:
	return maxi(1, int(floor(float(valeur) * Stats.multiplicateur_palier(palier))))
