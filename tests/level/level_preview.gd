class_name LevelPreview
extends Node3D

const PAN_PER_VIEW_HEIGHT := 0.7
const ZOOM_STEP := 1.15

@onready var level: LevelGenerator = $Level
@onready var rig: TopDownCameraRig = $CameraRig
@onready var _seed_input: LineEdit = %SeedInput
@onready var _status: Label = %Status


func _ready() -> void:
	%Regenerate.pressed.connect(_submit_seed)
	%NextSeed.pressed.connect(_next_seed)
	%FrameLevel.pressed.connect(frame_level)
	_seed_input.text_submitted.connect(func(_value: String) -> void: _submit_seed())
	if level.settings == null:
		_status.text = "Assign a level settings resource."
		return
	_generate(level.settings.seed)


func _process(delta: float) -> void:
	if _seed_input.has_focus():
		return
	var direction := Vector2(
		float(_pressed(KEY_D, KEY_RIGHT)) - float(_pressed(KEY_A, KEY_LEFT)),
		float(_pressed(KEY_S, KEY_DOWN)) - float(_pressed(KEY_W, KEY_UP))
	)
	if direction != Vector2.ZERO:
		rig.pan(direction.normalized() * rig.camera.size * PAN_PER_VIEW_HEIGHT * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				rig.set_zoom(rig.camera.size / ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				rig.set_zoom(rig.camera.size * ZOOM_STEP)


func frame_level() -> void:
	if level.voxels != null:
		rig.frame_ground_area(level.get_play_area())


func _submit_seed() -> void:
	var value := _seed_input.text.strip_edges()
	if not value.is_valid_int():
		_status.text = "Enter an integer seed."
		return
	var generation_seed := value.to_int()
	# Compare the canonical signed spelling to detect conversion overflow.
	var digits := value.lstrip("+-").lstrip("0")
	var expected := "0" if digits.is_empty() else (
		"-" + digits if value.begins_with("-") else digits
	)
	if expected != str(generation_seed):
		_status.text = "Seed must fit in a signed 64-bit integer."
		return
	_generate(generation_seed)


func _next_seed() -> void:
	if level.active_seed == 9223372036854775807:
		_generate(-9223372036854775807 - 1)
	else:
		_generate(level.active_seed + 1)


func _generate(generation_seed: int) -> void:
	var problem := level.regenerate(generation_seed)
	if not problem.is_empty():
		_status.text = problem
		return
	_seed_input.text = str(generation_seed)
	_seed_input.release_focus()
	var triangles := level.mesh.surface_get_array_index_len(0) * (1.0 / 3.0)
	_status.text = "%d rooms  ·  %d links  ·  %d triangles  ·  %d boxes  ·  %.1f ms build" % [
		level.graph.slots.size(), level.graph.edges.size(), triangles,
		level.collision_box_count, level.build_usec / 1000.0
	]
	frame_level()


func _pressed(physical: Key, arrow: Key) -> bool:
	return Input.is_physical_key_pressed(physical) or Input.is_key_pressed(arrow)
