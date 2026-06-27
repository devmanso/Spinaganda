extends Node

# Button juice

func register_button(btn: Button) -> void:
	btn.button_down.connect(_on_button_down.bind(btn))
	btn.button_up.connect(_on_button_up.bind(btn))

func register_buttons_in_group(tree: SceneTree, group: String) -> void:
	for btn in tree.get_nodes_in_group(group):
		if btn is Button:
			register_button(btn)

func _on_button_down(btn: Button) -> void:
	AudioManager.play_click()
	var t := btn.create_tween()
	t.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.07).set_trans(Tween.TRANS_SINE)

func _on_button_up(btn: Button) -> void:
	var t := btn.create_tween()
	t.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# Screen shake 

func screen_shake(camera: Camera2D, strength: float, duration: float) -> void:
	var t := camera.create_tween()
	var steps := int(duration / 0.04)
	for i in range(steps):
		var offset := Vector2(
			randf_range(-strength, strength),
			randf_range(-strength, strength)
		)
		t.tween_property(camera, "offset", offset, 0.04)
	t.tween_property(camera, "offset", Vector2.ZERO, 0.05)

# Floating feedback label

func spawn_float_label(parent: Node, text: String, color: Color, origin: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.z_index = 100
	parent.add_child(lbl)
	lbl.global_position = origin

	var t := lbl.create_tween()
	t.set_parallel(true)
	t.tween_property(lbl, "global_position", origin + Vector2(0, -60), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(lbl, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(lbl.queue_free)

# Generic scale punch

func punch_scale(node: Node2D, overshoot: float = 1.15, duration: float = 0.25) -> void:
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector2(overshoot, overshoot), duration * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "scale", Vector2(1.0, 1.0), duration * 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# Panel slide-in

func panel_enter(node: Node2D) -> void:
	node.scale = Vector2(0.0, 0.0)
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# Typewriter 

func typewrite(label: Label, full_text: String, chars_per_sec: float = 55.0) -> void:
	label.text = ""
	label.visible_characters = 0
	label.text = full_text
	var total := full_text.length()
	var elapsed := 0.0
	var interval := 1.0 / chars_per_sec

	var t := label.create_tween()
	for i in range(1, total + 1):
		elapsed += interval
		t.tween_property(label, "visible_characters", i, interval)
	# ensure it always finishes fully
	t.tween_property(label, "visible_characters", total, 0.0)

#func typewrite(label: Label, full_text: String, chars_per_sec: float = 55.0) -> void:
	#label.text = ""
	#label.visible_characters = 0
	#label.text = full_text
	#var total := full_text.length()
	#var interval := 1.0 / chars_per_sec
	#
	#var t := label.create_tween()
	#for i in range(1, total + 1):
		#t.tween_property(label, "visible_characters", i, interval)
		#t.tween_callback(AudioManager.play_typewriter_tick)
		#t.tween_interval(0.05)
	#t.tween_property(label, "visible_characters", total, 0.0)

# Progress bar tween 

func tween_bar(bar: ProgressBar, target_value: float, duration: float = 0.4) -> void:
	var t := bar.create_tween()
	t.tween_property(bar, "value", target_value, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func set_bar_color(bar: ProgressBar, color: Color) -> void:
	var style := bar.get_theme_stylebox("fill").duplicate()
	if style is StyleBoxFlat:
		var t := bar.create_tween()
		t.tween_method(
			func(c: Color): 
				var s := bar.get_theme_stylebox("fill").duplicate()
				if s is StyleBoxFlat:
					s.bg_color = c
					bar.add_theme_stylebox_override("fill", s),
			(style as StyleBoxFlat).bg_color,
			color,
			0.4
		)
