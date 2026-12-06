# Architecture

## Current project

[project.godot](../project.godot) launches the [Level scene](../level/level.tscn) in Windowed mode so the editor can embed it. It lists Forward Plus as a feature, selects D3D12 as the Windows rendering driver, selects Jolt for 3D physics, and configures canvas-item stretching with an expanding aspect ratio. The main scene displays the generated level and its playable Guardian. The gameplay loop is pending. The [project index](project-index.md) lists the available entry points.

## Hybrid level construction

`Level` owns startup. It supplies a fresh random seed to the generator by default or uses the configured seed in fixed mode. After a successful build, it sets the camera rig's focus to the generated starting room's world-space floor center. A successful player spawn attaches follow to that player from the same focus and initial zoom.

`LevelGenerator` owns seeded generation and publishes one `GeneratedLevel` subtree on the scene thread.

- **Logical generation.** The graph defines room IDs, branches, connections, starting room, and temporal lock room. The layout assigns X/Z rectangles to rooms and corridors.
- **Structural generation.** The layout drives the floor and wall occupancy on a configurable voxel grid with a 0.5 m standard. Voxels define the primary shell of rooms, corridors, and other simple large-scale forms.
- **Model placement.** An optional `LevelModelPlacer` reads the graph and layout, voxel size, and seed. It resolves standalone `PackedScene` instances to generator-local transforms in meters. The scenes live in the `Models` branch and retain their authored meshes, physics, and behavior.
- **Rendering and collision.** Shell mesh and collision builders derive their outputs independently from voxel occupancy in the `Structure` branch. Standalone scenes supply their own render and physics components.

The generator stages both branches before replacing the active level. A placement failure preserves the active level. Physics queries use the replacement after synchronization. See the [placement contract](procedural-level.md#standalone-model-placement) for content authoring and future placement policy.

The shared camera rig owns follow smoothing and the world-space offset from its target. It samples the player's interpolated pose on each rendered frame and applies exponential smoothing to the rig's position. The gameplay player opts into Godot physics interpolation and resets its pose at spawn. The camera rig updates directly between physics ticks with automatic interpolation disabled. Arrow-key pan adjusts the follow offset, and mouse-wheel zoom moves the camera along its viewing axis. The preview uses the same rig in orthographic mode with no follow target and independently frames the generator's play area. See the [procedural level guide](procedural-level.md) for generation details and validation.

## Player character

The [player scene](../player/player_character.tscn) owns capsule collision. `Level` keeps the player inactive until Jolt has synchronized the generated shell, then supplies the starting-room floor center and dimensions. `PlayerCharacter` checks the capsule's fit and activates it if the center is clear. During physics ticks, the player reads movement actions from the Input Map, uses the active viewport camera to orient movement on the XZ plane, and moves against dungeon geometry under gravity.

After collision resolution, `PlayerCharacter` passes its actual velocity to `GuardianVisuals`. The visual scene owns facing and feeds speed thresholds into its AnimationTree state machine. The graph owns Idle, Run, and their bidirectional blends. `GuardianEquipment` owns the rigid accessories mounted to the imported skeleton's sockets. The [Guardian guide](guardian.md) covers the asset, animation, and equipment contracts.

## Approved prototype requirements

- Build the [first playable milestone](../README.md#first-playable-milestone) for 64-bit Windows PC. Additional platforms are outside the initial prototype scope.
- Use Godot 4.7.2 .NET and GDScript exclusively. Obtain explicit approval before adding C# or external dependencies.
- Support keyboard and mouse controls.
- Keep all gameplay fully available offline.
- Prefer built-in, officially supported Godot features and avoid unnecessary external dependencies.
- Keep responsibilities modular and maintainable as the project grows. Defer added complexity and optimization until the prototype demonstrates a need.

## Approved direction after the prototype

Procedural generation can combine randomly generated levels with predefined rooms for important gameplay encounters. Door and stair scenes will use the model layer, with floor transitions and connection requirements represented in the logical layout. The planned first playable milestone includes a handcrafted test level for gameplay validation. The generation architecture will be evaluated as development progresses.

## Performance targets

| Measure | Target |
| --- | --- |
| Resolution | 1920 × 1080 |
| Frame rate | Stable 60 FPS |
| Intended minimum system RAM | 8 GB |

These are design targets. Hardware and runtime performance validation will require a representative playable workload. Profile that workload and use measured performance data to guide optimization.

## Open decisions

- **Undecided** · Detailed combat mechanics and the final life and death system.
- **Undecided** · Minimum CPU and GPU, final renderer selection, and the production level generator's design for predefined rooms and multiple floors. Evaluate these as development progresses.
