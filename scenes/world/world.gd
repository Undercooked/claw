class_name World
extends Node3D
## The game world. Players join the online server in it.
##
## Two command-line options change that. Put them after "--":
## - "--server" runs this copy of the game as a dedicated server: a copy with
##   no player of its own, which hosts the game for other players.
## - "--local", for development and testing, plays on the local network
##   instead of the online server.

const SERVER_ARGUMENT := "--server"
const LOCAL_ARGUMENT := "--local"

## Whether this copy of the game is a dedicated server.
@export var dedicated_server := false
## Whether to play on the local network instead of the online server.
@export var local := false


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	dedicated_server = SERVER_ARGUMENT in arguments
	local = LOCAL_ARGUMENT in arguments


func _enter_tree() -> void:
	# Done before the children are ready, so the session connects the right
	# way from the start, and nothing ever sees a dedicated server's character.
	($Session as GameSession).local = local
	if not dedicated_server:
		return
	($Session as GameSession).dedicated = true
	($OtherPlayers as OtherPlayers).player = null
	for node_name in ["Player", "Camera", "FeedbackZone", "FeedbackOverlay", "ConnectionOverlay"]:
		var node := get_node_or_null(node_name)
		if node != null:
			remove_child(node)
			node.free()
