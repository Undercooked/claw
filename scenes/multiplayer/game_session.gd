class_name GameSession
extends Node
## Connects this game to other players, with no setup by the player. When it
## starts, it first tries the online server. If that can't be reached, it looks
## for a game already running on the local network and joins it. If it doesn't
## find one either, it hosts a game that later copies on the network can join.
## If the game it's in ends, it starts again from the beginning.
## A dedicated server skips all that and hosts straight away.
##
## Finding a game on the local network works like this: a searching copy sends
## a short query to every machine on the network (and to its own machine). The
## host answers with the port its game is on, and the searching copy connects
## to that.

enum State {
	## Not connected to anything. The game is played alone.
	OFFLINE,
	## Trying the online server, then looking for a game on the local network.
	SEARCHING,
	## Found a game and connecting to it.
	JOINING,
	## Connected to another player's game, or to the online server.
	JOINED,
	## Hosting a game that other copies can join.
	HOSTING,
}

signal state_changed(state: State)

const QUERY := "claw?"
const REPLY_PREFIX := "claw!"

## The online server's host name or address. Empty means don't try it.
@export var online_server := "claw-online.francecentral.cloudapp.azure.com"
## The port the online server's game runs on.
@export var online_port := 47600
## How long to try the online server before looking on the local network, in
## seconds.
@export var online_time := 3.0
## The port a game hosted here runs on.
@export var game_port := 47600
## The port the host listens on for searching copies.
@export var discovery_port := 47601
## How long to look for a game on the local network before hosting one, in
## seconds.
@export var search_time := 1.0
## The network address to host on. "*" means every network the machine is on.
@export var bind_address := "*"
## Whether this is a dedicated server, which hosts without looking for a game.
@export var dedicated := false

var state := State.OFFLINE

## While searching, sends queries and receives answers. While hosting, receives
## queries and answers them.
var _socket: PacketPeerUDP
## Looks up the online server's address, so the game doesn't freeze while it
## waits for an answer.
var _lookup := -1
## Whether the game being joined, or tried, is the online server.
var _online := false
var _online_time_left := 0.0
var _search_time_left := 0.0
var _next_query_in := 0.0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_set_state.bind(State.JOINED))
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_connection_lost)
	start()


func _exit_tree() -> void:
	_disconnect()


func _process(delta: float) -> void:
	match state:
		State.SEARCHING:
			if _online:
				_try_online(delta)
			else:
				_search(delta)
		State.JOINING:
			if _online:
				_wait_for_online(delta)
		State.HOSTING:
			_answer_queries()


## Drops any connection and looks for a game to join, as when the game starts.
## A dedicated server hosts instead.
func start() -> void:
	_disconnect()
	if dedicated:
		_host()
		return
	if online_server.is_empty():
		_start_search()
		return
	_online = true
	_online_time_left = online_time
	_lookup = IP.resolve_hostname_queue_item(online_server, IP.TYPE_IPV4)
	_set_state(State.SEARCHING)


func _try_online(delta: float) -> void:
	_online_time_left -= delta
	match IP.get_resolve_item_status(_lookup):
		IP.RESOLVER_STATUS_DONE:
			var address := IP.get_resolve_item_address(_lookup)
			_end_lookup()
			_join(address, online_port)
		IP.RESOLVER_STATUS_WAITING:
			if _online_time_left <= 0.0:
				_give_up_online()
		_:
			_give_up_online()


func _wait_for_online(delta: float) -> void:
	_online_time_left -= delta
	if _online_time_left <= 0.0:
		_give_up_online()


## The online server can't be reached, so look on the local network instead.
func _give_up_online() -> void:
	_disconnect()
	_start_search()


func _start_search() -> void:
	_online = false
	_socket = PacketPeerUDP.new()
	_socket.set_broadcast_enabled(true)
	_socket.bind(0)
	# Copies that start searching together, as when the game they were in ends,
	# search for slightly different times, so one hosts and the others find it.
	_search_time_left = search_time * randf_range(1.0, 1.5)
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
		if _online:
			_give_up_online()
		else:
			start()
		return
	multiplayer.multiplayer_peer = peer
	_set_state(State.JOINING)


func _host() -> void:
	_online = false
	_close_socket()
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	if peer.create_server(game_port) != OK:
		push_error("Couldn't host a game on port %d." % game_port)
		if dedicated:
			_set_state(State.OFFLINE)
		else:
			# Another copy on this machine got there first. Join it instead.
			start.call_deferred()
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


func _on_connection_failed() -> void:
	# Replacing the multiplayer peer inside its own signal isn't safe.
	if _online:
		_give_up_online.call_deferred()
	else:
		start.call_deferred()


func _on_connection_lost() -> void:
	start.call_deferred()


func _disconnect() -> void:
	_end_lookup()
	_close_socket()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


func _end_lookup() -> void:
	if _lookup != -1:
		IP.erase_resolve_item(_lookup)
		_lookup = -1


func _close_socket() -> void:
	if _socket != null:
		_socket.close()
		_socket = null


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)
