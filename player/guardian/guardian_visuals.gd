class_name GuardianVisuals
extends Node3D

@export_group("Locomotion")
## Shared crossfade duration for Idle and Run.
@export_range(0.0, 1.0, 0.01, "suffix:s") var transition_blend_duration: float = 0.15
@export_range(0.01, 1.0, 0.01, "suffix:m/s") var run_start_speed: float = 0.10
@export_range(0.0, 1.0, 0.01, "suffix:m/s") var run_stop_speed: float = 0.05

@onready var equipment: GuardianEquipment = $Equipment
@onready var _animation_tree: AnimationTree = $AnimationTree
@onready var _playback := (
	_animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
)


func _ready() -> void:
	var machine := _animation_tree.tree_root as AnimationNodeStateMachine
	for index in machine.get_transition_count():
		var transition := machine.get_transition(index)
		if transition.advance_condition in [&"run_requested", &"idle_requested"]:
			transition.xfade_time = transition_blend_duration


## Use actual post-collision displacement to drive presentation only.
func update_motion(world_velocity: Vector3) -> void:
	var horizontal := Vector2(world_velocity.x, world_velocity.z)
	var speed := horizontal.length()
	var stop_speed := minf(run_stop_speed, run_start_speed)
	# Finish the current fade before reversing it so short input taps do not snap the pose.
	var ready_to_transition := _playback.get_fading_from_node().is_empty()
	_animation_tree.set(
		"parameters/conditions/run_requested", ready_to_transition and speed > run_start_speed
	)
	_animation_tree.set(
		"parameters/conditions/idle_requested", ready_to_transition and speed <= stop_speed
	)
	if speed > stop_speed:
		# The GLB is authored with +Z forward.
		global_rotation.y = atan2(horizontal.x, horizontal.y)
