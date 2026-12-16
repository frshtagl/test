# ARENA ZERO asset production standards

The first Godot scene is a functional graybox. No primitive mesh in the current prototype should be mistaken for final art.

## Runtime formats

- Rigged characters, animated weapons and modular textured props: glTF 2.0 / GLB.
- PBR texture sets: base colour, normal, roughness, metallic and ambient occlusion where justified.
- Simple collision: primitive or low-poly collision proxies authored separately from render geometry.
- Audio: OGG Vorbis for streamed music/ambience; WAV for short effects where appropriate.
- Source files: retain editable Blender project files outside the runtime export set when their size and licensing permit.

## Scale and orientation

- World units represent metres.
- Godot uses +Y as up.
- Character forward is -Z.
- Apply transforms before export and document non-standard pivots.
- Weapon grips, hand sockets, muzzle sockets and animation roots must use stable named attachment points.

## Character requirements

Each production character needs:
- A clean, deformation-tested skeleton.
- Consistent bone naming and rest pose.
- Idle, locomotion, attack, hit, stagger and death animations as appropriate.
- LOD variants with preserved silhouette and material identity.
- A documented collision capsule and gameplay hit zones.
- A mobile texture and triangle budget.

## Environment requirements

- Modular, grid-aligned construction.
- Reused materials and meshes where possible.
- LODs for large or repeated props.
- Separate navigation and collision geometry.
- Readable cover height, sightlines and combat lanes.
- Baked/static lighting where it gives a measurable mobile benefit.

## Legacy asset preservation

The original VTK generator and compressed STL assets remain under the repository's existing assets/vtk and tools/vtk directories. They are not moved or overwritten. Static VTK geometry can be converted to a Godot-friendly mesh in a separate, validated migration step. STL is not the chosen format for rigged characters, UVs, textures or animation.

## Licensing and provenance

Do not import scraped or unlicensed models, textures, sound effects or music. Record the source, licence, author, modifications and attribution for every third-party asset. Prefer original assets or clearly licensed CC0 / commercial-use assets whose terms permit distribution in a paid Android game.

### Original sprint assets

| Runtime/source file | Provenance | Notes |
| --- | --- | --- |
| `environment/relay_bay_sign.tscn` | Original for Arena Zero, authored in Godot scene format; distributed with the repository | Reusable wall-mounted landmark; +Z faces the viewer. Five box meshes and a built-in-font label, shared resources, no imported textures, extra lights, shadows or colliders. |
| `environment/service_gate.tscn` | Original for Arena Zero, authored in Godot scene format; distributed with the repository | Modular sealed gate facade, +Z faces the viewer. Shared jamb, leaf and strip resources, ten mesh instances and one label. No textures, shadows, dynamic lights or colliders. |
| `environment/relay_console.tscn` | Original for Arena Zero, authored in Godot scene format; distributed with the repository | Visual-only wall control panel, +Z faces the room. Seven mesh instances, shared edge/lamp geometry, static emissive indicators, no lights, shadows, collisions or interaction. |
| `../scripts/encounter_cues.gd` | Original synthesized mono PCM; code is the editable source, distributed with the repository | Two short non-verbal signals. No third-party samples or music. One cached stream per cue with attack/release envelopes. |
| `environment/relay_link_marker.tscn` | Original Godot scene; distributed with the repository | Low-segment floor torus plus a billboard label. The marker follows objective state but has no collider, navigation blocker, external texture or light. |

### Robot role packs
- `robots/scout_relay_pack.tscn`, `robots/gunner_relay_pack.tscn`, `robots/heavy_relay_pack.tscn`: original editable Godot box-mesh assemblies, no external dependencies. Live enemies mount them at their existing visual root. Scout uses a narrow raised fin, Gunner two separated cassettes, and Heavy a wide guarded pack with two horizontal bars. Each uses three to five mesh nodes, shared mirrored geometry where applicable, no lights, cast shadows, or colliders. These are silhouette assets, not final rigs or animations.

### Interactive relay readout
- The original relay console now includes a two-mesh charge display with a noninteractive text readout. All visual states mirror the existing Relay Link; the display has no collision, lights, or new external dependencies.

### Reserve alarm
- `environment/reserve_alarm.tscn`: original, editable shell and two steady amber lenses with a text label. Mounted twice and shares scene resources; no collision, lights, shadows or downloads.

### West coolant manifold
- `environment/coolant_manifold.tscn`: original editable W-02 wall dressing with paired low-segment cylinders, shared collars, cross-pipes, shell and label. All parts use native mesh resources without external textures, audio, lights or colliders.

### Articulated Scout
- `robots/scout_articulated.tscn` and `scripts/scout_articulation.gd`: original editable rigid-part rig. Seventeen native meshes with shared left/right resources, named hip/knee/shoulder pivots, low-segment plates, and a cyan face. No external geometry, textures, or audio. This is a Godot rig prototype, not a skinned GLB.

- Scout follow-up: a neck bearing and four shared chamfer instances (two shoulder plates, two boots). `robots/scout_chamfer.obj` is generated from the original, deterministic `tools/art/build_scout_chamfer.py`; 24 geometric vertices, 44 triangles, watertight edge incidence. The scene supplies materials and per-part scale.

### East signal rack
- `environment/east_signal_rack.tscn`: original editable E-03 wall fixture, +Z front. Three removable-looking cassettes reuse the same box, handle and steady amber lens resources. Fourteen native mesh instances and a built-in label; no external assets, colliders, light nodes, shadows or animation.

### Segmented cover trim
- `environment/segmented_cover_trim.tscn`: original pattern of four steel face panels and one ceramic top strip. The authored unit-cube pattern scales to each existing barricade collider, shares two mesh resources, and inherits the frame's visibility. No third-party files, physics, shadows or lights.

### Gunner armour
- `robots/gunner_armour.tscn`: original editable rigid shell with slab shoulders, narrow twin amber optics and reinforced shins. Fifteen mesh nodes reuse the existing original chamfer array mesh plus a common lens and short neck bearing. No external assets, lights, colliders or new animation. The existing role pack and telegraph remain separate.

### Heavy shell
- `robots/heavy_armour.tscn`: original wide shell with layered shoulder ribs, a shield helmet, a narrow red upright optic and broad treads. Eighteen instances share the generated original chamfer mesh. The existing root scale, pack, capsule, cue timing and hit zones are unchanged; no external assets, lights, shadows or added colliders.
