# 3D Action Roguelite Game

Foundation status is **Initialized**.

## Game overview and goals

3D Action Roguelite Game is a 3D Fantasy Dungeon Crawler with real-time combat and a distinctive, stylized voxel-inspired art direction. The player controls a Guardian responsible for protecting temporal locks that imprison an enemy in an alternate dimension.

The Guardian enters the alternate dimension, explores procedurally generated levels, and fights enemies trying to breach the temporal locks. The player must reach and secure the threatened lock before it is breached. Success allows the player to progress to the next level. Failure restarts the run.

## First playable milestone

The initial priority is a functional, stable prototype with keyboard and mouse controls and fully offline play. It should demonstrate:

- Basic player movement and camera controls.
- A simple handcrafted 3D test level.
- Basic real-time combat and one enemy type.
- One temporal lock and a basic objective.
- Basic success, failure, and restart conditions.

Progression, advanced combat, and final visual assets are planned for later stages.

## Development status

The [gameplay Level scene](level/level.tscn) generates a structural voxel shell on a 0.5 m grid and spawns the playable Guardian in the starting room. The perspective camera starts at the entrance and follows the player as they explore. The generator supports standalone 3D scenes for architectural details and props. The default level has an empty model placement branch. Combat and the gameplay loop are pending. The [level preview](tests/level/level_preview.tscn) remains available for development.

## Technology and requirements

- The initial target platform is 64-bit Windows PC.
- Use Godot 4.7.2 .NET and GDScript exclusively. Adding C# or external dependencies requires explicit approval.
- Target resolution is 1920 × 1080 at a stable 60 FPS.
- Intended minimum system RAM is 8 GB. Minimum CPU and GPU requirements are **Undecided**.
- Prefer built-in, officially supported Godot features. Renderer selection is **Undecided**.

## Setup and launch

Use the 64-bit Windows build of Godot 4.7.2 .NET and import [project.godot](project.godot) in the Godot Project Manager. In the **Game** workspace menu, turn on **Embed Game on Next Play** and turn off **Make Game Workspace Floating on Next Play**. These preferences are local to the editor. Press **F5** to play a new seeded layout in the docked **Game** tab. In the Game bar's **Input** mode, move the player with **WASD** or the gamepad's **left stick**. Use the **arrow keys** to pan the camera offset and the mouse wheel to zoom. [Godot game embedding](https://docs.godotengine.org/en/4.7/tutorials/editor/game_embedding.html)

Open [level_preview.tscn](tests/level/level_preview.tscn) and press **F6** to inspect layouts. Use **WASD** or the arrow keys to pan, the mouse wheel to zoom, and **Next seed** to generate another layout. See the [procedural level guide](docs/procedural-level.md) for fixed seeds and generation settings.

## Development and validation

Follow [AGENTS.md](AGENTS.md) for scope, review, and validation. Use profiling and measured performance data to guide optimization. Keep the architecture modular and straightforward as the prototype develops.

Use the Godot console executable for headless imports and functional suites. Use the embedded **Game** tab for visual and interactive development checks. Standalone gameplay starts at **1920 × 1080** in Windowed mode. Press **F11** to toggle fullscreen or launch directly with `--fullscreen`. The [level validation guide](docs/procedural-level.md#validation) lists the commands for these checks and native viewport captures.

## Documentation

- [Project index](docs/project-index.md) locates project configuration and validation entry points.
- [Architecture](docs/architecture.md) records current structure, approved constraints, and open decisions.

## Licensing

**Undecided**.
