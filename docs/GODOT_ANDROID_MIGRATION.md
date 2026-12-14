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
- The original ARC Rifle, BREACH-7 and LONGSHOT weapon definitions, independent magazines/reserves, fire cadence, reload interruption, swap lockout and capacity upgrades.
- A minimal HUD and a headless smoke test.

The scene is a graybox, not a final visual asset release. The temporary box weapon and primitive arena geometry are placeholders to validate scale, input, physics, camera, ray queries and CI. An original provisional SVG launcher icon and adaptive Android icon set are included. Production characters, weapons, animations, materials and sound are separate asset milestones.

## Engine and rendering

- Godot 4.8 stable, pinned in CI.
- GDScript for the initial Android runtime.
- Mobile renderer as the initial target.
- Compatibility renderer must be evaluated on lower-end Android devices before the supported-device matrix is finalized.
- Landscape orientation and 60 Hz physics.
- No external runtime CDN dependencies.

## Android build configuration

- OpenJDK 17.
- Android platform API 36.
- Android Build Tools 36.1.0.
- Android NDK 29.0.14206865.
- CMake 3.22.1.
- Godot 4.8 matching export templates.
- Initial debug APK targets arm64-v8a only.
- A temporary debug keystore is generated inside CI; it is not stored in the repository.
- The package identifier is currently com.frshtagl.arenazero and must be checked for availability before any public Play Store release.

The manual Android debug workflow exports and validates an arm64 APK. The latest successful build reports application ID com.frshtagl.arenazero, target SDK 36 and minimum SDK 24; the APK signature and archive integrity were checked. A Google Play AAB is a later release gate: Godot 4.8 requires a Gradle build for AAB export. Release signing must use a private keystore and passwords stored only in GitHub Actions secrets. Never commit release signing material.

## Gameplay port order

1. First-person controller with acceleration/friction, stamina, sprint, crouch blending, slide, jump and touch controls (ported and regression-tested).
2. Complete deterministic weapon state machine and ammunition economy (ported and regression-tested).
3. Hitscan, deterministic pellet spread, hit zones and cover occlusion.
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
- Android debug APK export validation.
- Manual Android playtesting for touch ergonomics, frame pacing, thermals, memory and visual quality.

Do not claim stable 30/60 FPS until measured on identified physical devices. Do not call graybox primitives final AAA assets.

## Immediate next milestones

- Verify the Android debug APK export workflow.
- Refine touch control layout using an Android device and safe-area measurements.
- Port the complete deterministic weapon state machine and add regression tests.
- Replace the blockout weapon with an original, properly modelled and animated GLB asset.
- Build the first production character rig and one complete enemy animation set.
- Add the Gradle-based AAB release workflow after the debug APK is validated and release signing secrets are configured.
