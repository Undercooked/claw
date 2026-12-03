extends GdUnitTestSuite
## Tests for R-002 (the game uses an isometric perspective) and R-003 (the
## camera is always centred on the player's character).
##
## The camera keeps a perspective lens; what makes the view isometric is its
## angle: looking down along a diagonal of the ground grid, at the angle a cube's
## space diagonal makes with the ground (about 35.26 degrees), with the horizon
## level.

const WORLD_SCENE := "res://scenes/world/world.tscn"


func test_camera_looks_down_at_isometric_angle() -> void:
	var camera := _world_camera()
	var forward := -camera.global_basis.z.normalized()

	var downward_angle := rad_to_deg(asin(-forward.y))

	assert_float(downward_angle).is_equal_approx(rad_to_deg(atan(1.0 / sqrt(2.0))), 0.01)


func test_camera_looks_along_a_ground_diagonal() -> void:
	var camera := _world_camera()
	var forward := -camera.global_basis.z

	assert_float(absf(forward.x)).is_equal_approx(absf(forward.z), 0.0001)
	assert_float(absf(forward.x)).is_greater(0.1)


func test_camera_horizon_is_level_and_upright() -> void:
	var camera := _world_camera()

	assert_float(camera.global_basis.x.y).is_equal_approx(0.0, 0.0001)
	assert_float(camera.global_basis.y.y).is_greater(0.0)


func test_player_starts_in_screen_centre() -> void:
	var runner := scene_runner(WORLD_SCENE)
	await runner.simulate_frames(1)

	_assert_player_centred(runner)


func test_camera_stays_centred_while_player_walks() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	player.move_to(Vector3(20, 0, 5))

	await runner.simulate_frames(10)

	assert_bool(player.is_moving()).is_true()
	assert_float(player.global_position.length()).is_greater(0.1)
	_assert_player_centred(runner)


func test_camera_stays_centred_after_player_stops() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	player.move_to(Vector3(-6, 0, 8))

	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	await runner.simulate_frames(1)

	_assert_player_centred(runner)


func test_camera_keeps_its_angle_and_distance_while_following() -> void:
	var runner := scene_runner(WORLD_SCENE)
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	var basis_before := camera.global_basis
	var offset_before := camera.global_position - player.global_position
	player.move_to(Vector3(-6, 0, 8))

	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	await runner.simulate_frames(1)

	assert_vector(camera.global_basis.x).is_equal_approx(basis_before.x, Vector3.ONE * 0.0001)
	assert_vector(camera.global_basis.y).is_equal_approx(basis_before.y, Vector3.ONE * 0.0001)
	assert_vector(camera.global_basis.z).is_equal_approx(basis_before.z, Vector3.ONE * 0.0001)
	assert_vector(camera.global_position - player.global_position).is_equal_approx(
		offset_before, Vector3.ONE * 0.0001)


## The player's position on screen should be the middle of the view, to
## within a pixel.
func _assert_player_centred(runner: GdUnitSceneRunner) -> void:
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	var centre := camera.get_viewport().get_visible_rect().size / 2

	var on_screen := camera.unproject_position(player.global_position)

	assert_vector(on_screen).is_equal_approx(centre, Vector2.ONE)


func _world_camera() -> Camera3D:
	var runner := scene_runner(WORLD_SCENE)
	return runner.scene().get_viewport().get_camera_3d()
