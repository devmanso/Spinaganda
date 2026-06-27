extends Node

var music: AudioStreamPlayer
var sfx: AudioStreamPlayer
var typewriter_sfx: AudioStreamPlayer

func _ready() -> void:
	music = AudioStreamPlayer.new()
	sfx = AudioStreamPlayer.new()
	typewriter_sfx = AudioStreamPlayer.new()
	add_child(music)
	add_child(sfx)
	add_child(typewriter_sfx)

	music.stream = load("res://data/LobbyTime.mp3")
	music.volume_db = -10.0
	music.play()

func play_click() -> void:
	sfx.stream = load("res://data/button_click.ogg")
	sfx.play()

func play_wrong() -> void:
	sfx.stream = load("res://data/wrong.ogg")
	sfx.play()

func start_typewriter() -> void:
	if not typewriter_sfx.playing:
		typewriter_sfx.stream = load("res://data/typewriter.ogg")
		typewriter_sfx.volume_db = -5.0
		typewriter_sfx.play()

func stop_typewriter() -> void:
	typewriter_sfx.stop()

func play_typewriter_tick() -> void:
	typewriter_sfx.stream = load("res://data/typewriter.ogg")
	typewriter_sfx.play()
