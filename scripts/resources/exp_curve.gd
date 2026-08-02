class_name ExpCurve
extends RefCounted
## Les quatre courbes d'expérience, et le total cumulé qu'elles exigent.
##
## Ce sont des formules, pas de la donnée : elles n'ont ni variante, ni valeur à
## régler, et personne ne les éditera dans l'inspecteur. Elles vivent donc en
## code, et `SpeciesData` ne stocke qu'un choix parmi quatre.
##
## Les quatre formules sont celles de la série dont le prototype s'inspire —
## elles ont trente ans de recul sur l'équilibrage d'une montée en niveau, il n'y
## a rien à gagner à les réinventer.

enum Courbe {
	RAPIDE,
	MOYENNE_RAPIDE,
	MOYENNE_LENTE,
	LENTE,
}

## Aucune espèce ne dépasse ce niveau. Le total cumulé au-delà n'a pas de sens.
const NIVEAU_MAX := 100


## Expérience cumulée nécessaire pour atteindre `niveau` depuis la naissance.
## Le niveau 1 vaut toujours 0, quelle que soit la courbe.
static func total_au_niveau(courbe: Courbe, niveau: int) -> int:
	var n := clampi(niveau, 1, NIVEAU_MAX)

	# Le niveau 1 est le point de départ, pas un palier à franchir. Deux des
	# quatre formules y rendent 1 et non 0 ; sans ce cas particulier, une créature
	# fraîchement créée naîtrait avec un point d'expérience de dette.
	if n == 1:
		return 0

	var cube := float(n * n * n)

	match courbe:
		Courbe.RAPIDE:
			return int(floor(4.0 * cube / 5.0))
		Courbe.MOYENNE_RAPIDE:
			return int(cube)
		Courbe.MOYENNE_LENTE:
			# Négative sous le niveau 4 : la formule n'est calibrée que pour la
			# partie utile de la courbe, on plancher à zéro.
			var brut := 1.2 * cube - 15.0 * float(n * n) + 100.0 * float(n) - 140.0
			return maxi(0, int(floor(brut)))
		Courbe.LENTE:
			return int(floor(5.0 * cube / 4.0))

	push_error("ExpCurve : courbe inconnue (%d)" % courbe)
	return int(cube)


## Expérience à gagner pour passer de `niveau` au suivant. Zéro au niveau maximum.
static func palier_suivant(courbe: Courbe, niveau: int) -> int:
	if niveau >= NIVEAU_MAX:
		return 0
	return total_au_niveau(courbe, niveau + 1) - total_au_niveau(courbe, niveau)


## Niveau correspondant à une expérience cumulée. Sert à la reprise de sauvegarde
## et à tout don d'XP massif qui ferait franchir plusieurs paliers d'un coup.
static func niveau_pour_total(courbe: Courbe, total: int) -> int:
	var niveau := 1
	while niveau < NIVEAU_MAX and total >= total_au_niveau(courbe, niveau + 1):
		niveau += 1
	return niveau
