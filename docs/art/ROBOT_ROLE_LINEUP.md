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

## Pass 2: Heavy’s plate shell

![Scout, Gunner and the plated Heavy in the same studio setup](arena-zero-robot-lineup-v2.jpg)

The updated render uses live snapshot `1b1e5c23fb49e31adbf1d58403b56fa26202a741`: Scout 23 meshes, Gunner 22, Heavy 25. Camera, lights, pose, and spacing are unchanged from the first pass. The reproduction above now produces this version from the current branch; use `e0a463ce0de1f61364fe641f2c5f7e454a2ebfa2` for the first pass.

The full upright red optic is now visible from the matching front view. The lowered helmet still sits well above Gunner's, and the shoulders preserve Heavy's wider outline. The front shape is clear in this still; whether players identify it quickly in low light or motion still needs an in-game test.
