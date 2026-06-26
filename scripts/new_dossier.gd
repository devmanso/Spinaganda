extends Node2D

@onready var new_dossier_button: Button = $NewDossierButton
@export var dossier_scene: PackedScene

@export var initial_pool_size: int = 100
@export var refill_amount: int = 10

var available_pool: Array[Node2D] = []

func _ready() -> void:
	new_dossier_button.pressed.connect(_on_button_pressed)
	_refill_pool(initial_pool_size)

func _refill_pool(amount: int) -> void:
	for i in range(amount):
		var new_dossier = dossier_scene.instantiate()
		new_dossier.visible = false
		new_dossier.process_mode = PROCESS_MODE_DISABLED
		available_pool.append(new_dossier)

func _get_dossier_from_pool() -> Node2D:
	if available_pool.is_empty():
		_refill_pool(refill_amount)
	return available_pool.pop_back()

func _on_button_pressed() -> void:
	# Block spawn if a dossier is already active
	if GameManager.active_dossier != null:
		return

	var spawned_dossier = _get_dossier_from_pool()

	add_child(spawned_dossier)
	spawned_dossier.position = Vector2(500, -1000)
	spawned_dossier.process_mode = PROCESS_MODE_INHERIT
	spawned_dossier.visible = true

	var mayor_text = GameManager.get_current_mayor_dossier()
	spawned_dossier.set_headline(mayor_text)

	GameManager.register_dossier(spawned_dossier)

func return_to_pool(dossier_node: Node2D) -> void:
	dossier_node.visible = false
	dossier_node.process_mode = PROCESS_MODE_DISABLED
	remove_child(dossier_node)
	available_pool.append(dossier_node)

func free_dossier(dossier_node: Node2D) -> void:
	dossier_node.queue_free()
