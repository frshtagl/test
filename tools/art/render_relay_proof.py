"""Review the exported Relay 01 mesh and camera composition without a GPU."""
import sys
from pathlib import Path

import bpy
from mathutils import Vector

CAMERAS = {"sightline": "HallSightline", "overview": "LayoutOverview", "east": "EastServiceView", "cover": "CoverApproach"}


def area(name, where, target, power, size, color):
    light = bpy.data.lights.new(name, "AREA")
    light.energy, light.shape, light.size, light.color = power, "DISK", size, color
    obj = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(obj)
    obj.location = where
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def run(source, output, shot):
    if not source.is_file() or output.suffix.lower() != ".jpg":
        raise ValueError("provide an existing GLB and an output .jpg")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    scene = bpy.context.scene
    names = set(scene.objects.keys())
    required = {"RelayBayLandmark", "NorthRelayConsole", "WestCoolantManifold", "SouthServiceGate"}
    if shot == "east":
        required.add("EastSignalRack")
    if shot == "cover":
        required.update({"CoverLeft", "CoverRight"})
    count = sum(obj.type == "MESH" for obj in scene.objects)
    if not required.issubset(names) or count < 50:
        raise RuntimeError(f"arena import incomplete: missing {required - names}, {count} mesh nodes")
    camera = scene.objects.get(CAMERAS[shot])
    if camera is None or camera.type != "CAMERA":
        raise RuntimeError(f"camera missing: {shot}")
    scene.camera = camera
    if shot == "overview":
        camera.data.ortho_scale = 65
    for obj in list(scene.objects):
        if obj.type == "LIGHT":
            bpy.data.objects.remove(obj, do_unlink=True)
    area("Cool north fill", (6, 10, 8), (2, 13, 1.5), 5300, 9, (0.54, 0.79, 1.0))
    area("Soft mid-bay key", (-3, 1, 10), (0, 0, 0), 6250, 11, (0.79, 0.91, 1.0))
    area("Service warmth", (-9, -12, 6), (-4, -12, 1), 3900, 7, (1.0, 0.69, 0.46))
    area("West wall rim", (-12, -2, 6), (-16, -5, 1.7), 2850, 5, (0.58, 0.81, 1.0))
    if shot == "east":
        area("Grazing east fill", (12, -7, 3.4), (16.4, -6.25, 1.6), 1150, 3.5, (0.81, 0.91, 1.0))
    if shot == "cover":
        area("Neutral cover fill", (0, -4, 4), (-4.2, 0, 0.9), 1150, 5, (0.95, 0.91, 0.85))
    scene.world = bpy.data.worlds.new("Review ambient")
    scene.world.color = (0.022, 0.022, 0.026)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 880
    scene.render.resolution_y = 660 if shot == "overview" else 495
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 86
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)
    if not output.is_file() or output.stat().st_size < 7000:
        raise RuntimeError("render is missing or unexpectedly small")
    print(f"Relay proof: {shot} | {count} mesh nodes | {output.stat().st_size} bytes")


if __name__ == "__main__":
    source, output, shot = sys.argv[sys.argv.index("--") + 1:]
    run(Path(source).resolve(), Path(output).resolve(), shot)
