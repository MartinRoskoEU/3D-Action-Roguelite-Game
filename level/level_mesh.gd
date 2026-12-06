class_name LevelMesh
extends RefCounted

const COLORS: Array[Color] = [
	Color.TRANSPARENT, Color("#46536a"), Color("#38c99a"), Color("#f4ac52"), Color("#72859d")
]

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


static func build(voxels: LevelVoxels) -> ArrayMesh:
	return LevelMesh.new()._build(voxels)


func _build(voxels: LevelVoxels) -> ArrayMesh:
	for z in range(voxels.bounds.size.y):
		for x in range(voxels.bounds.size.x):
			var block := voxels.block_at_local(x, z)
			if block == LevelVoxels.Block.AIR:
				continue
			var height := voxels.height_of(block)
			var bottom := Vector3(x, -1, z) * voxels.voxel_size
			var side := voxels.voxel_size
			var top := bottom + Vector3.UP * side * height
			var color := COLORS[block]
			_quad(top, Vector3.RIGHT * side, Vector3.BACK * side, Vector3.UP, color)
			_quad(bottom, Vector3.BACK * side, Vector3.RIGHT * side, Vector3.DOWN, color)
			_side(voxels, x - 1, z, bottom, height, Vector3.BACK, Vector3.LEFT, color)
			_side(voxels, x + 1, z, bottom + Vector3.RIGHT * side,
				height, Vector3.BACK, Vector3.RIGHT, color)
			_side(voxels, x, z - 1, bottom, height, Vector3.RIGHT, Vector3.FORWARD, color)
			_side(voxels, x, z + 1, bottom + Vector3.BACK * side,
				height, Vector3.RIGHT, Vector3.BACK, color)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	mesh.surface_set_material(0, material)
	return mesh


func _side(
	voxels: LevelVoxels, neighbor_x: int, neighbor_z: int, bottom: Vector3,
	height: int, tangent: Vector3, normal: Vector3, color: Color
) -> void:
	var neighbor_height := voxels.height_of(voxels.block_at_local(neighbor_x, neighbor_z))
	if neighbor_height >= height:
		return
	var side := voxels.voxel_size
	_quad(
		bottom + Vector3.UP * (neighbor_height * side), tangent * side,
		Vector3.UP * ((height - neighbor_height) * side), normal, color
	)


func _quad(origin: Vector3, u: Vector3, v: Vector3, normal: Vector3, color: Color) -> void:
	var first := _vertices.size()
	_vertices.append(origin)
	_vertices.append(origin + u)
	_vertices.append(origin + u + v)
	_vertices.append(origin + v)
	for vertex in range(4):
		_normals.append(normal)
		_colors.append(color)
	# Front faces are clockwise in Godot.
	var forward := u.cross(v).dot(normal) < 0.0
	var second := first + (1 if forward else 3)
	var fourth := first + (3 if forward else 1)
	_indices.append(first)
	_indices.append(second)
	_indices.append(first + 2)
	_indices.append(first)
	_indices.append(first + 2)
	_indices.append(fourth)
