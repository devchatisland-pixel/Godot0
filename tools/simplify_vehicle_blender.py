"""Light catalog vehicle out of a very dense downloaded glb (a generated or scanned model of a million triangles).

    blender --background --factory-startup --python tools/simplify_vehicle_blender.py -- \
        <in.glb> <out.glb> <triangles> <length in metres> <degrees round the vertical axis> <texture size>

The parts are joined, their split vertices welded, the mesh reduced to <triangles>, turned, scaled and put on the
ground as vehicles/CATALOG.md asks (front -Z, up +Y, origin at the middle of the ground, metres). Only the colour
texture is kept (the emission, normal and roughness maps are dropped).
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

src, dst, tris, length, turn, size = sys.argv[sys.argv.index("--") + 1:][:6]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.join()
car = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.00002)
bpy.ops.object.mode_set(mode="OBJECT")
count = sum(len(p.vertices) - 2 for p in car.data.polygons)
mod = car.modifiers.new("light", "DECIMATE")
mod.ratio = int(tris) / count
mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=mod.name)

car.data.transform(Matrix.Rotation(math.radians(float(turn)), 4, "Z"))
pts = [v.co for v in car.data.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)])
hi = Vector([max(p[i] for p in pts) for i in range(3)])
s = float(length) / (hi.y - lo.y)
car.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))))
car.data.shade_auto_smooth(angle=math.radians(50)) if hasattr(car.data, "shade_auto_smooth") else bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))

old = car.data.materials[0]
out = next(n for n in old.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
link = out.inputs["Base Color"].links[0].from_node
while link.type != "TEX_IMAGE":
    link = next(i for i in link.inputs if i.links).links[0].from_node
image = link.image
print("[light] texture", image.name, tuple(image.size), "uv layers", [u.name for u in car.data.uv_layers])
image.scale(int(size), int(size))
mat = bpy.data.materials.new("Body")
mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Roughness"].default_value = 0.6
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = image
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
car.data.materials.clear()
car.data.materials.append(mat)
while len(car.data.uv_layers) > 1:
    car.data.uv_layers.remove(car.data.uv_layers[-1])
car.name = car.data.name = "Body"
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True, export_image_format="JPEG", export_image_quality=88)
print("[light] %d -> %d triangles, size (x, y length, z up)" % (count, len(car.data.polygons)), tuple((hi - lo) * s))
