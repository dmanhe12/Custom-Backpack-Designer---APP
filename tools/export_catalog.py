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

# Keep the named panels used by the WebGL viewer through Blender join/decimation.
panels = {
    'Body':'Body', 'Side_Panels':'Body', 'Bottom':'Bottom', 'BackPanel':'BackPanel',
    'Front_Pocket':'Front_Pocket', 'Strap_Left':'Strap_Left', 'Strap_Right':'Strap_Right',
    'Handle':'Handle', 'Original_Zippers':'Hardware',
    'Rolltop':'Body', 'BodyUnderL':'Body', 'BodyUnderR':'Body',
    'Shoulder_L':'Strap_Left','Shoulder_R':'Strap_Right',
    'Webbing_L':'Strap_Left','Webbing_R':'Strap_Right',
    'FrontPocket':'Front_Pocket', 'Closure':'Closure', 'Buckle':'Buckle', 'FrontZip':'Hardware',
}

def import_glb(file):
    if file.stem != 'Mint':
        bpy.ops.import_scene.gltf(filepath=str(file))
        return
    # Reuse the school viewer's fitted seams and original zipper cutouts.
    import subprocess, tempfile
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder)/'school.glb'
        subprocess.run(['node','--input-type=module','-e',
            "import {schoolModel} from './school.mjs'; import fs from 'node:fs';"
            "fs.writeFileSync(process.argv[1],await schoolModel())", str(target)],
            cwd=file.parent,check=True)
        bpy.ops.import_scene.gltf(filepath=str(target))

def simplify(file, limit):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if file.suffix == '.fbx':
        bpy.ops.import_scene.fbx(filepath=str(file))
    else:
        import_glb(file)
    bpy.ops.object.select_all(action='DESELECT')
    materials = {}
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH':
            continue
        if file.suffix=='.glb':
            if obj.name not in panels:
                continue
            key=panels[obj.name]
            if key not in materials:
                materials[key]=bpy.data.materials.new('panel_'+key)
            obj.data.materials.clear()
            obj.data.materials.append(materials[key])
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    if len(bpy.context.selected_objects)>1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj = bpy.context.object
    mod = obj.modifiers.new('Mobile','DECIMATE')
    mod.ratio = min(1,limit/len(obj.data.vertices))
    m = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    m.calc_loop_triangles()
    assert 0 < len(m.vertices) < 65535
    keys = [mat.name.removeprefix('panel_') for mat in m.materials] if materials else []
    labels = np.array([keys[t.material_index] for t in m.loop_triangles]) if keys else None
    return (np.array([(*v.co,*v.normal) for v in m.vertices],dtype='<f4'),
            np.array([t.vertices[:] for t in m.loop_triangles],dtype='<u2'),labels)

def split_panel(v, f, labels, key, distance):
    # Negative values belong to this panel. Share the cut points on both
    # sides of every edge, including normals and previously assigned labels.
    seam = (distance[f].min(axis=1)<0) & (distance[f].max(axis=1)>=0)
    extra, split, cuts, new_labels = [], [], {}, []
    for face, old in zip(f[seam].tolist(),labels[seam]):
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
                new_labels.append(key if inside else old)
    labels[distance[f].max(axis=1)<0] = key
    if not extra:
        return v,f,labels
    return np.vstack([v,extra]),np.vstack([f[~seam],split]),np.concatenate([labels[~seam],new_labels])


def sculpted_panels(name,v,f):
    labels = np.full(len(f),'Body',dtype='<U20')
    def panel(key,field):
        nonlocal v,f,labels
        x,y,z = v[:,:3].T
        v,f,labels = split_panel(v,f,labels,key,np.maximum.reduce(field(x,-y,z)))

    front,top = {'badminton':(.208,.17),'sunbeam':(.235,-.04),
                 'urban':(.215,.24),'wide':(.23,.02)}[name]
    panel('Front_Pocket',lambda x,d,z:(front-d,z-top,-.39-z))
    # At shoulder height the straps curve forward past the rear panel.
    def rear(d,z):
        if name=='wide':
            return d+.14-.21*np.clip((z-.18)/.063,0,1)
        return d+.14-.118*np.clip((z-.20)/.135,0,1)
    panel('Strap_Left',lambda x,d,z:(rear(d,z),x))
    panel('Strap_Right',lambda x,d,z:(rear(d,z),-x))
    if name!='wide':
        threshold={'badminton':.337,'sunbeam':.354,'urban':.365}[name]
        panel('Handle',lambda x,d,z:(threshold-z,abs(x)-.086))

    # Positions are in normalized bag coordinates. Restrict cuts to the
    # front-facing layer so they never bleed through onto the back panel.
    if name=='sunbeam':
        panel('Closure',lambda x,d,z:(abs(x)-.040,-.177-z,.065-d))
        panel('Buckle',lambda x,d,z:(abs(x)-.047,.033-z,z-.169,.248-d))
        panel('Hardware',lambda x,d,z:(abs(x+.192-(z+.104)*.116)-.009,
                                      -.174-z,z+.097,.246-d))
    elif name=='wide':
        panel('Handle',lambda x,d,z:(.152-z,np.where(z>.246,.080,.198)-d,abs(x)-.16))
        panel('Closure',lambda x,d,z:(abs(abs(x)-.133)-.021,z+.367,.215-d))
        panel('Hardware',lambda x,d,z:(abs(abs(x)-.212)-.009,z+.039,-.106-z,.210-d))
        panel('Buckle',lambda x,d,z:(abs(x)-.022,.162-z,z-.245,.159-d))
    elif name=='urban':
        panel('Closure',lambda x,d,z:(abs(x+.112)-.032,.105-z,z-.146,.255-d))
        panel('Hardware',lambda x,d,z:(abs(x+.163)-.009,-.272-z,z+.145,.269-d))
    elif name=='badminton':
        panel('Hardware',lambda x,d,z:(abs(x+.155-(z+.025)*.047)-.009,
                                      -.077-z,z-.002,.266-d))
        panel('Hardware',lambda x,d,z:(abs(x-.214+(z+.117)*.16)-.008,
                                      -.184-z,z+.11,.231-d))
    return v,f,labels

def export(name, v, f, labels):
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
    if labels is None:
        v,f,labels = sculpted_panels(name,v,f)
    print(name, np.unique(labels,return_counts=True))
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
    if len(sys.argv)>2 and name not in sys.argv[2:]:
        continue
    folder = src if pattern.endswith('fbx') else root/'tools/laptop'
    export(name,*simplify(next(folder.glob(pattern)),2400 if name=='case' else 15500))
