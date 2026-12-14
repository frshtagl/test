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

## Native combat systems

- Scout, Gunner and Heavy archetypes with distinct health, movement and attack profiles.
- Deterministic A* navigation, cover-aware line of sight, flank/anchor/support squad roles and shared contact memory.
- Telegraph/windup/recovery attack state machine, directional threat prioritisation and eight-sector threat compass.
- Destructible composite cover with weapon-specific damage, intact/damaged/critical/destroyed states and navigation-grid rebuilds.
- Wave 1 encounter director with escalating enemy composition, kill tracking and inter-wave countdown.
- Procedural armoured enemy blockout meshes and an expanded industrial arena. These are iteration assets, not final production character/environment packs.

## Controls

Desktop:
- WASD — movement.
- Mouse — look.
- Left mouse — fire.
- R — reload.
- 1 / 2 / 3 — switch weapon.
- Shift — sprint.
- C — crouch; press while sprinting to slide.
- Mobile — left virtual stick, right-side look drag, FIRE, JUMP, RELOAD, SLIDE, SPRINT and SWAP touch controls.
- Space — jump.
- Escape — release/capture mouse.

Android:
- Left virtual stick — movement.
- Right-side drag — look.
- Fire, jump, reload, sprint and crouch touch zones.

## Application identity

Original SVG assets provide the main launcher icon, Android adaptive foreground/background and monochrome themed icon. They are provisional v0.1 project artwork, not third-party downloads.

## Android debug APK

The repository includes an Android Debug APK export preset targeting arm64 and Android API 36. The GitHub Actions workflow builds an installable debug APK using Godot's matching export templates, OpenJDK 17 and the Android 36 SDK toolchain.

- Workflow: .github/workflows/godot-android-debug.yml
- Trigger: pull request changes to the Android export configuration, or manual workflow dispatch.
- Artifact: arena-zero-android-debug-apk.
- The CI signing key is temporary and is never committed.
- This is a development APK, not a Play Store release.

A Google Play AAB is a separate release milestone. Godot 4.8 requires a Gradle build for AAB export; release signing must use a private keystore stored in GitHub Actions secrets. Never commit the release keystore or passwords.

## Automated validation

The Godot workflow performs a headless editor import and runs:

- Project/scene load smoke checks.
- Weapon cadence and ammunition checks.
- Reload completion and weapon-switch checks.
- Required player, camera, arena, target and HUD node checks.

The Android debug workflow additionally validates the exported APK archive and package identifier. The original Node.js gameplay tests and VTK mesh checks remain in the existing quality workflow.

## Asset policy

Use Blender or another DCC tool for authored assets and export rigged/animated content as glTF 2.0 / GLB. Keep render meshes separate from low-cost collision proxies. See assets/README.md and the migration plan in docs/GODOT_ANDROID_MIGRATION.md.
