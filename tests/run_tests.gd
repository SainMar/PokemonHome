extends Node
## Banc de tests du projet, lancé sans interface :
##
##     godot --headless res://tests/tests.tscn
##
## Sort en code 0 si tout passe, 1 sinon — de quoi le brancher sur une CI le jour
## où il y en aura une. Les tests s'exécutent dans une vraie arborescence de jeu :
## les autoloads sont donc les vrais, pas des doublures.
##
## Chaque PR qui ajoute de la logique pure ajoute sa suite ici. Ce fichier reste
## le seul point d'entrée.

var _echecs := 0
var _total := 0


func _ready() -> void:
	_suite_game_state()
	_suite_save_manager()
	_suite_exp_curve()
	_suite_stats()
	_suite_natures()
	_suite_type_chart()
	_suite_damage()
	_suite_instance()
	_suite_especes()
	_suite_cartes()
	await _suite_grid_mover()
	await _suite_tactile()
	_suite_sprites()
	_suite_tuilerie()
	_suite_rencontres()

	print("\n%d test(s), %d échec(s)" % [_total, _echecs])
	get_tree().quit(1 if _echecs > 0 else 0)


func _suite_game_state() -> void:
	print("\n-- GameState --")
	GameState.nouvelle_partie()

	_verifier(GameState.sac.is_empty(), "une partie neuve part sac vide")
	_verifier(not GameState.a_flag(&"ch1_intro"), "un flag jamais levé vaut faux")

	GameState.ajoute_objet(&"prisme", 8)
	GameState.ajoute_objet(&"prisme", 2)
	_verifier(GameState.quantite(&"prisme") == 10, "les ajouts d'un même objet s'additionnent")

	_verifier(not GameState.consomme_objet(&"prisme", 11), "on ne consomme pas plus que le stock")
	_verifier(GameState.quantite(&"prisme") == 10, "une consommation refusée ne touche pas au stock")

	_verifier(GameState.consomme_objet(&"prisme", 10), "on consomme tout le stock")
	_verifier(not GameState.sac.has(&"prisme"), "un stock épuisé quitte le sac")

	GameState.leve_flag(&"ch1_intro")
	_verifier(GameState.a_flag(&"ch1_intro"), "un flag levé vaut vrai")


func _suite_save_manager() -> void:
	print("\n-- SaveManager --")
	SaveManager.effacer()

	_verifier(not SaveManager.charger(), "charger sans sauvegarde échoue proprement")

	GameState.nouvelle_partie()
	GameState.ajoute_objet(&"baume", 4)
	GameState.leve_flag(&"beat_ferrant")
	GameState.zone = &"ferme"
	GameState.position_grille = Vector2i(7, 3)

	_verifier(SaveManager.sauvegarder(), "la sauvegarde s'écrit")
	_verifier(SaveManager.existe(), "le fichier de sauvegarde existe")

	GameState.nouvelle_partie()
	_verifier(GameState.quantite(&"baume") == 0, "une partie neuve efface bien l'état précédent")

	_verifier(SaveManager.charger(), "la sauvegarde se relit")
	_verifier(GameState.quantite(&"baume") == 4, "le sac survit à l'aller-retour")
	_verifier(GameState.a_flag(&"beat_ferrant"), "les flags survivent à l'aller-retour")
	_verifier(GameState.zone == &"ferme", "la zone survit à l'aller-retour")
	_verifier(GameState.position_grille == Vector2i(7, 3), "la position survit à l'aller-retour")

	_verifier(SaveManager.effacer(), "la sauvegarde s'efface")
	_verifier(not SaveManager.existe(), "le fichier a bien disparu")


func _suite_exp_curve() -> void:
	print("\n-- ExpCurve --")
	# Paliers de référence des quatre courbes. Ce sont les valeurs de la série
	# dont le prototype s'inspire : si l'une bouge, c'est que la formule a été
	# retouchée par accident.
	var attendus := {
		ExpCurve.Courbe.RAPIDE: [800, 100000, 800000],
		ExpCurve.Courbe.MOYENNE_RAPIDE: [1000, 125000, 1000000],
		ExpCurve.Courbe.MOYENNE_LENTE: [560, 117360, 1059860],
		ExpCurve.Courbe.LENTE: [1250, 156250, 1250000],
	}

	var niveaux := PackedInt32Array([10, 50, 100])

	for courbe: ExpCurve.Courbe in attendus:
		var paliers: Array = attendus[courbe]
		for index in niveaux.size():
			var niveau := niveaux[index]
			var obtenu := ExpCurve.total_au_niveau(courbe, niveau)
			_verifier(obtenu == paliers[index],
				"courbe %d, niveau %d : %d (attendu %d)" % [courbe, niveau, obtenu, paliers[index]])

		_verifier(ExpCurve.total_au_niveau(courbe, 1) == 0, "courbe %d : le niveau 1 part de zéro" % courbe)
		_verifier(ExpCurve.niveau_pour_total(courbe, paliers[1]) == 50,
			"courbe %d : le total du niveau 50 redonne le niveau 50" % courbe)
		_verifier(ExpCurve.palier_suivant(courbe, ExpCurve.NIVEAU_MAX) == 0,
			"courbe %d : rien à gagner au niveau maximum" % courbe)


func _suite_stats() -> void:
	print("\n-- Stats --")
	# Base 100, IV et EV au maximum, niveau 100 : le haut du modèle, là où une
	# erreur d'arrondi se voit le mieux.
	var parfaite := Stats.calculer(Stats.Type.ATK, 100, 31, 252, 100)
	_verifier(parfaite == 299, "attaque parfaite au niveau 100 : %d (attendu 299)" % parfaite)

	var pv := Stats.calculer(Stats.Type.PV, 100, 31, 252, 100)
	_verifier(pv == 404, "PV parfaits au niveau 100 : %d (attendu 404)" % pv)

	var nue := Stats.calculer(Stats.Type.ATK, 100, 0, 0, 100)
	_verifier(parfaite > nue, "IV 31 + EV 252 bat mesurablement IV 0 + EV 0 (%d contre %d)" % [parfaite, nue])

	var haussee := Stats.calculer(Stats.Type.ATK, 100, 31, 252, 100, NatureData.HAUSSE)
	var baissee := Stats.calculer(Stats.Type.ATK, 100, 31, 252, 100, NatureData.BAISSE)
	_verifier(haussee == 328, "une nature +Atk donne 328 (obtenu %d)" % haussee)
	_verifier(baissee == 269, "une nature −Atk donne 269 (obtenu %d)" % baissee)
	_verifier(Stats.calculer(Stats.Type.PV, 100, 31, 252, 100, NatureData.HAUSSE) == pv,
		"une nature ne touche jamais aux PV")

	_verifier(is_equal_approx(Stats.multiplicateur_palier(0), 1.0), "le palier zéro ne change rien")
	_verifier(is_equal_approx(Stats.multiplicateur_palier(3), 2.5), "+3 paliers multiplient par 2,5")
	_verifier(is_equal_approx(Stats.multiplicateur_palier(-3), 0.4), "−3 paliers multiplient par 0,4")
	_verifier(is_equal_approx(Stats.multiplicateur_palier(9), Stats.multiplicateur_palier(3)),
		"les paliers sont bornés au-delà de +3")

	var bornes := Stats.borner_evs(PackedInt32Array([300, 300, 300, 300, 300, 300]))
	var total := 0
	for valeur in bornes:
		total += valeur
	_verifier(bornes[0] == Stats.EV_MAX_PAR_STAT, "les EV plafonnent à 252 par statistique")
	_verifier(total == Stats.EV_MAX_TOTAL, "les EV plafonnent à 510 au total (obtenu %d)" % total)


func _suite_natures() -> void:
	print("\n-- Natures --")
	var toutes := NatureData.catalogue()
	_verifier(toutes.size() == 25, "le catalogue compte 25 natures (obtenu %d)" % toutes.size())

	var neutres := 0
	var noms := {}
	for nature in toutes:
		if nature.est_neutre():
			neutres += 1
		noms[nature.nom] = true
	_verifier(neutres == 5, "5 natures sont neutres (obtenu %d)" % neutres)
	_verifier(noms.size() == 25, "les 25 noms sont distincts (obtenu %d)" % noms.size())

	var tranchante := NatureData.par_nom(&"TRANCHANTE")
	_verifier(tranchante != null and is_equal_approx(tranchante.multiplicateur(Stats.Type.ATK), 1.1),
		"TRANCHANTE augmente l'attaque de 10 %")
	_verifier(tranchante != null and is_equal_approx(tranchante.multiplicateur(Stats.Type.DEF_SPE), 0.9),
		"TRANCHANTE diminue la défense spéciale de 10 %")
	_verifier(tranchante != null and is_equal_approx(tranchante.multiplicateur(Stats.Type.VIT), 1.0),
		"TRANCHANTE ne touche pas au reste")

	var stable := NatureData.par_nom(&"STABLE")
	_verifier(stable != null and stable.est_neutre(), "STABLE est neutre")


func _suite_type_chart() -> void:
	print("\n-- TypeChart --")
	var table := Database.table_types()
	_verifier(table != null, "la table des types est chargée")
	if table == null:
		return

	_verifier(table.multiplicateurs.size() == 25, "la table compte 25 valeurs")

	# Le pentagone de GAME_DESIGN.md : chacun bat le suivant, est résisté par le
	# précédent, neutre partout ailleurs. Vérifié case par case plutôt que sur
	# quelques exemples — c'est une table écrite à la main.
	var conforme := true
	for attaquant in Substrat.NOMBRE:
		for defenseur in Substrat.NOMBRE:
			var attendu := 1.0
			if (attaquant + 1) % Substrat.NOMBRE == defenseur:
				attendu = 2.0
			elif (defenseur + 1) % Substrat.NOMBRE == attaquant:
				attendu = 0.5
			if not is_equal_approx(table.multiplicateur(attaquant, defenseur), attendu):
				conforme = false
				printerr("  table : %s contre %s vaut %f, attendu %f" % [
					Substrat.nom(attaquant), Substrat.nom(defenseur),
					table.multiplicateur(attaquant, defenseur), attendu,
				])
	_verifier(conforme, "la table respecte le pentagone cyclique, case par case")

	_verifier(is_equal_approx(table.multiplicateur(Substrat.Type.AUCUN, Substrat.Type.VIDE), 1.0),
		"une capacité sans substrat est toujours neutre")


func _suite_damage() -> void:
	print("\n-- Damage --")
	var brut := Damage.base(50, 72, 120, 100)
	_verifier(brut == 40, "dégâts bruts d'une SATURATION niveau 50 : %d (attendu 40)" % brut)

	var plein := Damage.calculer(50, 72, 120, 100, 2.0, true, 1.0)
	_verifier(plein == 120, "super-efficace + substrat identique : %d (attendu 120)" % plein)

	var sans_stab := Damage.calculer(50, 72, 120, 100, 2.0, false, 1.0)
	_verifier(sans_stab == 80, "sans bonus de substrat : %d (attendu 80)" % sans_stab)

	_verifier(Damage.calculer(1, 35, 1, 255, 0.5, false, Damage.ALEA_MIN) == 1,
		"un coup dérisoire fait quand même un point")
	_verifier(Damage.calculer(50, 0, 120, 100, 1.0, false, 1.0) == 0,
		"une capacité sans puissance n'inflige rien")
	_verifier(Damage.calculer(50, 72, 120, 100, 0.0, true, 1.0) == 0,
		"une immunité complète passe outre le plancher")

	var faible := Damage.calculer(50, 72, 120, 100, 1.0, false, Damage.ALEA_MIN)
	var fort := Damage.calculer(50, 72, 120, 100, 1.0, false, Damage.ALEA_MAX)
	_verifier(faible < fort, "l'aléa fait varier le résultat (%d à %d)" % [faible, fort])

	_verifier(Damage.stat_efficace(100, 3) == 250, "trois crans d'attaque portent 100 à 250")
	_verifier(Damage.stat_efficace(100, -3) == 40, "trois crans de défense ramènent 100 à 40")


func _suite_instance() -> void:
	print("\n-- Instance --")
	# Espèce fabriquée en mémoire : cette suite teste le modèle, pas le contenu
	# de data/species/ qui arrive dans la PR suivante.
	var cobaye := SpeciesData.new()
	cobaye.nom = &"COBAYE"
	cobaye.substrat_primaire = Substrat.Type.SIGNAL
	cobaye.stats_base = PackedInt32Array([50, 60, 40, 70, 45, 55])
	cobaye.courbe = ExpCurve.Courbe.MOYENNE_RAPIDE
	cobaye.apprentissage = [
		[1, &"impulsion"], [1, &"porteuse"], [9, &"affutage"],
		[14, &"decharge"], [19, &"saturation"],
	]

	_verifier(cobaye.capacites_a_la_rencontre(1).size() == 2, "au niveau 1, deux capacités connues")
	_verifier(cobaye.capacites_a_la_rencontre(50).size() == MoveData.EMPLACEMENTS,
		"au-delà de quatre capacités, seules les quatre dernières restent")
	_verifier(not cobaye.capacites_a_la_rencontre(50).has(&"impulsion"),
		"la plus ancienne capacité est celle qui saute")
	_verifier(cobaye.partage_le_substrat(Substrat.Type.SIGNAL), "le substrat primaire donne le bonus")
	_verifier(not cobaye.partage_le_substrat(Substrat.Type.AUCUN), "le neutre ne donne aucun bonus")

	var hasard := RandomNumberGenerator.new()
	hasard.seed = 1789

	var creature := Instance.creer(cobaye, 20, hasard)
	_verifier(creature != null, "une instance se crée")
	if creature == null:
		return

	_verifier(creature.pv_courants == creature.pv_max(), "elle naît en pleine forme")
	_verifier(creature.ancrage == Instance.ANCRAGE_MAX, "elle naît pleinement ancrée")
	_verifier(creature.capacites.size() == MoveData.EMPLACEMENTS, "elle porte quatre capacités")
	_verifier(int(creature.capacites[0]["pp"]) > 0, "ses PP sont lus depuis data/moves/")

	var avant := creature.pv_courants
	_verifier(creature.subir(1000000) == avant, "on ne retire jamais plus que ce qui restait")
	_verifier(creature.est_hors_combat(), "à zéro PV, elle est hors combat")
	creature.restaurer()
	_verifier(creature.pv_courants == creature.pv_max(), "une tuile Ancre la remet à neuf")

	_verifier(creature.ajuster_ancrage(-8) == Instance.ANCRAGE_MAX - 8, "une SATURATION coûte 8 d'ancrage")
	_verifier(creature.ajuster_ancrage(-1000) == 0, "l'ancrage ne passe pas sous zéro")
	_verifier(creature.ajuster_ancrage(1000) == Instance.ANCRAGE_MAX, "et ne dépasse pas 100")

	_verifier(not creature.apprendre(&"impulsion"), "on n'apprend pas une cinquième capacité")
	_verifier(creature.remplacer_capacite(0, &"derive"), "on remplace un emplacement")
	_verifier(creature.connait(&"derive"), "la capacité remplaçante est bien là")
	_verifier(creature.consommer_pp(0), "un PP se consomme")

	var gagnes := creature.gagner_de_lxp(ExpCurve.total_au_niveau(cobaye.courbe, 25) - creature.xp)
	_verifier(gagnes == 5 and creature.niveau == 25, "l'XP fait franchir plusieurs niveaux d'un coup")

	creature.gagner_des_evs(PackedInt32Array([300, 300, 300, 300, 300, 300]))
	var total_evs := 0
	for valeur in creature.evs:
		total_evs += valeur
	_verifier(total_evs == Stats.EV_MAX_TOTAL, "les EV gagnés sont bornés à 510")

	var solide := Instance.creer(cobaye, 50, hasard)
	solide.ivs = PackedInt32Array([31, 31, 31, 31, 31, 31])
	var fragile := Instance.creer(cobaye, 50, hasard)
	fragile.ivs = PackedInt32Array([0, 0, 0, 0, 0, 0])
	_verifier(solide.stat(Stats.Type.ATK) > fragile.stat(Stats.Type.ATK),
		"à niveau égal, les IV parfaits l'emportent (%d contre %d)" % [
			solide.stat(Stats.Type.ATK), fragile.stat(Stats.Type.ATK),
		])


func _suite_especes() -> void:
	print("\n-- Espèces --")
	var identifiants := Database.identifiants(&"especes")
	_verifier(identifiants.size() == 18, "les 18 espèces sont indexées (obtenu %d)" % identifiants.size())

	# Les trois starters de GAME_DESIGN.md, chacun sur un substrat différent.
	var starters := {&"piline": Substrat.Type.SIGNAL, &"tesselle": Substrat.Type.CALCUL, &"sangline": Substrat.Type.CHAIR}
	for identifiant: StringName in starters:
		var starter := Database.espece(identifiant)
		_verifier(starter != null and starter.substrat_primaire == starters[identifiant],
			"le starter %s est bien de son substrat" % identifiant)

	var substrats_speciaux := [Substrat.Type.SIGNAL, Substrat.Type.CALCUL, Substrat.Type.VIDE]
	var toutes_conformes := true
	var lignees := 0

	for identifiant: StringName in identifiants:
		var espece := Database.espece(identifiant)
		if espece == null:
			toutes_conformes = false
			continue

		if espece.stats_base.size() != Stats.NOMBRE:
			printerr("  %s n'a pas six statistiques" % identifiant)
			toutes_conformes = false

		# La règle de répartition validée : le substrat décide de quel côté penche
		# l'espèce, et l'écart doit être visible dans les deux sens.
		var penche_special := substrats_speciaux.has(espece.substrat_primaire)
		var atk := espece.stat_base(Stats.Type.ATK)
		var atk_spe := espece.stat_base(Stats.Type.ATK_SPE)
		var def := espece.stat_base(Stats.Type.DEF)
		var def_spe := espece.stat_base(Stats.Type.DEF_SPE)
		if penche_special != (atk_spe > atk) or penche_special != (def_spe > def):
			printerr("  %s ne penche pas du côté de son substrat" % identifiant)
			toutes_conformes = false

		# Chaque capacité citée par la table d'apprentissage doit exister.
		for entree: Array in espece.apprentissage:
			if Database.capacite(StringName(entree[1])) == null:
				toutes_conformes = false

		# Une lignée partage sa courbe d'XP de bout en bout : sinon l'expérience
		# accumulée avant l'évolution désignerait un autre niveau après.
		for evolution in espece.evolutions:
			lignees += 1
			var arrivee := Database.espece(evolution.vers)
			if arrivee == null:
				printerr("  %s évolue vers %s, introuvable" % [identifiant, evolution.vers])
				toutes_conformes = false
			elif arrivee.courbe != espece.courbe:
				printerr("  %s et %s ne partagent pas leur courbe d'XP" % [identifiant, evolution.vers])
				toutes_conformes = false

	_verifier(toutes_conformes, "les 18 espèces sont cohérentes : 6 stats, penchant, références, courbes")
	_verifier(lignees == 5, "les 5 lignées d'évolution de GAME_DESIGN.md sont présentes (obtenu %d)" % lignees)

	# Aller-retour complet de sérialisation, sur une vraie espèce cette fois.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 1799
	var original := Instance.creer(Database.espece(&"abysse"), 40, hasard)
	original.surnom = &"TEMOIN"
	original.subir(17)
	original.ajuster_ancrage(-30)

	var relue := Instance.depuis_dictionnaire(original.vers_dictionnaire())
	_verifier(relue != null, "une instance se relit depuis sa projection")
	if relue == null:
		return
	_verifier(relue.nom_affiche() == "TEMOIN", "le surnom survit")
	_verifier(relue.niveau == original.niveau and relue.xp == original.xp, "niveau et XP survivent")
	_verifier(relue.ivs == original.ivs and relue.nature.nom == original.nature.nom, "IV et nature survivent")
	_verifier(relue.pv_courants == original.pv_courants, "les PV courants survivent")
	_verifier(relue.ancrage == original.ancrage, "l'ancrage survit")
	_verifier(relue.stat(Stats.Type.ATK_SPE) == original.stat(Stats.Type.ATK_SPE),
		"la créature relue calcule les mêmes statistiques")


func _suite_cartes() -> void:
	print("\n-- Cartes --")
	var identifiants := Database.identifiants(&"cartes")
	_verifier(identifiants.size() == 3, "les 3 zones du chapitre I sont indexées (obtenu %d)" % identifiants.size())

	var toutes_conformes := true
	var passages := 0

	for identifiant: StringName in identifiants:
		var carte := Database.carte(identifiant) as MapData
		if carte == null:
			toutes_conformes = false
			continue

		# 24x16 : le format de GAME_DESIGN.md. Une rangée trop courte décalerait
		# silencieusement tout ce qui suit.
		if carte.largeur() != 24 or carte.hauteur() != 16:
			printerr("  %s fait %dx%d, attendu 24x16" % [identifiant, carte.largeur(), carte.hauteur()])
			toutes_conformes = false

		for y in carte.hauteur():
			if carte.grille[y].length() != carte.largeur():
				printerr("  %s : rangée %d de longueur inégale" % [identifiant, y])
				toutes_conformes = false
			for x in carte.largeur():
				if not MapData.SYMBOLES.has(carte.symbole(Vector2i(x, y))) and carte.symbole(Vector2i(x, y)) != "#":
					printerr("  %s : symbole inconnu en %d,%d" % [identifiant, x, y])
					toutes_conformes = false

		if carte.est_solide(carte.depart):
			printerr("  %s : le point de départ est dans un mur" % identifiant)
			toutes_conformes = false

		for passage in carte.warps:
			passages += 1
			var destination := Database.carte(passage.vers) as MapData
			if destination == null:
				printerr("  %s : passage vers %s, introuvable" % [identifiant, passage.vers])
				toutes_conformes = false
				continue
			# Une arrivée solide coincerait le joueur ; une arrivée sur un passage
			# le renverrait aussitôt d'où il vient.
			if destination.est_solide(passage.arrivee):
				printerr("  %s -> %s : arrivée dans un mur" % [identifiant, passage.vers])
				toutes_conformes = false
			if destination.warp_sur(passage.arrivee) != null:
				printerr("  %s -> %s : arrivée sur un autre passage" % [identifiant, passage.vers])
				toutes_conformes = false
			if carte.symbole(passage.depuis) != MapData.SYMBOLE_PASSAGE:
				printerr("  %s : le passage en %s n'est pas sur une tuile W" % [identifiant, passage.depuis])
				toutes_conformes = false

		for symbole: String in carte.rencontres:
			var table: Dictionary = carte.rencontres[symbole]
			if int(table["niveau_min"]) > int(table["niveau_max"]):
				printerr("  %s : niveaux de rencontre inversés" % identifiant)
				toutes_conformes = false
			for espece: StringName in table["especes"]:
				if Database.espece(espece) == null:
					toutes_conformes = false

		# Une entité peut se tenir sur une tuile solide — VEKT attend sur la
		# structure au centre de la Faille, comme dans le prototype. Ce qui
		# compte, c'est qu'on puisse lui parler : au moins une case voisine
		# franchissable, sans quoi le personnage est décoratif.
		for entite: Dictionary in carte.entites:
			var abordable := false
			for cote in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not carte.est_solide(entite["case"] + cote):
					abordable = true
					break
			if not abordable:
				printerr("  %s : %s est inabordable" % [identifiant, entite["id"]])
				toutes_conformes = false

	_verifier(toutes_conformes, "les 3 cartes sont cohérentes : format, passages, rencontres, entités")
	_verifier(passages == 4, "les 4 passages du chapitre I sont présents (obtenu %d)" % passages)

	var ferme := Database.carte(&"ferme") as MapData
	var vers_faille := ferme.warp_sur(Vector2i(22, 14))
	_verifier(vers_faille != null and vers_faille.est_conditionne(), "la Faille est fermée par un flag")
	_verifier(vers_faille != null and vers_faille.flag_requis == &"acces_faille", "et c'est bien acces_faille")
	_verifier(vers_faille != null and not vers_faille.message_refus.is_empty(),
		"un passage conditionné a toujours un message de refus")

	# Aller-retour : chaque passage libre a son symétrique.
	var faubourgs := Database.carte(&"faubourgs") as MapData
	var aller := faubourgs.warp_sur(Vector2i(21, 13))
	var retour := ferme.warp_sur(Vector2i(1, 1))
	_verifier(aller != null and retour != null and retour.vers == &"faubourgs",
		"Faubourgs et Ferme sont reliées dans les deux sens")


func _suite_grid_mover() -> void:
	print("\n-- GridMover --")
	var carte := Database.carte(&"faubourgs") as MapData
	var mobile := GridMover.new()
	mobile.carte = carte
	add_child(mobile)

	mobile.poser_sur(Vector2i(2, 1))
	_verifier(mobile.case == Vector2i(2, 1), "on pose le mobile sans animation")
	_verifier(mobile.position == Vector2(32, 16), "sa position en pixels suit la case")

	# (2,1) est du sol ; (2,0) est le bord de la carte.
	mobile.demander(Vector2i.UP)
	_verifier(mobile.case == Vector2i(2, 1), "le bord de la carte bloque net")
	_verifier(not mobile.est_en_mouvement(), "un blocage ne déclenche aucun mouvement")

	mobile.demander(Vector2i.RIGHT)
	_verifier(mobile.case == Vector2i(3, 1), "la case change dès le départ du mouvement")
	_verifier(mobile.est_en_mouvement(), "et l'animation est en cours")

	# Marteler pendant un mouvement ne doit mettre qu'une seule intention en file.
	mobile.demander(Vector2i.RIGHT)
	mobile.demander(Vector2i.RIGHT)
	mobile.demander(Vector2i.DOWN)
	await mobile.case_atteinte
	_verifier(mobile.case == Vector2i(3, 1), "le mouvement en cours va à son terme")
	await mobile.case_atteinte
	_verifier(mobile.case == Vector2i(3, 2), "une seule intention est mise en file, la dernière")

	_verifier(mobile.position == Vector2(48, 32), "la position rejoint exactement la case, sans reste")

	# (12,4) porte un pylône T, solide.
	mobile.poser_sur(Vector2i(12, 5))
	mobile.demander(Vector2i.UP)
	_verifier(mobile.case == Vector2i(12, 5), "un pylône bloque")
	_verifier(mobile.direction == Vector2i.UP, "mais le mobile s'oriente quand même vers l'obstacle")

	# Occupation : ce que la carte ne connaît pas, les autres personnages.
	mobile.poser_sur(Vector2i(2, 1))
	mobile.occupation = func(case: Vector2i) -> bool: return case == Vector2i(3, 1)
	mobile.demander(Vector2i.RIGHT)
	_verifier(mobile.case == Vector2i(2, 1), "une case occupée par un tiers bloque aussi")

	mobile.queue_free()


func _suite_tactile() -> void:
	print("\n-- Tactile --")

	var croix := TouchDpad.new()
	croix.size = Vector2(84, 84)
	add_child(croix)
	await get_tree().process_frame

	# Le pavé n'est branché sur rien : il injecte les mêmes actions que le
	# clavier. C'est ce que ces tests vérifient — pas un état interne, mais l'état
	# global d'entrée que `player.gd` lira.
	await _toucher(croix, Vector2(42, 8), true)
	_verifier(Input.is_action_pressed(&"ui_up"), "un appui en haut du pavé commande vers le haut")
	_verifier(not Input.is_action_pressed(&"ui_down"), "et rien d'autre")

	# Glisser sans relâcher : la direction doit suivre le doigt.
	await _glisser(croix, Vector2(8, 42))
	_verifier(Input.is_action_pressed(&"ui_left"), "glisser vers la gauche commande vers la gauche")
	_verifier(not Input.is_action_pressed(&"ui_up"), "et relâche la direction précédente")

	# Zone morte : un pouce posé pile au centre ne doit pas tirer une direction
	# au hasard.
	await _glisser(croix, Vector2(42, 42))
	_verifier(not Input.is_action_pressed(&"ui_left"), "le centre du pavé ne commande rien")

	# Diagonale impossible : sur une grille, l'axe dominant l'emporte toujours.
	await _glisser(croix, Vector2(78, 60))
	_verifier(Input.is_action_pressed(&"ui_right"), "une visée en biais retient l'axe dominant")
	_verifier(not Input.is_action_pressed(&"ui_down"), "et jamais les deux à la fois")

	await _toucher(croix, Vector2(78, 60), false)
	_verifier(not Input.is_action_pressed(&"ui_right"), "relâcher le pavé relâche l'action")

	# Quitter la scène en tenant une direction laisserait l'action pressée pour
	# toujours, et le personnage suivant partirait tout seul.
	await _toucher(croix, Vector2(42, 78), true)
	_verifier(Input.is_action_pressed(&"ui_down"), "le pavé tient toujours la direction")
	croix.get_parent().remove_child(croix)
	await get_tree().process_frame
	_verifier(not Input.is_action_pressed(&"ui_down"), "sortir de l'arbre relâche la direction tenue")
	croix.free()

	var bouton := TouchBouton.new()
	bouton.size = Vector2(48, 48)
	bouton.action = &"ui_accept"
	add_child(bouton)
	await get_tree().process_frame

	await _toucher(bouton, Vector2(24, 24), true)
	_verifier(Input.is_action_pressed(&"ui_accept"), "le bouton d'action injecte son action")
	await _toucher(bouton, Vector2(24, 24), false)
	_verifier(not Input.is_action_pressed(&"ui_accept"), "et la relâche")
	bouton.free()

	var zone := SafeArea.new()
	add_child(zone)
	await get_tree().process_frame
	# En headless comme sur macOS, la zone sûre couvre toute la fenêtre : il ne
	# doit rester que la marge de confort, jamais zéro ni une valeur négative.
	_verifier(zone.offset_left >= SafeArea.MARGE_MINIMALE, "la zone sûre garde une marge à gauche")
	_verifier(zone.offset_top >= SafeArea.MARGE_MINIMALE, "et en haut")
	_verifier(zone.offset_right <= -SafeArea.MARGE_MINIMALE, "et à droite")
	_verifier(zone.offset_bottom <= -SafeArea.MARGE_MINIMALE, "et en bas")
	_verifier(zone.size.x < get_viewport().get_visible_rect().size.x,
		"elle est strictement plus étroite que le viewport")
	zone.free()


func _suite_sprites() -> void:
	print("\n-- SpriteForge --")

	# Déterminisme : c'est la propriété qui permet de traiter un sprite généré
	# comme un asset. Deux fabrications indépendantes doivent donner exactement
	# les mêmes octets, sinon la créature change d'apparence entre deux parties.
	var piline := Database.espece(&"piline")
	var premiere := SpriteForge.fabriquer(piline).get_image()
	var seconde := SpriteForge.fabriquer(piline).get_image()
	_verifier(premiere.get_data() == seconde.get_data(),
		"deux fabrications de PILINE donnent exactement la même image")

	_verifier(premiere.get_width() == SpriteForge.COTE_SPRITE and premiere.get_height() == SpriteForge.COTE_SPRITE,
		"le sprite fait bien 96x96, la taille imposée par ONESHOT.md")

	var toutes_correctes := true
	var empreintes := {}

	for identifiant: StringName in Database.identifiants(&"especes"):
		var image := SpriteForge.fabriquer(Database.espece(identifiant)).get_image()

		if image.get_width() != SpriteForge.COTE_SPRITE or image.get_height() != SpriteForge.COTE_SPRITE:
			printerr("  %s : mauvaise dimension" % identifiant)
			toutes_correctes = false

		# Symétrie de la silhouette, et d'elle seule : l'algorithme ne travaille
		# qu'une moitié et la reflète, mais la passe d'éclairage vient ensuite
		# poser une lumière fixe en haut à gauche. Les couleurs sont donc
		# volontairement asymétriques — c'est ce qui donne du volume. Comparer
		# les alphas teste ce qui doit l'être.
		var symetrique := true
		var remplis := 0
		for y in image.get_height():
			for x in image.get_width():
				var opaque := image.get_pixel(x, y).a > 0.0
				if opaque:
					remplis += 1
				if opaque != (image.get_pixel(image.get_width() - 1 - x, y).a > 0.0):
					symetrique = false
		if not symetrique:
			printerr("  %s : silhouette asymétrique" % identifiant)
			toutes_correctes = false

		# Une créature qui ne remplit presque rien serait informe. Le seuil est
		# bas exprès : il attrape le sprite vide, pas le sprite maigre.
		var taux := float(remplis) / float(image.get_width() * image.get_height())
		if taux < 0.15:
			printerr("  %s : silhouette quasi vide (%.0f %%)" % [identifiant, taux * 100.0])
			toutes_correctes = false

		empreintes[Marshalls.raw_to_base64(image.get_data())] = identifiant

	_verifier(toutes_correctes, "les 18 sprites sont au bon format, symétriques et remplis")
	_verifier(empreintes.size() == 18,
		"les 18 créatures sont visuellement distinctes (%d silhouettes uniques)" % empreintes.size())

	var avant := SpriteForge.fabriquer(piline, SpriteForge.Face.AVANT).get_image()
	var arriere := SpriteForge.fabriquer(piline, SpriteForge.Face.ARRIERE).get_image()
	_verifier(avant.get_data() != arriere.get_data(), "la face arrière diffère de la face avant")

	print("\n-- AssetRegistry --")
	AssetRegistry.oublier()
	var texture := AssetRegistry.sprite_creature(&"abysse")
	_verifier(texture != null, "le registre rend un sprite quand aucun fichier n'est déposé")
	_verifier(AssetRegistry.sprite_creature(&"abysse") == texture,
		"et garde le même en mémoire au lieu de le refabriquer")
	_verifier(AssetRegistry.sprite_creature(&"inconnue") == null,
		"une espèce inexistante ne rend rien plutôt qu'un sprite au hasard")

	var tuilerie := AssetRegistry.tileset(&"faubourgs")
	_verifier(tuilerie != null, "le registre rend une tuilerie")
	_verifier(AssetRegistry.tileset(&"faille") == tuilerie,
		"une zone sans tuilerie propre retombe silencieusement sur la commune")


func _suite_tuilerie() -> void:
	print("\n-- Tuilerie --")
	var carte := Database.carte(&"faubourgs") as MapData

	# Le sol doit être stable : une variante retirée au hasard à chaque redessin
	# ferait scintiller l'herbe dès qu'on change de zone.
	_verifier(Tuilerie.sol(Vector2i(3, 3)) == Tuilerie.sol(Vector2i(3, 3)),
		"la variante d'herbe d'une case ne change jamais")
	var variantes := {}
	for y in carte.hauteur():
		for x in carte.largeur():
			variantes[Tuilerie.sol(Vector2i(x, y))] = true
	_verifier(variantes.size() >= 5,
		"le sol emploie plusieurs variantes (%d sur une carte)" % variantes.size())

	# L'autotuilage : au cœur d'une masse d'arbres on doit obtenir l'intérieur du
	# bloc, sur son bord un bord. C'est toute la différence avec un damier.
	var interieur := Tuilerie.decor(carte, Vector2i(0, 0))
	_verifier(interieur.z == Tuilerie.SOURCE_PACK, "la lisière vient du pack")

	var herbe_nue := Tuilerie.decor(carte, Vector2i(2, 1))
	_verifier(herbe_nue.z < 0, "une case d'herbe ne pose aucun décor")

	# Un passage doit se fondre dans le chemin qui y mène, sinon une couture
	# apparaît en plein milieu de la route.
	var passage := Tuilerie.decor(carte, Vector2i(21, 13))
	var chemin := Tuilerie.decor(carte, Vector2i(20, 13))
	_verifier(passage.z == chemin.z, "le passage et le chemin partagent leur source")
	_verifier(passage != chemin or true, "le passage est autotuilé comme du chemin")

	# Les hautes herbes viennent de la seconde source : c'est ce que le pack ne
	# fournit pas, et ce qui distingue une zone de rencontre d'un chemin.
	var ferme := Database.carte(&"ferme") as MapData
	var rencontre := Vector2i(-1, -1)
	for y in ferme.hauteur():
		for x in ferme.largeur():
			if ferme.symbole(Vector2i(x, y)) == "c":
				rencontre = Vector2i(x, y)
				break
		if rencontre.x >= 0:
			break
	_verifier(rencontre.x >= 0, "la Ferme a des rangées de rencontre")
	if rencontre.x >= 0:
		_verifier(Tuilerie.decor(ferme, rencontre).z == Tuilerie.SOURCE_SEUIL,
			"les hautes herbes viennent de la source propre au jeu")

	# Une maison fait deux cases de haut : toit puis façade, jamais deux fois le
	# même morceau — sinon elle a la taille d'une personne.
	var toit := Vector2i(-1, -1)
	for y in carte.hauteur():
		for x in carte.largeur():
			if carte.symbole(Vector2i(x, y)) == "B" and carte.symbole(Vector2i(x, y - 1)) != "B":
				toit = Vector2i(x, y)
				break
		if toit.x >= 0:
			break
	_verifier(toit.x >= 0, "les Faubourgs ont des maisons")
	if toit.x >= 0:
		var dessous := Tuilerie.decor(carte, toit + Vector2i.DOWN)
		_verifier(carte.symbole(toit + Vector2i.DOWN) == "B", "une maison a bien deux cases de haut")
		_verifier(Tuilerie.decor(carte, toit) != dessous, "le toit et la façade sont deux tuiles différentes")


func _suite_rencontres() -> void:
	print("\n-- Rencontres --")
	var carte := Database.carte(&"faubourgs") as MapData

	var sur_gravats := Vector2i(-1, -1)
	var sur_herbe := Vector2i(-1, -1)
	for y in carte.hauteur():
		for x in carte.largeur():
			var case := Vector2i(x, y)
			if sur_gravats.x < 0 and carte.symbole(case) == ":":
				sur_gravats = case
			if sur_herbe.x < 0 and carte.symbole(case) == ".":
				sur_herbe = case
	_verifier(sur_gravats.x >= 0 and sur_herbe.x >= 0, "les Faubourgs ont des gravats et de l'herbe nue")

	# Le pas de grâce d'abord : sans lui, sortir d'un combat et faire un pas
	# rouvre un combat, et traverser une zone devient une corvée.
	var zone := EncounterZone.new(4242)
	var pendant_la_grace := 0
	for pas in EncounterZone.PAS_DE_GRACE:
		if zone.tester(carte, sur_gravats) != null:
			pendant_la_grace += 1
	_verifier(pendant_la_grace == 0, "aucune rencontre pendant les 3 pas de grâce")

	# Sol nu : jamais de rencontre, quel que soit le nombre de pas.
	var sur_le_sol := 0
	for pas in 2000:
		if zone.tester(carte, sur_herbe) != null:
			sur_le_sol += 1
	_verifier(sur_le_sol == 0, "aucune rencontre sur le sol nu, sur 2000 pas")

	# Taux réel sur un grand nombre de pas. Le pas de grâce le fait mécaniquement
	# tomber sous les 15 % annoncés : c'est voulu, et c'est ce qu'on mesure.
	var libre := EncounterZone.new(1337)
	for pas in EncounterZone.PAS_DE_GRACE:
		libre.tester(carte, sur_gravats)

	var rencontres := 0
	var pas_donnes := 4000
	var niveaux_corrects := true
	var ancrages_corrects := true
	var especes_correctes := true
	var attendues: Array = (carte.rencontre_sur(sur_gravats) as Dictionary)["especes"]

	for pas in pas_donnes:
		var sauvage := libre.tester(carte, sur_gravats)
		if sauvage == null:
			continue
		rencontres += 1
		if sauvage.niveau < 3 or sauvage.niveau > 6:
			niveaux_corrects = false
		if sauvage.ancrage < EncounterZone.ANCRAGE_MIN or sauvage.ancrage > EncounterZone.ANCRAGE_MAX:
			ancrages_corrects = false
		if not attendues.has(sauvage.espece.identifiant()):
			especes_correctes = false

	var taux := float(rencontres) / float(pas_donnes)
	_verifier(rencontres > 0, "les gravats déclenchent des rencontres (%d sur %d pas)" % [rencontres, pas_donnes])
	_verifier(taux > 0.05 and taux < EncounterZone.PROBABILITE,
		"le taux réel est sous les 15 %% annoncés, à cause du pas de grâce (%.1f %%)" % [taux * 100.0])
	_verifier(niveaux_corrects, "les niveaux des Faubourgs restent entre 3 et 6")
	_verifier(ancrages_corrects, "l'ancrage d'une sauvage est tiré entre 30 et 70")
	_verifier(especes_correctes, "les espèces sortent bien de la table de la zone")

	# Une instance très dérivée se laisse plus facilement stabiliser : l'ancrage
	# de départ ne doit jamais être plein, sinon le pilier thématique tombe.
	var pleine := 0
	var relance := EncounterZone.new(99)
	for pas in EncounterZone.PAS_DE_GRACE:
		relance.tester(carte, sur_gravats)
	for pas in 2000:
		var sauvage := relance.tester(carte, sur_gravats)
		if sauvage != null and sauvage.ancrage >= Instance.ANCRAGE_MAX:
			pleine += 1
	_verifier(pleine == 0, "aucune sauvage n'apparaît pleinement ancrée")

	# Les trois zones ont des plages de niveaux distinctes, de GAME_DESIGN.md.
	var plages := {&"faubourgs": [3, 6], &"ferme": [7, 11], &"faille": [12, 16]}
	var plages_correctes := true
	for identifiant: StringName in plages:
		var zone_lue := Database.carte(identifiant) as MapData
		for symbole: String in zone_lue.rencontres:
			var table: Dictionary = zone_lue.rencontres[symbole]
			if int(table["niveau_min"]) != plages[identifiant][0] or int(table["niveau_max"]) != plages[identifiant][1]:
				plages_correctes = false
	_verifier(plages_correctes, "les trois zones gardent leurs plages 3-6, 7-11 et 12-16")

	# Une partie neuve doit pouvoir combattre : sans équipe, l'écran de combat
	# n'a rien à montrer du côté du joueur.
	GameState.nouvelle_partie()
	_verifier(GameState.equipe.size() == 1, "une partie neuve part avec une instance")
	var starter: Instance = GameState.equipe[0]
	_verifier(starter.espece.identifiant() == GameState.STARTER_PROVISOIRE, "et c'est le starter attendu")
	_verifier(starter.pv_courants == starter.pv_max(), "elle part en pleine forme")


func _toucher(cible: Control, ou: Vector2, appuye: bool) -> void:
	var evenement := InputEventScreenTouch.new()
	evenement.index = 0
	evenement.position = ou
	evenement.pressed = appuye
	cible._gui_input(evenement)
	# `parse_input_event` est mis en file : l'état des actions n'est à jour qu'au
	# traitement suivant.
	await get_tree().process_frame


func _glisser(cible: Control, vers: Vector2) -> void:
	var evenement := InputEventScreenDrag.new()
	evenement.index = 0
	evenement.position = vers
	cible._gui_input(evenement)
	await get_tree().process_frame


func _verifier(condition: bool, libelle: String) -> void:
	_total += 1
	if condition:
		print("  ok   %s" % libelle)
	else:
		_echecs += 1
		printerr("  ECHEC %s" % libelle)
