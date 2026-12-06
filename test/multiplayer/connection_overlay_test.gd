extends GdUnitTestSuite
## Tests for the connection overlay: the game shows a loading indicator, and
## can't be played, until it has connected. If the online server can't be
## reached, it says so and offers to try again.

const WORLD := preload("res://scenes/world/world.tscn")
const TIMEOUT_MSEC := 5000

var _port: int


func before_test() -> void:
	_port = 40000 + 4 * randi_range(0, 4999)


func test_loading_indicator_covers_the_game_while_connecting() -> void:
	var runner := _world(true, 5.0)
	await runner.simulate_frames(2)

	assert_bool(_overlay(runner).is_covering()).is_true()
	assert_bool(_overlay(runner).get_node("%Spinner").is_visible_in_tree()).is_true()
	assert_bool(_overlay(runner).get_node("%RetryButton").is_visible_in_tree()).is_false()


func test_character_cant_be_moved_while_connecting() -> void:
	var runner := _world(true, 5.0)
	await runner.simulate_frames(2)

	await _right_click_ground(runner)

	assert_bool((runner.find_child("Player") as Player).is_moving()).is_false()


func test_loading_indicator_goes_away_and_character_can_move_once_connected() -> void:
	var runner := _world(true, 0.2)
	await _wait_for_state(runner, GameSession.State.HOSTING)

	await _right_click_ground(runner)

	assert_bool(_overlay(runner).is_covering()).is_false()
	assert_bool((runner.find_child("Player") as Player).is_moving()).is_true()


func test_failure_and_try_again_button_shown_when_online_server_cant_be_reached() -> void:
	var runner := _world(false)
	await _wait_for_state(runner, GameSession.State.FAILED)

	await _right_click_ground(runner)

	assert_bool(_overlay(runner).is_covering()).is_true()
	assert_bool(_overlay(runner).get_node("%Spinner").is_visible_in_tree()).is_false()
	assert_bool(_overlay(runner).get_node("%RetryButton").is_visible_in_tree()).is_true()
	assert_str((_overlay(runner).get_node("%Message") as Label).text).contains("Couldn't connect")
	assert_bool((runner.find_child("Player") as Player).is_moving()).is_false()


func test_trying_again_shows_the_loading_indicator_again() -> void:
	var runner := _world(false)
	await _wait_for_state(runner, GameSession.State.FAILED)
	var retry: Button = _overlay(runner).get_node("%RetryButton")

	runner.set_mouse_position(retry.get_global_rect().get_center())
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)

	assert_int(_session(runner).state).is_in([GameSession.State.SEARCHING, GameSession.State.JOINING])
	assert_bool(_overlay(runner).get_node("%Spinner").is_visible_in_tree()).is_true()
	assert_bool(retry.is_visible_in_tree()).is_false()


## Starts the world, on the local network or trying an online server that
## isn't there, on ports no other test uses.
func _world(local: bool, search_time := 0.5) -> GdUnitSceneRunner:
	# The scene runner only frees scenes it loads itself, so free this one too.
	var world: World = auto_free(WORLD.instantiate())
	world.local = local
	var session: GameSession = world.get_node("Session")
	session.online_server = "127.0.0.1"
	session.online_port = _port + 2
	session.online_time = 0.5
	session.game_port = _port
	session.discovery_port = _port + 1
	session.bind_address = "127.0.0.1"
	session.search_time = search_time
	return scene_runner(world)


func _wait_for_state(runner: GdUnitSceneRunner, state: GameSession.State) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MSEC
	while _session(runner).state != state and Time.get_ticks_msec() < deadline:
		await runner.simulate_frames(1)


func _right_click_ground(runner: GdUnitSceneRunner) -> void:
	var camera := runner.scene().get_viewport().get_camera_3d()
	runner.set_mouse_position(camera.unproject_position(Vector3(3, 0, -2)))
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)


func _overlay(runner: GdUnitSceneRunner) -> ConnectionOverlay:
	return runner.find_child("ConnectionOverlay")


func _session(runner: GdUnitSceneRunner) -> GameSession:
	return runner.find_child("Session")
