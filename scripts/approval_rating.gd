extends Node2D

@onready var approval_bar: ProgressBar = $ApprovalBar

const MAX_APPROVAL:     float = 100.0
const MIN_APPROVAL:     float = 0.0
const STARTING_APPROVAL: float = 70.0

var approval: float = STARTING_APPROVAL

const COLOR_HIGH:   Color = Color(0.2, 0.85, 0.2)   # green
const COLOR_MID:    Color = Color(1.0, 0.75, 0.1)   # yellow
const COLOR_LOW:    Color = Color(0.9, 0.2, 0.2)    # red

func _ready() -> void:
	approval_bar.max_value = MAX_APPROVAL
	approval_bar.min_value = MIN_APPROVAL
	approval_bar.value = approval
	_apply_bar_color(approval, true)
	GameManager.story_published.connect(_on_story_published)

func _on_story_published(_spin_index: int, approval_delta: float, _credibility_delta: float) -> void:
	approval = clamp(approval + approval_delta, MIN_APPROVAL, MAX_APPROVAL)
	JuiceHelper.tween_bar(approval_bar, approval)
	_apply_bar_color(approval, false)

func _apply_bar_color(value: float, instant: bool) -> void:
	var target_color: Color
	if value >= 60.0:
		target_color = COLOR_HIGH
	elif value >= 30.0:
		target_color = COLOR_MID
	else:
		target_color = COLOR_LOW

	var style := approval_bar.get_theme_stylebox("fill")
	if not style:
		return
	if instant:
		var s := style.duplicate()
		if s is StyleBoxFlat:
			(s as StyleBoxFlat).bg_color = target_color
			approval_bar.add_theme_stylebox_override("fill", s)
	else:
		var current_color: Color = COLOR_HIGH
		var current_style := approval_bar.get_theme_stylebox("fill")
		if current_style is StyleBoxFlat:
			current_color = (current_style as StyleBoxFlat).bg_color
		var t := approval_bar.create_tween()
		t.tween_method(
			func(c: Color):
				var s2 := approval_bar.get_theme_stylebox("fill").duplicate()
				if s2 is StyleBoxFlat:
					(s2 as StyleBoxFlat).bg_color = c
					approval_bar.add_theme_stylebox_override("fill", s2),
			current_color, target_color, 0.4
		)
