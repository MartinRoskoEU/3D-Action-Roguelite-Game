extends SceneTree


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		printerr("Run this check on a graphical display in a standalone process.")
		quit(1)
		return

	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene"))
	var error := change_scene_to_file(main_scene)
	if error != OK:
		printerr("Unable to load the configured main scene: ", error_string(error))
		quit(1)
		return

	await scene_changed
	await RenderingServer.frame_post_draw
	var mode := DisplayServer.window_get_mode()
	if mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		printerr("Expected standalone Fullscreen mode. Received mode ", mode, ". Launch with --fullscreen.")
		quit(1)
		return

	var fullscreen_size := DisplayServer.window_get_size()
	_press_fullscreen_key()
	await RenderingServer.frame_post_draw
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		printerr("F11 did not return to Windowed mode.")
		quit(1)
		return

	_press_fullscreen_key()
	await RenderingServer.frame_post_draw
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		printerr("F11 did not return to Fullscreen mode.")
		quit(1)
		return

	print("Standalone fullscreen and F11 round trip verified in ",
		current_scene.scene_file_path, " at ", fullscreen_size, ".")
	quit()


func _press_fullscreen_key() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F11
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
