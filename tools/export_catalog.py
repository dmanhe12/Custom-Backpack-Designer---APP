"""Run with bpy and numpy: python tools/export_catalog.py <FBX directory>."""
from pathlib import Path
import sys, json, struct
import bpy
import numpy as np

root = Path(__file__).resolve().parents[1]
out = root / 'assets/models'
src = Path(sys.argv[1])
raw = (out/'sport.mesh').read_bytes()
size, n = struct.unpack_from('<II', raw)
ranges = json.loads(raw[8:8+size])
base = np.frombuffer(raw,'<f4',6*n,8+size).reshape(-1,6)
tri = np.frombuffer(raw,'<u2',offset=8+size+24*n).reshape(-1,3)

def simplify(file, limit):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if file.suffix == '.fbx':
        bpy.ops.import_scene.fbx(filepath=str(file))
    else:
        bpy.ops.import_scene.gltf(filepath=str(file))
    bpy.ops.object.select_all(action='DESELECT')
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH' or obj.name.startswith('BodyUnder'):
            continue
        if file.stem == 'Mint' and obj.name not in {
            'Body','Front_Pocket','Handle','Side_Panels','BackPanel','Bottom','Strap_Left','Strap_Right'}:
            continue
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj = bpy.context.object
    mod = obj.modifiers.new('Mobile','DECIMATE')
    mod.ratio = min(1,limit/len(obj.data.vertices))
    m = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    m.calc_loop_triangles()
    assert 0 < len(m.vertices) < 65535
    return (np.array([(*v.co,*v.normal) for v in m.vertices],dtype='<f4'),
            np.array([t.vertices[:] for t in m.loop_triangles],dtype='<u2'))

def export(name, v, f):
    xyz = v[:,:3]
    span = np.ptp(xyz,axis=0)
    xyz -= xyz.min(axis=0)+span/2
    if name == 'case':
        xyz *= 1.90/span[2]
        (out/'front_case.bin').write_bytes(struct.pack('<I',len(v))+v.tobytes()+f.tobytes())
        return
    xyz *= .91/span[2]
    xyz[:,1] *= .57/np.ptp(xyz[:,1])
    print(name,xyz.min(axis=0),xyz.max(axis=0))
    front,top = {'badminton':(.208,.17),'sunbeam':(.235,-.04),'urban':(.215,.24),
                 'wide':(.23,.02)}.get(name,(.227,.02))
    # Split boundary triangles at the seam instead of tinting entire faces.
    x,y,z = xyz.T
    distance = np.maximum.reduce([y+front,z-top,-.39-z])
    seam = (distance[f].min(axis=1)<0) & (distance[f].max(axis=1)>=0)
    extra, split, cuts = [], [], {}
    for face in f[seam].tolist():
        for inside in [False,True]:
            poly = []
            for a,b in zip(face,face[1:]+face[:1]):
                if (distance[a]<0)==inside:
                    poly.append(a)
                if (distance[a]<0)!=(distance[b]<0):
                    edge = tuple(sorted((a,b)))
                    if edge not in cuts:
                        cuts[edge] = len(v)+len(extra)
                        t = distance[a]/(distance[a]-distance[b])
                        extra.append(v[a]+t*(v[b]-v[a]))
                    poly.append(cuts[edge])
            for i in range(2,len(poly)):
                split.append([poly[0],poly[i-1],poly[i]])
    if extra:
        v = np.vstack([v,extra])
        f = np.vstack([f[~seam],split])
        distance = np.append(distance,np.zeros(len(extra)))
    x,y,z = v[f,:3].mean(axis=1).T
    labels = np.full(len(f),'Body',dtype='<U20')
    labels[distance[f].mean(axis=1)<0] = 'Front_Pocket'
    labels[(y > .14) & (x < 0)] = 'Strap_Left'
    labels[(y > .14) & (x >= 0)] = 'Strap_Right'
    labels[(z > .36) & (y > .05)] = 'Handle'
    parts, vertices, indices = {}, [], []
    def add(key,points,faces):
        offset = sum(map(len,vertices))
        parts[key] = [offset,len(points)]
        vertices.append(points)
        indices.append(faces+offset)
    for key in np.unique(labels):
        ids, inv = np.unique(f[labels==key],return_inverse=True)
        add(key,v[ids],inv.reshape(-1,3))
    for key,(start,length) in ranges.items():
        if key.startswith(('Zipper','Keychain')) or start < ranges['Bottle_Pocket'][0]:
            continue
        faces = tri[(tri[:,0]>=start)&(tri[:,0]<start+length)]
        add(key,base[start:start+length],faces-start)
    header = json.dumps(parts).encode()
    header += b' '*(-len(header)%4)
    count = sum(map(len,vertices))
    assert count < 65536
    (out/(name+'.mesh')).write_bytes(struct.pack('<II',len(header),count)+header+
        np.vstack(vertices).astype('<f4').tobytes()+np.vstack(indices).astype('<u2').tobytes())

for name,pattern in [('badminton','balo cau long_fixed.fbx'),('case','*Zippered_Travel_Case*fixed.fbx'),
                     ('sunbeam','*Sunbeam*fixed.fbx'),('urban','*Urban*fixed.fbx'),('wide','Rolltop-Wide.fbx'),
                     ('Rolltop','Rolltop.glb'),('Mint','Mint.glb')]:
    folder = src if pattern.endswith('fbx') else root/'tools/laptop'
    export(name,*simplify(next(folder.glob(pattern)),2400 if name=='case' else 15500))
