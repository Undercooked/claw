class_name World
extends Node3D
## The game world. It can also run as a dedicated server: a copy of the game
## with no player of its own, which hosts the game for other players. Start
## the game with "-- --server" on the command line to run it that way.

const SERVER_ARGUMENT := "--server"

## Whether this copy of the game is a dedicated server.
@export var dedicated_server := false


func _init() -> void:
	if SERVER_ARGUMENT in OS.get_cmdline_user_args():
		dedicated_server = true


func _enter_tree() -> void:
	# Done before the children are ready, so the session hosts straight away
	# and nothing ever sees this game's own character.
	if not dedicated_server:
		return
	($Session as GameSession).dedicated = true
	($OtherPlayers as OtherPlayers).player = null
	for node_name in ["Player", "Camera", "FeedbackZone", "FeedbackOverlay"]:
		var node := get_node_or_null(node_name)
		if node != null:
			remove_child(node)
			node.free()
