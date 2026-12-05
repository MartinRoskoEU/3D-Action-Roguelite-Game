# Architecture

## Current project

[project.godot](../project.godot) contains the generated settings and references the project icon. It lists Forward Plus as a feature, selects D3D12 as the Windows rendering driver, selects Jolt for 3D physics, and configures canvas-item stretching with an expanding aspect ratio. There is no main scene or implemented gameplay system. The [project index](project-index.md) lists the available entry points.

## Approved prototype requirements

- Build the [first playable milestone](../README.md#first-playable-milestone) for 64-bit Windows PC. Additional platforms are outside the initial prototype scope.
- Use Godot 4.7.2 .NET and GDScript exclusively. Obtain explicit approval before adding C# or external dependencies.
- Support keyboard and mouse controls.
- Keep all gameplay fully available offline.
- Prefer built-in, officially supported Godot features and avoid unnecessary external dependencies.
- Keep responsibilities modular and maintainable as the project grows. Defer added complexity and optimization until the prototype demonstrates a need.

## Approved direction after the prototype

Procedural generation will combine randomly generated dungeons with predefined rooms for important gameplay encounters. The initial prototype uses a handcrafted test level. The generation architecture will be evaluated as development progresses.

## Performance targets

| Measure | Target |
| --- | --- |
| Resolution | 1920 × 1080 |
| Frame rate | Stable 60 FPS |
| Intended minimum system RAM | 8 GB |

These are design targets. Hardware and runtime performance validation will require a representative playable workload. Profile that workload and use measured performance data to guide optimization.

## Open decisions

- **Undecided** · Camera perspective, detailed combat mechanics, and the final life and death system.
- **Undecided** · Minimum CPU and GPU, renderer selection, procedural generation architecture, and other major architecture decisions. Evaluate these as development progresses.
