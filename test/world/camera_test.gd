extends GdUnitTestSuite
## Tests for R-002 (the game uses an isometric perspective).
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


func _world_camera() -> Camera3D:
	var runner := scene_runner(WORLD_SCENE)
	return runner.scene().get_viewport().get_camera_3d()
