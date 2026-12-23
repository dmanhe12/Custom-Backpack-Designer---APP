import * as T from 'three';
import data from './front.zipmesh';

// Fit the same FrontZip strip and slider to each host panel in local space.
export function fitZip(parent,surface,x,y,length,depth,vertical=false){
  const count=new DataView(data.buffer,data.byteOffset).getUint32(0,true);
  const points=new Float32Array(data.buffer,data.byteOffset+4,3*count);
  const faces=new Uint16Array(data.buffer,data.byteOffset+4+12*count,(data.byteLength-4-12*count)/2);
  const geom=new T.BufferGeometry();
  const dest=new T.BufferAttribute(new Float32Array(points.length),3);
  geom.setAttribute('position',dest);
  geom.setIndex(new T.BufferAttribute(faces,1));
  const mat=new T.MeshStandardMaterial({metalness:.65,roughness:.32,side:T.DoubleSide});
  const zip=new T.Mesh(geom,mat);
  parent.add(zip);
  const ray=new T.Raycaster();
  const local=new T.Matrix4();
  function fit(){
    parent.updateWorldMatrix(true,true);
    local.copy(parent.matrixWorld).invert();
    const zs=[];
    for(let i=0;i<=32;i++){
      const u=(i/32-.5)*length;
      const origin=new T.Vector3(x+(vertical?0:u),y+(vertical?u:0),depth+length).applyMatrix4(parent.matrixWorld);
      ray.set(origin,new T.Vector3(0,0,-1).transformDirection(parent.matrixWorld));
      const hit=surface&&ray.intersectObject(surface,true)[0];
      const h=hit?hit.point.applyMatrix4(local).z:depth;
      zs.push(Math.max(depth-length*.12,Math.min(depth+length*.12,h)));
    }
    for(let i=0;i<count;i++){
      const u=points[3*i],v=points[3*i+1],t=T.MathUtils.clamp((u+.5)*32,0,31.999);
      const j=Math.floor(t),z=T.MathUtils.lerp(zs[j],zs[j+1],t-j);
      dest.setXYZ(i,x+(vertical?-v:u)*length,y+(vertical?u:v)*length,z+points[3*i+2]*length);
    }
    dest.needsUpdate=true;geom.computeVertexNormals();geom.computeBoundingSphere();
  }
  fit();
  return zip;
}
