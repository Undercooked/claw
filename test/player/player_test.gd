extends GdUnitTestSuite
## Tests for R-004 (the player controls a single character) and R-005
## (right-clicking tells the character where to move to). Only the ground can
## be right-clicked: not the sky or anything past the ground's edge.

const WORLD_SCENE := "res://scenes/world/world.tscn"
const PLAYER_SCENE := "res://scenes/player/player.tscn"


func test_world_contains_one_player() -> void:
	var runner := scene_runner(WORLD_SCENE)

	var players := runner.scene().find_children("*", "Player", true, false)

	assert_int(players.size()).is_equal(1)


func test_right_click_on_ground_moves_player_there() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	var destination := Vector3(3, 0, -2)

	runner.set_mouse_position(camera.unproject_position(destination))
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_true()
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	# The mouse snaps to whole pixels, and a pixel covers a few centimetres of
	# ground at this camera distance.
	assert_vector(player.global_position).is_equal_approx(destination, Vector3.ONE * 0.1)


func test_left_click_does_not_move_player() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()

	runner.set_mouse_position(camera.unproject_position(Vector3(3, 0, -2)))
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_false()


func test_move_to_walks_at_move_speed_and_stops_on_target() -> void:
	var runner := scene_runner(PLAYER_SCENE)
	var player: Player = runner.scene()
	player.move_speed = 5.0
	player.move_to(Vector3(10, 0, 0))

	# Checked through velocity rather than distance covered, because how many
	# physics steps run in a given number of frames depends on timing.
	await runner.simulate_frames(5)
	assert_bool(player.is_moving()).is_true()
	assert_vector(player.velocity).is_equal_approx(Vector3(5, 0, 0), Vector3.ONE * 0.001)

	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	assert_vector(player.global_position).is_equal_approx(Vector3(10, 0, 0), Vector3.ONE * 0.01)


func test_move_to_ignores_target_height() -> void:
	var runner := scene_runner(PLAYER_SCENE)
	var player: Player = runner.scene()
	player.move_to(Vector3(1, 7, 1))

	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()

	assert_vector(player.global_position).is_equal_approx(Vector3(1, 0, 1), Vector3.ONE * 0.01)


func test_new_move_to_replaces_current_target() -> void:
	var runner := scene_runner(PLAYER_SCENE)
	var player: Player = runner.scene()
	player.move_to(Vector3(10, 0, 0))
	await runner.simulate_frames(5)

	player.move_to(Vector3(0, 0, 2))
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()

	assert_vector(player.global_position).is_equal_approx(Vector3(0, 0, 2), Vector3.ONE * 0.01)


func test_right_click_on_sky_does_not_move_player() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	# The top-left corner of the screen shows sky beyond the ground's edge.
	var corner := Vector2(1, 1)
	var on_ground_plane: Vector3 = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(corner), camera.project_ray_normal(corner))
	assert_bool(maxf(absf(on_ground_plane.x), absf(on_ground_plane.z)) > 25.0) 		.override_failure_message("The screen corner should be past the ground's edge").is_true()

	runner.set_mouse_position(corner)
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_false()


func test_right_click_past_ground_edge_does_not_move_player() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	# The ground is 50 metres across, centred on the origin, so its edge is at
	# x = 25. Stand near it so the area past it is on screen.
	player.global_position = Vector3(22, 0, 0)
	await runner.simulate_frames(2)

	runner.set_mouse_position(camera.unproject_position(Vector3(28, 0, 0)))
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_false()


func test_right_click_on_player_walks_to_ground_behind_it() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	var mouse := camera.unproject_position(player.global_position + Vector3(0, 1.6, 0))
	# The character's head hides the ground behind it. The click goes through
	# the character to that ground.
	var behind: Vector3 = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))

	runner.set_mouse_position(mouse)
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_true()
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	assert_vector(player.global_position).is_equal_approx(behind, Vector3.ONE * 0.1)
