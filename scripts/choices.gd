extends Node2D

@onready var attack:  Button = $Attack
@onready var reframe: Button = $Reframe
@onready var deflect: Button = $Deflect
@onready var minimize: Button = $Minimize
@onready var reset:   Button = $Reset

const SPIN_COLORS := {
	0: Color(0.2, 0.6, 1.0),    # Deflect  — blue
	1: Color(0.4, 0.9, 0.4),    # Reframe  — green
	2: Color(1.0, 0.85, 0.2),   # Minimize — yellow
	3: Color(1.0, 0.3, 0.3),    # Attack   — red
}
const RESET_COLOR   := Color(1.0, 1.0, 1.0)
const DEFAULT_MODULATE := Color(1.0, 1.0, 1.0, 1.0)
const HOVER_MODULATE_ALPHA := 0.25

func _ready() -> void:
	deflect.pressed.connect(_on_spin.bind(0))
	reframe.pressed.connect(_on_spin.bind(1))
	minimize.pressed.connect(_on_spin.bind(2))
	attack.pressed.connect(_on_spin.bind(3))
	reset.pressed.connect(_on_reset)

	_setup_hover(deflect,  0)
	_setup_hover(reframe,  1)
	_setup_hover(minimize, 2)
	_setup_hover(attack,   3)

func _setup_hover(btn: Button, spin_index: int) -> void:
	var hover_color := Color(SPIN_COLORS[spin_index].r, SPIN_COLORS[spin_index].g, SPIN_COLORS[spin_index].b, HOVER_MODULATE_ALPHA)
	btn.mouse_entered.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "modulate", Color(SPIN_COLORS[spin_index].r + 0.15, SPIN_COLORS[spin_index].g + 0.15, SPIN_COLORS[spin_index].b + 0.15, 1.0), 0.1)
	)
	btn.mouse_exited.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "modulate", DEFAULT_MODULATE, 0.15)
	)

func _on_spin(spin_index: int) -> void:
	GameManager.choose_spin(spin_index)
	if GameManager.active_dossier:
		GameManager.active_dossier.set_headline_color(SPIN_COLORS[spin_index])

func _on_reset() -> void:
	if GameManager.active_dossier:
		GameManager.active_dossier.set_headline(GameManager.get_current_mayor_dossier())
		GameManager.active_dossier.set_headline_color(RESET_COLOR)
		GameManager.current_spin_index = -1
		
