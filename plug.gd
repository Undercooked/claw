extends "res://addons/gd-plug/plug.gd"
## Third-party addons used by the project, installed by gd-plug.
## Run `godot --headless -s plug.gd install` after cloning or changing this file.


func _plugging() -> void:
	_hide_plugged_dir_from_godot()

	# Unit testing. Left out of exported builds by export_presets.cfg.
	# Its own test suite is left out: it isn't part of the release download.
	plug("godot-gdunit-labs/gdUnit4", {
		"tag": "v6.2.3",
		"dev": true,
		"exclude": ["addons/gdUnit4/test"],
	})


## gd-plug quits through request_quit() with no exit code once its background
## work finishes, and the default of -1 makes every run look like a failure.
## No exit code given means success here.
func request_quit(exit_code = 0):
	return super(exit_code)


## gd-plug keeps full clones of each addon's repository in .plugged/. Without a
## .gdignore there, Godot would treat those clones as part of the project and
## see every addon class twice.
func _hide_plugged_dir_from_godot() -> void:
	DirAccess.make_dir_recursive_absolute(DEFAULT_PLUG_DIR)
	var gdignore := DEFAULT_PLUG_DIR.path_join(".gdignore")
	if not FileAccess.file_exists(gdignore):
		FileAccess.open(gdignore, FileAccess.WRITE).close()
