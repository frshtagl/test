# ARENA ZERO — Godot Android migration

## Decision

The Android edition uses Godot 4.8 stable and GDScript, with a first-person camera and landscape mobile controls. The browser edition remains in the repository as a preserved reference implementation.

Godot 4.8 was selected as the current stable release at the time this branch was created. Pin the editor/CI version rather than silently following a future major or minor release.

## Repository audit and preservation

Audit base:
- Repository: frshtagl/test.
- Advanced source branch: feature/arena-zero-combat-intelligence-2-1.
- Advanced source commit: 0462df2e210c7518bcb794e949a8889147bb40ac.
- Default branch: main.
- The new Godot work is isolated in feature/arena-zero-godot-android.

The existing feature history is a stacked pull-request chain. PRs #1–#7 and #9–#16 were open at audit time. PR #8 had been merged into the preceding Visual Build feature branch, not into main. The advanced source chain contains the FPS controller, weapon state machine, hitscan combat, tactical AI, destructible cover, squad tactics, threat awareness, graphics presets, procedural textures, telemetry, VTK generator, compressed STL assets and the original Node.js tests.

The latest inspected advanced-branch quality run was GitHub Actions run #94. Its 14 validation steps passed, including JavaScript syntax/smoke tests, FPS movement, weapons, combat, AI, cover, squad tactics, threat awareness, pathfinding stress and VTK mesh validation. The pull request still recorded browser playtesting and device performance checks as outstanding.

Preservation rules:
1. Do not push the Godot port to main.
2. Do not merge, close, retarget or rewrite the existing feature PRs as part of this migration.
3. Keep the original src/, scripts/, assets/vtk/ and tools/vtk/ paths unchanged.
4. Keep the original Node.js and VTK checks active.
5. Build the native edition in this godot/ directory.
6. Port gameplay systems one at a time and validate them against the existing documented behaviour and test cases.

## Current Godot vertical slice

The first native milestone creates:
- A Godot 4.8 project using the Mobile renderer.
- A landscape first-person CharacterBody3D controller.
- Keyboard/mouse controls for desktop iteration.
- An initial touchscreen joystick, look drag and action buttons.
- An industrial graybox arena with physical collision.
- A damageable training target.
- ARC Rifle, BREACH-7 and LONGSHOT data profiles with independent ammunition.
- A minimal HUD and a headless smoke test.

The scene is a graybox, not a final visual asset release. The temporary box weapon and primitive arena geometry are placeholders to validate scale, input, physics, camera, ray queries and CI. Production characters, weapons, animations, materials and sound are separate asset milestones.

## Engine and rendering

- Godot 4.8 stable, pinned in CI.
- GDScript for the initial Android runtime.
- Mobile renderer as the initial target.
- Compatibility renderer must be evaluated on lower-end Android devices before the supported-device matrix is finalized.
- Landscape orientation and 60 Hz physics.
- No external runtime CDN dependencies.

The Android export process requires the Godot export templates and Android SDK/JDK configuration. Keep signing keys and passwords in GitHub Actions secrets; never commit keystores, passwords or signed production artifacts.

## Gameplay port order

1. First-person controller, touch controls, camera, pause and settings.
2. Weapon state machine and ammunition economy.
3. Hitscan, pellet spread, hit zones and cover occlusion.
4. Scout, Gunner and Heavy enemy state machines and attack telegraphs.
5. A* navigation, cover selection and destructible cover.
6. Squad coordination, shared contact and threat HUD.
7. Wave composition, intermission upgrades and persistence.
8. Animation, audio, VFX, accessibility and final HUD.

Port pure gameplay rules before visual effects. Keep systems data-driven and independently testable. Use deterministic seeds for repeatable combat and wave tests.

## Asset production pipeline

- Blender or an equivalent DCC tool is the source for rigged characters, weapons and animated props.
- Export runtime assets as glTF 2.0 / GLB.
- Use physically based materials with controlled texture resolution and mobile compression.
- Build LOD0/LOD1/LOD2 for characters and large environment props where profiling justifies them.
- Use separate low-cost collision proxies and navigation geometry.
- Preserve attachment sockets for weapon grips, muzzles, enemy weak points and animation rigs.
- Keep asset source, author, licence, attribution and modifications in an asset manifest.
- Keep legacy VTK STL files and their deterministic generator unchanged. Convert static props to a Godot-supported runtime format in a separate step with mesh validation.

## Quality gates

Every migration increment must pass:
- Godot headless editor import.
- Godot headless scene and gameplay smoke tests.
- Existing JavaScript and VTK regression tests.
- Android export validation once export templates and SDK are configured.
- Manual Android playtesting for touch ergonomics, frame pacing, thermals, memory and visual quality.

Do not claim stable 30/60 FPS until measured on identified physical devices. Do not call graybox primitives final AAA assets.

## Immediate next milestones

- Verify the initial Godot project in CI.
- Refine touch control layout using an Android device and safe-area measurements.
- Port the complete deterministic weapon state machine and add regression tests.
- Replace the blockout weapon with an original, properly modelled and animated GLB asset.
- Build the first production character rig and one complete enemy animation set.
- Configure a reproducible Android debug APK and release AAB workflow.
