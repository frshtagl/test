# ARENA ZERO — Godot Android migration

## Decision

The Android edition uses Godot 4.8 stable and GDScript, with a first-person camera and landscape mobile controls. The browser edition remains in the repository as a preserved reference implementation.

Godot 4.8 is pinned in CI for reproducibility. Do not silently follow a future engine release without rerunning the project, Android export and device compatibility checks.

## Repository audit and preservation

- Repository: \`frshtagl/test\`.
- Advanced source/base branch: \`feature/arena-zero-combat-intelligence-2-1\`.
- Advanced source commit at migration start: \`0462df2e210c7518bcb794e949a8889147bb40ac\`.
- Native implementation branch: \`feature/arena-zero-godot-android\`.
- Native work is isolated under \`godot/\`.
- Draft PR: [#17 — Godot Android native FPS combat and tactical AI](https://github.com/frshtagl/test/pull/17).

The existing feature history is a stacked pull-request chain. The original browser source, feature branches, Node.js tests, VTK assets and generator have been preserved. No Godot changes have been pushed to \`main\`.

Preservation rules:
1. Do not push the Godot port to \`main\` as part of this migration.
2. Do not merge, close, retarget or rewrite existing feature PRs as part of this work.
3. Keep original \`src/\`, \`scripts/\`, \`assets/vtk/\` and \`tools/vtk/\` paths unchanged.
4. Keep the original Node.js and VTK checks active.
5. Keep native project code and assets in \`godot/\`.
6. Port gameplay systems incrementally and validate them against the existing documented behaviour.

## Current native vertical slice

### Engine and player
- Godot 4.8 stable, GDScript, Mobile renderer and landscape orientation.
- First-person CharacterBody3D controller with acceleration, friction and normalised diagonal movement.
- Sprint/stamina, crouch, slide, jump, landing, camera bob and weapon recoil.
- Touch joystick, look drag, fire, jump, reload, sprint, crouch/slide and weapon swap.
- Player downed state, timed respawn and temporary spawn protection.

### Weapons and combat
- ARC Rifle, BREACH-7 and LONGSHOT with independent magazines/reserves.
- Timed fire cadence, reload interruption, swap lockout and weapon capacity support.
- Weapon-specific first-person viewmodel variants, recoil, muzzle flash and muzzle light.
- Deterministic pellet spread, ray/sphere and ray/AABB hit resolution, head/torso hit zones.

### Tactical AI and encounter loop
- Scout, Gunner and Heavy archetypes with different health, speed, range and damage.
- Telegraph/windup/attack/recovery state machine.
- A* navigation, cover-aware line of sight, Gunner peek selection and stuck recovery.
- Squad roles: flank-left, flank-right, support and anchor.
- Ally separation, shared squad contact memory and eight-sector threat prioritisation.
- Wave spawning, escalating enemy composition, elimination tracking and inter-wave countdown.
- Deterministic three-card upgrade selection with stackable damage, fire rate, reload, armour, magazine and movement improvements; magazine capacity persists through respawn.

### Arena and presentation
- Industrial graybox arena with collision, modular cover, pillars, wall panels and overhead trusses.
- Destructible cover with weapon-specific damage and intact/damaged/critical/destroyed states.
- Destroyed cover loses collision and is removed from navigation blockers; the live navigation grid is rebuilt.
- Procedural armoured enemy blockout meshes, energy cores and attack telegraph indicators.
- More detailed first-person weapon geometry and provisional SVG Android launcher/adaptive icons.
- Fog, emissive strips, arena accent lights and restrained glow.

The current project is a playable systems prototype, not a finished AAA release. Procedural meshes are blockout assets pending original production-quality GLB models, rigging and animation.

## Android build configuration

- OpenJDK 17.
- Android platform API 36.
- Android Build Tools 36.1.0.
- Android NDK 29.0.14206865.
- CMake 3.22.1.
- Godot 4.8 matching export templates.
- Initial debug APK targets arm64-v8a.
- Package identifier: \`com.frshtagl.arenazero\`.
- Temporary debug keystore generated inside CI; no release key is stored in the repository.

### Latest verified debug APK

- [Download ARM64 APK](https://github.com/frshtagl/test/actions/runs/49298110225/artifacts/16755908856).
- Size: approximately 27.6 MB.
- Target SDK 36; minimum SDK 24.
- APK archive integrity passed.
- APK v2/v3 signature verification passed.
- SHA-256: \`40a32850b5abd309196adca39bdab30e961a67fbcc3d648210c21cf35a175561\`.
- GitHub artifact expiry: 28 December 2026.

A Google Play AAB is a separate release gate. Godot 4.8 requires a Gradle build for AAB export; release signing must use a private keystore and passwords stored only in GitHub Actions secrets. Never commit production signing material.

## Validation status

The latest validated implementation commit is \`6874aa5f79dffe554879c05280b79ea211a15691\`.

- Godot 4.8 headless editor import — passed.
- Godot headless gameplay regression suite — passed.
- Original Node.js gameplay and VTK quality suite — passed.
- Android ARM64 debug APK export — passed.
- APK package, SDK, archive and signature checks — passed.

Regression coverage includes movement, stamina, weapons, reloads, first-person weapon swaps, hitscan, headshots, A* cover routing, Gunner peeking, telegraphed attacks, squad roles, destructible cover, threat priority, wave composition, deterministic upgrade offers, stacked upgrade effects, upgrade UI selection and player respawn.

Physical-device playtesting and performance measurements remain outstanding. Do not claim stable 30/60 FPS until measured on identified Android devices.

## Gameplay port status

1. First-person movement, stamina, slide, jump and touch controls — implemented and regression-tested.
2. Deterministic weapon state machine and ammunition economy — implemented and regression-tested.
3. Hitscan, pellet spread, hit zones and cover occlusion — implemented and regression-tested.
4. Scout, Gunner and Heavy enemy state machines and attack telegraphs — implemented and regression-tested.
5. A* navigation, cover selection and destructible cover — implemented and regression-tested.
6. Squad coordination, shared contact and threat HUD — implemented and regression-tested.
7. Wave composition, intermission and upgrade selection — implemented and regression-tested; saved run persistence remains outstanding.
8. Production animation, audio, VFX, accessibility and final HUD — future milestone.

Port pure gameplay rules before visual effects. Keep systems data-driven and independently testable. Use deterministic seeds for repeatable combat and wave tests.

## Asset production pipeline

- Blender or an equivalent DCC tool is the source for rigged characters, weapons and animated props.
- Export runtime assets as glTF 2.0 / GLB.
- Use physically based materials with controlled texture resolution and mobile compression.
- Build LOD0/LOD1/LOD2 for characters and large environment props where profiling justifies them.
- Use separate low-cost collision proxies and navigation geometry.
- Preserve attachment sockets for weapon grips, muzzles, enemy weak points and animation rigs.
- Keep asset source, author, licence, attribution and modifications in an asset manifest.
- Keep legacy VTK STL files and their deterministic generator unchanged.

## Next production milestones

1. Replace procedural enemy and first-person weapon blockouts with original rigged GLB assets and animation clips.
2. Add boss encounters, deeper wave progression, run modifiers and persistent save data.
3. Add final hit feedback, weapon VFX, audio, animation events and destruction debris.
4. Profile and optimise on physical Android devices: frame pacing, GPU/CPU, thermals, memory, battery and touch ergonomics.
5. Build and verify a Gradle-based signed Play Store AAB using private GitHub Actions signing secrets.
