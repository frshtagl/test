# Relay 01 • Blender opponent skins

This pass adds original Blender-authored panel skins to the existing articulated Scout, Gunner and Heavy models. The role envelopes, node pivots, simulation, hit zones, and AI are the same. The imported overlay meshes are not colliders and do not cast extra shadows.

- **Scout:** swept sensor eye, machined ceramic armor, wrist telemetry, split shins, exposed tendons and radio mast. The head, arms and shins follow the existing Scout transform hierarchy.
- **Gunner:** copper wedge face with separate rangefinding eyes, rib-cage radiator, vented shoulder armor, braided feed and metallic shin/boot fittings. Each leg plate inherits the original counterstep servo.
- **Heavy:** layered reaction armor and sensor shield, seven-fin intake, red hazard bars, paired arm pistons and independently lugged boots. The leg panels follow the existing short, heavy stride.

Runtime formats: three self-contained role-specific Godot scenes under `godot/assets/robots/atelier/`, generated from the raw GLBs in the art package. Each has four attachment objects (six for Scout), with fillets and cable curves baked into 3,804 (Scout), 4,420 (Gunner), and 6,340 (Heavy) added triangles. The matching Blender master keeps the geometry editable with named per-role collections. The Blender master and studio shot are deliverables, not engine inputs.

On any machine with Blender 4.3 or later, rebuild with the editable source script and the original stage-one live model lineup supplied in the art package:

```sh
blender -b -P build_opponent_skins.py -- arena-zero-opponents.glb exported
godot --headless --script pack_opponent_runtime.gd -- exported/scout_atelier.glb exported/gunner_atelier.glb exported/heavy_atelier.glb
```

Copy the resulting `*_atelier.scn` files into `godot/assets/robots/atelier/`, open/import the Godot project, then run its headless smoke tests before playing. The studio render is not a screenshot of mobile gameplay. Profile on the target Android device before increasing spawn limits or enabling extra shadow passes.
