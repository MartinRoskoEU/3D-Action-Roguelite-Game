class_name LevelCollision
extends RefCounted


## Partition the solid columns into exact, disjoint equal-height rectangles.
## Grow along X and then Z, independent of the columns' visual colors.
static func build(voxels: LevelVoxels) -> StaticBody3D:
	var body := StaticBody3D.new()
	var remaining := PackedByteArray()
	remaining.resize(voxels.columns.size())
	for index in range(remaining.size()):
		remaining[index] = voxels.height_of(voxels.columns[index] as LevelVoxels.Block)
	var width := voxels.bounds.size.x
	var depth := voxels.bounds.size.y
	for z in range(depth):
		for x in range(width):
			var height := remaining[voxels.index(x, z)]
			if height == 0:
				continue
			var end_x := x + 1
			while end_x < width and remaining[voxels.index(end_x, z)] == height:
				end_x += 1
			var end_z := z + 1
			while end_z < depth and _matches(remaining, end_z * width, x, end_x, height):
				end_z += 1
			for row in range(z, end_z):
				for column in range(x, end_x):
					remaining[voxels.index(column, row)] = 0

			var box := BoxShape3D.new()
			box.size = Vector3(end_x - x, height, end_z - z) * voxels.voxel_size
			var center := Vector3(x, -1, z) * voxels.voxel_size + box.size * 0.5
			var owner := body.create_shape_owner(body)
			body.shape_owner_add_shape(owner, box)
			body.shape_owner_set_transform(owner, Transform3D(Basis.IDENTITY, center))
	return body


static func _matches(row_data: PackedByteArray, offset: int, x: int, end_x: int, height: int) -> bool:
	for column in range(x, end_x):
		if row_data[offset + column] != height:
			return false
	return true
