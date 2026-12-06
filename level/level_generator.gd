class_name LevelGenerator
extends Node3D
## Owns one generated level and publishes its structure and models together.
## Call regenerate from the scene thread outside physics query callbacks.

@export var settings: LevelSettings = LevelSettings.new()
@export var model_placer: LevelModelPlacer

var graph: LevelGraph
var layout: LevelLayout
var voxels: LevelVoxels
var active_seed: int
var build_usec: int
var mesh: ArrayMesh
var collision_box_count: int
var _generated_level: Node3D


## World-space envelope of the generated floor and walls above the floor plane.
## Query after the first successful build.
func get_play_area() -> AABB:
	var bounds := voxels.bounds
	var origin := Vector3(bounds.position.x, 0, bounds.position.y) * voxels.voxel_size
	var size := Vector3(bounds.size.x, voxels.wall_height, bounds.size.y) * voxels.voxel_size
	return global_transform * AABB(origin, size)


func regenerate(generation_seed: int) -> String:
	var settings_error := "Assign a LevelSettings resource." if settings == null else (
		settings.validation_error()
	)
	if not settings_error.is_empty():
		return settings_error

	var started := Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	rng.seed = generation_seed
	var next_graph := LevelGraph.generate(settings.room_count, settings.extra_connections, rng)
	var next_layout := LevelLayout.generate(next_graph, settings, rng)
	var next_voxels := LevelVoxels.generate(next_graph, next_layout, settings)
	var models := Node3D.new()
	models.name = "Models"
	if model_placer != null:
		var placement_error := model_placer.populate(
			models, next_graph, next_layout, next_voxels.voxel_size, generation_seed
		)
		if not placement_error.is_empty():
			models.free()
			return placement_error

	var next_mesh := LevelMesh.build(next_voxels)
	var next_body := LevelCollision.build(next_voxels)
	var instance := MeshInstance3D.new()
	instance.mesh = next_mesh
	var structure := Node3D.new()
	structure.name = "Structure"
	var origin := next_voxels.bounds.position
	structure.position = Vector3(origin.x, 0, origin.y) * next_voxels.voxel_size
	structure.add_child(instance)
	structure.add_child(next_body)
	var candidate := Node3D.new()
	candidate.name = "GeneratedLevel"
	candidate.add_child(structure)
	candidate.add_child(models)

	if is_instance_valid(_generated_level):
		remove_child(_generated_level)
		_generated_level.queue_free()
	_generated_level = candidate
	graph = next_graph
	layout = next_layout
	voxels = next_voxels
	mesh = next_mesh
	active_seed = generation_seed
	collision_box_count = next_body.get_shape_owners().size()
	add_child(candidate)
	build_usec = Time.get_ticks_usec() - started
	return ""
