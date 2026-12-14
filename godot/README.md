# ARENA ZERO — Native Android Edition

This is the native Godot 4 project. The original Three.js browser game remains in the repository as a preserved reference implementation.

## Engine

- Godot 4.8 stable, pinned for reproducible editor and CI validation.
- GDScript (no C# dependency).
- Mobile renderer as the initial Android target.
- Landscape orientation.
- 60 Hz physics simulation.

## Open the project

1. Install Godot 4.8 stable.
2. Open this folder as a project in Godot.
3. Run the main scene.

The current scene is an intentionally small first-person graybox: one industrial training arena, one damageable target, the three weapon profiles and a first-pass mobile touch overlay. The primitive meshes are blockout geometry, not final production art.

## Controls

Desktop:
- WASD — movement.
- Mouse — look.
- Left mouse — fire.
- R — reload.
- 1 / 2 / 3 — switch weapon.
- Shift — sprint.
- C — crouch.
- Space — jump.
- Escape — release/capture mouse.

Android:
- Left virtual stick — movement.
- Right-side drag — look.
- Fire, jump, reload, sprint and crouch touch zones.

## Automated validation

From the repository root, the Godot workflow performs a headless editor import and runs:

- Project/scene load smoke checks.
- Weapon cadence and ammunition checks.
- Reload completion and weapon-switch checks.
- Required player, camera, arena, target and HUD node checks.

The original Node.js gameplay tests and VTK mesh checks remain in the existing quality workflow.

## Asset policy

Use Blender or another DCC tool for authored assets and export rigged/animated content as glTF 2.0 / GLB. Keep render meshes separate from low-cost collision proxies. See assets/README.md and the migration plan in docs/GODOT_ANDROID_MIGRATION.md.
