extends Node2D

@onready var part1: Node2D = $PT1
@onready var part2: Node2D = $PT2
@onready var part3: Node2D = $PT3
@onready var part4: Node2D = $PT4
@onready var part5: Node2D = $PT5
@onready var next: Button = $Next
@onready var back: Button = $Back

@export var main_scene: String = "res://scenes/main.tscn"

var parts: Array[Node2D] = []
var current: int = 0

func _ready() -> void:
	parts = [part1, part2, part3, part4, part5]
	next.pressed.connect(_on_next)
	back.pressed.connect(_on_back)
	_show_current()

func _on_next() -> void:
	if current >= parts.size() - 1:
		get_tree().change_scene_to_file(main_scene)
		return
	current += 1
	_show_current()

func _on_back() -> void:
	if current <= 0:
		return
	current -= 1
	_show_current()

func _show_current() -> void:
	for i in parts.size():
		parts[i].visible = (i == current)

	back.disabled = (current == 0)
	next.text = "Start!" if current == parts.size() - 1 else "Next"
