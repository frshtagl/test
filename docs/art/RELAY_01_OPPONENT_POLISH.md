# Relay 01 opponent polish

The three original enemy scenes and role packs remain the source assets. No downloaded models or textures were added.

| Role | Recognition cues | Visible motion | Runtime meshes |
| --- | --- | --- | ---: |
| Scout | Ceramic brow and cuffs, cyan beacon mast and rangefinder, bright shin markers | Original articulated gait remains on hips, knees and shoulders | 34 |
| Gunner | Copper helmet crest, paired ranging ticks, stacked cooling fins, plated shins | Opposing leg servos; visual barrel brace and recoil | 39 |
| Heavy | Steel forehead guard and bumpers, red warning stripes, reinforced toes and intake grille | Shorter, slower opposing leg strokes; stronger visual recoil | 46 |

Existing AI, attack timings, collision capsules and hit centers are unchanged by the art. Leg gait uses measured planar movement, so it settles when a unit stops. Gunner and Heavy weapon motion is scoped to visual nodes. This pass keeps material emissions on meshes rather than adding lights or shadows to the new details.

To export the live lineup for review after importing the Godot project:

```sh
godot --headless --path godot --script res://tools/export_robot_lineup.gd -- /tmp/arena-zero-opponents.glb
blender --background --python tools/art/render_robot_lineup.py -- /tmp/arena-zero-opponents.glb /tmp/arena-zero-opponents.jpg
```

The exported GLB is a **static proof**, not a replacement for the animated Godot scenes. The full Godot smoke test checks rig counts, collision isolation, independent combat tint, counterstep, bracing, visual recoil, and settling. Device GPU cost still needs measurement on Android.
