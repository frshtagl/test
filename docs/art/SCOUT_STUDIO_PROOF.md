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

## Pass 2: neck and armour

| Front stride | Rear idle |
| --- | --- |
| ![Refined Scout, front stride](scout-v2-front-stride.jpg) | ![Refined Scout, rear idle](scout-v2-rear-idle.jpg) |

The second pass adds a visible neck bearing plus chamfered shoulder plates and boots. It uses the same studio cameras, light placement and export method as the first pass. To recreate these views with the new source, use the commands above and write to the `scout-v2-*.jpg` paths. The mesh source is `tools/art/build_scout_chamfer.py`; it generates a closed 44-triangle OBJ reused by all four chamfered parts. Neither the images nor the generated inspection GLBs replace a rendered game test.

Both revised renders were inspected: the bearing closes the helmet gap from both sides, and the bevels catch light without changing the walking footprint. The model is still a stylized first pass, not a production skeletal character.
