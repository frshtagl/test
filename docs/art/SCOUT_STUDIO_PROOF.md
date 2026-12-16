# Scout studio proof

| Front three-quarter, stride | Rear three-quarter, idle |
| --- | --- |
| ![Scout front stride pose](scout-front-stride.jpg) | ![Scout back assembly and resting stance](scout-rear-idle.jpg) |

These Blender studio stills use the exact live Scout mesh hierarchy, materials, and posed pivot transforms exported from Godot at game snapshot `44f002139309daf7d277d977c2fee1e8f528f4de`. Studio floor, lights, and camera are review-only. These are not game screenshots, an independently modeled replacement, or proof of Android visuals or continuous gait quality.

## Reproduce

From the repository root, using official Godot 4.8 and Blender 4.3.2:

```sh
godot --headless --editor --path godot --quit
godot --headless --path godot --script res://tools/export_scout_proof.gd -- /tmp/scout-stride.glb stride
godot --headless --path godot --script res://tools/export_scout_proof.gd -- /tmp/scout-idle.glb idle
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_scout_proof.py -- /tmp/scout-stride.glb docs/art/scout-front-stride.jpg front
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_scout_proof.py -- /tmp/scout-idle.glb docs/art/scout-rear-idle.jpg rear
```

The temporary GLBs hold separate static poses for inspection, not a skinned rig or runtime replacement.

## Review notes

The cyan visor and rear sensor spine are easy to tell apart in these views, and the knee pins read as deliberate mechanical joints. The gap under the helmet makes the head look disconnected; the shoulder-to-torso transition and flat boot profile still read as blockout. Prioritize a visible neck bearing and bevel/plate refinement before reusing this design for the other roles. Review continuous foot contact in motion separately.
