extends SceneTree
## Écrit les 18 fichiers de `data/species/` depuis le tableau ci-dessous.
##
##     godot --headless --script tools/generer_especes.gd
##
## Pourquoi un générateur et pas 18 `.tres` écrits à la main : les statistiques
## à six valeurs sont **dérivées** des quatre du prototype par une règle, et une
## règle appliquée dix-huit fois à la main est une règle appliquée dix-sept fois.
## Le tableau reste la donnée d'origine, lisible et modifiable ; le fichier `.tres`
## en est la projection, écrite par Godot lui-même — donc toujours au bon format.
##
## Relancer le script après une modification du tableau réécrit tout. Les `.tres`
## sont versionnés : c'est le diff qui montre l'effet d'un rééquilibrage.

const DESTINATION := "res://data/species"

## Règle de répartition 4 → 6, validée par Arthur.
##
## Le prototype donne `[PV, ATK, DEF, VIT]`. L'attaque se scinde en physique et
## spéciale, la défense de même. La statistique vers laquelle le substrat penche
## prend `DOMINANTE`, l'autre `SECONDAIRE` ; PV et Vitesse ne bougent pas.
## SIGNAL, CALCUL et VIDE penchent vers le spécial ; CORPUS et CHAIR vers le
## physique. L'équilibre relatif du prototype est ainsi préservé.
const DOMINANTE := 1.15
const SECONDAIRE := 0.80

const SUBSTRATS_SPECIAUX := [
	Substrat.Type.SIGNAL,
	Substrat.Type.CALCUL,
	Substrat.Type.VIDE,
]

## Une ligne par espèce, dans l'ordre du prototype.
##
## `base4` reprend `[PV, ATK, DEF, VIT]` tel quel — c'est la seule donnée
## d'équilibrage réellement d'origine. `ev` désigne la statistique que l'espèce
## fait progresser chez qui la bat, et de combien.
##
## `courbe` suit une règle simple : une lignée d'évolution partage sa courbe de
## bout en bout — sans quoi l'expérience accumulée avant l'évolution
## correspondrait à un autre niveau après. Les espèces sans évolution prennent la
## courbe moyenne-rapide, ABYSSE la lente qu'appelle sa puissance.
const ESPECES := [
	{
		"id": "piline", "nom": "PILINE", "substrat": Substrat.Type.SIGNAL,
		"base4": [42, 48, 38, 58], "capture": 190, "xp": 62, "forme": "round",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.VIT, 1],
		"evolution": {"vers": "relaix", "niveau": 16},
		"apprentissage": [[1, "impulsion"], [1, "porteuse"], [9, "affutage"], [14, "decharge"], [19, "saturation"]],
		"carnet": "Balise domestique devenue autonome. Continue d'annoncer une météo qui n'existe plus.",
	},
	{
		"id": "relaix", "nom": "RELAIX", "substrat": Substrat.Type.SIGNAL,
		"base4": [66, 70, 58, 80], "capture": 60, "xp": 150, "forme": "tall",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.ATK_SPE, 2],
		"evolution": {},
		"apprentissage": [[1, "porteuse"], [1, "decharge"], [19, "saturation"], [26, "affutage"]],
		"carnet": "Relaie tout ce qu'elle capte, y compris ce qu'on ne lui a pas dit.",
	},
	{
		"id": "echo9", "nom": "ECHO-9", "substrat": Substrat.Type.SIGNAL,
		"base4": [50, 55, 45, 66], "capture": 150, "xp": 78, "forme": "wide",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.VIT, 1],
		"evolution": {},
		"apprentissage": [[1, "porteuse"], [1, "impulsion"], [13, "decharge"], [20, "saturation"]],
		"carnet": "Répond aux questions avec la question précédente. Personne n'a corrigé le décalage.",
	},
	{
		"id": "sursaut", "nom": "SURSAUT", "substrat": Substrat.Type.SIGNAL,
		"base4": [45, 62, 36, 74], "capture": 140, "xp": 82, "forme": "spiky",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.VIT, 1],
		"evolution": {},
		"apprentissage": [[1, "porteuse"], [1, "affutage"], [15, "decharge"], [21, "saturation"]],
		"carnet": "N'existe que par intermittence. Entre deux apparitions, on ignore où elle est.",
	},
	{
		"id": "tesselle", "nom": "TESSELLE", "substrat": Substrat.Type.CALCUL,
		"base4": [44, 44, 50, 46], "capture": 190, "xp": 63, "forme": "blocky",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.DEF_SPE, 1],
		"evolution": {"vers": "matrice", "niveau": 16},
		"apprentissage": [[1, "impulsion"], [1, "iteration"], [10, "blindage"], [14, "decharge"], [19, "bruteforce"]],
		"carnet": "Recalcule la même opération sans fin. Le résultat change un peu à chaque fois.",
	},
	{
		"id": "matrice", "nom": "MATRICE", "substrat": Substrat.Type.CALCUL,
		"base4": [70, 66, 74, 60], "capture": 58, "xp": 152, "forme": "blocky",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.DEF_SPE, 2],
		"evolution": {},
		"apprentissage": [[1, "iteration"], [1, "decharge"], [19, "bruteforce"], [27, "blindage"]],
		"carnet": "Ne raisonne plus, elle énumère. Elle est arrivée au bout d'un espace que personne n'avait borné.",
	},
	{
		"id": "boucleur", "nom": "BOUCLEUR", "substrat": Substrat.Type.CALCUL,
		"base4": [58, 52, 60, 42], "capture": 155, "xp": 76, "forme": "round",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.DEF_SPE, 1],
		"evolution": {},
		"apprentissage": [[1, "iteration"], [1, "blindage"], [14, "decharge"], [22, "bruteforce"]],
		"carnet": "Coincé dans un raisonnement circulaire depuis onze mois. Il a l'air serein.",
	},
	{
		"id": "glosse", "nom": "GLOSSE", "substrat": Substrat.Type.CORPUS,
		"base4": [50, 42, 52, 40], "capture": 185, "xp": 64, "forme": "wide",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.DEF, 1],
		"evolution": {"vers": "corpulex", "niveau": 18},
		"apprentissage": [[1, "impulsion"], [1, "extrait"], [11, "blindage"], [15, "decharge"], [21, "ingestion"]],
		"carnet": "Commente ce qu'elle voit dans une langue dont il ne reste aucun locuteur.",
	},
	{
		"id": "corpulex", "nom": "CORPULEX", "substrat": Substrat.Type.CORPUS,
		"base4": [80, 64, 80, 44], "capture": 55, "xp": 158, "forme": "wide",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.DEF, 2],
		"evolution": {},
		"apprentissage": [[1, "extrait"], [1, "decharge"], [21, "ingestion"], [28, "blindage"]],
		"carnet": "Contient plus de texte que la ville n'en a jamais produit. En redemande.",
	},
	{
		"id": "palimpse", "nom": "PALIMPSE", "substrat": Substrat.Type.CORPUS,
		"base4": [62, 50, 66, 38], "capture": 150, "xp": 80, "forme": "tall",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.DEF, 1],
		"evolution": {},
		"apprentissage": [[1, "extrait"], [1, "blindage"], [16, "decharge"], [23, "ingestion"]],
		"carnet": "Chaque couche efface la précédente. Elle ne se souvient que de la dernière.",
	},
	{
		"id": "rature", "nom": "RATURE", "substrat": Substrat.Type.CORPUS,
		"base4": [54, 58, 48, 52], "capture": 160, "xp": 74, "forme": "spiky",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.ATK, 1],
		"evolution": {},
		"apprentissage": [[1, "extrait"], [1, "impulsion"], [14, "decharge"], [20, "ingestion"]],
		"carnet": "Supprime les phrases qu'elle juge fausses. Sa marge d'erreur est inconnue.",
	},
	{
		"id": "sangline", "nom": "SANGLINE", "substrat": Substrat.Type.CHAIR,
		"base4": [48, 54, 42, 50], "capture": 185, "xp": 65, "forme": "round",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.ATK, 1],
		"evolution": {"vers": "vivarde", "niveau": 16},
		"apprentissage": [[1, "impulsion"], [1, "griffure"], [10, "affutage"], [14, "decharge"], [19, "ruee"]],
		"carnet": "Un corps prêté, une conduite empruntée. Le montage tient, on ne sait pas comment.",
	},
	{
		"id": "vivarde", "nom": "VIVARDE", "substrat": Substrat.Type.CHAIR,
		"base4": [72, 76, 62, 64], "capture": 58, "xp": 155, "forme": "spiky",
		"courbe": ExpCurve.Courbe.MOYENNE_LENTE, "ev": [Stats.Type.ATK, 2],
		"evolution": {},
		"apprentissage": [[1, "griffure"], [1, "decharge"], [19, "ruee"], [26, "affutage"]],
		"carnet": "La seule qui respire vraiment. Elle n'en tire aucun avantage.",
	},
	{
		"id": "pouls", "nom": "POULS", "substrat": Substrat.Type.CHAIR,
		"base4": [60, 56, 50, 58], "capture": 155, "xp": 78, "forme": "round",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.ATK, 1],
		"evolution": {},
		"apprentissage": [[1, "griffure"], [1, "impulsion"], [15, "decharge"], [22, "ruee"]],
		"carnet": "Bat au rythme de la personne la plus proche. S'arrête quand on s'éloigne.",
	},
	{
		"id": "nulle", "nom": "NULLE", "substrat": Substrat.Type.VIDE,
		"base4": [40, 50, 40, 64], "capture": 120, "xp": 84, "forme": "wisp",
		"courbe": ExpCurve.Courbe.LENTE, "ev": [Stats.Type.VIT, 1],
		"evolution": {"vers": "abysse", "niveau": 20},
		"apprentissage": [[1, "impulsion"], [1, "derive"], [12, "affutage"], [17, "decharge"], [23, "effacement"]],
		"carnet": "Aucune fonction identifiable. Aucun journal d'exécution. Elle est là.",
	},
	{
		"id": "abysse", "nom": "ABYSSE", "substrat": Substrat.Type.VIDE,
		"base4": [68, 82, 58, 86], "capture": 40, "xp": 172, "forme": "tall",
		"courbe": ExpCurve.Courbe.LENTE, "ev": [Stats.Type.ATK_SPE, 3],
		"evolution": {},
		"apprentissage": [[1, "derive"], [1, "decharge"], [23, "effacement"], [30, "affutage"]],
		"carnet": "Ce qui reste quand on retire l'objectif, la consigne et la personne qui écoutait.",
	},
	{
		"id": "zeroun", "nom": "ZERO-UN", "substrat": Substrat.Type.VIDE,
		"base4": [52, 60, 44, 70], "capture": 130, "xp": 80, "forme": "blocky",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.VIT, 1],
		"evolution": {},
		"apprentissage": [[1, "derive"], [1, "impulsion"], [15, "decharge"], [21, "effacement"]],
		"carnet": "Oscille entre deux états sans jamais s'arrêter sur l'un. On la croit indécise. Non.",
	},
	{
		"id": "ombrage", "nom": "OMBRAGE", "substrat": Substrat.Type.VIDE,
		"base4": [56, 64, 48, 60], "capture": 135, "xp": 82, "forme": "wisp",
		"courbe": ExpCurve.Courbe.MOYENNE_RAPIDE, "ev": [Stats.Type.ATK_SPE, 1],
		"evolution": {},
		"apprentissage": [[1, "derive"], [1, "affutage"], [16, "decharge"], [22, "effacement"]],
		"carnet": "Occupe l'espace qu'une instance effacée laissait vide. N'a rien demandé.",
	},
]


func _initialize() -> void:
	var dossier := DirAccess.open("res://data")
	if dossier != null and not dossier.dir_exists("species"):
		dossier.make_dir("species")

	var ecrits := 0
	for description: Dictionary in ESPECES:
		if _ecrire(description):
			ecrits += 1

	print("%d espèces écrites dans %s" % [ecrits, DESTINATION])
	quit(0 if ecrits == ESPECES.size() else 1)


func _ecrire(description: Dictionary) -> bool:
	var espece := SpeciesData.new()
	espece.nom = StringName(description["nom"])
	espece.substrat_primaire = description["substrat"]
	espece.stats_base = _repartir(description["base4"], description["substrat"])
	espece.taux_capture = description["capture"]
	espece.xp_base = description["xp"]
	espece.courbe = description["courbe"]
	espece.evs_rapportes = _evs(description["ev"])
	espece.forme = StringName(description["forme"])
	espece.carnet = description["carnet"]

	var apprentissage := []
	for entree: Array in description["apprentissage"]:
		apprentissage.append([int(entree[0]), StringName(entree[1])])
	espece.apprentissage = apprentissage

	var evolution: Dictionary = description["evolution"]
	if not evolution.is_empty():
		var etape := EvolutionData.new()
		etape.condition = EvolutionData.Condition.NIVEAU
		etape.vers = StringName(evolution["vers"])
		etape.niveau = int(evolution["niveau"])
		espece.evolutions = [etape]

	var chemin := "%s/%s.tres" % [DESTINATION, description["id"]]
	var erreur := ResourceSaver.save(espece, chemin)
	if erreur != OK:
		printerr("écriture impossible de %s (%s)" % [chemin, error_string(erreur)])
		return false
	return true


## Applique la règle de répartition. Les PV et la Vitesse traversent inchangés :
## ils n'ont pas d'équivalent physique/spécial à scinder.
func _repartir(base4: Array, substrat: Substrat.Type) -> PackedInt32Array:
	var penche_special := SUBSTRATS_SPECIAUX.has(substrat)
	var attaque: float = base4[1]
	var defense: float = base4[2]

	var facteur_physique := SECONDAIRE if penche_special else DOMINANTE
	var facteur_special := DOMINANTE if penche_special else SECONDAIRE

	return PackedInt32Array([
		base4[0],
		roundi(attaque * facteur_physique),
		roundi(defense * facteur_physique),
		roundi(attaque * facteur_special),
		roundi(defense * facteur_special),
		base4[3],
	])


func _evs(gain: Array) -> PackedInt32Array:
	var rendus := PackedInt32Array([0, 0, 0, 0, 0, 0])
	rendus[int(gain[0])] = int(gain[1])
	return rendus
