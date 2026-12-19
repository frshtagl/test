# Relay 01: Blender-authored Operator gauntlets

The player character's first-person kit is a pair of Relay Ops gloves with
segmented forearm plating, cushioned grip fingers, an asymmetrical wrist
computer, amber hazard banding, stitched fabric and fasteners. The visible
native weapon rig and gameplay weapon events remain unchanged.

- Runtime meshes: `godot/assets/player/supportarm_relay.scn` (9,520 triangles)
  and `godot/assets/player/triggerarm_relay.scn` (5,320 triangles).
- The two mesh objects use 12 and 9 material surfaces respectively. Both are
  visual-only with no physics collision, world shadows or global illumination
  contribution. The master retains individual editable pieces.
- Integration: `res://assets/player/operator_kit.tscn`, attached to
  `Camera3D/WeaponPivot`. `SupportPalm` and `TriggerPalm` are pose markers,
  not collision or hit nodes.
- Verify after import:
  `godot --headless --path godot --script res://tests/operator_kit_check.gd`

Authoring was done in headless Blender 4.3.2. Studio accessories and the
display grip are for render context only and are not in the gameplay scenes.

The source pack includes the Blender GLB exports. The project uses compressed
Godot packed scenes containing the same GLTF geometry and materials, so its
first-person assets do not depend on a local editor import cache.
