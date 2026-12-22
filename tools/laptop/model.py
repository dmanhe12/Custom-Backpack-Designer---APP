"""Generate the modular laptop pack. Dimensions in centimetres, Y up, front +Z."""
import bpy, math, os, sys
from math import cos,sin,pi
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
folder=os.path.dirname(os.path.abspath(__file__))
def xyz(p):return (p[0],-p[2],p[1])
mats={}
for key,col in dict(Shell='344963',Pocket='25364c',Strap='222935',Piping='202733',Thread='9c978c',Metal='c5b29b',Rubber='252933',Label='c69a69',Bottle='698c9a',Reflect='dae2e1',Cover='498098',Leather='81573c',Lining='171d26',Charm='df973c').items():
 m=bpy.data.materials.new(key);m.diffuse_color=tuple((int(col[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
 m.roughness=.82
 m.use_nodes=True
 shader=m.node_tree.nodes.get('Principled BSDF')
 shader.inputs['Base Color'].default_value=m.diffuse_color
 shader.inputs['Roughness'].default_value=.82
 if key=='Metal':shader.inputs['Metallic'].default_value=.8
 mats[key]=m
def obj(name,loc,parent=None,data=None):
 o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o)
 o.parent=parent;o.location=xyz(loc)
 if data is None:o.empty_display_size=.5
 return o
def group(name,x=0,y=0,z=0,parent=None):return obj(name,(x,y,z),parent)
def mesh(name,pts,faces,mat,parent,pos=(0,0,0)):
 data=bpy.data.meshes.new(name);data.from_pydata([xyz(p) for p in pts],[],faces);data.update()
 o=obj(name,pos,parent,data);data.materials.append(mats[mat])
 uv=data.uv_layers.new()
 for poly in data.polygons:
  poly.use_smooth=True
  axis=max(range(3),key=lambda i:abs(poly.normal[i]))
  for j in poly.loop_indices:
   a,b,c=data.vertices[data.loops[j].vertex_index].co
   uv.data[j].uv=(((b if axis==0 else a)/12),((b if axis==2 else c)/12))
 return o
def rim(w,h,r,n=8):
 r=min(w/2-.001,h/2-.001,r)
 return [(sx*(w/2-r)+r*cos(t),sy*(h/2-r)+r*sin(t)) for k,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for t in [(k+i/n)*pi/2 for i in range(n+1)]]
def link(f,a,b,n):
 for i in range(n):
  j=(i+1)%n;f.append((a+i,a+j,b+j,b+i))
def pad(parent,name,mat,x,y,z,w,h,d,r,edge=.35):
 pts=[];faces=[];e=min(edge,d*.49,r*.95)
 for sign in [-1,1]:
  for i in range(5):
   t=(i if sign<0 else 4-i)*pi/8
   inset=e*(1-sin(t));depth=sign*(d/2-e+e*cos(t))
   ring=rim(w-2*inset,h-2*inset,r-inset,6 if w>5 else 3)
   n=len(ring);a=len(pts)
   if a:link(faces,a-n,a,n)
   pts.extend((u,v,depth) for u,v in ring)
 faces.extend([tuple(reversed(range(n))),tuple(range(a,a+n))])
 return mesh(name,pts,faces,mat,parent,(x,y,z))
def tube(parent,name,mat,path,r=.09,closed=False,segments=8):
 pts=[];faces=[];path=list(map(Vector,path));q=len(path)
 axis=Vector((0,0,1))
 for i,p in enumerate(path):
  t=(path[(i+1)%q if closed else min(i+1,q-1)]-path[i-1 if closed else max(0,i-1)]).normalized()
  if abs(axis.dot(t))>.98:axis=Vector((1,0,0))
  b=t.cross(axis).normalized();axis=b.cross(t).normalized()
  for j in range(segments):
   u=2*pi*j/segments;pts.append(p+r*(axis*cos(u)+b*sin(u)))
  if i:link(faces,(i-1)*segments,i*segments,segments)
 if closed:link(faces,(q-1)*segments,0,segments)
 else:faces.extend([tuple(reversed(range(segments))),tuple(range(len(pts)-segments,len(pts)))])
 return mesh(name,pts,faces,mat,parent)
def seam(parent,w,h,r,z,y=0):
 # Discontinuous running stitch around the panel.
 path=[Vector((x,b+y,z)) for x,b in rim(w,h,r,10)]
 v=[];f=[]
 for i,p in enumerate(path):
  delta=path[(i+1)%len(path)]-p
  count=max(1,round(delta.length/.47))
  normal=Vector((-delta.y,delta.x,0)).normalized()*.034
  for j in range(count):
   start=p+delta*(j+.13)/count;end=p+delta*(j+.84)/count
   k=len(v);v.extend([start-normal,end-normal,end+normal,start+normal]);f.append((k,k+1,k+2,k+3))
 mesh('Seam',v,f,'Thread',parent)
def welt(p,w,h,r,z,mat='Piping',radius=.085):
 tube(p,'Welt',mat,[(x,y,z) for x,y in rim(w,h,r)],radius,True)
def arch(p,name,mat,points,w,thick):
 path=[]
 for i in range(len(points)-1):
  a,b,c,d=[Vector(points[max(0,min(len(points)-1,i+j))]) for j in (-1,0,1,2)]
  for j in range(8):
   t=j/8;path.append(.5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
 path.append(Vector(points[-1]))
 pts=[];f=[]
 for i,pt in enumerate(path):
  tangent=(path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
  cross=tangent.cross(Vector((0,0,1))).normalized()
  side=cross.cross(tangent)
  ring=rim(w,thick,thick*.45,3);n=len(ring)
  if i:link(f,(i-1)*n,i*n,n)
  pts.extend(pt+side*x+cross*y for x,y in ring)
 return mesh(name,pts,f,mat,p)
import numpy as np
with np.load(os.path.join(folder,'front_strap.npz')) as parts:
 strap=parts['strap']
 strap_faces=parts['strap_faces']
 front_pts=parts['front'].tolist()
 smooth_pts=parts['smooth'].tolist()
 front_faces=parts['front_faces'].tolist()
body=group('Pack')
pad(body,'Main','Shell',0,0,0,30,42,13,5.1,2.15)
pad(body,'BackPanel','Strap',0,0,-5.95,29.6,41.6,3,5,1.25)
welt(body,29.9,41.9,5,3.7,'Piping',.135)
welt(body,30,42,5,3.38,'Metal',.065)
welt(body,29.86,41.86,5,-4.4,'Piping',.13)
welt(body,27.6,39.6,4,6.28,'Shell',.105)
for s in [-1,1]:
 pad(body,'Slider','Metal',s*.62,21,3.5,1, .65,1.35,.26)
 tube(body,'Pull','Metal',[
  (s*.62,21.18,3.95),(s*.68,21.22,4.65),(s*.76,21.13,5.25),
  (s*.85,20.84,5.94),(s*.96,20.32,6.45),(s*1.05,19.7,6.71),
  (s*1.1,19.27,6.76)],.145,False,16)
 pad(body,'PullTip','Leather',s*1.1,18.65,6.76,.67,1.8,.37,.28)
 p=group('RightStrap' if s>0 else 'LeftStrap',s*8,0,-7,body)
 # Mirror around the pack centre and reverse winding on the left.
 faces=strap_faces if s>0 else strap_faces[:,::-1]
 shoulder=mesh('PaddedStrap',(strap*[s,1,1]).tolist(),faces.tolist(),'Strap',p)
 shoulder.data.materials.append(mats['Rubber'])
 for poly in shoulder.data.polygons:
  if -11.7 < poly.center.z < -9.35:
   poly.material_index=1
# Shallow padded webbing, gently leaning toward the rear panel.
arch(body,'CarryHandle','Strap',[
 (-6.2,20.35,-2.7),(-5.55,21.35,-2.82),(-4.2,22.08,-3.08),
 (-2,22.36,-3.38),(0,22.4,-3.5),(2,22.34,-3.38),
 (4.2,22.02,-3.08),(5.55,21.35,-2.82),(6.2,20.35,-2.7)
],2.15,.66)
pad(body,'NamePatch','Label',0,10.6,6.62,9.3,3.05,.39,.61)
tube(body,'NameBorder','Leather',[(x,y+10.6,6.827) for x,y in rim(8.78,2.55,.45)],.045,True)
front=group('Front',0,-7.25,6.35,body)
pouch=mesh('Pouch',front_pts,front_faces,'Pocket',front)
# Cut exact material boundaries into the Meshy zipper instead of coloring
# whole irregular triangles. Keep the existing pull and a single surface.
import bmesh
pouch.data.materials.append(mats['Lining'])
pouch.data.materials.append(mats['Metal'])
bm=bmesh.new()
bm.from_mesh(pouch.data)
for axis,value in [(2,5.15),(2,5.49),(2,5.70),(2,6.04),(0,-10.65),(0,10.65),(1,-2.55)]:
 normal=Vector((0,0,0))
 normal[axis]=1
 bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                       plane_co=normal*value,plane_no=normal,dist=1e-6)
for face in bm.faces:
 x,depth,h=face.calc_center_median()
 if depth < -2.55 and abs(x)<10.65 and 5.15<h<6.04:
  face.material_index=2 if 5.49<h<5.70 else 1
# Reduce bumps on the teeth, blending out towards the ends.
for v in bm.verts:
 x,depth,h=v.co
 if depth < -2.55 and abs(x)<10.65 and 5.15<h<6.04:
  blend=min(1,(10.65-abs(x))*2,(h-5.15)*3,(6.04-h)*3)
  v.co.y+=(-3.56-depth)*blend
bm.normal_update()
bm.to_mesh(pouch.data)
bm.free()
pouch.data.update()
mesh('VerticalPouch',smooth_pts,front_faces,'Pocket',front)
seam(body,25.64,37.64,3.38,6.524)
seam(body,8.29,2.09,.41,6.842,10.6)
def zipline(p,n,x,y,z,w):
 a=group(n,x,y,z,p)
 pad(a,'Tape','Lining',0,0,0,w,.57,.148,.22)
 pad(a,'Teeth','Metal',0,0,.092,w-.4,.103,.08,.05)
 v=[];f=[]
 for i in range(int((w-.52)/.219)):
  t=-w/2+.26+i*.219
  k=len(v);v.extend([(t,-.135,.14),(t+.115,-.135,.14),(t+.115,.135,.14),(t,.135,.14)]);f.append((k,k+1,k+2,k+3))
 mesh('Chain',v,f,'Metal',a)
 pad(a,'Slider','Metal',-w*.41,-.17,.24,.71,1.04,.34,.26)
 pad(a,'Tab','Leather',-w*.41,-1.22,.35,.54,1.61,.25,.2)
 return a
zipline(body,'Upper',0,5.93,6.56,21)
vert=zipline(front,'Vertical',7.9,-1,3.8,11)
vert.rotation_euler.y=-pi/2
pad(front,'Reflective','Reflect',0,-5.6,3.73,19,.82,.113,.32)
charm=group('Keychain',-8.3,4.8,4.42,front)
tube(charm,'Ring','Metal',[(x,y-.5,0) for x,y in rim(1.12,1.72,.55)],.116,True)
pad(charm,'KeyFob','Charm',0,-2.26,0,1.74,2.9,.52,.8)
pad(charm,'Stud','Metal',0,-1.34,.26,.45,.45,.16,.21)
# Local pocket axes: width, height, outward depth in cm.
with np.load(os.path.join(folder,'pockets.npz')) as parts:
 pocket_data={key:parts[key].tolist() for key in parts.files}
shared={}
def attach(parent,key,name):
 if key in shared:
  return obj(name,(0,0,0),parent,shared[key])
 o=mesh(name,pocket_data[key],pocket_data[key+'_faces'],'Pocket',parent)
 shared[key]=o.data
 return o
for s in [-1,1]:
 p=group('SideR' if s==1 else 'SideL',s*14.48,-10,0,body)
 p.rotation_euler.z=s*pi/2
 pocket=group('PouchR' if s==1 else 'PouchL',0,0,0,p)
 attach(pocket,'fabric','FabricSleeve'+('R' if s>0 else 'L'))
 attach(p,'zip','SideZip' if s>0 else 'SideZipL')
 if s>0:
  bottle=group('Flask',0,5.4,2.92,p)
  pts=[];faces=[]
  for j,(y,r) in enumerate([(0,2.33),(6.38,2.33),(6.73,2.29),(7.53,1.52),(8,1.5),(8,0.01)]):
   for k in range(36):pts.append((r*cos(k*pi/18),y,-r*sin(k*pi/18)))
   if j:link(faces,36*(j-1),36*j,36)
  mesh('FlaskBody',pts,faces,'Bottle',bottle)
  for y,r,mat,h in [(8.5,1.65,'Rubber',1.45),(7.86,1.69,'Metal',.17)]:
   bpy.ops.mesh.primitive_cylinder_add(vertices=36,radius=r,depth=h)
   o=bpy.context.object;o.parent=bottle;o.location=xyz((0,y,0));o.data.materials.append(mats[mat])
 else:
  usb=group('USB',0,0,0,p)
  pad(usb,'PortBody','Rubber',0,0,.55,4.4,3.1,1.85,.78)
  pad(usb,'Socket','Metal',0,0,1.53,2.91,1.26,.18,.23)
  pad(usb,'Port','Lining',0,0,1.63,2.37,.86,.1,.16)
chest=group('Chest',0,3,-16.65,body)
pad(chest,'Belt','Strap',0,0,0,16.8,2.2,1,.48)
pad(chest,'Clip','Rubber',0,0,-.53,4.52,3.3,1.44,.62)
pad(chest,'Catch','Metal',0,0,-1.28,1.9,1.12,.22,.33)
rear=zipline(body,'BackZip',0,-7,-7.49,19);rear.rotation_euler.z=pi
pad(body,'Rain','Cover',0,0,1,41.4,44,21,7.5,5.5)
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(folder,'laptop.glb'),export_format='GLB',export_yup=True,export_cameras=False,export_animations=False)
for name in ['VerticalPouch','Rain','USB','SideZip','SideZipL','Chest','Upper','Vertical','BackZip','Reflective']:
 ob=bpy.data.objects[name]
 for a in [ob]+list(ob.children_recursive):a.hide_set(True);a.hide_render=True
bpy.ops.export_scene.gltf(filepath=os.path.join(folder,'display.glb'),export_format='GLB',export_yup=True,use_visible=True,export_animations=False)
bpy.context.preferences.filepaths.save_version=0
if '--' in sys.argv:bpy.ops.wm.save_as_mainfile(filepath=sys.argv[-1],compress=True)
