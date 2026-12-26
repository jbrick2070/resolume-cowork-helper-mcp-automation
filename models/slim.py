"""blender -b --factory-startup -P slim.py -- in.glb out.glb triangles side: a generated model with fewer triangles and smaller pictures.

For models that arrive with half a million triangles or more. The shape is simplified evenly, the pictures are scaled to `side`."""
import sys
import bpy

source, target, most, side = sys.argv[sys.argv.index("--") + 1:]
most, side = int(most), int(side)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
count = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
for o in meshes:
    if count > most:
        m = o.modifiers.new("slim", "DECIMATE")
        m.ratio = most / count
for i in bpy.data.images:
    if i.size[0] > side or i.size[1] > side:
        k = side / max(i.size)
        i.scale(max(1, round(i.size[0] * k)), max(1, round(i.size[1] * k)))
bpy.ops.export_scene.gltf(filepath=target, export_format="GLB", export_apply=True, export_animations=False, export_image_format="JPEG", export_image_quality=88)
print("SLIM", target, count, "->", min(count, most))
