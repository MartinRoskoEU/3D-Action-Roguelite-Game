extends SceneTree

const LEVEL_SCENE := preload("res://level/level.tscn")
const CAMERA_SCENE := preload("res://camera/top_down_camera_rig.tscn")
const GUARDIAN_SCENE := preload("res://player/guardian/guardian_visuals.tscn")
const SWORD_SCENE := preload("res://player/guardian/accessories/EQ_Sword.glb")
const MIXAMO_BONE_MAP := preload("res://player/guardian/animations/guardian_mixamo_bone_map.tres")
const SOCKET_BONES: Dictionary[StringName, StringName] = {
	&"HeadSocket": &"mixamorig_Head",
	&"LeftShoulderSocket": &"mixamorig_LeftShoulder",
	&"RightShoulderSocket": &"mixamorig_RightShoulder",
	&"BackSocket": &"mixamorig_Spine2",
	&"LeftHandSocket": &"mixamorig_LeftHand",
	&"RightHandSocket": &"mixamorig_RightHand",
	&"LeftShieldSocket": &"mixamorig_LeftForeArm",
	&"RightShieldSocket": &"mixamorig_RightForeArm",
}
const SEEDS: Array[int] = [-17, 1, 42]
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN
]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("Connected gamepads: ", Input.get_connected_joypads())
	_verify_smoothing()
	_verify_locomotion_settings()
	for generation_seed in SEEDS:
		var level := LEVEL_SCENE.instantiate() as Level
		level.use_fixed_seed = true
		var generator := level.get_node("LevelGenerator") as LevelGenerator
		generator.settings = generator.settings.duplicate() as LevelSettings
		generator.settings.seed = generation_seed
		if generation_seed == 42:
			var collision := level.get_node("PlayerCharacter/CollisionShape3D") as CollisionShape3D
			var shape := collision.shape as CapsuleShape3D
			shape.radius = 0.42
			shape.height = 1.65
			var player := level.get_node("PlayerCharacter") as PlayerCharacter
			player.movement_speed = 4.0
		root.add_child(level)
		await _verify_level(level, generation_seed)
		level.queue_free()
		await process_frame
	print("Player checks: %d dungeon seeds, %d failures." % [SEEDS.size(), _failures])
	quit(0 if _failures == 0 else 1)


func _verify_level(level: Level, generation_seed: int) -> void:
	var player := level.player
	var generator := level.generator
	var camera := level.camera_rig
	var initial_focus := camera.global_position
	var initial_camera_transform := camera.camera.transform
	_check(not player.visible, generation_seed, "player waits for generated collision")
	await _step_physics(3)
	_check(player.visible, generation_seed, "player spawns in the main scene")
	_check(camera.global_position.distance_to(initial_focus) < 0.01,
		generation_seed, "camera begins at the entrance-room focus without a spawn jump")
	if not player.visible:
		return
	var collision := player.get_node("CollisionShape3D") as CollisionShape3D
	var shape := collision.shape as CapsuleShape3D
	var visual := player.guardian_visuals
	_check(is_equal_approx(visual.position.y, -shape.height * 0.5)
		and visual.scale.is_equal_approx(Vector3.ONE),
		generation_seed, "Guardian is unscaled and anchored to the capsule foot plane")
	var room := generator.layout.rooms[generator.graph.start_room]
	var center := Rect2(room).get_center() * generator.voxels.voxel_size
	_check(Vector2(player.position.x, player.position.z).is_equal_approx(center),
		generation_seed, "player spawns at the starting room center")
	var spawn_height := player.position.y
	await _step_physics(15)
	_check(player.is_on_floor() and player.position.y < spawn_height
		and absf(player.position.y - shape.height * 0.5) < 0.01,
		generation_seed, "gravity settles the capsule on the dungeon floor")

	var start := player.position
	var forward := Vector3(-1.0, 0.0, -1.0).normalized()
	var right := Vector3(1.0, 0.0, -1.0).normalized()
	if generation_seed == 1:
		await _verify_guardian(player, forward, generation_seed)
		player.position = start
		player.reset_physics_interpolation()
		await _step_physics(65)
	await _verify_follow(level, forward, generation_seed)
	_check(camera.camera.transform.is_equal_approx(initial_camera_transform)
		and camera.camera.projection == Camera3D.PROJECTION_PERSPECTIVE
		and is_equal_approx(camera.get_zoom(), 16.0),
		generation_seed, "following preserves the local camera offset, projection and zoom")
	var keys: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]
	var headings: Array[Vector3] = [forward, -right, -forward, right]
	for index in range(keys.size()):
		player.position = start
		player.reset_physics_interpolation()
		_key(keys[index], true)
		await _step_physics(8)
		_key(keys[index], false)
		var displacement := player.position - start
		displacement.y = 0.0
		_check(_horizontal_velocity(player).is_equal_approx(headings[index] * player.movement_speed)
			and displacement.length() > 0.1
			and displacement.normalized().dot(headings[index]) > 0.99999,
			generation_seed, "WASD follows camera heading, key %s, velocity %s, displacement %s" % [
				OS.get_keycode_string(keys[index]), _horizontal_velocity(player), displacement
			])
	player.position = start
	player.reset_physics_interpolation()
	_key(KEY_W, true)
	_key(KEY_D, true)
	await _step_physics(8)
	_key(KEY_W, false)
	_key(KEY_D, false)
	_check(_horizontal_velocity(player).is_equal_approx(
		(forward + right).normalized() * player.movement_speed
	), generation_seed, "keyboard diagonal is capped at cardinal speed")

	player.position = start
	player.reset_physics_interpolation()
	_axis(JOY_AXIS_LEFT_X, 0.12)
	_axis(JOY_AXIS_LEFT_Y, -0.12)
	await _step_physics(8)
	_check(_horizontal_velocity(player).is_zero_approx(),
		generation_seed, "stick drift stays in the circular deadzone")
	_axis(JOY_AXIS_LEFT_X, 0.5)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _step_physics(8)
	_check(_horizontal_velocity(player).is_equal_approx(right * player.movement_speed * 0.375),
		generation_seed, "half stick retains partial speed after deadzone")
	_axis(JOY_AXIS_LEFT_X, -1.0)
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	await _step_physics(8)
	_check(_horizontal_velocity(player).is_equal_approx(
		(-right - forward).normalized() * player.movement_speed
	), generation_seed, "full stick diagonal is capped and uses both axes")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _step_physics(2)
	_check(_horizontal_velocity(player).is_zero_approx(), generation_seed, "releasing the stick stops movement")

	await _verify_passage(level, start, generation_seed)


func _verify_guardian(player: PlayerCharacter, forward: Vector3, generation_seed: int) -> void:
	var visual := player.guardian_visuals
	var equipment := visual.equipment
	var skeleton := equipment.skeleton
	var animation_player := visual.get_node("AnimationPlayer") as AnimationPlayer
	var tree := visual.get_node("AnimationTree") as AnimationTree
	var walk := animation_player.get_animation(&"Locomotion/Walking")
	_check(is_equal_approx(walk.length, 62.0 / 60.0) and walk.loop_mode == Animation.LOOP_LINEAR,
		generation_seed, "Walking remains available with its original duration and loop")
	_verify_mixamo_tracks(animation_player.get_animation(&"Running/Unarmed Run Forward"),
		skeleton, generation_seed, 0.8)
	_verify_mixamo_tracks(animation_player.get_animation(&"Idle/Idle"), skeleton, generation_seed, 59.0 / 30.0)
	var playback := tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	_check(playback.get_current_node() == &"Idle" and playback.get_current_play_position() > 0.0,
		generation_seed, "Guardian starts in the animated Idle state")
	_check(is_equal_approx(float(tree.get("parameters/Run/TimeScale/scale")), 1.1),
		generation_seed, "Run retains the 10 percent playback increase")
	_check(skeleton.get_bone_count() == 22 and tree.root_motion_track.is_empty(),
		generation_seed, "Guardian retains the imported skeleton and uses no root motion")

	var sword_socket := skeleton.get_node("mixamorig_RightHand/RightHandSocket") as Node3D
	var shield_socket := skeleton.get_node("mixamorig_LeftForeArm/LeftShieldSocket") as Node3D
	var shield := shield_socket.get_child(0)
	_check(equipment.set_accessory(&"RightHandSocket", null) == OK
		and sword_socket.get_child_count() == 0
		and equipment.set_accessory(&"RightHandSocket", SWORD_SCENE) == OK
		and sword_socket.get_child_count() == 1 and shield_socket.get_child(0) == shield,
		generation_seed, "equipment can be removed and re-equipped independently")

	var hand_attachment := sword_socket.get_parent() as BoneAttachment3D
	for cycle in range(2):
		var standing_pose := hand_attachment.transform
		_key(KEY_W, true)
		await _step_physics(4)
		await process_frame
		_check(playback.get_current_node() == &"Run" and playback.get_fading_from_node() == &"Idle",
			generation_seed, "movement crossfades from Idle to Run")
		_verify_guardian_sockets(skeleton, generation_seed)
		await _step_physics(14)
		_check(not hand_attachment.transform.is_equal_approx(standing_pose)
			and visual.global_basis.z.normalized().dot(forward) > 0.999,
			generation_seed, "Run poses the skeleton and faces travel using +Z")
		_key(KEY_W, false)
		await _step_physics(4)
		await process_frame
		_check(playback.get_current_node() == &"Idle" and playback.get_fading_from_node() == &"Run",
			generation_seed, "stopping crossfades from Run to Idle")
		_verify_guardian_sockets(skeleton, generation_seed)
		await _step_physics(14)
		var idle_pose := hand_attachment.transform
		await _step_physics(10)
		_check(playback.get_current_node() == &"Idle" and playback.get_fading_from_node().is_empty()
			and not hand_attachment.transform.is_equal_approx(idle_pose),
			generation_seed, "Idle keeps animating at rest after the fade completes")


func _verify_guardian_sockets(skeleton: Skeleton3D, generation_seed: int) -> void:
	for socket_name in SOCKET_BONES:
		var bone_name := SOCKET_BONES[socket_name]
		var attachment := skeleton.get_node(NodePath(bone_name)) as BoneAttachment3D
		var socket := attachment.get_node(NodePath(socket_name)) as Node3D
		var bone_pose := skeleton.get_bone_global_pose(skeleton.find_bone(bone_name))
		_check(attachment.bone_name == bone_name and attachment.transform.is_equal_approx(bone_pose)
			and socket.get_child_count() == (0 if socket_name in [&"LeftHandSocket", &"RightShieldSocket"] else 1),
			generation_seed, "%s follows its original bone and carries the intended loadout" % socket_name)


func _verify_mixamo_tracks(clip: Animation, skeleton: Skeleton3D, generation_seed: int, duration: float) -> void:
	_check(clip != null, generation_seed, "native FBX library exposes the expected clip")
	if clip == null:
		return
	var profile := MIXAMO_BONE_MAP.profile
	for index in profile.bone_size:
		var bone_name := MIXAMO_BONE_MAP.get_skeleton_bone_name(profile.get_bone_name(index))
		var bone := skeleton.find_bone(bone_name)
		_check(bone >= 0 and skeleton.get_bone_rest(bone).is_equal_approx(
			profile.get_reference_pose(index)
		), generation_seed, "%s retarget profile matches the original rest transform" % bone_name)

	_check(is_equal_approx(clip.length, duration) and clip.loop_mode == Animation.LOOP_LINEAR
		and clip.get_track_count() == skeleton.get_bone_count() + 1,
		generation_seed, "%s loops with 22 Guardian rotations and one hip position track" % clip.resource_name)
	for track in clip.get_track_count():
		var path := clip.track_get_path(track)
		_check(path.get_concatenated_names() == &"Dungeon Humanoid Rig/Skeleton3D"
			and skeleton.find_bone(path.get_concatenated_subnames()) >= 0,
			generation_seed, "%s resolves on the original Guardian skeleton" % path)
		var end_key := clip.track_get_key_count(track) - 1
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var first: Quaternion = clip.track_get_key_value(track, 0)
			var last: Quaternion = clip.track_get_key_value(track, end_key)
			_check(absf(first.normalized().dot(last.normalized())) > 0.99999,
				generation_seed, "%s matches at the loop seam" % path)
		else:
			_check(clip.track_get_type(track) == Animation.TYPE_POSITION_3D
				and path.get_concatenated_subnames() == &"mixamorig_Hips",
				generation_seed, "only the hip position track survives retargeting")
			for key in range(end_key + 1):
				var position: Vector3 = clip.track_get_key_value(track, key)
				_check(is_zero_approx(position.x) and is_zero_approx(position.z),
					generation_seed, "hip motion stays in place")
			_check(clip.track_get_key_value(track, 0).is_equal_approx(
				clip.track_get_key_value(track, end_key)
			), generation_seed, "hip height matches at the loop seam")


func _verify_locomotion_settings() -> void:
	var defaults := GUARDIAN_SCENE.instantiate() as GuardianVisuals
	var tuned := GUARDIAN_SCENE.instantiate() as GuardianVisuals
	tuned.transition_blend_duration = 0.25
	tuned.run_start_speed = 0.25
	tuned.run_stop_speed = 0.10
	root.add_child(defaults)
	root.add_child(tuned)
	for visual in [defaults, tuned]:
		var tree := visual.get_node("AnimationTree") as AnimationTree
		var machine := tree.tree_root as AnimationNodeStateMachine
		for index in machine.get_transition_count():
			var transition := machine.get_transition(index)
			if machine.get_transition_from(index) != &"Start":
				_check(is_equal_approx(transition.xfade_time, visual.transition_blend_duration),
					1, "both crossfades use their own scene's Inspector duration")

	var tree := tuned.get_node("AnimationTree") as AnimationTree
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var playback := tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	tree.advance(0.0)
	tuned.update_motion(Vector3(0.20, 0.0, 0.0))
	tree.advance(0.02)
	_check(playback.get_current_node() == &"Idle", 1, "movement below the start threshold stays Idle")
	tuned.update_motion(Vector3(0.26, 0.0, 0.0))
	tree.advance(0.02)
	_check(playback.get_current_node() == &"Run", 1, "movement above the start threshold enters Run")
	tuned.update_motion(Vector3.ZERO)
	tree.advance(0.04)
	_check(playback.get_fading_from_node() == &"Idle", 1, "a short input tap does not reverse a fade")
	tree.advance(0.26)
	tuned.update_motion(Vector3(0.20, 0.0, 0.0))
	tree.advance(0.02)
	_check(playback.get_current_node() == &"Run", 1, "speed between thresholds keeps Run active")
	var run_phase := playback.get_current_play_position()
	tree.advance((playback.get_current_length() - run_phase + 0.04) / 1.1)
	_check(playback.get_current_play_position() < run_phase, 1, "Run playback wraps at the loop seam")
	tuned.update_motion(Vector3(0.09, 0.0, 0.0))
	tree.advance(0.02)
	_check(playback.get_current_node() == &"Idle", 1, "movement below the stop threshold enters Idle")
	tree.advance(0.40)
	tree.advance(0.10)
	var idle_phase := playback.get_current_play_position()
	tree.advance(playback.get_current_length() - idle_phase + 0.04)
	_check(idle_phase > 0.04 and playback.get_current_play_position() < idle_phase,
		1, "Idle playback wraps at the loop seam")
	defaults.free()
	tuned.free()


func _verify_smoothing() -> void:
	var rig := CAMERA_SCENE.instantiate() as TopDownCameraRig
	rig.follow_smoothing_speed = 3.0
	var target := Node3D.new()
	target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(rig)
	root.add_child(target)
	for steps in [8, 15, 41]:
		target.position = Vector3.ZERO
		rig.focus_at(Vector3.ZERO)
		rig.follow(target)
		target.position = Vector3.RIGHT * 10.0
		for step in range(steps):
			rig._process(0.25 / steps)
		var expected := 10.0 * (1.0 - exp(-3.0 * 0.25))
		if not is_equal_approx(rig.position.x, expected):
			_failures += 1
			printerr("Camera smoothing did not match the same elapsed time in %d steps." % steps)
	rig.free()
	target.free()


func _verify_follow(level: Level, forward: Vector3, generation_seed: int) -> void:
	var rig := level.camera_rig
	var player := level.player
	var rotation := rig.global_basis
	var initial_offset := rig.global_position - player.global_position
	_key(KEY_W, true)
	await _verify_camera_travel(level, forward, generation_seed, "keyboard")
	_key(KEY_W, false)
	await _step_physics(65)
	_check((rig.global_position - player.global_position).distance_to(initial_offset) < 0.01,
		generation_seed, "camera settles at the original offset after keyboard movement")

	# Manual pan shifts the offset used by subsequent follow updates.
	var before_pan := rig.global_position
	_key(KEY_RIGHT, true)
	await _step_physics(6)
	_key(KEY_RIGHT, false)
	await _step_physics(5)
	var pan := rig.global_position - before_pan
	_check(pan.length() > 0.3, generation_seed, "arrow-key pan still works while following")
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	await _verify_camera_travel(level, -forward, generation_seed, "left stick")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _step_physics(65)
	_check((rig.global_position - player.global_position).distance_to(initial_offset + pan) < 0.01,
		generation_seed, "camera retains the manual pan offset after left-stick movement")
	_check(rig.global_basis.is_equal_approx(rotation), generation_seed, "following preserves camera orientation")


func _verify_camera_travel(level: Level, direction: Vector3, generation_seed: int, input: String) -> void:
	var rig := level.camera_rig
	var player := level.player
	await _step_physics(5)
	await process_frame
	var start := rig.global_position
	var previous := start.dot(direction)
	var previous_physics := player.global_position
	var previous_rendered := player.get_global_transform_interpolated().origin
	var elapsed := 0.0
	var monotonic := true
	var moving_frames := 0
	var frames_between_ticks := 0
	var interpolated_steps := 0
	var samples := 0
	while elapsed < 0.25:
		await process_frame
		var position := rig.global_position.dot(direction)
		var advance := position - previous
		var rendered := player.get_global_transform_interpolated().origin
		if player.global_position == previous_physics:
			frames_between_ticks += 1
			if (rendered - previous_rendered).dot(direction) > 0.0001:
				interpolated_steps += 1
		monotonic = monotonic and advance >= -0.0001
		if advance > 0.0001:
			moving_frames += 1
		previous = position
		previous_physics = player.global_position
		previous_rendered = rendered
		elapsed += rig.get_process_delta_time()
		samples += 1
	_check((rig.global_position - start).dot(direction) > 0.25 and monotonic,
		generation_seed, "camera travel is smooth and in the %s direction" % input)
	_check(moving_frames >= samples * 0.95,
		generation_seed, "camera moves between physics ticks during %s travel (%d/%d frames)" % [
			input, moving_frames, samples
		])
	_check(interpolated_steps >= frames_between_ticks * 0.95,
		generation_seed, "player render pose advances between physics ticks during %s travel (%d/%d frames)" % [
			input, interpolated_steps, frames_between_ticks
		])


func _verify_passage(level: Level, start: Vector3, generation_seed: int) -> void:
	var generator := level.generator
	var graph := generator.graph
	var entrance := graph.start_room
	var neighbors: Dictionary[Vector2i, int] = {}
	for edge in graph.edges:
		if edge.x == entrance or edge.y == entrance:
			var neighbor := edge.y if edge.x == entrance else edge.x
			neighbors[graph.slots[neighbor] - graph.slots[entrance]] = neighbor

	# Align the camera to the grid so input can walk straight through a corridor.
	level.camera_rig.rotation_degrees.y = 0.0
	var player := level.player
	var wall_tested := false
	for direction in DIRECTIONS:
		if not neighbors.has(direction):
			player.position = start
			player.reset_physics_interpolation()
			_move_stick(direction)
			await _step_physics(100)
			_check(player.is_on_wall() and player.is_on_floor(), generation_seed, "dungeon wall stops the player")
			await _step_physics(65)
			var animation_tree := player.guardian_visuals.get_node("AnimationTree") as AnimationTree
			var locomotion := animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
			_check(locomotion.get_current_node() == &"Idle",
				generation_seed, "blocked movement returns to Idle while the stick is held")
			var wall_focus := level.camera_rig.global_position
			var max_drift := 0.0
			for frame in range(20):
				await process_frame
				max_drift = maxf(max_drift, wall_focus.distance_to(level.camera_rig.global_position))
			_move_stick(Vector2i.ZERO)
			_check(max_drift < 0.001, generation_seed, "camera settles within 1 mm while pressing against a wall")
			wall_tested = true
			break
	_check(wall_tested, generation_seed, "starting room has a wall to test")

	var direction: Vector2i = neighbors.keys()[0]
	var target := generator.layout.rooms[neighbors[direction]]
	var voxel_size := generator.voxels.voxel_size
	var room_center := Rect2(target).get_center() * voxel_size
	var distance := Vector2(start.x, start.z).distance_to(room_center)
	player.position = start
	player.reset_physics_interpolation()
	_move_stick(direction)
	await _step_physics(ceili(distance / player.movement_speed * Engine.physics_ticks_per_second))
	_move_stick(Vector2i.ZERO)
	var final_cell := Vector2(player.position.x, player.position.z) / voxel_size
	_check(Rect2(target).has_point(final_cell) and player.is_on_floor(),
		generation_seed, "capsule walks through the corridor and enters the neighboring room")


func _step_physics(ticks: int) -> void:
	for index in range(ticks):
		await physics_frame


func _horizontal_velocity(player: PlayerCharacter) -> Vector3:
	return Vector3(player.velocity.x, 0.0, player.velocity.z)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _move_stick(direction: Vector2i) -> void:
	_axis(JOY_AXIS_LEFT_X, direction.x)
	_axis(JOY_AXIS_LEFT_Y, direction.y)


func _check(condition: bool, generation_seed: int, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("Seed %d: %s" % [generation_seed, message])
