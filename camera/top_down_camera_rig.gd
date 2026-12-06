class_name TopDownCameraRig
extends Node3D
## Maintains the camera's framing while following an optional world-space target.

const FRAME_PADDING := 1.15

@export_range(30.0, 90.0, 1.0, "degrees") var pitch: float = 65.0
@export_range(-180.0, 180.0, 1.0, "degrees") var yaw: float = 0.0
@export var use_perspective: bool = false
@export_range(10.0, 80.0, 1.0, "degrees") var perspective_fov: float = 42.0
## Vertical view span at the focus plane, in meters.
@export_range(1.0, 1800.0, 0.5, "suffix:m") var initial_zoom: float = 30.0
@export_range(1.0, 1800.0, 0.5, "suffix:m") var minimum_zoom: float = 5.0
@export_range(1.0, 1800.0, 0.5, "suffix:m") var maximum_zoom: float = 1800.0
## Orthographic camera offset along its viewing axis.
@export_range(1.0, 2000.0, 1.0, "suffix:m") var camera_distance: float = 1000.0

@export_group("Free Camera")
@export var free_camera_enabled: bool = false
@export_range(0.1, 100.0, 0.1, "suffix:m/s") var movement_speed: float = 18.0
## Fractional zoom step. A value of 0.15 yields a 1.15x change per wheel notch.
@export_range(0.01, 1.0, 0.01) var zoom_speed: float = 0.15

@export_group("Follow")
## Exponential response rate in inverse seconds.
@export_range(0.1, 30.0, 0.1, "suffix:s⁻¹") var follow_smoothing_speed: float = 8.0

var _zoom_span: float
var _follow_target: Node3D
var _follow_offset: Vector3

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	rotation_degrees = Vector3(-pitch, yaw, 0)
	if use_perspective:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = perspective_fov
	else:
		camera.position.z = camera_distance
	set_zoom(initial_zoom)
	set_process(free_camera_enabled)
	set_process_unhandled_input(free_camera_enabled)


func _process(delta: float) -> void:
	if is_instance_valid(_follow_target) and _follow_target.is_inside_tree():
		# Use the same interpolated pose as the rendered player between physics ticks.
		var target_position := _follow_target.get_global_transform_interpolated().origin
		var weight := 1.0 - exp(-follow_smoothing_speed * delta)
		global_position = global_position.lerp(target_position + _follow_offset, weight)
	if free_camera_enabled:
		var movement := Input.get_vector(
			&"camera_move_left", &"camera_move_right", &"camera_move_forward", &"camera_move_back"
		)
		if movement != Vector2.ZERO:
			pan(movement * movement_speed * delta)


func _unhandled_input(event: InputEvent) -> void:
	var multiplier := 1.0 + zoom_speed
	if event.is_action_pressed(&"camera_zoom_in"):
		set_zoom(_zoom_span / multiplier)
	elif event.is_action_pressed(&"camera_zoom_out"):
		set_zoom(_zoom_span * multiplier)
	else:
		return
	get_viewport().set_input_as_handled()


func focus_at(world_point: Vector3) -> void:
	global_position = world_point
	if is_instance_valid(_follow_target) and _follow_target.is_inside_tree():
		_follow_offset = world_point - _follow_target.get_global_transform_interpolated().origin


## Begin following an in-tree target while preserving the rig's current world-space offset.
func follow(target: Node3D) -> void:
	_follow_target = target
	_follow_offset = global_position - target.global_position
	set_process(true)


func get_zoom() -> float:
	return _zoom_span


func set_zoom(vertical_span: float) -> void:
	_zoom_span = clampf(vertical_span, minimum_zoom, maxf(minimum_zoom, maximum_zoom))
	if use_perspective:
		# KEEP_HEIGHT makes the FOV vertical. Dolly along the viewing axis.
		camera.position.z = _zoom_span / (2.0 * tan(deg_to_rad(camera.fov * 0.5)))
	else:
		camera.size = _zoom_span


## Frame a world-space area with its lower Y bound as the focus plane.
func frame_ground_area(area: AABB) -> void:
	var center := area.get_center()
	center.y = area.position.y
	focus_at(center)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(1.0, viewport_size.x) / maxf(1.0, viewport_size.y)
	var footprint := Vector2(area.size.x, area.size.z).length()
	set_zoom((footprint / minf(aspect, 1.0) + area.size.y) * FRAME_PADDING)


## Pan along the ground, relative to the camera heading.
func pan(world_plane_motion: Vector2) -> void:
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var back := right.cross(Vector3.UP)
	var translation := right * world_plane_motion.x + back * world_plane_motion.y
	global_position += translation
	if is_instance_valid(_follow_target):
		_follow_offset += translation
