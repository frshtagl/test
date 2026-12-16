# ARENA ZERO — Native Android Edition

This is the native Godot 4 project. The original Three.js browser game remains in the repository as a preserved reference implementation.

## Engine and platform

- Godot 4.8 stable, pinned for reproducible CI validation.
- GDScript, no C# runtime dependency.
- Mobile renderer, landscape Android layout.
- 60 Hz physics simulation.
- Android arm64-v8a debug export, package \`com.frshtagl.arenazero\`.

## Open and run

1. Install Godot 4.8 stable.
2. Open this folder as a project in Godot.
3. Run \`scenes/main.tscn\`.

The current project is a playable graybox combat sandbox: a modular industrial arena, training target, wave-spawned Scout/Gunner/Heavy enemies, destructible composite cover, three weapon profiles and mobile touch controls. The procedural characters, weapon meshes and environment pieces are iteration/blockout art, not final AAA assets.

## Gameplay systems

### First-person controller
- CharacterBody3D movement with acceleration, friction and normalised diagonal input.
- Sprint, stamina drain/regeneration, crouch, slide, jump and landing.
- Camera bob, crouch-height blending and weapon recoil.
- Player downed state, timed respawn and temporary spawn protection.

### Weapons and combat
- ARC Rifle, BREACH-7 shotgun and LONGSHOT precision profiles.
- Independent magazines/reserves, firing cadence, reload/cancel and timed weapon swaps.
- Weapon-specific first-person geometry variants, muzzle flash, muzzle light and recoil.
- Deterministic shotgun pellet spread, ray/sphere and ray/AABB hit resolution.
- Head/torso hit zones and damage multipliers.

### Tactical enemies and waves
- Scout: aggressive close-range flanking.
- Gunner: support positioning, cover-aware peeking and ranged attacks.
- Heavy: anchor role, higher health and heavy telegraphed attacks.
- Windup/attack/recovery state machine with visible attack telegraphs.
- Deterministic A* navigation, cover-aware line of sight and stuck recovery.
- Squad roles, ally separation and shared contact memory.
- Wave composition scaling, elimination tracking and inter-wave countdown.
- Three-card between-wave upgrade selection with deterministic offers and stackable damage, fire-rate, reload, armour, magazine and movement upgrades.
- Eight-sector directional threat priority in the HUD.

### Destructible arena
- Weapon-specific cover damage multipliers.
- Intact, damaged, critical and destroyed states.
- Destroyed cover loses collision and is removed from the live navigation grid.
- Industrial panels, overhead trusses, emissive lighting, fog and glow.

## Optional Relay Link objective

From wave two onward, stand in the marked ring by the north console for 2.5 seconds to restore up to 25 HP once per run. Stepping out or being downed resets an unfinished sync. It is optional and does not gate wave progression.

## Controls

Desktop:
- WASD — movement.
- Mouse — look.
- Left mouse — fire.
- R — reload.
- 1 / 2 / 3 — switch weapon.
- Shift — sprint.
- C — crouch; press while sprinting to slide.
- Space — jump.
- Escape — release/capture mouse.
- M — mute or unmute the optional wave and upgrade chimes.

Android:
- Left virtual stick — movement.
- Right-side drag — look.
- FIRE, JUMP, RELOAD, SPRINT, CROUCH/SLIDE and SWAP touch controls.
- CUES ON/OFF — mute or unmute chimes for this session. Visual wave cues stay visible.

## Application identity

Original SVG assets provide the main launcher icon, Android adaptive foreground/background and monochrome themed icon. They are provisional v0.1 project artwork, not third-party downloads.

## Latest Android debug APK

**CI export verified.**

- [Download latest ARM64 debug APK](https://github.com/frshtagl/test/actions/runs/49300458744/artifacts/16759496623)
- APK size: approximately 27.6 MB.
- Package: \`com.frshtagl.arenazero\`.
- Target SDK: 36; minimum SDK: 24.
- Signature verification: APK v2 and v3 passed.
- APK SHA-256: `086892720c7ee8eab0660548b57f21c74883b1d69bf7166853bbf5330f93abff`.
- Artifact expires 28 December 2026.

This is a development APK signed with a temporary CI key, not a Play Store release.

## Automated validation

The Godot 4.8 workflow imports the project and runs headless regression tests for:
- Project, scene, camera, arena, HUD and upgrade-overlay loading.
- Weapon cadence, ammunition, reload and weapon switching.
- First-person movement, stamina, crouch, slide, jump and landing.
- A* navigation, cover routing and gunner peek selection.
- Telegraph/windup/recovery attacks and squad role assignment.
- Destructible cover damage stages and live navigation-grid updates.
- Threat compass, enemy wave composition, upgrade selection/stacking and player respawn.
- First-person weapon variant changes and muzzle-effect nodes.

The Android workflow exports and validates the ARM64 APK manifest, archive and signature. The original Node.js gameplay tests and VTK mesh checks remain active in the repository quality workflow.

## Release requirements still outstanding

- Production rigged GLB player/enemy characters and animated weapons.
- Final animation clips, boss encounters, persistent progression and saved upgrade/run state.
- Production VFX, audio, hit feedback and final environment art.
- Physical Android device testing, frame pacing, thermals, memory and battery profiling.
- Gradle-based signed AAB export using private GitHub Actions signing secrets.

Never commit a production keystore or signing passwords.

## Asset pipeline

Use Blender or another DCC tool for authored assets and export rigged/animated content as glTF 2.0 / GLB. Keep render meshes separate from low-cost collision proxies. Track source, author, licence and attribution in an asset manifest. Preserve the legacy VTK assets and generator unchanged.
