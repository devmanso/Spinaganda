extends Node2D

@onready var publish: Button = $PublishButton

@export var dossier_spawner: Node2D
@export var approval_node: Node2D
@export var credibility_node: Node2D

func _ready() -> void:
	publish.pressed.connect(_on_publish_pressed)
	GameManager.story_published.connect(_on_story_published)
	_set_publish_active(false)

func _process(_delta: float) -> void:
	# Reactively update publish button state based on whether a dossier exists
	_set_publish_active(GameManager.active_dossier != null)

func _set_publish_active(active: bool) -> void:
	publish.disabled = not active
	var t := publish.create_tween()
	t.tween_property(publish, "modulate:a", 1.0 if active else 0.45, 0.2)
	t.parallel().tween_property(publish, "scale", Vector2(1.0, 1.0) if active else Vector2(0.93, 0.93), 0.2)

func _on_publish_pressed() -> void:
	if GameManager.active_dossier == null:
		return

	var dossier = GameManager.active_dossier

	GameManager.publish_current()

	var exit_position := Vector2(dossier.global_position.x + 1000, dossier.global_position.y)
	dossier.set_center(exit_position)

	GameManager.active_dossier = null

	var approval:     float = approval_node.approval     if approval_node     else 100.0
	var credibility:  float = credibility_node.credibility if credibility_node else 100.0
	GameManager.advance_story(approval, credibility)

	await get_tree().create_timer(0.6).timeout
	if is_instance_valid(dossier):
		dossier.queue_free()

func _on_story_published(_s: int, _a: float, _c: float) -> void:
	_set_publish_active(false)
