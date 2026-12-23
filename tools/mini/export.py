"""Export the Mini from the original Meshy FBX using Blender's Python."""
import json
import struct
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np

folder = Path(__file__).resolve().parents[2] / 'assets/models'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(Path(sys.argv[-1]).resolve()))
obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.context.view_layer.objects.active = obj
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# Simplify the intact outer skin once. Cutting closed solids separately
# would leave overlapping caps, mismatched normals and different silhouettes.
mod = obj.modifiers.new('Mobile', 'DECIMATE')
mod.ratio = min(1, 14500 / len(obj.data.vertices))
evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
bm = bmesh.new()
bm.from_mesh(evaluated.to_mesh())
evaluated.to_mesh_clear()
# Bisect long edges together with both incident triangles. Avoid T-junctions.
for _ in range(8):
    edges = [e for e in bm.edges if e.calc_length() > .115]
    if not edges:
        break
    for edge in edges:
        faces = list(edge.link_faces)
        opposite = [next(v for v in f.verts if v not in edge.verts) for f in faces]
        _, mid = bmesh.utils.edge_split(edge, edge.verts[0], .5)
        for f, v in zip(faces, opposite):
            bmesh.utils.face_split(f, mid, v)

names = ['Body']
for face in bm.faces:
    face.material_index = 0


def panel(name, field):
    """Split the surface along a zero contour, sharing all boundary vertices."""
    names.append(name)
    free = [f for f in bm.faces if f.material_index == 0]
    coords = np.array([v.co[:] for v in bm.verts])
    values = dict(zip(bm.verts, field(*coords.T)))
    cuts = {}
    for face in free:
        pos = [values[v] > 0 for v in face.verts]
        if all(pos):
            face.material_index = len(names)-1
        elif any(pos):
            cuts[face] = [e for e in face.edges if
                          (values[e.verts[0]] > 0) != (values[e.verts[1]] > 0)]
    points = {}
    for edges in cuts.values():
        for e in edges:
            if e not in points:
                a, b = e.verts
                t = values[a] / (values[a] - values[b])
                _, v = bmesh.utils.edge_split(e, a, max(.001, min(.999, t)))
                points[e] = v
                values[v] = 0
    for f, (e1, e2) in cuts.items():
        other, _ = bmesh.utils.face_split(f, points[e1], points[e2])
        for piece in (f, other):
            if any(values[v] > 0 for v in piece.verts):
                piece.material_index = len(names)-1
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])



# Contours are in source coordinates, before the mobile scale.
panel('Handle', lambda x,y,z: np.minimum(z-.59, np.maximum(y-.182,z-.735)))
for sign, side in [(-1,'Left'), (1,'Right')]:
    panel('Strap_'+side, lambda x,y,z: np.minimum(sign*x-.11, y+.195*x*x-np.interp(
        z, [-1,-.89,-.82,-.65,-.2,.12,.36,.56,.64,.74],
        [.193,.228,.295,.309,.303,.268,.238,.211,.195,.19])))
    panel('Zipper_'+side, lambda x,y,z: np.minimum.reduce([
        .09-abs(y+.154), .03-z, z+.44,
        sign*x+.14*(y+.15)**2-np.interp(z,[-.45,-.36,-.2,-.1,.02],
                                        [.723,.715,.691,.667,.641])]))
panel('Zipper_Front', lambda x,y,z: np.minimum.reduce([
    .17-abs(x+.53), .138-abs(z-.025), -.578+.16*x*x+.04*z-y]))
panel('Bottom', lambda x,y,z: -.897-z)
panel('BackPanel', lambda x,y,z: y-.117+.17*x*x+.089*np.maximum(z,0))
panel('Front_Pocket', lambda x,y,z: np.minimum.reduce([
    -.489+.177*x*x+.032*z-y, .282-.51*x*x-1.25*x**4-z,
    z+.879-.06*(x/.68)**8]))

assert all(e.is_manifold for e in bm.edges)
bm.normal_update()
ranges, vertices, triangles = {}, [], []
for idx, name in enumerate(names):
    start = len(vertices)
    ids = {}
    for face in bm.faces:
        if face.material_index != idx:
            continue
        for v in face.verts:
            if v not in ids:
                ids[v] = len(vertices)
                vertices.append((*(v.co*.47), *v.normal))
        triangles.append(tuple(ids[v] for v in face.verts))
    assert ids, name
    ranges[name] = [start, len(ids)]
bm.free()

# Fit the existing optional accessories to the broader shell and deeper back.
data = (folder / 'sport.mesh').read_bytes()
length, count = struct.unpack_from('<II', data)
base = length + 8
source = json.loads(data[8:base])
faces = list(struct.iter_unpack('<3H', data[base + count * 24:]))
for name, (first, size) in source.items():
    if name in ranges or name == 'Zipper_Basic':
        continue
    start = len(vertices)
    ranges[name] = [start, size]
    for i in range(first, first + size):
        x, y, z, nx, ny, nz = struct.unpack_from('<6f', data, base + i * 24)
        if name.startswith('Pouch_') or name in ('Bottle_Pocket', 'Mesh_Pocket', 'Water_Bottle', 'USB_Port'):
            x += .079 if x > 0 else -.079
            y += .052
        elif name == 'Hidden_Zipper':
            y += .108
        elif name == 'Chest_Strap':
            y += .014
        elif name == 'Rain_Cover':
            x *= 1.39
            y = y * 1.34 + .112
        elif name == 'Reflective_Strip':
            y += .007
        elif name == 'Keychain':
            x -= .036
            y -= .052
        elif name.startswith('Zipper_'):
            x *= 1.22
            y += .013 if y < -.25 else .085
            z *= .94
        vertices.append((x, y, z, nx, ny, nz))
    triangles.extend(tuple(start + j - first for j in f) for f in faces if first <= f[0] < first + size)

assert len(vertices) < 65536
header = json.dumps(ranges).encode()
header += b' ' * (-len(header) % 4)
with (folder / 'mini.mesh').open('wb') as out:
    out.write(struct.pack('<II', len(header), len(vertices)))
    out.write(header)
    for v in vertices:
        out.write(struct.pack('<6f', *v))
    for f in triangles:
        out.write(struct.pack('<3H', *f))
print(ranges, len(vertices), len(triangles))

