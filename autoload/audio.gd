extends Node
## Sortie sonore : une musique à la fois, plusieurs effets simultanés.
##
## Reçoit des `AudioStream` déjà chargés et ne connaît aucun chemin de fichier —
## c'est `AssetRegistry` (PR-05) qui saura où vivent les sons. Le jour où un vrai
## compositeur remplace les pistes provisoires, rien ici ne bouge.

## Durée du fondu enchaîné entre deux musiques, en secondes.
const FONDU_DEFAUT := 0.6

## Nombre de sons simultanés. Quatre suffit à un combat au tour par tour : au-delà
## on couvre le dernier joué, ce qui est préférable à une file qui prend du retard.
const VOIX_EFFETS := 4

## Volume linéaire (0..1), converti en décibels au moment de l'application.
## Passer par du linéaire est ce qu'attend un curseur d'options.
var volume_musique := 0.8:
	set(valeur):
		volume_musique = clampf(valeur, 0.0, 1.0)
		if _musique != null:
			_musique.volume_db = _en_decibels(volume_musique)

var volume_effets := 1.0:
	set(valeur):
		volume_effets = clampf(valeur, 0.0, 1.0)
		for voix in _effets:
			voix.volume_db = _en_decibels(volume_effets)

var _musique: AudioStreamPlayer
var _effets: Array[AudioStreamPlayer] = []
var _voix_suivante := 0


func _ready() -> void:
	_musique = AudioStreamPlayer.new()
	_musique.volume_db = _en_decibels(volume_musique)
	add_child(_musique)

	for index in VOIX_EFFETS:
		var voix := AudioStreamPlayer.new()
		voix.volume_db = _en_decibels(volume_effets)
		add_child(voix)
		_effets.append(voix)


## Lance une musique en boucle. Relancer la piste déjà en cours ne fait rien —
## sans ce test, chaque entrée dans une zone redémarrerait son thème.
func joue_musique(flux: AudioStream, fondu := FONDU_DEFAUT) -> void:
	if flux == null:
		push_error("Audio : flux musical nul")
		return
	if _musique.stream == flux and _musique.playing:
		return

	if _musique.playing:
		await arrete_musique(fondu)

	_musique.stream = flux
	_musique.volume_db = _en_decibels(volume_musique)
	_musique.play()


func arrete_musique(fondu := FONDU_DEFAUT) -> void:
	if not _musique.playing:
		return
	if fondu > 0.0:
		var animation := create_tween()
		animation.tween_property(_musique, "volume_db", _en_decibels(0.0), fondu)
		await animation.finished
	_musique.stop()
	_musique.volume_db = _en_decibels(volume_musique)


## Joue un effet sur la voix la plus ancienne, en tourniquet.
func joue_effet(flux: AudioStream) -> void:
	if flux == null:
		push_error("Audio : flux d'effet nul")
		return
	var voix := _effets[_voix_suivante]
	_voix_suivante = (_voix_suivante + 1) % VOIX_EFFETS
	voix.stream = flux
	voix.play()


## Zéro linéaire vaut silence complet, et non −80 dB qui reste audible au casque.
func _en_decibels(lineaire: float) -> float:
	if lineaire <= 0.0:
		return -80.0
	return linear_to_db(lineaire)
