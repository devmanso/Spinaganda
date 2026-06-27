extends Node2D

@onready var background: Sprite2D = $Background
@onready var win_lose_text: Label = $WinOrLoseText
@onready var continue_or_restart: Button = $ContinueOrRestart
@onready var reason: Label = $Reason

@export var font_size: int = 65

func _ready() -> void:
	background.modulate.a = 0.50
	win_lose_text.add_theme_font_size_override("font_size", font_size)
	JuiceHelper.panel_enter(self)

func setup_win() -> void:
	win_lose_text.text = "Cycle Complete!"
	reason.text = "You met the requirements.\nPress Continue to carry on."
	continue_or_restart.text = "Continue"
	continue_or_restart.pressed.connect(_on_continue)

func setup_lose(lose_reason: String) -> void:
	win_lose_text.text = "Game Over!"
	reason.text = lose_reason + "\n\nYou were fired.\nThe Mayor lost the election."
	continue_or_restart.text = "Restart"
	continue_or_restart.pressed.connect(_on_restart)

func _on_continue() -> void:
	# Punch out before freeing
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(0.0, 0.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)

func _on_restart() -> void:
	GameManager.reset()
	get_tree().reload_current_scene()
