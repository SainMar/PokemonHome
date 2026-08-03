class_name SpriteForge
extends RefCounted
## Générateur procédural des 18 créatures.
##
## Portage fidèle de `buildSprite()` du prototype : masque elliptique bruité,
## trois passes d'automate cellulaire, symétrie, nettoyage, éclairage, yeux.
## Aucune de ces étapes n'est une invention — elles sont reprises telles quelles,
## y compris le générateur pseudo-aléatoire, pour que les créatures aient
## exactement l'allure qu'Arthur a déjà validée en jouant au prototype.
##
## **Déterminisme absolu.** La graine dérive de l'identifiant et du nom de
## l'espèce, par la même fonction de hachage FNV-1a que le prototype. PILINE a
## toujours strictement la même apparence, sur toutes les machines, à toutes les
## exécutions. C'est ce qui permet de traiter un sprite généré comme un asset.

## Côté de la grille de travail, en cases. Valeur du prototype.
const COTE_GRILLE := 22

## Côté du sprite produit, en pixels. Imposé par `ONESHOT.md` : toutes les
## créatures sont normalisées à 96×96 comme sur DS, même si l'algorithme n'en
## remplit qu'une partie. On cale donc l'algorithme sur la cible et non l'inverse.
const COTE_SPRITE := 96

## 22 cases de 4 pixels donnent 88 : le reste part en marge, également répartie.
## Un facteur entier, sans quoi le pixel art baverait.
const PIXELS_PAR_CASE := 4

enum Face {
	AVANT,
	ARRIERE,
}

## Morphologies du prototype. `rx`/`ry` étirent l'ellipse, `bias` la gonfle ou la
## creuse, `noise` décide de sa dentelure.
const MORPHOLOGIES := {
	&"round": {"rx": 0.80, "ry": 0.80, "bias": 0.06, "noise": 0.44},
	&"tall": {"rx": 0.58, "ry": 0.98, "bias": 0.04, "noise": 0.42},
	&"wide": {"rx": 1.00, "ry": 0.62, "bias": 0.08, "noise": 0.46},
	&"blocky": {"rx": 0.86, "ry": 0.86, "bias": 0.16, "noise": 0.52},
	&"spiky": {"rx": 0.84, "ry": 0.88, "bias": -0.06, "noise": 0.56},
	&"wisp": {"rx": 0.62, "ry": 0.94, "bias": -0.10, "noise": 0.50},
}

## Codes de matière posés par la passe d'éclairage.
const VIDE := 0
const BASE := 1
const OMBRE := 2
const LUMIERE := 3
const CONTOUR := 4
const OEIL := 5
const PUPILLE := 6

## Écarts de teinte appliqués à la couleur du substrat.
const ECART_OMBRE := 0.34
const ECART_LUMIERE := 0.34
const ECART_CONTOUR := 0.72

## Cible des assombrissements : le fond sombre du jeu, pas le noir pur, qui
## donnerait des contours morts.
const NOIR_DU_JEU := Color("#101018")

const COULEUR_OEIL := Color("#F0F4F8")
const COULEUR_PUPILLE := Color("#20202A")


## Construit la texture d'une espèce. Appeler au démarrage et garder le résultat :
## la génération est bon marché mais pas gratuite, et n'a aucune raison de tomber
## au milieu d'un combat.
static func fabriquer(espece: SpeciesData, face: Face = Face.AVANT) -> ImageTexture:
	var matiere := _matiere(espece)
	var palette := _palette(Substrat.couleur(espece.substrat_primaire))
	return ImageTexture.create_from_image(_peindre(matiere, palette, face))


## Grille de codes de matière, `COTE_GRILLE` × `COTE_GRILLE`.
static func _matiere(espece: SpeciesData) -> Array:
	var forme: Dictionary = MORPHOLOGIES.get(espece.forme, MORPHOLOGIES[&"round"])
	var hasard := _HasardDuPrototype.new(
		_hachage("%s|%s" % [espece.identifiant(), espece.nom])
	)

	# `COTE_GRILLE` vaut 22 : la division tombe juste, mais l'écrire explicitement
	# évite un avertissement de division entière que le mode debug remonte.
	var moitie := int(COTE_GRILLE / 2.0)
	var demi := _masque(forme, hasard, moitie)
	demi = _lisser(demi, moitie)
	var pleine := _refleter(demi, moitie)
	_retirer_les_isoles(pleine)

	var codes := _eclairer(pleine)
	_poser_les_yeux(codes, pleine, hasard, moitie)
	return codes


## Masque elliptique bruité : la probabilité qu'une case soit pleine décroît avec
## la distance au centre. C'est ce qui donne une silhouette plutôt qu'un nuage.
static func _masque(forme: Dictionary, hasard: _HasardDuPrototype, moitie: int) -> Array:
	var centre_y := COTE_GRILLE * 0.52
	var rayon_x := float(moitie) * float(forme["rx"])
	var rayon_y := (COTE_GRILLE / 2.0) * float(forme["ry"])
	var biais := float(forme["bias"])
	var bruit := float(forme["noise"])

	var demi := []
	for y in COTE_GRILLE:
		var ligne := []
		for x in moitie:
			var dx := float(moitie - 1 - x) / rayon_x
			var dy := (float(y) - centre_y) / rayon_y
			var probabilite := 1.0 - sqrt(dx * dx + dy * dy) + biais
			ligne.append(1 if hasard.suivant() < probabilite * (1.0 + bruit) else 0)
		demi.append(ligne)
	return demi


## Trois passes d'automate cellulaire. Une case naît à 5 voisines pleines, meurt à
## 2 ou moins, ne bouge pas entre les deux. Hors grille compte pour vide, sauf
## au-delà de l'axe de symétrie, où la case se voit dans son propre miroir.
static func _lisser(demi: Array, moitie: int) -> Array:
	var courante := demi
	for _passe in 3:
		var suivante := []
		for y in COTE_GRILLE:
			suivante.append((courante[y] as Array).duplicate())

		for y in COTE_GRILLE:
			for x in moitie:
				var voisines := 0
				for dy: int in [-1, 0, 1]:
					for dx: int in [-1, 0, 1]:
						if dx == 0 and dy == 0:
							continue
						var yy := y + dy
						var xx := x + dx
						if yy < 0 or yy >= COTE_GRILLE or xx < 0:
							continue
						voisines += courante[yy][moitie - 1] if xx >= moitie else courante[yy][xx]

				if voisines >= 5:
					suivante[y][x] = 1
				elif voisines <= 2:
					suivante[y][x] = 0

		courante = suivante
	return courante


static func _refleter(demi: Array, moitie: int) -> Array:
	var pleine := []
	for y in COTE_GRILLE:
		var ligne := []
		ligne.resize(COTE_GRILLE)
		ligne.fill(0)
		for x in moitie:
			ligne[x] = demi[y][x]
			ligne[COTE_GRILLE - 1 - x] = demi[y][x]
		pleine.append(ligne)
	return pleine


## Un pixel sans aucun voisin orthogonal est du bruit, pas une patte.
static func _retirer_les_isoles(pleine: Array) -> void:
	var isoles := []
	for y in COTE_GRILLE:
		for x in COTE_GRILLE:
			if pleine[y][x] == 0:
				continue
			var voisines := (
				_lire(pleine, x, y - 1) + _lire(pleine, x, y + 1)
				+ _lire(pleine, x - 1, y) + _lire(pleine, x + 1, y)
			)
			if voisines == 0:
				isoles.append(Vector2i(x, y))

	for case in isoles:
		pleine[case.y][case.x] = 0


## Éclairage : lumière en haut à gauche, ombre en bas à droite, contour sur le
## vide qui touche la silhouette. Une lumière fixe suffit et se lit mieux qu'un
## rendu correct — c'est la convention du pixel art de cette époque.
static func _eclairer(pleine: Array) -> Array:
	var codes := []
	for y in COTE_GRILLE:
		var ligne := []
		ligne.resize(COTE_GRILLE)
		ligne.fill(VIDE)
		codes.append(ligne)

	for y in COTE_GRILLE:
		for x in COTE_GRILLE:
			if pleine[y][x] != 0:
				var haut := _lire(pleine, x, y - 1)
				var bas := _lire(pleine, x, y + 1)
				var gauche := _lire(pleine, x - 1, y)
				var droite := _lire(pleine, x + 1, y)
				if haut == 0 and gauche == 0:
					codes[y][x] = LUMIERE
				elif bas == 0 or droite == 0:
					codes[y][x] = OMBRE
				else:
					codes[y][x] = BASE
				continue

			var autour := 0
			for dy: int in [-1, 0, 1]:
				for dx: int in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					autour += _lire(pleine, x + dx, y + dy)
			if autour > 0:
				codes[y][x] = CONTOUR

	return codes


## Les yeux se posent sur la première ligne assez large du tiers supérieur : c'est
## ce qui fait qu'ils tombent sur la tête, quelle que soit la silhouette.
static func _poser_les_yeux(codes: Array, pleine: Array, hasard: _HasardDuPrototype, moitie: int) -> void:
	var ligne_des_yeux := -1
	for y in range(int(COTE_GRILLE * 0.22), int(COTE_GRILLE * 0.55)):
		var largeur := 0
		for x in COTE_GRILLE:
			largeur += pleine[y][x]
		if float(largeur) >= COTE_GRILLE * 0.42:
			ligne_des_yeux = y
			break

	if ligne_des_yeux <= 0:
		return

	var ecart := 2 + int(hasard.suivant() * 2.0)
	for x: int in [moitie - 1 - ecart, moitie + ecart]:
		if x < 0 or x >= COTE_GRILLE or codes[ligne_des_yeux][x] == VIDE:
			continue
		codes[ligne_des_yeux][x] = OEIL
		if ligne_des_yeux + 1 < COTE_GRILLE and codes[ligne_des_yeux + 1][x] != VIDE:
			codes[ligne_des_yeux + 1][x] = PUPILLE


static func _lire(grille: Array, x: int, y: int) -> int:
	if y < 0 or y >= COTE_GRILLE or x < 0 or x >= COTE_GRILLE:
		return 0
	return grille[y][x]


static func _palette(substrat: Color) -> Dictionary:
	return {
		BASE: substrat,
		OMBRE: substrat.lerp(NOIR_DU_JEU, ECART_OMBRE),
		LUMIERE: substrat.lerp(Color.WHITE, ECART_LUMIERE),
		CONTOUR: substrat.lerp(NOIR_DU_JEU, ECART_CONTOUR),
		OEIL: COULEUR_OEIL,
		PUPILLE: COULEUR_PUPILLE,
	}


## Reporte la grille de codes sur une image 96×96, chaque case en carré de 4×4,
## le tout centré. La face arrière est le miroir horizontal de la face avant :
## une créature vue de dos n'est pas une autre créature.
static func _peindre(codes: Array, palette: Dictionary, face: Face) -> Image:
	var image := Image.create_empty(COTE_SPRITE, COTE_SPRITE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))

	# 96 − 22 × 4 = 8, donc une marge de 4 de chaque côté. Division en flottant
	# pour la même raison que dans `_matiere()`.
	var marge := int((COTE_SPRITE - COTE_GRILLE * PIXELS_PAR_CASE) / 2.0)

	for y in COTE_GRILLE:
		for x in COTE_GRILLE:
			var code: int = codes[y][x]
			if code == VIDE:
				continue

			var colonne := COTE_GRILLE - 1 - x if face == Face.ARRIERE else x
			var origine := Vector2i(marge + colonne * PIXELS_PAR_CASE, marge + y * PIXELS_PAR_CASE)
			image.fill_rect(
				Rect2i(origine, Vector2i(PIXELS_PAR_CASE, PIXELS_PAR_CASE)),
				palette[code],
			)

	return image


## FNV-1a 32 bits, celui du prototype. Un hachage différent donnerait des
## créatures différentes de celles qu'Arthur a validées.
static func _hachage(texte: String) -> int:
	var h := 2166136261
	for code in texte.to_utf8_buffer():
		h = (h ^ code) & 0xFFFFFFFF
		h = (h * 16777619) & 0xFFFFFFFF
	return h


## Le générateur pseudo-aléatoire du prototype, porté bit à bit.
##
## `RandomNumberGenerator` de Godot ne conviendrait pas : sa suite est différente,
## donc les créatures le seraient aussi. Toute l'arithmétique est ramenée sur
## 32 bits non signés, comme le fait JavaScript par `| 0` et `>>> 0`.
class _HasardDuPrototype:
	extends RefCounted

	const MASQUE := 0xFFFFFFFF

	var _etat: int

	func _init(graine: int) -> void:
		_etat = graine & MASQUE

	func suivant() -> float:
		_etat = (_etat + 0x6D2B79F5) & MASQUE
		var t := ((_etat ^ (_etat >> 15)) * (1 | _etat)) & MASQUE
		t = (((t + (((t ^ (t >> 7)) * (61 | t)) & MASQUE)) & MASQUE) ^ t) & MASQUE
		return float((t ^ (t >> 14)) & MASQUE) / 4294967296.0
