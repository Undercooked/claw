extends GdUnitTestSuite
## Tests for R-007 to R-011: stopping in the feedback area opens the feedback
## overlay (walking through it, or turning inside it without stopping, doesn't), which has a text box, a Submit button and a Cancel button. Cancel
## or Esc closes it, Submit saves the text as a .txt file, and Submit can't be
## clicked until some text has been entered.

const WORLD_SCENE := "res://scenes/world/world.tscn"

## Each test saves feedback to its own folder, deleted afterwards, so tests
## never touch real player feedback.
var _folder: String


func before_test() -> void:
	_folder = "user://test_feedback_%d" % Time.get_ticks_usec()


func after_test() -> void:
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder.path_join(file))
	DirAccess.remove_absolute(_folder)


func test_overlay_is_closed_when_game_starts() -> void:
	var runner := _world()
	await runner.simulate_frames(2)

	assert_bool(_overlay(runner).is_open()).is_false()
	assert_bool(_overlay(runner).get_node("Dim").is_visible_in_tree()).is_false()


func test_stopping_in_feedback_area_opens_overlay() -> void:
	var runner := _world()
	var player: Player = runner.find_child("Player")
	var zone: FeedbackZone = runner.find_child("FeedbackZone")

	player.move_to(zone.global_position)
	await runner.await_func_on(_overlay(runner), "is_open").wait_until(5000).is_true()

	assert_bool(_overlay(runner).get_node("Dim").is_visible_in_tree()).is_true()


func test_walking_elsewhere_does_not_open_overlay() -> void:
	var runner := _world()
	var player: Player = runner.find_child("Player")
	var zone: FeedbackZone = runner.find_child("FeedbackZone")

	player.move_to(-zone.global_position)
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()

	assert_bool(_overlay(runner).is_open()).is_false()



func test_walking_through_feedback_area_does_not_open_overlay() -> void:
	var runner := _world()
	var player: Player = runner.find_child("Player")
	var zone: FeedbackZone = runner.find_child("FeedbackZone")
	# Straight through the middle of the area and out the other side.
	player.move_to(zone.global_position * 2)

	await _wait_until_inside(runner, zone, player)
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	await runner.simulate_frames(2)

	assert_bool(zone.overlaps_body(player)).is_false()
	assert_bool(_overlay(runner).is_open()).is_false()


func test_changing_direction_in_feedback_area_does_not_open_overlay() -> void:
	var runner := _world()
	var player: Player = runner.find_child("Player")
	var zone: FeedbackZone = runner.find_child("FeedbackZone")
	player.move_to(zone.global_position)

	await _wait_until_inside(runner, zone, player)
	assert_bool(player.is_moving()).is_true()
	player.move_to(zone.global_position + Vector3(0, 0, 5))
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()
	await runner.simulate_frames(2)

	assert_bool(zone.overlaps_body(player)).is_false()
	assert_bool(_overlay(runner).is_open()).is_false()

func test_overlay_has_text_box_submit_and_cancel() -> void:
	var runner := await _world_with_overlay_open()
	var overlay := _overlay(runner)

	assert_object(_text_box(runner)).is_not_null()
	assert_bool(_text_box(runner).is_visible_in_tree()).is_true()
	assert_bool(_text_box(runner).has_focus()).is_true()
	assert_str(_submit(runner).text).is_equal("Submit")
	assert_bool(_submit(runner).is_visible_in_tree()).is_true()
	assert_str(_cancel(runner).text).is_equal("Cancel")
	assert_bool(_cancel(runner).is_visible_in_tree()).is_true()
	assert_int(overlay.find_children("*", "TextEdit", true, false).size()).is_equal(1)
	assert_int(overlay.find_children("*", "BaseButton", true, false).size()).is_equal(2)


func test_clicking_cancel_closes_overlay_without_saving() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "HI")

	await _click(runner, _cancel(runner))

	assert_bool(_overlay(runner).is_open()).is_false()
	assert_array(_saved_files()).is_empty()


func test_pressing_esc_closes_overlay_without_saving() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "HI")

	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.simulate_frames(1)

	assert_bool(_overlay(runner).is_open()).is_false()
	assert_array(_saved_files()).is_empty()


func test_clicking_submit_saves_text_as_txt_file_and_closes() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "HELLO")

	await _click(runner, _submit(runner))

	assert_bool(_overlay(runner).is_open()).is_false()
	var files := _saved_files()
	assert_array(files).has_size(1)
	assert_str(files[0].get_extension()).is_equal("txt")
	assert_str(FileAccess.get_file_as_string(_folder.path_join(files[0]))).is_equal("HELLO")


func test_each_submission_saves_a_new_file() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "ONE")
	await _click(runner, _submit(runner))

	_overlay(runner).open()
	await _type(runner, "TWO")
	await _click(runner, _submit(runner))

	var texts := []
	for file in _saved_files():
		texts.append(FileAccess.get_file_as_string(_folder.path_join(file)))
	assert_array(texts).contains_exactly_in_any_order(["ONE", "TWO"])


func test_default_feedback_folder_is_on_local_machine() -> void:
	var overlay: FeedbackOverlay = auto_free(load("res://scenes/feedback/feedback_overlay.tscn").instantiate())

	assert_str(overlay.feedback_folder).is_equal("user://feedback")


func test_submit_cannot_be_clicked_without_text() -> void:
	var runner := await _world_with_overlay_open()

	assert_bool(_submit(runner).disabled).is_true()
	await _click(runner, _submit(runner))

	assert_bool(_overlay(runner).is_open()).is_true()
	assert_array(_saved_files()).is_empty()


func test_submit_cannot_be_clicked_with_only_spaces() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "  ")

	assert_bool(_submit(runner).disabled).is_true()


func test_submit_becomes_clickable_once_text_is_typed_and_not_after_deleting_it() -> void:
	var runner := await _world_with_overlay_open()

	await _type(runner, "A")
	assert_bool(_submit(runner).disabled).is_false()

	runner.simulate_key_pressed(KEY_BACKSPACE)
	await runner.simulate_frames(1)
	assert_bool(_submit(runner).disabled).is_true()


func test_reopened_overlay_starts_empty() -> void:
	var runner := await _world_with_overlay_open()
	await _type(runner, "OLD")
	await _click(runner, _cancel(runner))

	_overlay(runner).open()
	await runner.simulate_frames(1)

	assert_str(_text_box(runner).text).is_empty()
	assert_bool(_submit(runner).disabled).is_true()


func test_right_click_behind_open_overlay_does_not_move_player() -> void:
	var runner := await _world_with_overlay_open()
	var player: Player = runner.find_child("Player")
	var camera := runner.scene().get_viewport().get_camera_3d()
	await runner.await_func_on(player, "is_moving").wait_until(5000).is_false()

	# Beside the overlay's panel, where only the dimmed background covers the
	# ground.
	var panel: Control = _overlay(runner).get_node("Dim/Panel")
	var mouse := panel.get_global_rect().get_center() + Vector2(panel.size.x / 2 + 100, 0)
	assert_bool(panel.get_global_rect().has_point(mouse)).is_false()
	assert_that(Player.ground_point_under(camera, mouse)).is_not_null()

	runner.set_mouse_position(mouse)
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(1)

	assert_bool(player.is_moving()).is_false()


## Waits, one frame at a time, until the character is inside the area.
func _wait_until_inside(runner: GdUnitSceneRunner, zone: FeedbackZone, player: Player) -> void:
	for i in 300:
		if zone.overlaps_body(player):
			return
		await runner.simulate_frames(1)
	fail("The character never got inside the feedback area")


func _world() -> GdUnitSceneRunner:
	var runner := scene_runner(WORLD_SCENE)
	_overlay(runner).feedback_folder = _folder
	return runner


## Walks the player into the feedback area and waits for the overlay to open.
func _world_with_overlay_open() -> GdUnitSceneRunner:
	var runner := _world()
	var player: Player = runner.find_child("Player")
	player.move_to(runner.find_child("FeedbackZone").global_position)
	await runner.await_func_on(_overlay(runner), "is_open").wait_until(5000).is_true()
	await runner.simulate_frames(1)
	return runner


## Types the text one key at a time. Only capital letters and spaces.
func _type(runner: GdUnitSceneRunner, text: String) -> void:
	for c in text:
		runner.simulate_key_pressed(c.unicode_at(0))
	await runner.simulate_frames(1)


func _click(runner: GdUnitSceneRunner, control: Control) -> void:
	runner.set_mouse_position(control.get_global_rect().get_center())
	runner.simulate_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(1)


func _saved_files() -> PackedStringArray:
	return DirAccess.get_files_at(_folder)


func _overlay(runner: GdUnitSceneRunner) -> FeedbackOverlay:
	return runner.find_child("FeedbackOverlay")


func _text_box(runner: GdUnitSceneRunner) -> TextEdit:
	return runner.find_child("TextBox")


func _submit(runner: GdUnitSceneRunner) -> Button:
	return runner.find_child("SubmitButton")


func _cancel(runner: GdUnitSceneRunner) -> Button:
	return runner.find_child("CancelButton")
