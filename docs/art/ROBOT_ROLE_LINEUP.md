# Arena Zero: wave-one robot lineup

![Wave-one robot models at relative game scale, Scout, Gunner and Heavy](arena-zero-robot-lineup.jpg)

This studio still uses the live Godot geometry at `0865a945aedfc99e1f02a5dab366af7179f7d110`: 23 mesh nodes for Scout, 22 for Gunner, and 14 for Heavy, including their role packs. Only position and presentation lighting differ from the source scene. The review camera is orthographic so that spacing in the frame doesn't change the apparent scale of the robots relative to each other. This is not a gameplay screenshot, animation review, native lighting comparison or Android performance test.

## Reproduce

At the repository root, using Godot 4.8 and Blender 4.3.2:

```sh
godot --headless --editor --path godot --quit
godot --headless --path godot --script res://tools/export_robot_lineup.gd -- /tmp/arena-zero-lineup.glb
blender --background --threads 4 --python-exit-code 1 --python tools/art/render_robot_lineup.py -- /tmp/arena-zero-lineup.glb docs/art/arena-zero-robot-lineup.jpg
```

The exporter relocates the live visual subtrees only in a temporary scene. It does not copy combat scripts, collisions, lights or HUD to the GLB. Blender verifies all three mesh counts before rendering.

## Findings

- **Scout (left):** narrow legs and chest, small shoulders and a continuous visor.
- **Gunner (centre):** rectangular helmet, larger chest and squared shoulders distinguish it even before the amber optics. The head/body profile now reads as different from Scout, but the rigid pose cannot prove motion readability.
- **Heavy (right):** unmistakably wider and taller, but comparatively round and unfinished. The spherical helmet swallows the centre of the rectangular visor in this view. Preserve the size difference and replace the round shell with a broad plate silhouette and unobstructed face cue. Check head-centre alignment in the live scene and render the lineup again before judging the revision.
