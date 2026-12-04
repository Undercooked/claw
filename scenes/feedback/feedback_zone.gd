class_name FeedbackZone
extends Area3D
## An area of the world that opens the feedback overlay when the player's
## character stops inside it. Walking through it, or changing direction inside
## it without stopping, doesn't count.

## Emitted when the player's character stops inside the area.
signal player_stopped_inside

## The character to watch, normally the player's.
@export var player: Player


func _ready() -> void:
	player.arrived.connect(_on_player_arrived)


func _on_player_arrived() -> void:
	# The area's list of overlapping bodies is updated during the physics step,
	# so if the character only just stepped in, it isn't listed yet. Check
	# after the next step, by when the character may also have set off again.
	await get_tree().physics_frame
	if not player.is_moving() and overlaps_body(player):
		player_stopped_inside.emit()
