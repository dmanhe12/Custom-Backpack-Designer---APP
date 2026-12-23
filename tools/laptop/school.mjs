import fs from 'node:fs';
import * as T from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js';

// Binary export in Node (both source GLBs contain geometry only).
globalThis.FileReader ??= class {
  async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend();}
};
async function load(path){
  const bytes=fs.readFileSync(path);
  return (await new GLTFLoader().parseAsync(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.length),'')).scene;
}
function requirePart(scene,name){
  const node=scene.getObjectByName(name);
  if(!node)throw Error('Missing part: '+name);
  return node;
}

// Weld the original panels before cutting new colour boundaries. Smooth
// only the selection field, never the silhouette or the zipper details.
function panels(scene){
  const keys=new Map(),points=[],faces=[];
  const names=['Body','Side_Panels','Bottom','BackPanel','Front_Pocket','Handle','Strap_Left','Strap_Right'];
  for(const name of names){
    const node=requirePart(scene,name),g=node.geometry;
    const ids=[],strap=name.startsWith('Strap')||name==='Handle';
    for(let i=0;i<g.attributes.position.count;i++){
      const p=new T.Vector3().fromBufferAttribute(g.attributes.position,i);
      const k=p.toArray().join(',');
      if(!keys.has(k)){
        keys.set(k,points.length);
        points.push({p,n:new T.Vector3(),neighbors:new Set(),lo:1,hi:0});
      }
      const id=keys.get(k),v=points[id];
      ids.push(id);
      v.lo=Math.min(v.lo,+strap);v.hi=Math.max(v.hi,+strap);
    }
    for(let i=0;i<g.index.count;i+=3){
      const tri=[0,1,2].map(j=>points[ids[g.index.getX(i+j)]]);
      const [a,b,c]=tri;
      const normal=new T.Triangle(a.p,b.p,c.p).getNormal(new T.Vector3());
      for(const v of tri){
        v.n.add(normal);
        for(const u of tri)if(u!==v)v.neighbors.add(u);
      }
      faces.push([name,tri]);
    }
  }
  for(const v of points){
    v.n.normalize();v.strap=(v.lo+v.hi)/2-.5;
    const {x,y,z}=v.p;
    // Follow the curved join behind the raised front pocket.
    v.pocket=Math.min(z-.69+.31*x*x,-.068-y,y+.82);
  }
  for(let pass=0;pass<5;pass++){
    for(const v of points){
      let sum=0;
      for(const u of v.neighbors)sum+=u.strap;
      v.next=.35*v.strap+.65*sum/Math.max(1,v.neighbors.size);
    }
    for(const v of points)v.strap=v.next;
  }
  // The original bottom cut also includes the dangling strap ends.
  for(const v of points){
    const {y,z}=v.p;
    // The full carry handle extends beyond the original center panel.
    v.strap=Math.max(v.strap,Math.min(.5,(y-.8)*25,(.29-z)*15),Math.min(.5,(-.275-z)*30));
  }
  const buffers=Object.fromEntries(names.map(k=>[k,{ids:new Map(),pos:[],norm:[],indices:[]}]));
  function emit(name,poly){
    const b=buffers[name];
    const idx=poly.map(({p,n})=>{
      const k=p.toArray().join(',');
      if(!b.ids.has(k)){
        b.ids.set(k,b.ids.size);b.pos.push(...p);b.norm.push(...n);
      }
      return b.ids.get(k);
    });
    for(let j=2;j<idx.length;j++)b.indices.push(idx[0],idx[j-1],idx[j]);
  }
  for(const [name,tri] of faces){
    const field=tri.some(v=>v.p.z>.56)?'pocket':'strap';
    const plus=[],minus=[];
    for(let j=0;j<3;j++){
      const a=tri[j],b=tri[(j+1)%3];
      (a[field]>0?plus:minus).push(a);
      if((a[field]>0)!==(b[field]>0)){
        const t=a[field]/(a[field]-b[field]);
        const v={p:a.p.clone().lerp(b.p,t),n:a.n.clone().lerp(b.n,t).normalize()};
        plus.push(v);minus.push(v);
      }
    }
    if(plus.length){
      const {x,y,z}=tri[0].p;
      emit(field==='pocket'?'Front_Pocket':y>.8&&z>-.05?'Handle':x<0?'Strap_Left':'Strap_Right',plus);
    }
    if(minus.length)emit(['Bottom','BackPanel','Side_Panels'].includes(name)?name:'Body',minus);
  }
  for(const [name,b] of Object.entries(buffers)){
    if(!b.indices.length)throw Error('Empty panel: '+name);
    const g=new T.BufferGeometry();
    g.setAttribute('position',new T.Float32BufferAttribute(b.pos,3));
    g.setAttribute('normal',new T.Float32BufferAttribute(b.norm,3));
    g.setIndex(b.indices);
    requirePart(scene,name).geometry=g;
  }
}
export async function schoolModel(){
  const scene=await load('Mint.glb'),laptop=await load('laptop.glb');
  panels(scene);
  for(const name of ['Bottle_Pocket','Zipper_Pocket','Mesh_Pocket','Water_Bottle','USB_Port'])requirePart(scene,name).removeFromParent();
  for(const name of ['SideR','SideL'])scene.add(requirePart(laptop,name));
  for(const name of ['SideZip','SideZipL','PouchL','PouchR','USB','Flask','Chest_Strap','Hidden_Zipper','Keychain','Reflective_Strip','Rain_Cover','Text_Surface','Sticker_Surface','Zipper_Basic','Zipper_Double','Zipper_Multiple','Zipper_Vertical'])requirePart(scene,name);
  return new Uint8Array(await new GLTFExporter().parseAsync(scene,{binary:true,onlyVisible:false}));
}
