"""Render the three runtime role silhouettes at relative game scale."""
import sys
from pathlib import Path

import bpy
from mathutils import Vector

from os.path import dirname, realpath
sys.path.insert(0, dirname(realpath(__file__)))
from render_scout_proof import aim, area


def run(source, output):
    if not source.is_file() or output.suffix.lower() != ".jpg":
        raise ValueError("Provide an existing .glb and an output .jpg.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    scene = bpy.context.scene
    expected = {"SCOUT_W01_01": 23, "GUNNER_W01_03": 22, "HEAVY_W01_04": 25 if scene.objects.get("HeavyArmour") else 14}
    for role, count in expected.items():
        obj = scene.objects.get(role)
        if obj is None or sum(n.type == "MESH" for n in obj.children_recursive) != count:
            raise RuntimeError(f"Unexpected mesh tree for {role}, wanted {count}")

    optic = scene.objects["LeftOptic"].matrix_world.translation
    pack = scene.objects["RightCassette"].matrix_world.translation
    forward = Vector((0.0, 1.0 if optic.y > pack.y else -1.0, 0.0))
    target = Vector((0.0, 0.0, 1.02))
    bpy.ops.object.camera_add(location=target + forward * 9.0 + Vector((0.14, 0, 1.38)))
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 6.05
    aim(camera, target)
    scene.camera = camera

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.035))
    floor = bpy.data.materials.new("Lineup studio slate")
    floor.diffuse_color = (0.08, 0.105, 0.13, 1.0)
    bpy.context.object.data.materials.append(floor)
    area("Wide key", (0, 4 * forward.y, 5.5), target, 1600, 6, (0.91, 0.94, 1.0))
    area("Left fill", (-4, 2.4 * forward.y, 2.3), target, 580, 4.2, (1.0, 0.91, 0.82))
    area("Wide rim", (0, -3.2 * forward.y, 3.6), target, 1250, 4.8, (0.79, 0.89, 1.0))

    scene.world = bpy.data.worlds.new("Lineup ambient")
    scene.world.color = (0.10, 0.10, 0.10)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1050
    scene.render.resolution_y = 570
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 86
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)
    if not output.is_file() or output.stat().st_size < 5000:
        raise RuntimeError("No usable lineup image produced.")
    print(f"Lineup proof: {sum(expected.values())} source meshes, {output.stat().st_size} bytes")


if __name__ == "__main__":
    source, output = sys.argv[sys.argv.index("--") + 1:]
    run(Path(source).resolve(), Path(output).resolve())
