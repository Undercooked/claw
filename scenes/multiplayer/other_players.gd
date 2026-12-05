class_name OtherPlayers
extends Node3D
## Shows the characters of the other players in the game, and tells the other
## players where this player's character is. Each other player's character is a
## child of this node, named after that player's network ID.

## This player's own character. A dedicated server has none.
@export var player: Player
## What another player's character looks like.
@export var other_player_scene: PackedScene


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(_remove_all)
	if player != null:
		# Send where the character is after it has moved this step, not before.
		process_physics_priority = player.process_physics_priority + 1


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var peer := multiplayer.multiplayer_peer
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.get_peers().is_empty():
		return
	_set_position.rpc(player.position)


## The characters of the other players currently in the game.
func characters() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for child in get_children():
		if not child.is_queued_for_deletion():
			result.append(child)
	return result


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _set_position(character_position: Vector3) -> void:
	var id := str(multiplayer.get_remote_sender_id())
	var character := get_node_or_null(id) as Node3D
	if character == null:
		character = other_player_scene.instantiate()
		character.name = id
		add_child(character)
	character.position = character_position


func _on_peer_disconnected(id: int) -> void:
	var character := get_node_or_null(str(id))
	if character != null:
		character.queue_free()


## When the connection to the game is lost, every other player goes with it.
func _remove_all() -> void:
	for character in characters():
		character.queue_free()

