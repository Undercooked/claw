extends GdUnitTestSuite
## Tests for R-012: the game has multiplayer. Copies of the game on the same
## network find each other with no setup: the first one hosts, later ones join,
## and every player sees the other players' characters walk around.
## Also tests R-013: players can play together over the internet, by joining
## the online server, and nothing else. And T-006: the game can run as a
## dedicated server, with no player of its own, that hosts the game while the
## other players come and go.
##
## The tests of R-012 and T-006 play on the local network, as the game does
## when started with "--local".
##
## Each test runs several copies of the game side by side, each in its own
## viewport with its own 3D world and its own network connection, on ports
## no other test uses. They talk over this machine's own network address.
## The online server in these tests is a dedicated server on other ports, which
## a search of the local network doesn't find. No test needs the internet.

const WORLD := preload("res://scenes/world/world.tscn")
const TIMEOUT_MSEC := 5000

## The viewports holding this test's games.
var _games: Array[SubViewport] = []
var _port: int


func before_test() -> void:
	_port = 40000 + 4 * randi_range(0, 4999)


func after_test() -> void:
	for game: SubViewport in _games:
		var path := game.get_path()
		game.free()
		get_tree().set_multiplayer(null, path)
	_games.clear()


func test_first_game_hosts_when_no_other_game_is_running() -> void:
	var a := _start_game()

	await _wait_until(func(): return _session(a).state == GameSession.State.HOSTING)

	assert_int(_session(a).state).is_equal(GameSession.State.HOSTING)


func test_next_game_joins_the_running_game() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()

	await _wait_until(func(): return _session(b).state == GameSession.State.JOINED)

	assert_int(_session(b).state).is_equal(GameSession.State.JOINED)
	assert_int(_session(a).state).is_equal(GameSession.State.HOSTING)


func test_players_see_each_others_characters() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()

	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)
	await _frames(10)

	assert_int(_others(a).size()).is_equal(1)
	assert_int(_others(b).size()).is_equal(1)
	assert_int(_players(a).size()).is_equal(1)
	assert_int(_players(b).size()).is_equal(1)


func test_other_players_character_walks_where_they_walk() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)
	var destination := Vector3(3, 0, -2)

	_player(a).move_to(destination)
	_player(b).move_to(-destination)
	await _wait_until(func(): return not _player(a).is_moving() and not _player(b).is_moving())
	await _wait_until(func():
		return _flat(_others(b)[0].position).is_equal_approx(_flat(destination)) \
			and _flat(_others(a)[0].position).is_equal_approx(_flat(-destination)))

	assert_vector(_flat(_others(b)[0].position)).is_equal_approx(_flat(destination), Vector3.ONE * 0.01)
	assert_vector(_flat(_others(a)[0].position)).is_equal_approx(_flat(-destination), Vector3.ONE * 0.01)


func test_three_players_all_see_each_other() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	var c := _start_game()
	var everyone_sees_two := func():
		return _others(a).size() == 2 and _others(b).size() == 2 and _others(c).size() == 2

	await _wait_until(everyone_sees_two)

	assert_bool(everyone_sees_two.call()).is_true()


func test_character_disappears_when_its_player_quits() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	await _wait_until(func(): return _others(a).size() == 1)

	_quit(b)
	await _wait_until(func(): return _others(a).is_empty())

	assert_array(_others(a)).is_empty()


func test_remaining_players_carry_on_when_host_quits() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	await _wait_until(func(): return _others(b).size() == 1)

	_quit(a)
	await _wait_until(func(): return _session(b).state == GameSession.State.HOSTING)
	var c := _start_game()
	await _wait_until(func(): return _others(b).size() == 1 and _others(c).size() == 1)

	assert_int(_session(b).state).is_equal(GameSession.State.HOSTING)
	assert_int(_others(b).size()).is_equal(1)
	assert_int(_others(c).size()).is_equal(1)


func test_two_remaining_players_carry_on_together_when_host_quits() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	var c := _start_game()
	await _wait_until(func(): return _others(b).size() == 2 and _others(c).size() == 2)
	# Both search for exactly as long, so both try to host at once.
	_session(b).search_time_spread = 0.0
	_session(c).search_time_spread = 0.0

	_quit(a)
	var one_hosts_one_joins := func():
		var states := [_session(b).state, _session(c).state]
		return GameSession.State.HOSTING in states and GameSession.State.JOINED in states
	await _wait_until(func(): return one_hosts_one_joins.call() and _others(b).size() == 1 and _others(c).size() == 1)

	assert_bool(one_hosts_one_joins.call()).is_true()
	assert_int(_others(b).size()).is_equal(1)
	assert_int(_others(c).size()).is_equal(1)


func test_other_players_look_different_from_own_character() -> void:
	var a := await _start_hosting_game()
	var b := _start_game()
	await _wait_until(func(): return _others(b).size() == 1)

	var own := _colour(_player(b))
	var other := _colour(_others(b)[0])

	assert_bool(own.is_equal_approx(other)).is_false()


func test_dedicated_server_hosts_straight_away_without_a_character_of_its_own() -> void:
	var started_at := Time.get_ticks_msec()
	var server := _start_game(5.0, true)

	await _wait_until(func(): return _session(server).state == GameSession.State.HOSTING)

	assert_int(_session(server).state).is_equal(GameSession.State.HOSTING)
	assert_int(Time.get_ticks_msec() - started_at).is_less(1000)
	assert_array(_players(server)).is_empty()


func test_players_on_a_dedicated_server_see_each_other_but_not_the_server() -> void:
	await _start_dedicated_server()
	var a := _start_game()
	var b := _start_game()

	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)
	await _frames(10)

	assert_int(_session(a).state).is_equal(GameSession.State.JOINED)
	assert_int(_session(b).state).is_equal(GameSession.State.JOINED)
	assert_int(_others(a).size()).is_equal(1)
	assert_int(_others(b).size()).is_equal(1)


func test_dedicated_server_keeps_the_game_going_when_the_first_player_quits() -> void:
	var server := await _start_dedicated_server()
	var a := _start_game()
	await _wait_until(func(): return _session(a).state == GameSession.State.JOINED)
	var b := _start_game()
	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)
	var changes: Array[GameSession.State] = []
	_session(server).state_changed.connect(changes.append)
	_session(b).state_changed.connect(changes.append)

	_quit(a)
	await _wait_until(func(): return _others(b).is_empty())
	var c := _start_game()
	await _wait_until(func(): return _others(b).size() == 1 and _others(c).size() == 1)

	assert_array(changes).is_empty()
	assert_int(_session(server).state).is_equal(GameSession.State.HOSTING)
	assert_int(_session(b).state).is_equal(GameSession.State.JOINED)
	assert_int(_session(c).state).is_equal(GameSession.State.JOINED)
	assert_int(_others(b).size()).is_equal(1)
	assert_int(_others(c).size()).is_equal(1)


func test_game_joins_the_online_server_rather_than_a_game_on_the_local_network() -> void:
	var online := await _start_online_server()
	var local := await _start_hosting_game()
	var a := _start_game(0.5, false, _online_port())

	await _wait_until(func(): return _session(a).state == GameSession.State.JOINED)
	await _frames(10)

	assert_int(_session(a).state).is_equal(GameSession.State.JOINED)
	assert_array(_peers(online)).has_size(1)
	assert_array(_peers(local)).is_empty()


func test_players_meet_on_the_online_server() -> void:
	await _start_online_server()
	var a := _start_game(0.5, false, _online_port())
	var b := _start_game(0.5, false, _online_port())

	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)

	assert_int(_session(a).state).is_equal(GameSession.State.JOINED)
	assert_int(_session(b).state).is_equal(GameSession.State.JOINED)
	assert_int(_others(a).size()).is_equal(1)
	assert_int(_others(b).size()).is_equal(1)


func test_game_fails_rather_than_playing_on_the_local_network_when_the_online_server_cant_be_reached() -> void:
	var local := await _start_hosting_game()
	var a := _start_game(0.5, false, _online_port())

	await _wait_until(func(): return _session(a).state == GameSession.State.FAILED)
	await _frames(10)

	assert_int(_session(a).state).is_equal(GameSession.State.FAILED)
	assert_array(_peers(local)).is_empty()
	assert_array(_others(a)).is_empty()


func test_players_are_told_when_the_online_server_goes_away() -> void:
	var online := await _start_online_server()
	var a := _start_game(0.5, false, _online_port())
	var b := _start_game(0.5, false, _online_port())
	await _wait_until(func(): return _others(a).size() == 1 and _others(b).size() == 1)

	_quit(online)
	await _wait_until(func():
		return _session(a).state == GameSession.State.FAILED and _session(b).state == GameSession.State.FAILED)

	assert_int(_session(a).state).is_equal(GameSession.State.FAILED)
	assert_int(_session(b).state).is_equal(GameSession.State.FAILED)
	assert_array(_others(a)).is_empty()
	assert_array(_others(b)).is_empty()


func test_trying_again_joins_the_online_server_once_it_is_up() -> void:
	var a := _start_game(0.5, false, _online_port())
	await _wait_until(func(): return _session(a).state == GameSession.State.FAILED)
	await _start_online_server()

	(a.get_node("World/ConnectionOverlay/%RetryButton") as Button).pressed.emit()
	await _wait_until(func(): return _session(a).state == GameSession.State.JOINED)

	assert_int(_session(a).state).is_equal(GameSession.State.JOINED)


## Starts a copy of the game in its own viewport, with its own network
## connection. Without an online server port, it plays on the local network,
## searching for a game for the given number of seconds, or runs as a dedicated
## server. With one, it joins the online server on that port, trying for up to
## a second.
func _start_game(search_time := 0.5, dedicated_server := false, online_port := 0, port := _port) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.name = "Game%d" % _games.size()
	add_child(viewport)
	get_tree().set_multiplayer(SceneMultiplayer.new(), viewport.get_path())
	var world: World = WORLD.instantiate()
	world.dedicated_server = dedicated_server
	world.local = online_port == 0
	var session: GameSession = world.get_node("Session")
	session.online_server = "127.0.0.1"
	session.online_port = online_port
	session.online_time = 1.0
	session.game_port = port
	session.discovery_port = port + 1
	session.search_time = search_time
	session.bind_address = "127.0.0.1"
	viewport.add_child(world)
	_games.append(viewport)
	return viewport


func _start_dedicated_server() -> SubViewport:
	var server := _start_game(0.5, true)
	await _wait_until(func(): return _session(server).state == GameSession.State.HOSTING)
	return server


## Starts a dedicated server to stand in for the online server.
func _start_online_server() -> SubViewport:
	var server := _start_game(0.5, true, 0, _online_port())
	await _wait_until(func(): return _session(server).state == GameSession.State.HOSTING)
	return server


func _online_port() -> int:
	return _port + 2


func _start_hosting_game() -> SubViewport:
	var game := _start_game()
	await _wait_until(func(): return _session(game).state == GameSession.State.HOSTING)
	return game


## Closes a copy of the game's world. Its viewport and network connection
## stay until the end of the test, so the world must close the connection
## itself for the other players to notice.
func _quit(game: SubViewport) -> void:
	game.get_node("World").free()


func _wait_until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MSEC
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _session(game: SubViewport) -> GameSession:
	return game.get_node("World/Session")


## The network IDs of the other games connected to this one.
func _peers(game: SubViewport) -> PackedInt32Array:
	return game.get_node("World").multiplayer.get_peers()


func _player(game: SubViewport) -> Player:
	return game.get_node("World/Player")


func _players(game: SubViewport) -> Array[Node]:
	return game.find_children("*", "Player", true, false)


func _others(game: SubViewport) -> Array[Node3D]:
	if not game.has_node("World"):
		return []
	return (game.get_node("World/OtherPlayers") as OtherPlayers).characters()


func _colour(character: Node3D) -> Color:
	var mesh: MeshInstance3D = character.get_node("Body")
	return ((mesh.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
