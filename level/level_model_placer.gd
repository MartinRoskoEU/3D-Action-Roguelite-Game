class_name LevelModelPlacer
extends Resource
## Optional placement policy for authored 3D scenes.


class Placement extends RefCounted:
	var scene: PackedScene
	var local_transform: Transform3D

	func _init(model_scene: PackedScene, transform: Transform3D) -> void:
		scene = model_scene
		local_transform = transform


## Override to return placements in deterministic order for the same inputs.
## Read the graph and layout without modifying them. Placement transforms use
## generator-local meters, with the structural floor at y = 0.
func plan(
	_graph: LevelGraph, _layout: LevelLayout, _voxel_size: float, _seed: int
) -> Array[Placement]:
	return []


## Populates a detached Models branch owned by the candidate level.
## A non-empty result is an error. The caller frees the detached branch on failure.
func populate(
	models: Node3D, graph: LevelGraph, layout: LevelLayout, voxel_size: float, generation_seed: int
) -> String:
	var placements := plan(graph, layout, voxel_size, generation_seed)
	for index in range(placements.size()):
		var placement := placements[index]
		if placement == null or placement.scene == null or not placement.scene.can_instantiate():
			return "Model placement %d requires an instantiable scene." % index
		if not placement.local_transform.is_finite():
			return "Model placement %d requires a finite transform." % index
		var node := placement.scene.instantiate()
		var model := node as Node3D
		if model == null:
			if node != null:
				node.free()
			return "Model placement %d requires a Node3D scene root." % index
		model.transform = placement.local_transform * model.transform
		models.add_child(model, true)
	return ""
