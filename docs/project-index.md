# Project index

Start here to locate project files. Use the [README](../README.md) for setup and validation and [architecture](architecture.md) for design constraints and decisions.

| Location | Purpose |
| --- | --- |
| [project.godot](../project.godot) | Godot editor import entry point and project-wide settings |
| [Level scene](../level/level.tscn) | F5 entry point for the embedded Game tab. [Level](../level/level.gd) owns startup generation, starting-room camera focus, and player spawning. |
| [icon.svg](../icon.svg) | Project icon referenced by the application settings |
| [docs/](./) | Foundation documentation |
| [Level generator](../level/level_generator.gd) | `regenerate(seed)` builds or replaces the shell and model branches together and `get_play_area()` exposes its world-space bounds |
| [Level model placer](../level/level_model_placer.gd) | Optional seeded policy that instantiates 3D scenes from generator-local placement transforms |
| [Level settings](../level/level_settings.gd) | Inspector settings and input validation for level dimensions and topology |
| [Level preview scene](../tests/level/level_preview.tscn) | Generate, inspect, and replace levels; run this scene directly |
| [Top-down camera rig](../camera/top_down_camera_rig.tscn) | Perspective gameplay follow and orthographic preview framing. Its [script](../camera/top_down_camera_rig.gd) provides world-space focus, smoothing, pan, and zoom. |
| [Player character](../player/player_character.tscn) | [PlayerCharacter](../player/player_character.gd) owns camera-relative movement, gravity, and capsule clearance checks. |
| [Guardian visuals](../player/guardian/guardian_visuals.tscn) | Model, Idle and Run state machine, locomotion tuning, and socket equipment. The [Guardian guide](guardian.md) documents the import and runtime settings. |
| [Functional suite](../tests/level/test_level_generator.gd) | Generation, topology, layout, model placement, collision, preview, and startup checks |
| [Player integration suite](../tests/level/test_player_character.gd) | Starting-room spawn, controls, camera follow, Guardian animation and sockets, and native dungeon collision |
| [Standalone fullscreen check](../tests/level/test_standalone_fullscreen.gd) | Verifies `--fullscreen` startup and the F11 round trip through Windowed mode |
| [Graphical profile](../tests/level/profile_level.gd) | Default and stress workloads for build time and viewport rendering |
| [Procedural level guide](procedural-level.md) | Algorithm, settings, validation commands, results, and limitations |

## Maintaining the index

Update affected entries when components, public interfaces, launch paths, configuration, direct dependencies, or validation entry points change. Follow the [development rules](../AGENTS.md).
