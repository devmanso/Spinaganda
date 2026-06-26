extends Node2D

@onready var cred_bar: ProgressBar = $CredBar

const MAX_CREDIBILITY:      float = 100.0
const MIN_CREDIBILITY:      float = 0.0
const STARTING_CREDIBILITY: float = 100.0

var credibility: float = STARTING_CREDIBILITY

const COLOR_HIGH:   Color = Color(0.2, 0.75, 1.0)   # blue
const COLOR_MID:    Color = Color(0.8, 0.55, 0.1)   # amber
const COLOR_LOW:    Color = Color(0.85, 0.15, 0.15) # red

func _ready() -> void:
	cred_bar.max_value = MAX_CREDIBILITY
	cred_bar.min_value = MIN_CREDIBILITY
	cred_bar.value = credibility
	_apply_bar_color(credibility, true)
	GameManager.story_published.connect(_on_story_published)

func _on_story_published(_spin_index: int, _approval_delta: float, credibility_delta: float) -> void:
	credibility = clamp(credibility + credibility_delta, MIN_CREDIBILITY, MAX_CREDIBILITY)
	JuiceHelper.tween_bar(cred_bar, credibility)
	_apply_bar_color(credibility, false)

func _apply_bar_color(value: float, instant: bool) -> void:
	var target_color: Color
	if value >= 60.0:
		target_color = COLOR_HIGH
	elif value >= 30.0:
		target_color = COLOR_MID
	else:
		target_color = COLOR_LOW

	var style := cred_bar.get_theme_stylebox("fill")
	if not style:
		return
	if instant:
		var s := style.duplicate()
		if s is StyleBoxFlat:
			(s as StyleBoxFlat).bg_color = target_color
			cred_bar.add_theme_stylebox_override("fill", s)
	else:
		var current_color: Color = COLOR_HIGH
		var current_style := cred_bar.get_theme_stylebox("fill")
		if current_style is StyleBoxFlat:
			current_color = (current_style as StyleBoxFlat).bg_color
		var t := cred_bar.create_tween()
		t.tween_method(
			func(c: Color):
				var s2 := cred_bar.get_theme_stylebox("fill").duplicate()
				if s2 is StyleBoxFlat:
					(s2 as StyleBoxFlat).bg_color = c
					cred_bar.add_theme_stylebox_override("fill", s2),
			current_color, target_color, 0.4
		)
