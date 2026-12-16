# Relay 01 environment proof

| Eye-height sightline toward the command bay | Overhead layout |
| --- | --- |
| ![Relay 01 eye-height artwork proof](relay01-sightline.jpg) | ![Relay 01 arena layout from above](relay01-overview.jpg) |

The views use the actual `Arena` geometry from Godot snapshot `79a11b72457d9affbd51f427a36d04020ecc5074`, including the wave-two floor ring, service gate, command section and W-02 coolant bay. The cameras are study views, and rendering uses Blender review lighting. Godot world fog, glow, UI, game actors and native `Label3D` text are not represented. These are layout and mesh references, not screenshots, a device run, or a performance estimate.

## Reproduce the two views

From the repository root, with Godot 4.8 and Blender 4.3.2:

```sh
godot --headless --editor --path godot --quit
godot --headless --path godot --script res://tools/export_relay_proof.gd -- /tmp/relay-01.glb
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_relay_proof.py -- /tmp/relay-01.glb docs/art/relay01-sightline.jpg sightline
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_relay_proof.py -- /tmp/relay-01.glb docs/art/relay01-overview.jpg overview
```

The static export drops meshes hidden in this snapshot, including inactive alarm faces and charge fill. That avoids a visibility extension Blender 4.3 cannot read and does not change any game scene.

## Art review

The console and cyan floor ring already carry the north-side objective visually. The east wall still reads as a blank dark surface compared with the west coolant bay. The central cover is useful in layout but visually uniform, and the high view makes the transverse beams read as evenly spaced bars. Prioritize a distinct east-side silhouette or better cover segmentation before adding more signage. Recheck actual in-game lighting and label legibility separately.

## East service wall, second pass

![Eye-height proof of the E-03 signal rack](relay01-east-rack.jpg)

This view uses the live arena geometry at `d3edd789b9277f28b81006483ab21d3c8b1b5728`. The export contains 106 visible mesh nodes, 14 more than the first proof. The same exporter now carries an east-facing camera at 1.64 m. Rerun the export above with the updated helper, then run:

```sh
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_relay_proof.py -- /tmp/relay-01.glb docs/art/relay01-east-rack.jpg east
```

The three cassettes and their amber rails read as one fixture, but it occupies a small part of a long wall. The dark ID plate is expected here: native Label3D text is not in the export. The image uses an extra Blender fill to review the asset, so it cannot establish in-game brightness. Preserve that distinction and prioritize the bland central cover before adding more fixtures to this wall.

## Barricade comparison

| Plain barricade at `c6401a5` | Segmented shell at `04906d8` |
| --- | --- |
| ![Plain metal block from the south approach](relay01-cover-before.jpg) | ![Segmented cover from the same south approach](relay01-cover-after.jpg) |

Both views use the same camera at 1.66 m, the same review lights, and live exported arena geometry. The only runtime difference between the two commits is the cover pass. For an exact comparison, use separate checkouts of the two revisions, copy this revision's `godot/tools/export_relay_proof.gd` into each checkout, and run the same Godot import and GLB export from each project root. Render each GLB with this revision's Blender tool and the `cover` camera:

```sh
blender --background --threads 3 --python-exit-code 1 --python tools/art/render_relay_proof.py -- /tmp/cover-after.glb docs/art/relay01-cover-after.jpg cover
```

This is a geometry comparison, not a screenshot or a check of Godot's damage glow, touch UI, or phone GPU.

The center seam and top strip are visible at a glance from the same approach. The panels still read as flat inserts, not finished machined assets, but their added detail doesn't obscure the outline or walkway. Keep this version for the first phone review rather than judging final materials from Blender.
