import bpy, numpy as np, os
from pathlib import Path
out={}
for name,file in [('fabric','Fabric_Pocket'),('zip','Zippered_Travel_Case')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.wm.fbx_import(filepath=str(Path.home()/'Downloads'/f'Meshy_AI_Navy_{file}_20261222_generate.fbx'))
 o,=[m for m in bpy.context.scene.objects if m.type=='MESH']
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Reduce','DECIMATE')
 mod.ratio=9000/len(o.data.polygons)
 bpy.ops.object.modifier_apply(modifier=mod.name)
 v=np.array([o.matrix_world@p.co for p in o.data.vertices])
 v=(v-v.min(0))/(v.max(0)-v.min(0))
 x,y,z=v.T
 out[name]=np.stack([(x-.5)*10.8,(z-.5)*15.6,5.42-y*5.65],axis=1).astype('float32')
 out[name+'_faces']=np.array([p.vertices[:] for p in o.data.polygons],dtype='uint16')
np.savez_compressed(os.path.join(os.path.dirname(__file__),'pockets.npz'),**out)
