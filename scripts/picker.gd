extends Node2D
# The maximum distance (in pixels) the mouse can be to trigger the rotation
@export var activation_radius: float = 250.0

func _process(_delta: float) -> void:
	var mouse_pos: Vector2 = get_global_mouse_position()
	
	# Calculate the distance between this node and the mouse
	var distance_to_mouse: float = global_position.distance_to(mouse_pos)
	
	if distance_to_mouse <= activation_radius:
		# Points the node's positive X-axis (the right side) toward the mouse
		look_at(mouse_pos)
	else:
		# Reset rotation to default (0 radians / 0 degrees)
		rotation = 0.0
