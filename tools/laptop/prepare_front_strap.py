"""Blender preprocessing for the two Meshy components, in local cm."""
import bpy, numpy as np
from pathlib import Path
out={}
for key,file in [('strap','link.fbx'),('front','linkkkkkkk.fbx')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.wm.fbx_import(filepath=str(Path.home()/'Downloads'/file))
 o,=[m for m in bpy.context.scene.objects if m.type=='MESH']
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Reduce','DECIMATE')
 mod.ratio=12000/len(o.data.polygons)
 bpy.ops.object.modifier_apply(modifier=mod.name)
 x,y,z=np.array([o.matrix_world@p.co for p in o.data.vertices]).T
 if key=='strap':
  # Bend the short lower webbing back to the anchor below the buckle.
  t=np.clip((-z-.73)/.20,0,1)
  upper=np.clip((y-.25)/.14,0,1)
  coords=(-x*16+2*t,3+20*z,13*y-5.2+9*t**1.5+1.1*upper)
 else:
  # Keep a smooth alternative only for vertical-only zipper mode.
  depth=-y*7.25+1.55
  weight=np.clip((.86-abs(x))/.15,0,1)*np.clip((.78-abs(z))/.18,0,1)*np.clip(depth-1,0,1)
  out['smooth']=np.stack((x*13.1,z*11.65,depth*(1-weight)+3.69*weight),axis=1).astype('float32')
  coords=(x*13.1,z*11.65,depth)
 out[key]=np.stack(coords,axis=1).astype('float32')
 out[key+'_faces']=np.array([p.vertices[:] for p in o.data.polygons],dtype='uint16')
np.savez_compressed(Path(__file__).with_name('front_strap.npz'),**out)
