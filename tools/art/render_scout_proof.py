"""Render the exported Godot Scout with a neutral studio setup in Blender."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def aim(obj, target):
    obj.rotation_euler = (target - obj.location).to_track_quat("-Z", "Y").to_euler()


def area(name, where, target, power, size, color):
    light = bpy.data.lights.new(name, "AREA")
    light.energy, light.shape, light.size, light.color = power, "DISK", size, color
    obj = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(obj)
    obj.location = where
    aim(obj, target)


def run(source, output, view):
    if view not in {"front", "rear"}:
        raise ValueError("view must be front or rear")
    if not source.is_file() or output.suffix.lower() != ".jpg":
        raise ValueError("provide an existing GLB and an output .jpg")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    visor = next((obj for obj in meshes if obj.name.startswith("Visor")), None)
    rear = next((obj for obj in meshes if obj.name.startswith("RaisedFin")), None)
    if len(meshes) not in {20, 23, 34, 40} or visor is None or rear is None:
        raise RuntimeError(f"expected the Scout and its pack, got {len(meshes)} meshes")
    points = [obj.matrix_world @ Vector(p) for obj in meshes for p in obj.bound_box]
    lo = Vector(tuple(min(p[i] for p in points) for i in range(3)))
    hi = Vector(tuple(max(p[i] for p in points) for i in range(3)))
    center = (hi + lo) * 0.5
    height = hi.z - lo.z
    origin = (visor.matrix_world.translation - rear.matrix_world.translation)
    forward = Vector((origin.x, origin.y, 0)).normalized()
    side = Vector((-forward.y, forward.x, 0))
    if view == "rear":
        forward = -forward
    face = center + forward * (height * 2.2) + side * (height * 1.45) + Vector((0, 0, height * 0.62))
    bpy.ops.object.camera_add(location=face)
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = height * 1.38
    aim(camera, center)
    scene = bpy.context.scene
    scene.camera = camera
    bpy.ops.mesh.primitive_plane_add(size=200, location=(center.x, center.y, lo.z - 0.018))
    floor = bpy.data.materials.new("Studio slate")
    floor.use_nodes = True
    bsdf = floor.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.071, 0.095, 0.125, 1)
    bsdf.inputs["Roughness"].default_value = 0.7
    bpy.context.object.data.materials.append(floor)
    area("Soft key", center + forward * 2.4 + side * 1.8 + Vector((0, 0, 2.9)), center, 590, 2.1, (0.78, 0.91, 1.0))
    area("Fill", center + forward * 1.3 - side * 2.4 + Vector((0, 0, 1.15)), center, 285, 2.8, (1.0, 0.87, 0.75))
    area("Rim", center - forward * 2.2 - side * 0.55 + Vector((0, 0, 2.05)), center, 510, 1.7, (0.60, 0.83, 1.0))
    scene.world = bpy.data.worlds.new("Proof ambient")
    scene.world.color = (0.15, 0.15, 0.15)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 64
    scene.cycles.use_denoising = False  # Also works on builds without OpenImageDenoise.
    scene.render.resolution_x = scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)
    if not output.is_file() or output.stat().st_size < 5000 or not math.isfinite(height):
        raise RuntimeError("render did not produce a usable image")
    print(f"Studio proof: {view}, {len(meshes)} source mesh nodes, {output.stat().st_size} bytes")


if __name__ == "__main__":
    source, output, view = sys.argv[sys.argv.index("--") + 1:]
    run(Path(source).resolve(), Path(output).resolve(), view)
