class_name LevelSettings
extends Resource
## Structural dimensions are in voxels. Voxel size is in meters.

# Keep the existing Inspector property and serialized resource key.
@warning_ignore("shadowed_global_identifier")
@export var seed: int = 1
@export_range(2, 64) var room_count: int = 12
@export_range(3, 24) var room_min_width: int = 12
@export_range(3, 24) var room_max_width: int = 24
@export_range(3, 24) var room_min_depth: int = 12
@export_range(3, 24) var room_max_depth: int = 24
@export_range(1, 24) var corridor_width: int = 4
@export_range(0, 64) var extra_connections: int = 3
@export_range(1, 8) var wall_height: int = 6
@export_range(0.25, 4.0, 0.05, "suffix:m") var voxel_size: float = 0.5


func validation_error() -> String:
	if room_count < 2 or room_count > 64:
		return "Room count must be between 2 and 64."
	if room_min_width < 3 or room_max_width > 24 or room_min_width > room_max_width:
		return "Room width must be an ordered range between 3 and 24."
	if room_min_depth < 3 or room_max_depth > 24 or room_min_depth > room_max_depth:
		return "Room depth must be an ordered range between 3 and 24."
	if corridor_width < 1 or corridor_width > mini(room_min_width, room_min_depth):
		return "Corridor width must fit inside the smallest room on both axes."
	if extra_connections < 0 or extra_connections > 64:
		return "Extra connections must be between 0 and 64."
	if wall_height < 1 or wall_height > 8:
		return "Wall height must be between 1 and 8."
	if not is_finite(voxel_size) or voxel_size < 0.25 or voxel_size > 4.0:
		return "Voxel size must be between 0.25 and 4 meters."
	return ""
