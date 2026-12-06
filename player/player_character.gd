class_name PlayerCharacter
extends CharacterBody3D

const SPAWN_FLOOR_CLEARANCE := 0.02

@export_range(0.1, 20.0, 0.1, "suffix:m/s") var movement_speed: float = 5.0

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var guardian_visuals: GuardianVisuals = $GuardianVisuals


func _ready() -> void:
	var shape := _collision_shape.shape as CapsuleShape3D
	guardian_visuals.position.y = -shape.height * 0.5


## Activate the player at the room center once the level collision is available.
func spawn_in_room(floor_center: Vector3, room_size: Vector2) -> bool:
	var shape := _collision_shape.shape as CapsuleShape3D
	if shape.radius * 2.0 + safe_margin * 2.0 > minf(room_size.x, room_size.y):
		return false

	var spawn_position := floor_center + Vector3.UP * (shape.height * 0.5 + SPAWN_FLOOR_CLEARANCE)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, spawn_position)
	query.collision_mask = collision_mask
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return false

	# Initialize the camera's interpolated transform before resetting the spawn pose.
	get_global_transform_interpolated()
	global_position = spawn_position
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	return true


func _physics_process(delta: float) -> void:
	var input := Input.get_vector(
		&"player_move_left", &"player_move_right", &"player_move_forward", &"player_move_back"
	)
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x if camera != null else Vector3.RIGHT
	right.y = 0.0
	right = right.normalized()
	var back := right.cross(Vector3.UP)
	var movement := (right * input.x + back * input.y) * movement_speed
	velocity.x = movement.x
	velocity.z = movement.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y += get_gravity().y * delta
	move_and_slide()
	guardian_visuals.update_motion(get_real_velocity())
