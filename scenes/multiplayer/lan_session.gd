class_name LanSession
extends Node
## Connects this game to other copies of it on the local network, with no setup
## by the player. When it starts, it looks for a game already running nearby and
## joins it. If it doesn't find one, it hosts a game that later copies can join.
## If the host leaves, it starts again: looking for a game, then hosting one.
##
## Finding a game works like this: a searching copy sends a short query to every
## machine on the network (and to its own machine). The host answers with the
## port its game is on, and the searching copy connects to that.

enum State {
	## Not connected to anything. The game is played alone.
	OFFLINE,
	## Looking for a game to join.
	SEARCHING,
	## Found a game and connecting to it.
	JOINING,
	## Connected to another player's game.
	JOINED,
	## Hosting a game that other copies can join.
	HOSTING,
}

signal state_changed(state: State)

const QUERY := "claw?"
const REPLY_PREFIX := "claw!"

## The port the hosted game runs on.
@export var game_port := 47600
## The port the host listens on for searching copies.
@export var discovery_port := 47601
## How long to look for a game to join before hosting one, in seconds.
@export var search_time := 1.0
## The network address to host on. "*" means every network the machine is on.
@export var bind_address := "*"

var state := State.OFFLINE

## While searching, sends queries and receives answers. While hosting, receives
## queries and answers them.
var _socket: PacketPeerUDP
var _search_time_left := 0.0
var _next_query_in := 0.0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_set_state.bind(State.JOINED))
	multiplayer.connection_failed.connect(_on_connection_lost)
	multiplayer.server_disconnected.connect(_on_connection_lost)
	start()


func _exit_tree() -> void:
	_disconnect()


func _process(delta: float) -> void:
	match state:
		State.SEARCHING:
			_search(delta)
		State.HOSTING:
			_answer_queries()


## Drops any connection and looks for a game to join, as when the game starts.
func start() -> void:
	_disconnect()
	_socket = PacketPeerUDP.new()
	_socket.set_broadcast_enabled(true)
	_socket.bind(0)
	_search_time_left = search_time
	_next_query_in = 0.0
	_set_state(State.SEARCHING)


func _search(delta: float) -> void:
	while _socket.get_available_packet_count() > 0:
		var message := _socket.get_packet().get_string_from_utf8()
		var host := _socket.get_packet_ip()
		var port := message.trim_prefix(REPLY_PREFIX)
		if message.begins_with(REPLY_PREFIX) and port.is_valid_int():
			_join(host, port.to_int())
			return
	_search_time_left -= delta
	if _search_time_left <= 0.0:
		_host()
		return
	_next_query_in -= delta
	if _next_query_in <= 0.0:
		_next_query_in = 0.2
		for address in ["255.255.255.255", "127.0.0.1"]:
			_socket.set_dest_address(address, discovery_port)
			_socket.put_packet(QUERY.to_utf8_buffer())


func _join(host: String, port: int) -> void:
	_close_socket()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(host, port) != OK:
		start()
		return
	multiplayer.multiplayer_peer = peer
	_set_state(State.JOINING)


func _host() -> void:
	_close_socket()
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	if peer.create_server(game_port) != OK:
		_set_state(State.OFFLINE)
		return
	multiplayer.multiplayer_peer = peer
	_socket = PacketPeerUDP.new()
	_socket.bind(discovery_port, bind_address)
	_set_state(State.HOSTING)


func _answer_queries() -> void:
	while _socket.get_available_packet_count() > 0:
		var message := _socket.get_packet().get_string_from_utf8()
		if message != QUERY:
			continue
		_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())
		_socket.put_packet(("%s%d" % [REPLY_PREFIX, game_port]).to_utf8_buffer())


func _on_connection_lost() -> void:
	# Replacing the multiplayer peer inside its own signal isn't safe.
	start.call_deferred()


func _disconnect() -> void:
	_close_socket()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


func _close_socket() -> void:
	if _socket != null:
		_socket.close()
		_socket = null


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)
