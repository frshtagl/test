# Arena Zero • Relay 01 character and scenery handoff

**Base:** `frshtagl/test`, `agent/arena-zero-production-sprint`, `4e442cb224a7578fc28b761f04646b7b91f0fdae`. Any GitHub delivery is on a separate review branch; never apply this directly to main.

## Try the game without Git

Open `godot/project.godot` in Godot 4.8 and press F6 from the main scene, or F5 from anywhere. On a desktop you can launch with `godot --path godot`. Use WASD, mouse look, R to reload, and 1/2/3 for the three loadouts. For an Android build, use the repository’s existing Godot export setup. Check push-up/pull-down, diagonal travel, aiming with a second finger and paused/resumed focus on the actual handset before release.

## Apply to your existing repository

The included `Arena_Zero_Relay_01.patch` is relative to the repository root. Work from a clean clone, or save your current changes first. Make a local review branch from the exact sprint base rather than applying to main:

```bash
git fetch origin agent/arena-zero-production-sprint
git switch -c relay-01-character-polish 4e442cb224a7578fc28b761f04646b7b91f0fdae
git apply --check /path/to/Arena_Zero_Relay_01.patch
git apply /path/to/Arena_Zero_Relay_01.patch
git status --short
```

Review and test before you commit or push. If your working branch already diverged, treat this as a separate review branch and port the changes deliberately.

## What changed

- **Operator:** Blender-modeled first-person gloves, segmented forearm plating, fasteners and wrist telemetry, exported as glTF binary (GLB) and bundled for Godot. They stay attached to the equipped viewmodel through movement, recoil, reload and swaps. First-person viewmodel only; it is not a new full-body player avatar.
- **Opponents:** Existing Scout, Gunner and Heavy retain their roles and collision. Each has a distinct visual silhouette with Blender-modeled armor, hardware, vents and role-colored details, with pose accents on Gunner and Heavy. The Scout remains articulated.
- **Relay 01:** Dusk station skyline, relay mast, cladding, cable trays and floor guides, plus Blender-authored coupler, wall cassettes and an interactive console shell. Static decor does not block the player or affect bot routing.
- **Movement:** Push up to move forward and pull down to reverse, relative to the camera heading. Partial deflection preserves analog speed; canceled/focus-lost touches release the stick. Extra fingers cannot steal the active movement or look touch.

## Edit the Blender sources

The companion Blender source archive has the editable masters and studio stills. The GLBs and Godot-packed scenes inside the Godot project are the runtime copies. Original GLB exports for packed scenes are included in the Blender archive. Work on a Blender master, export only its game asset collection in glTF Y-up, and replace its matching GLB after review. For a packed scene, run `godot --headless --path godot --script res://tools/pack_blender_asset.gd -- /absolute/model.glb` and replace the matching `.scn` with the output, keeping node names and pivots. Keep cameras, presentation lights and overlay texts out of game exports. Review the asset-specific source notes before changing origin, scale or rig attachment names. In particular, the console shell is visual only; live status labels and progress still come from Godot.

## Verification

```bash
godot --headless --editor --path godot --import --quit
godot --headless --path godot --script res://tests/headless_smoke.gd
godot --headless --path godot --script res://tests/touch_movement_smoke.gd
godot --headless --path godot --script res://tests/relay_scenery_smoke.gd
godot --headless --path godot --script res://tests/operator_kit_check.gd
```

The touch test injects real Godot screen-touch events into the running level. It detects the backward displacement on the original code and verifies all four corrected directions, rotation relative to the camera, focus cleanup, partial speed, keyboard travel and weapon swap pose. Android APK, device input, and frame rate require a separate device test.
