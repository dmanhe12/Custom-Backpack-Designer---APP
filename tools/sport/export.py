"""Export the assembled sports backpack from Blender into the Flutter mesh format.
Usage: blender -b Laptop_Backpack.blend -P tools/sport/export.py
"""
import bpy
import bmesh
import json
import struct
from pathlib import Path

ranges, vertices, triangles = {}, [], []
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH' or obj.name.endswith('_Surface'):
        continue
    obj.hide_set(False)
    obj.hide_render = False
    # The source combines two side pockets. Only the right one is a bottle slot.
    if obj.name == 'Bottle_Pocket':
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        left = [v for v in bm.verts if (obj.matrix_world @ v.co).x < 0]
        bmesh.ops.delete(bm, geom=left, context='VERTS')
        bm.to_mesh(obj.data)
        bm.free()
    if len(obj.data.vertices) > 500:
        mod = obj.modifiers.new('Preview', 'DECIMATE')
        mod.ratio = max(0.14, min(1, 400 / len(obj.data.vertices)))
    deps = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(deps)
    mesh = evaluated.to_mesh()
    # Split long edges so depth sorting stays accurate near seams.
    if obj.name in {'Body', 'Front_Pocket', 'Water_Bottle', 'Bottle_Pocket', 'BackPanel'}:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        for _ in range(3):
            edges = [edge for edge in bm.edges if edge.calc_length() > .105]
            if not edges:
                break
            bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts)>3])
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
    mesh.calc_loop_triangles()
    transform = obj.matrix_world
    normals = transform.to_3x3().inverted().transposed()
    start = len(vertices)
    for v in mesh.vertices:
        xyz = transform @ v.co
        vertices.append((*[c * .5 for c in xyz], *(normals @ v.normal).normalized()))
    ranges[obj.name] = [start, len(vertices) - start]
    for tri in mesh.loop_triangles:
        triangles.append(tuple(start + i for i in tri.vertices))
    evaluated.to_mesh_clear()
assert len(vertices) < 65536
header = json.dumps(ranges).encode()
header += b' ' * (-len(header) % 4)
target = Path(__file__).resolve().parents[2] / 'assets/models/sport.mesh'
with target.open('wb') as out:
    out.write(struct.pack('<II', len(header), len(vertices)))
    out.write(header)
    for v in vertices:
        out.write(struct.pack('<6f', *v))
    for t in triangles:
        out.write(struct.pack('<3H', *t))
print(ranges, len(vertices),len(triangles))
