extends SceneTree

const PREVIEW := preload("res://tests/level/level_preview.tscn")
const WARMUP_FRAMES := 60
const MEASURED_FRAMES := 240


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run this profile with a graphical display.")
		quit(1)
		return
	var preview := PREVIEW.instantiate() as LevelPreview
	var stress := "--stress" in OS.get_cmdline_user_args()
	if stress:
		var level := preview.get_node("Level") as LevelGenerator
		level.settings.room_count = 64
		level.settings.room_min_width = 24
		level.settings.room_max_width = 24
		level.settings.room_min_depth = 24
		level.settings.room_max_depth = 24
		level.settings.corridor_width = 24
		level.settings.extra_connections = 64
		level.settings.wall_height = 8
		level.settings.voxel_size = 4.0
	root.add_child(preview)

	var build_samples := PackedFloat64Array()
	var build_count := 8 if stress else 20
	for generation_seed in range(2, 2 + build_count):
		var issue := preview.level.regenerate(generation_seed)
		if not issue.is_empty():
			printerr(issue)
			quit(1)
			return
		build_samples.append(preview.level.build_usec / 1000.0)
		await process_frame

	# Render seed 1 through the same submission path as the inspection UI.
	var seed_input := preview.get_node("%SeedInput") as LineEdit
	seed_input.text = "1"
	seed_input.text_submitted.emit(seed_input.text)
	var viewport_id := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_id, true)
	for frame in range(WARMUP_FRAMES):
		await RenderingServer.frame_post_draw
	var frame_samples := PackedFloat64Array()
	var gpu_samples := PackedFloat64Array()
	var previous := Time.get_ticks_usec()
	for frame in range(MEASURED_FRAMES):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_samples.append((now - previous) / 1000.0)
		previous = now
		var gpu_time := RenderingServer.viewport_get_measured_render_time_gpu(viewport_id)
		if gpu_time > 0.0:
			gpu_samples.append(gpu_time)

	var level := preview.level
	var draw_calls := root.get_render_info(
		Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
	)
	var objects := root.get_render_info(
		Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME
	)
	print("Level profile %s | %s %s | window %s | logical viewport %s | VSync %d" % [
		"stress" if stress else "default", RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), root.size, root.get_visible_rect().size,
		DisplayServer.window_get_vsync_mode()
	])
	_print_timings("Build", build_samples)
	_print_timings("Frame signal interval", frame_samples)
	if not gpu_samples.is_empty():
		_print_timings("Viewport GPU", gpu_samples)
	else:
		print("Viewport GPU timing unavailable.")
	print("Rendering seed %d: %d indexed triangles, %d collision boxes, %d visible objects, %d visible 3D draw calls." % [
		level.active_seed, level.mesh.surface_get_array_index_len(0) * (1.0 / 3.0),
		level.collision_box_count, objects, draw_calls
	])
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			var path := argument.trim_prefix("--capture=")
			var result := root.get_texture().get_image().save_png(path)
			if result != OK:
				printerr("Screenshot could not be written: ", error_string(result))
				quit(1)
				return
	quit()


func _print_timings(label: String, samples: PackedFloat64Array) -> void:
	samples.sort()
	var median := samples[ceili(samples.size() * 0.5) - 1]
	var p95 := samples[ceili(samples.size() * 0.95) - 1]
	var maximum := samples[samples.size() - 1]
	print("%s ms | n=%d | p50=%.3f | p95=%.3f | max=%.3f" % [
		label, samples.size(), median, p95, maximum
	])
