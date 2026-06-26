extends Node2D

@onready var headline: Label = $Headline
@onready var screen_center: Vector2 = get_viewport().get_camera_2d().get_screen_center_position()
@onready var newspaper: Sprite2D = $NewspaperTemplate
@onready var logo: Sprite2D = $Logo

@export var speed: float = 5.0

var _arrived: bool = false
var _arrive_threshold: float = 8.0

func set_center(new_center: Vector2) -> void:
	screen_center = new_center
	_arrived = false

func set_headline(new_headline: String) -> void:
	JuiceHelper.typewrite(headline, new_headline, 55.0)

func set_headline_color(color: Color) -> void:
	# this doesn't work in Godot 4, regardless of what version you use
	# there was an older version of this function with a different name that did work
	# but they've removed it with this. It never works lmao just go on the forum
	#headline.add_theme_color_override("font_color", color)
	
	# just change the modulate instead
	headline.modulate = color.inverted()
	newspaper.modulate = color.lightened(.90)
	logo.modulate = color.lightened(.90)
	


func _ready() -> void:
	headline.text = ""

func _process(delta: float) -> void:
	var dist := global_position.distance_to(screen_center)
	global_position = global_position.lerp(screen_center, speed * delta)

	# Fire punch once when dossier arrives at centre
	if not _arrived and dist < _arrive_threshold:
		_arrived = true
		JuiceHelper.punch_scale(self, 1.12, 0.28)
