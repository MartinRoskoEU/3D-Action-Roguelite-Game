# Procedural level generation

Press **F5** to launch the [Level scene](../level/level.tscn) in the docked Game tab. It generates a fresh layout on startup and focuses the elevated perspective camera on the starting room. To replay a seed, enable **Use Fixed Seed** on the **Level** root and set **LevelGenerator → Settings → Seed**. See the [editor setup](../README.md#setup-and-launch) and the separate fullscreen check below.

## Gameplay camera

The gameplay camera starts at the entrance-room focus and smoothly follows the player from the existing offset. The **arrow keys** pan that offset relative to the camera heading on the horizontal XZ plane. The mouse wheel moves the camera along its viewing axis at a fixed field of view. Pan speed is constant across zoom levels and is the same on diagonal and cardinal input.

Select **CameraRig → Follow → Follow Smoothing Speed** in the Inspector to tune the response. The default is 8 s⁻¹. Higher values reduce the time the camera takes to catch up. The rig also exposes **Pitch**, **Yaw**, **Perspective Fov**, **Initial Zoom**, **Minimum Zoom**, **Maximum Zoom**, **Movement Speed**, and **Zoom Speed**. The existing elevated perspective uses a 42-degree vertical field of view, a pitch of −55 degrees, yaw of 45 degrees, and roll of 0 degrees. In the Inspector, **Pitch** is the positive downward tilt. The camera starts with a 16 m vertical span at the starting-room focus. Mouse-wheel zoom stays between 10 and 24 m of span, with a 1.15x change per notch. Camera pan speed is 10 m/s. Actions are editable in **Project Settings → Input Map**.

## Player controls

Use **WASD** or the gamepad's **left stick** to move relative to the camera. The stick uses a 0.20 circular deadzone and retains proportional speed above it. Open the [player scene](../player/player_character.tscn) and select **PlayerCharacter** to edit **Movement Speed** (5 m/s by default). Expand **CollisionShape3D → Shape** to set **Radius** (0.35 m) and **Height** (1.8 m). The collision capsule must fit at the starting-room center and through any passages the player should traverse. Keep the entrance center clear when placing models. See the [Guardian guide](guardian.md) for the visual model and walking animation.

## Development preview

Open [level_preview.tscn](../tests/level/level_preview.tscn) and run the current scene with **F6**. Enter a signed integer seed and press **Enter** or **Regenerate** to reproduce a layout. **Next seed** advances the current seed and **Frame level** restores the whole-level view. Pan with **WASD** or the arrow keys and zoom with the mouse wheel. The green floor identifies the starting room and the amber floor identifies the temporal lock room. The HUD shows the geometry counts and last build time.

## Generation algorithm

1. [LevelGraph](../level/level_graph.gd) places room IDs in a compact lattice and collects cardinal neighbor pairs. Randomized Kruskal selects a spanning tree and then adds up to the requested number of unused edges for alternative routes. A seeded draw selects the starting room. Breadth-first search chooses a distinct farthest room by shortest-path distance for the temporal lock.
2. [LevelLayout](../level/level_layout.gd) draws room width and depth within the configured ranges and centers each rectangle in its own slot. Slot spacing reserves a gap even for maximum-sized rooms. Each graph edge creates a straight corridor between cardinal neighbors. Corridor width fits both endpoints and the route stays clear of unrelated rooms.
3. [LevelVoxels](../level/level_voxels.gd) fills corridor floors, then room floors so special room colors extend to their boundaries. It surrounds the resulting footprint with one voxel of wall thickness using the eight surrounding cells. A packed byte per X/Z column describes air, one floor voxel, or a stack of wall voxels in the primary structural shell. Floor tops are at `y = 0` in local world units.
4. [LevelMesh](../level/level_mesh.gd) culls hidden voxel faces, combines contiguous vertical faces within each exposed column side, and submits indexed positions, normals, and solid vertex colors in one [ArrayMesh](https://docs.godotengine.org/en/4.7/classes/class_arraymesh.html). [LevelCollision](../level/level_collision.gd) packs same-height solid columns into exact, disjoint axis-aligned boxes on one [StaticBody3D](https://docs.godotengine.org/en/4.7/classes/class_staticbody3d.html).

The sandbox voxel reference informed packed integer occupancy, exposed-face culling, indexed mesh submission, and merged static compound collision. One finite level replaces the sandbox's independent chunks. The graph, layout, and voxel stages return data independently of scene publication. Room IDs index the layout rectangles, and corridor indices align with graph edges.

## Standalone model placement

Floors, walls, and the simple volumes of rooms and corridors form the voxel shell. Use standalone 3D scenes for stairs, doors and door frames, pillars and supports, decorative set pieces, and future props or interactables. A 0.5 m structural cell gives finer alignment for the shell. Standalone scenes can use arbitrary dimensions and offsets in meters.

Set **Model Placer** on the generator to a custom [LevelModelPlacer](../level/level_model_placer.gd) resource and override `plan(graph, layout, voxel_size, seed)`. Read the graph and layout without editing them. Return an ordered array of `LevelModelPlacer.Placement` records containing a 3D `PackedScene` and a transform in generator-local meters. Convert an X/Z grid anchor by multiplying its coordinates by the supplied voxel size. The floor surface is at local `y = 0`. A policy that makes random choices should use its own RNG seeded from the provided seed and keep the order of its content inputs stable.

The generator composes each placement transform with the authored root transform and instantiates the result under `GeneratedLevel/Models`. Model scenes keep their own visual and physics children. The voxel mesh and its collision live under `GeneratedLevel/Structure`. Both branches replace together after a successful build, and the current level stays active if a model scene is invalid. The default placer is unset, which produces an empty `Models` branch.

## Inspector settings

Select **LevelGenerator** in the main scene or **Level** in the preview and expand **Settings**. Structural dimensions use cells. The default width and depth each span 6–12 m at the 0.5 m cell size, up from 5–10 m. The minimum floor area rises from 25 to 36 m², and the maximum rises from 100 to 144 m². Corridors span 2 m, and walls rise 3 m above the floor. A single-cell shell has 0.5 m thickness, and the three-cell room-slot gap spans 1.5 m.

| Parameter | Default | Range or meaning |
| --- | --- | --- |
| Seed | 1 | Signed 64-bit integer |
| Room count | 12 | 2–64 |
| Room width | 12–24 | Ordered minimum and maximum, each 3–24 |
| Room depth | 12–24 | Ordered minimum and maximum, each 3–24 |
| Corridor width | 4 | 1 through the smaller minimum room dimension |
| Extra connections | 3 | 0–64 requested, limited by available unused edges |
| Wall height | 6 | 1–8 above the floor |
| Voxel size | 0.5 m | 0.25–4 m |

The preview uses orthographic projection. Select **CameraRig** to customize pitch, yaw, camera distance, and minimum or maximum zoom. Zoom is the vertical orthographic span in meters. The rig has a standalone initial zoom. The preview frames the level on startup and after regeneration.

## Validation

Run the headless import and functional suites from the project directory. Set `$GodotConsole` to the Godot 4.7.2 .NET console executable.

```powershell
& $GodotConsole --headless --path . --editor --import
& $GodotConsole --headless --path . --script res://tests/level/test_level_generator.gd
& $GodotConsole --headless --path . --script res://tests/level/test_player_character.gd
```

Use the docked **Game** tab for visual and interactive checks. Press **F5** for gameplay or **F6** for the selected preview scene. Select **Input** in the Game bar for gameplay controls. Use the native viewport image for rendered evidence. The graphical profiler supports `--capture=<path>`, and a Godot test script can capture after `RenderingServer.frame_post_draw` using `Viewport.get_texture().get_image()`. Reserve desktop capture for evidence about the editor UI or native window behavior. [Godot game embedding](https://docs.godotengine.org/en/4.7/tutorials/editor/game_embedding.html)

Run native fullscreen separately on a graphical display. Standalone Windowed startup uses a 1920 × 1080 desktop window override and preserves the logical viewport. **F11** toggles fullscreen in standalone gameplay. The first command opens the main scene in fullscreen. The second verifies fullscreen startup and both F11 transitions.

```powershell
& $GodotConsole --path . --fullscreen
& $GodotConsole --path . --fullscreen --script res://tests/level/test_standalone_fullscreen.gd
```

Run graphical profiling directly so the frame samples are independent of the editor preview. Use an explicit `--fullscreen` when comparing to a fullscreen baseline.

```powershell
& $GodotConsole --path . --disable-vsync --script res://tests/level/profile_level.gd
& $GodotConsole --path . --disable-vsync --script res://tests/level/profile_level.gd -- --stress
```

With the 12–24 cell room defaults, the functional suite passed **162 seed and settings cases**, including 128 seeds with the new defaults. Coverage includes identical-seed reproduction, graph reachability and lock selection, all-floor flood fill, room bounds and non-overlap, full-width entrances, corridors avoiding unrelated rooms, branches and additional routes, and 64-bit seed extremes. The preview checks seed controls, invalid settings, repeated level replacement, and deterministic mesh arrays. For seeds −17, 1, and 42, it verifies that the collision boxes exactly cover the solid columns and that Jolt queries find clear corridor centerlines, expected floor and wall surfaces, and empty air after synchronization. Model fixtures verify room and corridor placement, authored collision, the same transforms on seed replay, and candidate rollback on invalid content. The checks compare the shell with and without models. Startup checks cover the main scene, its Windowed startup default, and random and explicit seeds. Camera checks cover starting-room focus, the active Camera3D projection and world rotation, initial zoom, heading-relative motion, equal diagonal speed at different frame steps, and mapped wheel input at both zoom limits.

The player integration suite passed on seeds −17, 1, and 42 headlessly and with the native Windows renderer at fixed 120 and 165 FPS steps. It exercises WASD, simulated left-stick motion and deadzone, floor settling, wall blocking, and corridor traversal. Camera checks cover entrance framing, equivalent smoothing over different step counts, motion between the 60 Hz physics ticks, preservation of pan and zoom, and less than 1 mm of settled camera drift while the player presses into a wall. Seed 42 also uses a different movement speed and capsule size. Godot reported no connected gamepad during these runs.

### Graphical profile

On the RTX 4070 with Forward+ and D3D12 at 2560 × 1440, the same 20-seed default workload went from **38.62 / 40.96 / 41.45 ms** to **49.90 / 52.79 / 54.30 ms** build time (P50 / P95 / max) when room sides increased from 10–20 to 12–24 cells. Seed 1 went from 19,272 to 26,960 indexed triangles and kept 134 collision boxes and one visible 3D draw call. Steady viewport GPU time was 0.14 / 0.14 ms before and 0.15 / 0.15 ms after (P50 / P95).

The table records the development preview baseline from before the Level scene promotion. Godot 4.7.2 .NET, Windows, Ryzen 9 5900X, RTX 4070, Forward+ and D3D12. Window output was 1920 × 1080 with a 1152 × 648 logical viewport due to canvas stretch. VSync was disabled. The profile rebuilds different seeds for the build samples, then uses a stationary whole-level view of seed 1 for 240 frame samples after 60 warm-up frames. Current fullscreen runs use the display resolution. The 0.5 m default was measured separately at 2560 x 1440 on the same hardware and renderer. Across 20 seeds, build time was **36.68 ms P50 / 38.95 ms P95 / 39.35 ms max**. The seed 1 shell used 19,272 indexed triangles, 134 collision boxes, and one visible 3D draw call. Steady viewport GPU time was 0.14 ms P50 and 0.15 ms P95. The model branch was empty for this profile.

| Workload | Build P50 / P95 / max | Frame signal interval P50 / P95 | Viewport GPU P50 / P95 | Seed 1 triangles / boxes |
| --- | ---: | ---: | ---: | ---: |
| Defaults, 12 rooms, 20 builds | 12.55 / 14.13 / 14.58 ms | 0.60 / 0.79 ms | 0.08 / 0.09 ms | 6,940 / 129 |
| Synthetic maximum, 64 rooms, 8 builds | 420.23 / 425.71 / 425.71 ms | 0.91 / 1.62 ms | 0.72 / 0.93 ms | 189,696 / 258 |

Both views reported one visible 3D draw call. Build time includes graph, layout, voxels, mesh and collision resource creation, and scene attachment, before the next render and physics steps. Frame signal intervals measure engine frame callbacks. Viewport GPU times use the [RenderingServer viewport timer](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html#class-renderingserver-method-viewport-get-measured-render-time-gpu). These are isolated preview measurements. The full-game 60 FPS target and 8 GB minimum system RAM remain unverified.

## Limits and decisions for review

- Author the first reusable 3D kit and define room and corridor anchors, facing, and asset dimensions. Define clearance and overlap rules for model collision before introducing doors or other blocking props. Graph connectivity currently covers the shell, so placement policies must keep required paths passable.
- The prototype has one open-topped floor, rectangular rooms, and straight corridors. Define floor transitions and structural sockets before adding stair scenes or stacked floors. Predefined rooms will need a footprint and connection contract.
- Large settings block the scene thread during regeneration. The synthetic maximum took up to about 426 ms. Review production level-size limits and the loading budget before considering meshing changes, smaller publication units, or threaded preparation.
- Reproducing a seed requires the same settings, algorithm, model policy and assets, and engine RNG behavior. The room-size defaults preserve seeded graph topology. Room rectangles and shell meshes can differ when the same seed is replayed with different room ranges. Decide on a generator versioning policy before relying on seeds in saved games.
