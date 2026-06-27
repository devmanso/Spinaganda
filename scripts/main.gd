extends Node2D

@export var game_state_scene: PackedScene
@onready var camera: Camera2D = $MainCamera

func _ready() -> void:
	GameManager.game_over.connect(_on_game_over)
	GameManager.game_won.connect(_on_game_won)
	GameManager.cycle_changed.connect(_on_cycle_complete)
	GameManager.story_published.connect(_on_story_published)

	# Register all buttons in the "juicy_button" group for scale tweens
	# Add every Button node to that group in the Godot editor (Node tab → Groups)
	await get_tree().process_frame  # wait one frame so all nodes are ready
	JuiceHelper.register_buttons_in_group(get_tree(), "juicy_button")

func _on_story_published(spin_index: int, approval_delta: float, credibility_delta: float) -> void:
	# Floating approval label
	if approval_delta != 0.0:
		var approval_node := get_node_or_null("ApprovalRating")
		if approval_node:
			var color := Color.GREEN if approval_delta > 0 else Color.RED
			var prefix := "+" if approval_delta > 0 else ""
			JuiceHelper.spawn_float_label(self, "%s%d Approval" % [prefix, int(approval_delta)], color, approval_node.global_position + Vector2(0, -20))
	
	# Floating credibility label
	if credibility_delta != 0.0:
		var cred_node := get_node_or_null("CredibilityMeter")
		if cred_node:
			var color := Color.CYAN if credibility_delta > 0 else Color.ORANGE
			var prefix := "+" if credibility_delta > 0 else ""
			JuiceHelper.spawn_float_label(self, "%s%d Credibility" % [prefix, int(credibility_delta)], color, cred_node.global_position + Vector2(0, -20))
	
	if approval_delta < 0.0 or credibility_delta < 0.0:
		AudioManager.play_wrong()
	
	# Screen shake on credibility hit — harder for contradictions (-20) vs wrong choice (-10)
	if credibility_delta < 0.0 and camera:
		var strength := 6.0 if credibility_delta <= -20.0 else 3.0
		JuiceHelper.screen_shake(camera, strength, 0.3)

func _spawn_game_state() -> Node2D:
	var instance = game_state_scene.instantiate()
	add_child(instance)
	if camera:
		instance.global_position = camera.get_screen_center_position()
	return instance

func _on_game_over(reason: String) -> void:
	var gs = _spawn_game_state()
	gs.setup_lose(reason)

func _on_game_won() -> void:
	var gs = _spawn_game_state()
	gs.setup_win()
	gs.win_lose_text.text = "You Won!"
	gs.reason.text = "The Mayor narrowly won re-election.\nWas the truth ever actually important?"
	gs.continue_or_restart.text = "Play Again"
	if gs.continue_or_restart.pressed.is_connected(gs._on_continue):
		gs.continue_or_restart.pressed.disconnect(gs._on_continue)
	gs.continue_or_restart.pressed.connect(gs._on_restart)

func _on_cycle_complete(_cycle_index: int) -> void:
	var gs = _spawn_game_state()
	gs.setup_win()
