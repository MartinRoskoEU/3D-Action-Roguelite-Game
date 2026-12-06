class_name LevelVoxels
extends RefCounted
## Compact voxel data for the single-floor structural shell. Each X/Z
## column encodes either air, one floor voxel, or a full-height wall stack.

enum Block { AIR, FLOOR, START, LOCK, WALL }

var bounds: Rect2i
var columns: PackedByteArray
var wall_height: int
var voxel_size: float


static func generate(
	graph: LevelGraph, layout: LevelLayout, settings: LevelSettings
) -> LevelVoxels:
	var voxels := LevelVoxels.new()
	voxels.bounds = layout.bounds
	voxels.wall_height = settings.wall_height
	voxels.voxel_size = settings.voxel_size
	voxels.columns.resize(layout.bounds.get_area())
	for corridor in layout.corridors:
		voxels._fill(corridor, Block.FLOOR)
	for id in range(layout.rooms.size()):
		var block := Block.FLOOR
		if id == graph.start_room:
			block = Block.START
		elif id == graph.lock_room:
			block = Block.LOCK
		voxels._fill(layout.rooms[id], block)

	# Read the floor snapshot so the wall ring never grows from another wall.
	var floors := voxels.columns.duplicate()
	for z in range(1, voxels.bounds.size.y - 1):
		for x in range(1, voxels.bounds.size.x - 1):
			if floors[voxels.index(x, z)] == Block.AIR:
				continue
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var neighbor := voxels.index(x + dx, z + dz)
					if floors[neighbor] == Block.AIR:
						voxels.columns[neighbor] = Block.WALL
	return voxels


func index(x: int, z: int) -> int:
	return x + bounds.size.x * z


func block_at_local(x: int, z: int) -> Block:
	if x < 0 or z < 0 or x >= bounds.size.x or z >= bounds.size.y:
		return Block.AIR
	return columns[index(x, z)] as Block


## Heights are measured from the bottom of the floor voxel at y = -1.
func height_of(block: Block) -> int:
	match block:
		Block.AIR:
			return 0
		Block.WALL:
			return 1 + wall_height
	return 1


func _fill(rect: Rect2i, block: Block) -> void:
	var start := rect.position - bounds.position
	for z in range(start.y, start.y + rect.size.y):
		for x in range(start.x, start.x + rect.size.x):
			columns[index(x, z)] = block
