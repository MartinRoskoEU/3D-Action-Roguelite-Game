class_name Level
extends Node3D

## Uses the seed in LevelGenerator.settings when enabled.
@export var use_fixed_seed: bool = false

@onready var generator: LevelGenerator = $LevelGenerator
@onready var camera_rig: TopDownCameraRig = $CameraRig
@onready var player: PlayerCharacter = $PlayerCharacter


func _ready() -> void:
	if generator.settings == null:
		push_error("Assign a LevelSettings resource to the LevelGenerator.")
		return
	var generation_seed := generator.settings.seed
	if not use_fixed_seed:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		generation_seed = rng.seed
	var problem := generator.regenerate(generation_seed)
	if not problem.is_empty():
		push_error(problem)
		return
	var start_room := generator.layout.rooms[generator.graph.start_room]
	var center := Rect2(start_room).get_center()
	var voxel_size := generator.voxels.voxel_size
	var floor_center := generator.to_global(Vector3(center.x, 0.0, center.y) * voxel_size)
	camera_rig.focus_at(floor_center)

	# Wait for Jolt to synchronize the generated bodies before testing spawn clearance.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not player.spawn_in_room(floor_center, Vector2(start_room.size) * voxel_size):
		push_error("The player capsule does not fit at the starting room center.")
		return
	camera_rig.focus_at(floor_center)
	camera_rig.follow(player)


func _unhandled_key_input(event: InputEvent) -> void:
	if Engine.is_embedded_in_editor() or not event.is_action_pressed(&"toggle_fullscreen"):
		return

	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = Window.MODE_WINDOWED
	else:
		window.mode = Window.MODE_FULLSCREEN
	get_viewport().set_input_as_handled()
