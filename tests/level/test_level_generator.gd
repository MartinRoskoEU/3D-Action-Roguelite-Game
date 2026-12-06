extends SceneTree

const PREVIEW := preload("res://tests/level/level_preview.tscn")
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN
]

class FixtureModelPlacer extends LevelModelPlacer:
	var model_scene: PackedScene
	var invalid_scene: PackedScene

	func plan(
		graph: LevelGraph, layout: LevelLayout, voxel_size: float, generation_seed: int
	) -> Array[LevelModelPlacer.Placement]:
		var rng := RandomNumberGenerator.new()
		rng.seed = generation_seed
		var placements: Array[LevelModelPlacer.Placement] = []
		for area in [layout.rooms[graph.start_room], layout.corridors[0]]:
			var center := Rect2(area).get_center()
			var origin := Vector3(center.x * voxel_size, 0.6, center.y * voxel_size)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			placements.append(LevelModelPlacer.Placement.new(model_scene, Transform3D(basis, origin)))
		if invalid_scene != null:
			placements.append(LevelModelPlacer.Placement.new(invalid_scene, Transform3D.IDENTITY))
		return placements


var _failures := 0
var _cases := 0
var _has_branch := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var defaults := LevelSettings.new()
	_check(is_equal_approx(defaults.voxel_size, 0.5), "Structural cells default to 0.5 meters.")
	_check(
		defaults.room_min_width == 12 and defaults.room_min_depth == 12
		and defaults.room_max_width == 24 and defaults.room_max_depth == 24,
		"Default room sides range from 12 to 24 cells on both axes."
	)
	_check(is_equal_approx(defaults.corridor_width * defaults.voxel_size, 2.0)
		and is_equal_approx(defaults.wall_height * defaults.voxel_size, 3.0),
		"The finer default grid retains the corridor width and wall height in meters.")
	for generation_seed in range(-64, 64):
		_verify_seed(generation_seed, defaults)
	var varied := LevelSettings.new()
	varied.room_min_width = 4
	varied.room_max_width = 9
	varied.room_min_depth = 5
	varied.room_max_depth = 8
	varied.corridor_width = 4
	varied.extra_connections = 0
	varied.voxel_size = 0.25
	for generation_seed in range(32):
		varied.room_count = 2 + generation_seed * 2
		_verify_seed(generation_seed, varied)
	var maximum := LevelSettings.new()
	maximum.room_count = 64
	maximum.room_min_width = 24
	maximum.room_max_width = 24
	maximum.room_min_depth = 24
	maximum.room_max_depth = 24
	maximum.corridor_width = 24
	maximum.extra_connections = 64
	maximum.wall_height = 8
	maximum.voxel_size = 4.0
	for generation_seed in [-9223372036854775807 - 1, 9223372036854775807]:
		_verify_seed(generation_seed, maximum)
	_check(_has_branch, "At least one generated graph has a branching room.")
	await _verify_preview()
	await _verify_model_placement()
	_verify_main_scene()
	print("Level functional checks: %d seed/settings cases, %d failures." % [_cases, _failures])
	quit(0 if _failures == 0 else 1)


func _verify_seed(generation_seed: int, settings: LevelSettings) -> void:
	_cases += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = generation_seed
	var graph := LevelGraph.generate(settings.room_count, settings.extra_connections, rng)
	var layout := LevelLayout.generate(graph, settings, rng)
	var voxels := LevelVoxels.generate(graph, layout, settings)
	rng.seed = generation_seed
	var repeated_graph := LevelGraph.generate(settings.room_count, settings.extra_connections, rng)
	var repeated_layout := LevelLayout.generate(repeated_graph, settings, rng)
	var repeated_voxels := LevelVoxels.generate(repeated_graph, repeated_layout, settings)
	var context := "seed %d / %d rooms" % [generation_seed, settings.room_count]
	_check(
		graph.edges == repeated_graph.edges and graph.start_room == repeated_graph.start_room
		and graph.lock_room == repeated_graph.lock_room and layout.rooms == repeated_layout.rooms
		and layout.corridors == repeated_layout.corridors
		and voxels.columns == repeated_voxels.columns, "%s: deterministic output" % context
	)
	_check(_verify_layout(graph, layout, settings), "%s: graph and spatial layout" % context)
	_check(_verify_floors(graph, layout, voxels), "%s: one connected floor area" % context)


func _verify_layout(graph: LevelGraph, layout: LevelLayout, settings: LevelSettings) -> bool:
	if layout.rooms.size() != settings.room_count or graph.start_room == graph.lock_room:
		return false
	var degrees := PackedInt32Array()
	degrees.resize(graph.slots.size())
	var candidates := 0
	for a in range(layout.rooms.size()):
		var size := layout.rooms[a].size
		if (
			size.x < settings.room_min_width or size.x > settings.room_max_width
			or size.y < settings.room_min_depth or size.y > settings.room_max_depth
		):
			return false
		for b in range(a + 1, layout.rooms.size()):
			if layout.rooms[a].intersects(layout.rooms[b]):
				return false
			var offset := (graph.slots[a] - graph.slots[b]).abs()
			if offset.x + offset.y == 1:
				candidates += 1
	var expected_edges := mini(candidates, settings.room_count - 1 + settings.extra_connections)
	if graph.edges.size() != expected_edges or layout.corridors.size() != expected_edges:
		return false
	var edges_seen: Dictionary[Vector2i, bool] = {}
	for index in range(graph.edges.size()):
		var edge := graph.edges[index]
		var corridor := layout.corridors[index]
		var offset := (graph.slots[edge.x] - graph.slots[edge.y]).abs()
		if edges_seen.has(edge) or offset.x + offset.y != 1:
			return false
		edges_seen[edge] = true
		degrees[edge.x] += 1
		degrees[edge.y] += 1
		var width_axis := Vector2i.AXIS_X if offset.x == 0 else Vector2i.AXIS_Y
		if corridor.size[width_axis] != settings.corridor_width:
			return false
		for room_id in range(layout.rooms.size()):
			var entrance := layout.rooms[room_id].intersection(corridor)
			if room_id == edge.x or room_id == edge.y:
				if entrance.size[width_axis] != settings.corridor_width:
					return false
			elif entrance.has_area():
				return false
	if degrees.has(3) or degrees.has(4):
		_has_branch = true
	return _verify_graph_distances(graph)


func _verify_graph_distances(graph: LevelGraph) -> bool:
	var distance: Dictionary[int, int] = {graph.start_room: 0}
	var queue: Array[int] = [graph.start_room]
	var cursor := 0
	while cursor < queue.size():
		var room := queue[cursor]
		cursor += 1
		for edge in graph.edges:
			if edge.x != room and edge.y != room:
				continue
			var neighbor := edge.y if edge.x == room else edge.x
			if not distance.has(neighbor):
				distance[neighbor] = distance[room] + 1
				queue.append(neighbor)
	return (
		queue.size() == graph.slots.size() and distance.has(graph.lock_room)
		and distance[graph.lock_room] == distance[queue.back()]
	)


func _verify_floors(graph: LevelGraph, layout: LevelLayout, voxels: LevelVoxels) -> bool:
	var start := layout.rooms[graph.start_room].position - voxels.bounds.position
	var lock := layout.rooms[graph.lock_room].position - voxels.bounds.position
	if (
		voxels.block_at_local(start.x, start.y) != LevelVoxels.Block.START
		or voxels.block_at_local(lock.x, lock.y) != LevelVoxels.Block.LOCK
	):
		return false
	var visited := PackedByteArray()
	visited.resize(voxels.columns.size())
	visited[voxels.index(start.x, start.y)] = 1
	var queue: Array[Vector2i] = [start]
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for direction in DIRECTIONS:
			var next := cell + direction
			var block := voxels.block_at_local(next.x, next.y)
			if block == LevelVoxels.Block.AIR or block == LevelVoxels.Block.WALL:
				continue
			var index := voxels.index(next.x, next.y)
			if visited[index] == 0:
				visited[index] = 1
				queue.append(next)
	var floor_count := (
		voxels.columns.count(LevelVoxels.Block.FLOOR)
		+ voxels.columns.count(LevelVoxels.Block.START)
		+ voxels.columns.count(LevelVoxels.Block.LOCK)
	)
	return visited[voxels.index(lock.x, lock.y)] == 1 and queue.size() == floor_count


func _verify_preview() -> void:
	var preview := PREVIEW.instantiate() as LevelPreview
	root.add_child(preview)
	var level := preview.level
	_check(level.mesh != null, "Preview builds on launch.")
	if level.mesh == null:
		return
	var first_columns := level.voxels.columns.duplicate()
	var first_graph := level.graph.edges.duplicate()
	var first_mesh := level.mesh.surface_get_arrays(0)
	_check(preview.rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Orthographic camera.")
	var camera_focus := preview.rig.global_position
	preview.rig.pan(Vector2(2, 1))
	_check(preview.rig.global_position != camera_focus, "Camera pans independently.")
	preview.rig.set_zoom(0.0)
	_check(preview.rig.camera.size == preview.rig.minimum_zoom, "Camera zoom clamps.")

	var next_seed_button := preview.get_node("%NextSeed") as Button
	next_seed_button.pressed.emit()
	_check(level.active_seed == 2, "Next seed button advances the seed.")
	_check(
		level.graph.edges != first_graph and level.voxels.columns != first_columns,
		"A neighboring seed changes graph and voxels."
	)
	var seed_input := preview.get_node("%SeedInput") as LineEdit
	seed_input.text = "9223372036854775808"
	seed_input.text_submitted.emit(seed_input.text)
	_check(level.active_seed == 2, "Out-of-range seed preserves the current level.")
	seed_input.text = "1"
	seed_input.text_submitted.emit(seed_input.text)
	_check(
		level.active_seed == 1 and level.voxels.columns == first_columns
		and level.mesh.surface_get_arrays(0) == first_mesh,
		"Seed submission restores identical voxels and mesh."
	)
	_check(level.get_child_count() == 1, "Repeated builds leave one published level root.")
	var generated := level.get_node("GeneratedLevel")
	var structure := generated.get_node("Structure")
	var body := structure.get_child(1) as StaticBody3D
	_check(_verify_boxes(level.voxels, body), "Merged boxes exactly partition solid columns.")

	var corridor_width := level.settings.corridor_width
	level.settings.corridor_width = 0
	_check(
		not level.regenerate(3).is_empty() and level.active_seed == 1
		and level.get_child(0) == generated, "Invalid settings preserve the published level."
	)
	await physics_frame
	await physics_frame
	_verify_native_collision(level, body)
	level.settings.corridor_width = corridor_width
	for generation_seed in [-17, 42]:
		var issue := level.regenerate(generation_seed)
		_check(issue.is_empty(), "Preview collision fixture regenerates seed %d: %s" % [generation_seed, issue])
		if not issue.is_empty():
			continue
		body = level.get_node("GeneratedLevel/Structure").get_child(1) as StaticBody3D
		_check(_verify_boxes(level.voxels, body), "Exact collision box coverage for seed %d." % generation_seed)
		await physics_frame
		await physics_frame
		_verify_native_collision(level, body)
	preview.queue_free()
	await process_frame


func _verify_model_placement() -> void:
	var level := LevelGenerator.new()
	level.position = Vector3(15, 2, -20)
	root.add_child(level)
	var generation_seed := 37
	if not _build_fixture_level(level, generation_seed):
		return
	var original_edges := level.graph.edges.duplicate()
	var original_rooms := level.layout.rooms.duplicate()
	var original_corridors := level.layout.corridors.duplicate()
	var original_voxels := level.voxels.columns.duplicate()
	var original_mesh := level.mesh.surface_get_arrays(0)
	var original_box_count := level.collision_box_count
	var models := level.get_node("GeneratedLevel/Models")
	_check(models.get_child_count() == 0, "A level can publish without a model placer.")

	var placer := FixtureModelPlacer.new()
	placer.model_scene = _fixture_model_scene()
	level.model_placer = placer
	if not _build_fixture_level(level, generation_seed):
		return
	models = level.get_node("GeneratedLevel/Models")
	_check(models.get_child_count() == 2, "Room and corridor scenes are instantiated.")
	if models.get_child_count() != 2:
		level.queue_free()
		return
	var room_model := models.get_child(0) as Node3D
	var corridor_model := models.get_child(1) as Node3D
	var room_transform := room_model.transform
	var corridor_transform := corridor_model.transform
	var room_center := Rect2(level.layout.rooms[level.graph.start_room]).get_center() * 0.5
	var corridor_center := Rect2(level.layout.corridors[0]).get_center() * 0.5
	_check(room_model.global_position.is_equal_approx(
		level.to_global(Vector3(room_center.x, 0.6, room_center.y))
	), "Room scene uses generator-local meters.")
	_check(corridor_model.global_position.is_equal_approx(
		level.to_global(Vector3(corridor_center.x, 0.6, corridor_center.y))
	), "Corridor scene uses generator-local meters.")
	_check(room_model.get_node("Mesh") is MeshInstance3D, "The model keeps its authored mesh.")
	_check(level.graph.edges == original_edges and level.layout.rooms == original_rooms
		and level.layout.corridors == original_corridors and level.voxels.columns == original_voxels
		and level.mesh.surface_get_arrays(0) == original_mesh
		and level.collision_box_count == original_box_count,
		"Model placement leaves seeded topology, shell mesh, and shell collision unchanged.")

	if not _build_fixture_level(level, generation_seed):
		return
	var generated := level.get_node("GeneratedLevel")
	var repeated_models := generated.get_node("Models")
	var repeated_room := repeated_models.get_child(0) as Node3D
	var repeated_corridor := repeated_models.get_child(1) as Node3D
	_check(repeated_room.transform.is_equal_approx(room_transform)
		and repeated_corridor.transform.is_equal_approx(corridor_transform),
		"The same seed reproduces model transforms.")
	_check(repeated_room != room_model and not models.is_inside_tree(),
		"Regeneration replaces the model branch with fresh instances.")

	var invalid_root := Node2D.new()
	placer.invalid_scene = PackedScene.new()
	_check(placer.invalid_scene.pack(invalid_root) == OK, "2D fixture packs successfully.")
	invalid_root.free()
	var problem := level.regenerate(generation_seed + 1)
	_check(not problem.is_empty() and level.get_node("GeneratedLevel") == generated
		and level.active_seed == generation_seed, "Invalid model rolls back the full replacement.")

	await physics_frame
	await physics_frame
	var space := level.get_world_3d().direct_space_state
	var start := repeated_room.global_position + Vector3.UP
	var end := repeated_room.global_position - Vector3.UP
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, end))
	_check(hit.get("collider") == repeated_room.get_node("Body"),
		"The standalone scene's own collision registers independently of the shell.")
	level.queue_free()
	await process_frame


func _build_fixture_level(level: LevelGenerator, generation_seed: int) -> bool:
	var problem := level.regenerate(generation_seed)
	_check(problem.is_empty(), "Model placement fixture builds: %s" % problem)
	if not problem.is_empty():
		level.queue_free()
	return problem.is_empty()


func _fixture_model_scene() -> PackedScene:
	var model := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = BoxMesh.new()
	model.add_child(mesh)
	mesh.owner = model
	var body := StaticBody3D.new()
	body.name = "Body"
	model.add_child(body)
	body.owner = model
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	body.add_child(collider)
	collider.owner = model
	var scene := PackedScene.new()
	_check(scene.pack(model) == OK, "Model fixture packs successfully.")
	model.free()
	return scene


func _verify_main_scene() -> void:
	var path := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	_check(path == "res://level/level.tscn", "Project starts in the gameplay Level scene.")
	if path != "res://level/level.tscn":
		return
	var scene := load(path) as PackedScene
	_check(scene != null, "Gameplay Level scene loads.")
	if scene == null:
		return
	_check(ProjectSettings.get_setting("display/window/size/mode") == Window.MODE_WINDOWED,
		"Project starts in Windowed mode so the editor can embed it.")

	var first := scene.instantiate() as Level
	root.add_child(first)
	_check(first.generator.mesh != null, "Level generates geometry on startup.")
	_check(first.generator.collision_box_count > 0, "Level generates collision on startup.")
	_check(first.find_children("*", "Control").is_empty(), "Main scene contains no preview UI.")
	if first.generator.voxels != null:
		_verify_game_camera(first)
	var generation_seed := first.generator.active_seed
	var columns := first.generator.voxels.columns if first.generator.voxels else PackedByteArray()
	first.free()

	var second := scene.instantiate() as Level
	root.add_child(second)
	_check(second.generator.mesh != null and second.generator.active_seed != generation_seed,
		"Launching again generates a fresh seed.")
	second.free()

	var replay := scene.instantiate() as Level
	replay.use_fixed_seed = true
	var generator := replay.get_node("LevelGenerator") as LevelGenerator
	generator.settings = generator.settings.duplicate() as LevelSettings
	generator.settings.seed = generation_seed
	root.add_child(replay)
	_check(replay.generator.mesh != null and replay.generator.active_seed == generation_seed
		and replay.generator.voxels.columns == columns, "Explicit seed reproduces the startup level.")
	replay.free()


func _verify_game_camera(level: Level) -> void:
	var rig := level.camera_rig
	var generator := level.generator
	var start := Rect2(generator.layout.rooms[generator.graph.start_room]).get_center()
	var focus := generator.to_global(
		Vector3(start.x, 0.0, start.y) * generator.voxels.voxel_size
	)
	_check(rig.global_position.is_equal_approx(focus), "Camera starts at the starting room center.")
	var active_camera := level.get_viewport().get_camera_3d()
	_check(active_camera == rig.camera, "Gameplay Camera3D is the active viewport camera.")
	if active_camera != null:
		var angles := active_camera.global_rotation_degrees
		_check(active_camera.projection == Camera3D.PROJECTION_PERSPECTIVE,
			"Active gameplay camera uses perspective projection.")
		_check(angles.is_equal_approx(Vector3(-55.0, 45.0, 0.0)),
			"Active gameplay camera uses the specified pitch, yaw, and roll.")
		_check(is_equal_approx(active_camera.fov, 42.0), "Active gameplay camera uses a 42-degree FOV.")
		print("Active Camera3D: projection=%d, pitch=%.1f, yaw=%.1f, roll=%.1f, FOV=%.1f, span=%.1f m." % [
			active_camera.projection, angles.x, angles.y, angles.z, active_camera.fov, rig.get_zoom()
		])
	_check(is_equal_approx(rig.get_zoom(), 16.0), "Camera starts at the close gameplay span.")
	_check(is_equal_approx(rig.minimum_zoom, 10.0) and is_equal_approx(rig.maximum_zoom, 24.0),
		"Gameplay zoom limits keep the view near the focus.")
	_check(is_equal_approx(rig.movement_speed, 10.0), "Camera uses the close-view pan speed.")
	var initial_rotation := rig.camera.global_rotation_degrees
	_check(rig.is_processing() and rig.is_processing_unhandled_input(), "Free camera input is active.")

	# Control the frame steps while sending normal mapped input to the scene.
	rig.set_process(false)
	_send_camera_key(KEY_UP, true)
	rig._process(0.5)
	var forward := rig.global_position - focus
	var heading := Vector3(-1.0, 0.0, -1.0).normalized()
	_check(forward.is_equal_approx(heading * rig.movement_speed * 0.5),
		"Camera forward movement follows its yaw and stays horizontal.")
	rig.focus_at(focus)
	_send_camera_key(KEY_RIGHT, true)
	for frame in range(5):
		rig._process(0.1)
	var diagonal := rig.global_position - focus
	_send_camera_key(KEY_UP, false)
	_send_camera_key(KEY_RIGHT, false)
	_check(is_equal_approx(diagonal.length(), forward.length()) and is_zero_approx(diagonal.y),
		"Diagonals and different frame steps preserve speed and height.")

	var initial_zoom := rig.get_zoom()
	var initial_distance := rig.camera.position.z
	var expected_distance := initial_zoom / (2.0 * tan(deg_to_rad(21.0)))
	_check(is_equal_approx(initial_distance, expected_distance), "Dolly produces the configured focus span.")
	_send_camera_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(is_equal_approx(rig.get_zoom(), initial_zoom / (1.0 + rig.zoom_speed))
		and is_equal_approx(rig.camera.position.z, initial_distance / (1.0 + rig.zoom_speed)),
		"Mouse wheel up zooms in by the configured step.")
	_send_camera_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_check(is_equal_approx(rig.get_zoom(), initial_zoom), "Mouse wheel down zooms out.")
	rig.set_zoom(rig.minimum_zoom)
	_send_camera_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(is_equal_approx(rig.get_zoom(), rig.minimum_zoom), "Zoom respects the minimum.")
	rig.set_zoom(rig.maximum_zoom)
	_send_camera_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_check(is_equal_approx(rig.get_zoom(), rig.maximum_zoom), "Zoom respects the maximum.")
	_check(rig.camera.global_rotation_degrees.is_equal_approx(initial_rotation),
		"Pan and zoom preserve the fixed gameplay viewing direction.")


func _send_camera_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _send_camera_wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _verify_boxes(voxels: LevelVoxels, body: StaticBody3D) -> bool:
	var heights := PackedByteArray()
	heights.resize(voxels.columns.size())
	var voxel_size := voxels.voxel_size
	for owner in body.get_shape_owners():
		var box := body.shape_owner_get_shape(owner, 0) as BoxShape3D
		var offset := body.shape_owner_get_transform(owner).origin
		var start := Vector3i(((offset - box.size * 0.5) / voxel_size).round())
		var size := Vector3i((box.size / voxel_size).round())
		if start.y != -1:
			return false
		for z in range(start.z, start.z + size.z):
			for x in range(start.x, start.x + size.x):
				var index := voxels.index(x, z)
				if heights[index] != 0:
					return false
				heights[index] = size.y
	for index in range(heights.size()):
		if heights[index] != voxels.height_of(voxels.columns[index] as LevelVoxels.Block):
			return false
	return true


func _verify_native_collision(level: LevelGenerator, body: StaticBody3D) -> void:
	var voxels := level.voxels
	var space := level.get_world_3d().direct_space_state
	for edge in level.graph.edges:
		var start := _room_probe(level.layout.rooms[edge.x], voxels.voxel_size)
		var end := _room_probe(level.layout.rooms[edge.y], voxels.voxel_size)
		var corridor_ray := PhysicsRayQueryParameters3D.create(start, end)
		_check(space.intersect_ray(corridor_ray).is_empty(),
			"Native physics: seed %d corridor %s is clear." % [level.active_seed, edge])

	for block in [LevelVoxels.Block.START, LevelVoxels.Block.LOCK, LevelVoxels.Block.WALL,
			LevelVoxels.Block.AIR]:
		var index := voxels.columns.find(block)
		_check(index >= 0, "Physics fixture contains block %d." % block)
		if index < 0:
			continue
		var width := voxels.bounds.size.x
		@warning_ignore("integer_division")
		var cell := Vector2i(index % width, index / width) + voxels.bounds.position
		var center := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * voxels.voxel_size
		var ray := PhysicsRayQueryParameters3D.create(
			center + Vector3.UP * 20.0, center + Vector3.DOWN * 20.0
		)
		var hit := space.intersect_ray(ray)
		var expected_y := voxels.wall_height * voxels.voxel_size if (
			block == LevelVoxels.Block.WALL
		) else 0.0
		if block == LevelVoxels.Block.AIR:
			_check(hit.is_empty(), "Native physics: air is empty.")
		else:
			_check(
				hit.get("collider") == body
				and is_equal_approx((hit.get("position", Vector3.INF) as Vector3).y, expected_y),
				"Native physics: block %d hits the current body at the expected height." % block
			)


func _room_probe(room: Rect2i, voxel_size: float) -> Vector3:
	var center := room.get_center()
	return Vector3(center.x + 0.5, 0.5, center.y + 0.5) * voxel_size


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr(message)
