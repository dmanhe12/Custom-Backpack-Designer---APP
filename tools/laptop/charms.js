import * as T from 'three';
import kitty from './charms/Kitty.bin';
import toy from './charms/Tamagotchi.bin';
import teddy from './charms/Teddy.bin';
import clip from './charms/Charm.bin';
import kittyMap from './charms/Kitty.jpg';
import toyMap from './charms/Tamagotchi.jpg';
import teddyMap from './charms/Teddy.jpg';
import clipMap from './charms/Charm.jpg';

const models = [[kitty,kittyMap],[toy,toyMap],[teddy,teddyMap],[clip,clipMap]];

// Each model is one unit tall, with the hanging point at the origin.
function unpack(bytes,map){
  const data=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  const count=data.getUint32(0,true),start=4+count*12;
  const corners=(data.byteLength-start)/6;
  const points=new Float32Array(corners*3),normals=new Float32Array(corners*3);
  const uv=new Float32Array(corners*2);
  for(let i=0;i<corners;i++){
    const v=data.getUint16(start+i*2,true);
    for(let j=0;j<3;j++){
      points[i*3+j]=data.getInt16(4+6*v+2*j,true)/30000;
      normals[i*3+j]=data.getInt8(4+9*count+3*v+j)/127;
    }
    for(let j=0;j<2;j++)uv[2*i+j]=data.getUint16(start+2*corners+4*i+2*j,true)/65535;
  }
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.BufferAttribute(points,3));
  g.setAttribute('normal',new T.BufferAttribute(normals,3));
  g.setAttribute('uv',new T.BufferAttribute(uv,2));
  map.colorSpace=T.SRGBColorSpace;
  const o=new T.Mesh(g,new T.MeshStandardMaterial({map,roughness:.62,side:T.DoubleSide}));
  o.castShadow=true;
  return o;
}

export async function prepareCharms(){
  const loader=new T.TextureLoader();
  const textures=await Promise.all(models.map(([,url])=>loader.loadAsync(url)));
  const cache=[];
  const group=new T.Group();
  return (design,parent,height)=>{
    if(group.parent!==parent)parent.add(group);
    group.visible=!!design.charm;
    if(group.visible){
      const id=models[design.charmId]?design.charmId:0;
      const model=cache[id]??=unpack(models[id][0],textures[id]);
      if(group.children[0]!==model){group.clear();group.add(model)}
      group.scale.setScalar(height);
    }
    return group;
  };
}
