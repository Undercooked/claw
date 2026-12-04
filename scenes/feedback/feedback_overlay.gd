class_name FeedbackOverlay
extends CanvasLayer
## A screen where the player types feedback and submits it. Submitting saves
## the text as a .txt file in the feedback folder. Cancel or Esc closes it
## without saving.

## Where submitted feedback is saved, one .txt file per submission.
@export var feedback_folder := "user://feedback"

@onready var _text_box: TextEdit = %TextBox
@onready var _submit_button: Button = %SubmitButton
@onready var _cancel_button: Button = %CancelButton


func _ready() -> void:
	_text_box.text_changed.connect(_update_submit_button)
	_submit_button.pressed.connect(submit)
	_cancel_button.pressed.connect(close)
	_update_submit_button()
	hide()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Shows the overlay with an empty text box, ready for typing.
func open() -> void:
	_text_box.clear()
	_update_submit_button()
	show()
	_text_box.grab_focus()


func close() -> void:
	hide()


func is_open() -> bool:
	return visible


## Saves the entered text to a new file in the feedback folder and closes the
## overlay. Does nothing if no text has been entered.
func submit() -> void:
	if not _has_text():
		return
	DirAccess.make_dir_recursive_absolute(feedback_folder)
	var file := FileAccess.open(_new_file_path(), FileAccess.WRITE)
	if file == null:
		push_error("Couldn't save feedback: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(_text_box.text)
	file.close()
	close()


func _has_text() -> bool:
	return not _text_box.text.strip_edges().is_empty()


func _update_submit_button() -> void:
	_submit_button.disabled = not _has_text()


## A path in the feedback folder named after the current time, that no file
## uses yet.
func _new_file_path() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := feedback_folder.path_join("feedback_%s.txt" % stamp)
	var n := 2
	while FileAccess.file_exists(path):
		path = feedback_folder.path_join("feedback_%s_%d.txt" % [stamp, n])
		n += 1
	return path
