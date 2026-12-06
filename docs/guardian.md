# Guardian character

The [Player scene](../player/player_character.tscn) uses the [Guardian visual scene](../player/guardian/guardian_visuals.tscn). The Guardian's +Z axis faces actual horizontal travel. The visual origin aligns with the bottom of the player's capsule, including when its height is changed in the Inspector. The imported character stays at scale 1.0.

## Imports

- [Guardian export guide](../player/guardian/Export%20Guide.txt) and [attachment transforms](../player/guardian/attachments.json) describe the source files and mounting data.
- `guardian.glb` supplies all nine skinned modules and the 22-bone skeleton. The model and six rigid accessories import as scenes with generated LODs disabled. They keep the embedded atlas uncompressed and its nearest filtering with mipmaps.
- `animations/Walking.glb` imports as an Animation Library at 60 FPS with trimming off and linear looping. The AnimationPlayer and AnimationTree both resolve the tracks relative to the Guardian instance. Godot normalizes the source `mixamorig:` prefix to `mixamorig_` in both imports. Retargeting and bone renaming are disabled.
- [Unarmed Run Forward.fbx](../player/guardian/animations/Unarmed%20Run%20Forward.fbx) and [Idle.fbx](../player/guardian/animations/Idle.fbx) import through Godot's native ufbx importer as 30 FPS Animation Libraries with linear loops of 0.80 s and about 1.97 s respectively. The two FBXs share the same 65-bone hierarchy and rest transforms. The Guardian uses 22 bones with different rest axes, proportions, and track paths, so both FBXs require retargeting.
- The [BoneMap](../player/guardian/animations/guardian_mixamo_bone_map.tres) uses the matching `SkeletonProfileHumanoid` roles with reference transforms copied from the original Guardian rest. Godot's **Overwrite Axis** applies that profile to each FBX. The shared [post-import script](../player/guardian/animations/import_guardian_mixamo.gd) verifies the resulting axes, targets the original Guardian paths, names the clip from the source file, and retains proportional vertical hip motion with fixed horizontal hip coordinates. The source finger and end bones have no Guardian equivalents.
- Future FBX clips need the same rest and track checks before they can use this profile. Test scale, orientation, loop boundaries, and accessories on the live Guardian before adding a playback state.

## Equipment

The GLB already imports each socket marker under a native `BoneAttachment3D`. The [equipment node](../player/guardian/guardian_equipment.gd) mounts scenes directly under those unchanged markers so each accessory keeps its imported local transform.

| Default accessory | Socket |
| --- | --- |
| Hair | `HeadSocket` |
| Left shoulder pad | `LeftShoulderSocket` |
| Right shoulder pad | `RightShoulderSocket` |
| Sword | `RightHandSocket` |
| Shield | `LeftShieldSocket` |
| Backpack | `BackSocket` |

Use `GuardianEquipment.set_accessory(socket_name, packed_scene)` at runtime to replace one accessory. Pass `null` to clear the socket. The scene must have a `Node3D` root authored for the target socket. `LeftHandSocket` and `RightShieldSocket` are available without default gear. The alternate right-shield fit requires the transform in the export guide and stowing the sword. Optional skinned replacements are outside the default loadout and would bind to the existing skeleton.

## Locomotion

The AnimationTree uses an `AnimationNodeStateMachine` with **Idle** as the initial state and **Run** as the movement state. Idle plays `Idle/Idle` at its original cadence. Run plays `Running/Unarmed Run Forward` at 1.1× speed, giving a cycle of about 0.73 s.

Select **GuardianVisuals → Locomotion** in the [visual scene](../player/guardian/guardian_visuals.tscn) to tune both directions with **Transition Blend Duration** (0.15 s by default). **Run Start Speed** defaults to 0.10 m/s, and **Run Stop Speed** defaults to 0.05 m/s. Run starts above the start threshold and returns to Idle at or below the stop threshold. Speeds between these thresholds retain the current state. The effective stop threshold is capped at the start threshold. A fade finishes before another transition can begin.

The Player's physics controller supplies horizontal speed after collision resolution and owns all displacement. `Locomotion/Walking` remains available in the AnimationPlayer for a future state. Walking, sprinting, and combat can add states and transitions to the existing graph. Foot planting at gameplay speed remains a tuning decision. Rigid equipment is visual and can extend beyond the physical capsule.

## Validation

The Godot 4.7.2 .NET editor launched the main Level with F5 and showed the Guardian in Idle. The player suite verified matching loop endpoints and playback wrapping for both clips, zero horizontal hip translation, repeated crossfades, threshold hysteresis, per-instance blend tuning, and all eight socket poses during the blends. The three-seed player suite and 162 dungeon cases passed headlessly and with the native Forward+ and D3D12 renderer. The previously imported Walking and Run libraries reimported byte-for-byte identically.

The lowest boot geometry reached about 8 cm below the floor in sampled run poses. Foot contact and cadence on the Guardian's proportions remain open. The integration keeps the model's original floor anchor and capsule.
