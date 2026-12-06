@tool
extends EditorScenePostImport

const BONE_MAP := preload("res://player/guardian/animations/guardian_mixamo_bone_map.tres")
const GUARDIAN_SKELETON_PATH := "Dungeon Humanoid Rig/Skeleton3D"
const SOURCE_CLIP := &"mixamo_com"


func _post_import(scene: Node) -> Object:
	var source := scene.get_node_or_null("Skeleton3D") as Skeleton3D
	var player := scene.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if source == null or player == null or not player.has_animation(SOURCE_CLIP):
		push_error("Expected the Mixamo Skeleton3D and mixamo_com clip.")
		return null

	var profile := BONE_MAP.profile
	for index in profile.bone_size:
		var bone := BONE_MAP.get_skeleton_bone_name(profile.get_bone_name(index))
		var source_index := source.find_bone(bone)
		if source_index == -1 or not source.get_bone_rest(source_index).basis.is_equal_approx(
			profile.get_reference_pose(index).basis
		):
			push_error("Native retargeting did not match the Guardian rest axes for %s." % bone)
			return null

	var hips := BONE_MAP.get_skeleton_bone_name(profile.scale_base_bone)
	var source_hip_height := source.get_bone_rest(source.find_bone(hips)).origin.y
	var target_hip_rest := profile.get_reference_pose(profile.find_bone(profile.scale_base_bone)).origin
	if source_hip_height <= 0.0:
		push_error("The Mixamo hip rest must be above the ground.")
		return null

	var animation := player.get_animation(SOURCE_CLIP)
	var height_ratio := target_hip_rest.y / source_hip_height
	for track in range(animation.get_track_count() - 1, -1, -1):
		var path := animation.track_get_path(track)
		var bone := path.get_concatenated_subnames()
		var type := animation.track_get_type(track)
		if type != Animation.TYPE_ROTATION_3D and (type != Animation.TYPE_POSITION_3D or bone != hips):
			animation.remove_track(track)
			continue
		if (
			path.get_concatenated_names() != &"Skeleton3D"
			or BONE_MAP.find_profile_bone_name(bone).is_empty()
		):
			push_error("Unexpected track after native Mixamo retargeting: %s" % path)
			return null
		animation.track_set_path(track, NodePath(GUARDIAN_SKELETON_PATH + ":" + bone))
		if type == Animation.TYPE_POSITION_3D:
			# Retain proportional vertical motion while gameplay owns horizontal travel.
			for key in animation.track_get_key_count(track):
				var position: Vector3 = animation.track_get_key_value(track, key)
				var height_offset := (position.y - source_hip_height) * height_ratio
				animation.track_set_key_value(track, key, target_hip_rest + Vector3.UP * height_offset)

	var library := player.get_animation_library(&"")
	library.rename_animation(SOURCE_CLIP, StringName(get_source_file().get_file().get_basename()))
	return scene
