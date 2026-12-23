import sticker0 from '../../assets/laptop/sticker0.png';
import sticker1 from '../../assets/laptop/sticker1.png';
import sticker2 from '../../assets/laptop/sticker2.png';
import sticker3 from '../../assets/laptop/sticker3.png';
import sticker4 from '../../assets/laptop/sticker4.png';
import {prepareCharms} from './charms.js';
import {fitZip} from './frontZip.js';
import leatherUrl from './textures/puGrain.png';
import canvasTile from './canvas.png';
import * as T from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';
import {rolltopViewer} from './rolltop.js';
import binary from './laptop.glb';

function signal(state){
 document.body.dataset.status=state;
 if(window.LaptopBridge) window.LaptopBridge.postMessage(state);
 if(parent!==window) parent.postMessage('laptop:'+state,location.origin);
}
function fail(e){console.error(e);signal('failed')}
function canvas(w,h){const c=document.createElement('canvas');c.width=w;c.height=h;return c}
function texture(c){
 const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=4;return t;
}
// Read only luminance from the supplied sample. The tint stays in Flutter.
async function leatherDetail(){
 const image=await new T.ImageLoader().loadAsync(leatherUrl);
 const size=512,edge=48,w=size+edge;
 const ctx=canvas(w,w).getContext('2d');
 ctx.drawImage(image,0,(image.height-image.width)/2,image.width,image.width,0,0,w,w);
 const pixels=ctx.getImageData(0,0,w,w).data;
 const height=new Float32Array(w*w);
 let mean=0;
 for(let i=0;i<height.length;i++){
  mean+=height[i]=(pixels[i*4]+2*pixels[i*4+1]+pixels[i*4+2])*.25;
 }
 mean/=height.length;
 // Crossfade the borders before computing periodic height derivatives.
 for(const stride of [1,w]){
  for(let i=0;i<w;i++)for(let j=0;j<edge;j++){
   const k=i*(stride===1?w:1)+j*stride,t=j/(edge-1);
   height[k]=height[k]*t+height[k+size*stride]*(1-t);
  }
 }
 const h=(x,y)=>height[((y+size)%size)*w+(x+size)%size];
 const normal=new Uint8ClampedArray(size*size*4),rough=new Uint8ClampedArray(normal.length);
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  // Texture rows run downward, OpenGL tangent Y runs upward.
  const dx=(h(x-1,y)-h(x+1,y))*.026,dy=(h(x,y+1)-h(x,y-1))*.026;
  const k=4*(y*size+x),scale=127.5/Math.sqrt(1+dx*dx+dy*dy);
  normal[k]=127.5+dx*scale;normal[k+1]=127.5+dy*scale;normal[k+2]=127.5+scale;
  rough[k]=rough[k+1]=rough[k+2]=Math.min(240,Math.max(115,182-(h(x,y)-mean)*3));
  normal[k+3]=rough[k+3]=255;
 }
 function tile(data){
  const t=new T.DataTexture(new Uint8Array(data.buffer),size,size);
  t.flipY=true;t.wrapS=t.wrapT=T.RepeatWrapping;
  t.repeat.set(.72,.72);t.anisotropy=4;
  t.generateMipmaps=true;t.minFilter=T.LinearMipmapLinearFilter;t.magFilter=T.LinearFilter;
  t.needsUpdate=true;
  return t;
 }
 return {normalMap:tile(normal),roughnessMap:tile(rough)};
}
// Fine coated weave: periodic thread relief only, no folds or baked lighting.
function waterproofDetail(){
 const size=256,normal=new Uint8Array(size*size*4),rough=new Uint8Array(normal.length);
 let seed=42;
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  const i=4*(y*size+x),u=x*Math.PI/4,v=y*Math.PI/4;
  seed=(Math.imul(seed,1664525)+1013904223)>>>0;
  const grain=seed/4294967296-.5;
  const dx=.13*Math.sin(u)*Math.cos(v)+grain*.08;
  const dy=.10*Math.cos(u)*Math.sin(v)-grain*.08;
  const scale=127.5/Math.hypot(dx,dy,1);
  normal[i]=Math.round(127.5+dx*scale);
  normal[i+1]=Math.round(127.5+dy*scale);
  normal[i+2]=Math.round(127.5+scale);
  rough[i]=rough[i+1]=rough[i+2]=Math.round(160+grain*18+5*Math.cos(2*v));
  normal[i+3]=rough[i+3]=255;
 }
 function tile(bytes){
  const t=new T.DataTexture(bytes,size,size);
  t.wrapS=t.wrapT=T.RepeatWrapping;t.repeat.setScalar(3);
  t.generateMipmaps=true;t.minFilter=T.LinearMipmapLinearFilter;
  t.magFilter=T.LinearFilter;t.anisotropy=4;t.needsUpdate=true;
  return t;
 }
 return {normalMap:tile(normal),roughnessMap:tile(rough)};
}
async function start(){
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true,powerPreference:'high-performance'});
 renderer.setPixelRatio(Math.min(devicePixelRatio,2));
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;
 document.body.appendChild(renderer.domElement);
 renderer.domElement.addEventListener('webglcontextlost',()=>signal('failed'));
 const scene=new T.Scene(),cam=new T.OrthographicCamera(-30,30,30,-30,.1,300);
 cam.position.z=110;
 const pm=new T.PMREMGenerator(renderer),room=new RoomEnvironment();
 scene.environment=pm.fromScene(room,.04).texture;scene.environmentIntensity=.53;room.dispose();pm.dispose();
 const key=new T.DirectionalLight(0xfff3df,2.08);
 key.position.set(-46,62,55);key.castShadow=true;key.shadow.mapSize.set(1024,1024);
 Object.assign(key.shadow.camera,{left:-38,right:38,top:38,bottom:-38,near:1,far:158});
 key.shadow.normalBias=.085;key.shadow.bias=-.00022;
 const edge=new T.DirectionalLight(0xd8eaff,1.75);edge.position.set(20,28,-35);
 scene.add(key,edge,new T.HemisphereLight(0xf8fbff,0xcad1e2,.49));
 const pivot=new T.Group();scene.add(pivot);
 const {scene:root}=await new GLTFLoader().parseAsync(binary.buffer,'');
 pivot.add(root);root.position.y=-1.25;
 const nodes={},mats={},leather=await leatherDetail();
 const waterproof=waterproofDetail();
 root.traverse(o=>{
  nodes[o.name]=o;if(!o.isMesh)return;
  o.castShadow=o.receiveShadow=true;
  const m=o.material;mats[m.name]=m;
  if(m.name==='Metal'){m.metalness=.81;m.roughness=.29}
  if(['Rubber','Bottle'].includes(m.name))m.roughness=.52;
 });
 const school=!!nodes.Laptop_Backpack;
 let bodyFabric,zipFabric,cotton,strapRoughness;
  // Match the Flutter weave: 18 crossings per tile, roughly 46 per 12 cm.
  cotton=await new T.TextureLoader().loadAsync(canvasTile);
  cotton.wrapS=cotton.wrapT=T.RepeatWrapping;
  cotton.repeat.setScalar(2.55);cotton.rotation=Math.asin(.28);cotton.anisotropy=4;
 if(!school && !ROLLTOP){
  // The GLB shares Pocket with bottle sleeves and Shell with the trim.
  bodyFabric=mats.Shell.clone();zipFabric=mats.Pocket.clone();
  strapRoughness=mats.Strap.roughness;
  for(const part of [nodes.Main,nodes.Pouch,nodes.VerticalPouch,nodes.SideZip,nodes.SideZipL]){
   part.traverse(o=>{
    if(o.material===mats.Shell)o.material=bodyFabric;
    if(o.material===mats.Pocket)o.material=zipFabric;
   });
  }
  for(const [name,col] of Object.entries({Rubber:0x202833,Label:0xc69464,Bottle:0x507d92,Reflect:0xdde7ec,Cover:0x427299,Leather:0x875539,Lining:0x161b23}))mats[name].color.setHex(col);
  Object.assign(mats.Cover,{transparent:true,opacity:.64,depthWrite:false,roughness:.28});
  nodes.Rain.castShadow=false;nodes.Rain.renderOrder=3;
 }
 const sh=canvas(256,128),ctx=sh.getContext('2d');ctx.scale(2,1);
 const gradient=ctx.createRadialGradient(64,64,0,64,64,63);
 gradient.addColorStop(0,'rgba(13,22,36,.32)');gradient.addColorStop(1,'rgba(13,22,36,0)');
 ctx.fillStyle=gradient;ctx.fillRect(0,0,128,128);
 const shadow=new T.Mesh(new T.PlaneGeometry(46,6),new T.MeshBasicMaterial({map:texture(sh),transparent:true,depthWrite:false}));
 shadow.position.set(0,-23,-42);scene.add(shadow);
 const decals=new Map();
 await Promise.all([sticker0,sticker1,sticker2,sticker3,sticker4].map(async(url,i)=>{
   const image=new Image();image.src=url;await image.decode();decals.set('sticker'+i,image);
 }));
 function patch(parent,w,h,y,z){
  const c=canvas(512,Math.round(512*h/w)),map=texture(c);
  const o=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map,transparent:true,depthWrite:false}));
  parent.add(o);o.position.set(0,y,z);o.renderOrder=2;
  return (value,color)=>{
   o.visible=!!value;
   const a=c.getContext('2d');a.clearRect(0,0,c.width,c.height);a.fillStyle=color;
   a.font='bold '+Math.floor(c.height*.8)+'px Arial, sans-serif';a.textAlign='center';a.textBaseline='middle';
   if(w===h&&decals.has(value))a.drawImage(decals.get(value),0,0,c.width,c.height);
   else a.fillText(value,c.width/2,c.height*.53,c.width*.94);
   map.needsUpdate=true;
  };
 }
 const charm=await prepareCharms();
 nodes.Keychain?.removeFromParent();
 let update;
 if(ROLLTOP){
   update=rolltopViewer(root,nodes,patch,panelUV,charm,{cotton,leather,waterproof});
 }else if(school){
   update=schoolViewer(root,nodes,patch,charm,{cotton,leather,waterproof});
 }else{
 const label=patch(nodes.Pack,8.2,2.44,10.6,6.87);
 const emblem=patch(nodes.Front,5.9,5.9,-.4,3.77);
 const slotY=(p,s)=>p==='Trên'?9-6*s:p==='Giữa'?-2:-18+8*s;
 const basicZip=fitZip(nodes.Front,nodes.VerticalPouch,0,5.6,21,3.55);
 const tallZip=fitZip(nodes.Front,nodes.VerticalPouch,7.9,-1,10,3.55,true);
 const upperZip=fitZip(nodes.Pack,nodes.Main,0,5.93,20,6.56);
 nodes.Upper.visible=nodes.Vertical.visible=nodes.Pouch.visible=false;
 nodes.VerticalPouch.visible=true;
 const sideFabrics=[nodes.SideR,nodes.SideL].map(group=>{
   const parts=[];
   group.traverse(o=>{
     if(o.isMesh&&(o.material===mats.Pocket||o.material===zipFabric)){
       const source=o.material;o.material=source.clone();parts.push([o.material,source]);
     }
   });
   return parts;
 });
 update=configure;
 function configure(d){
  const a=d.frontPocketScale,b=Math.max(d.rightScale,d.leftScale);
  for(const [m,color] of Object.entries({Shell:d.body,Pocket:d.accent,Strap:d.straps,Metal:d.metal}))mats[m].color.set(color);
  mats.Thread.color.copy(mats.Pocket.color).lerp(new T.Color(0xf4ecda),.39);
  mats.Piping.color.copy(mats.Strap.color).multiplyScalar(.64);
  const kind=d.material==='Da PU'?2:d.material==='Chống nước'?1:0;
  bodyFabric.color.copy(mats.Shell.color);
  zipFabric.color.copy(mats.Pocket.color);
  // Canvas uses the sport weave. Clear its color and bump maps on every
  // switch back to the designer finishes, which use normal/roughness maps.
  const weave=kind===0?cotton:null;
  for(const m of [bodyFabric,zipFabric,mats.Shell,mats.Pocket,mats.Strap]){
   if(m.map!==weave){
    m.map=m.bumpMap=weave;
    m.bumpScale=.05;
    m.needsUpdate=true;
   }
   if(m===bodyFabric||m===zipFabric){
    Object.assign(m,kind===0?{normalMap:null,roughnessMap:null}:kind===2?leather:waterproof);
    m.roughness=[.98,.65,.68][kind];
    m.normalScale.setScalar([1,.82,1.05][kind]);
   }else m.roughness=kind===0 ? .98 : strapRoughness;
  }
  nodes.Front.scale.set(1+(a-1)*.65,a,1);nodes.Front.position.y=-7.25+2.8*(a-1)+(d.frontShift??0)*1.15;nodes.Upper.position.y=5.93+Math.max(0,a-1)*5;
  nodes.LeftStrap.scale.x=nodes.RightStrap.scale.x=d.strapWidthScale;
  basicZip.visible=d.zipperLayout!=='Dọc nhanh';
  upperZip.position.y=nodes.Upper.position.y-5.93;
  upperZip.visible=['Hai tầng','Đa ngăn'].includes(d.zipperLayout);
  tallZip.visible=['Dọc nhanh','Đa ngăn'].includes(d.zipperLayout);
  for(const z of [basicZip,upperZip,tallZip])z.material.color.set(d.metal);
  nodes.Reflective.visible=!!d.reflective;nodes.BackZip.visible=!!d.backZip;nodes.Chest.visible=!!d.chestStrap;
  nodes.SideR.visible=d.pocket!=='Không gắn';nodes.SideL.visible=d.leftPocket!=='Không gắn';
  nodes.USB.visible=d.leftPocket==='Cổng sạc USB';nodes.SideZipL.visible=d.leftPocket==='Túi khóa kéo';
  nodes.PouchL.visible=!nodes.USB.visible&&!nodes.SideZipL.visible;
  nodes.SideZip.visible=d.pocket==='Túi khóa kéo';
  nodes.PouchR.visible=!nodes.SideZip.visible;
  nodes.Flask.visible=!!d.waterBottle&&d.pocket==='Túi bình nước';
  for(const side of [1,-1]){
   const b=side===1?d.rightScale:d.leftScale;
   for(const [m,source] of sideFabrics[side===1?0:1]){
     if(m.map!==source.map||m.normalMap!==source.normalMap){m.copy(source);m.needsUpdate=true}
     m.color.set(side===1?d.rightRGB:d.leftRGB);
   }
   const p=side===1?nodes.SideR:nodes.SideL,sign=d.swapSides?-side:side;
   p.position.set(14.48*sign,slotY(side===1?d.pocketPos:d.leftPocketPos,b),0);
   p.rotation.y=sign*Math.PI/2;p.scale.setScalar(b);
  }
  const top=d.charmPos==='Đỉnh',ch=charm(d,nodes.Pack,10.6);
  ch.position.set(top?0:(d.charmPos==='Phải'?8.3:-8.3)*nodes.Front.scale.x,
    top?18.3:nodes.Front.position.y+5.6*a,top?8.1:11.5);
  nodes.Rain.visible=!!d.rainCover;
  nodes.Rain.scale.y=nodes.Flask.visible&&nodes.SideR.visible&&d.pocketPos==='Trên'?1.16:1;
  nodes.Rain.position.y=(nodes.Rain.scale.y-1)*21;
  nodes.Rain.scale.x=nodes.SideL.visible||nodes.SideR.visible?(15+5.6*b)/20.7:.81;
  label(d.monogram.trim().toUpperCase(),d.ink);emblem(d.symbol,'#ffda68');
 }
 }
 let prev='',last,frame;
 function draw(){
  frame=0;if(!last||!innerWidth||!innerHeight)return;
  try{
   const {angle,pitch,design}=last,hash=JSON.stringify(design);
   if(hash!==prev){update(design);prev=hash}
   pivot.rotation.set(.105+pitch,angle,0,'XYZ');
   const aspect=innerWidth/innerHeight,h=Math.max(29.8,27/aspect)/design.sizeScale;
   Object.assign(cam,{left:-h*aspect,right:h*aspect,top:h,bottom:-h});cam.updateProjectionMatrix();
   renderer.render(scene,cam);
   if(document.body.dataset.status!=='rendered')signal('rendered');
  }catch(e){fail(e)}
 }
 function request(){if(!frame)frame=requestAnimationFrame(draw)}
 function resize(){renderer.setSize(innerWidth,innerHeight,false);request()}
 window.laptopShot=(angle)=>{
  const prior=pivot.rotation.clone();
  try{
   if(Number.isFinite(angle))pivot.rotation.set(0,angle,0);
   renderer.render(scene,cam);
   return renderer.domElement.toDataURL('image/png').split(',')[1];
  }finally{
   pivot.rotation.copy(prior);
   renderer.render(scene,cam);
  }
 };
 window.setLaptop=(v)=>{last=v;request()};
 addEventListener('message',e=>{if(e.source===parent&&e.origin===location.origin&&typeof e.data==='string')window.setLaptop(JSON.parse(e.data))});
 addEventListener('resize',resize);resize();signal('ready');
}
start().catch(fail);

// These GLBs have no UVs. Split shared vertices only at projection seams
// and keep bind-space UVs fixed while pocket and strap positions change.
function panelUV(o){
 const g=o.geometry,p=g.attributes.position,n=g.attributes.normal;
 const vertices=[],normals=[],uv=[],indices=[];
 const lookup=new Int32Array(p.count*3).fill(-1);
 const a=new T.Vector3(),b=new T.Vector3(),c=new T.Vector3();
 const source=i=>g.index?g.index.getX(i):i;
 const count=g.index?g.index.count:p.count;
 for(let i=0;i<count;i+=3){
  a.fromBufferAttribute(p,source(i));
  b.fromBufferAttribute(p,source(i+1)).sub(a);
  c.fromBufferAttribute(p,source(i+2)).sub(a);
  b.cross(c);
  const x=Math.abs(b.x),y=Math.abs(b.y),z=Math.abs(b.z);
  const axis=x>y&&x>z?0:y>z?1:2;
  for(let j=i;j<i+3;j++){
   const k=source(j),key=3*k+axis;
   if(lookup[key]<0){
    lookup[key]=vertices.length/3;
    a.fromBufferAttribute(p,k);
    vertices.push(a.x,a.y,a.z);
    normals.push(n.getX(k),n.getY(k),n.getZ(k));
    uv.push((axis===0?a.z:a.x)*22/12,(axis===1?a.z:a.y)*22/12);
   }
   indices.push(lookup[key]);
  }
 }
 const mapped=new T.BufferGeometry();
 mapped.setAttribute('position',new T.Float32BufferAttribute(vertices,3));
 mapped.setAttribute('normal',new T.Float32BufferAttribute(normals,3));
 mapped.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
 mapped.setIndex(indices);
 o.geometry=mapped;
}

function schoolViewer(root,n,patch,charm,{cotton,leather,waterproof}){
 root.scale.setScalar(22);
 const mint=n.Anchor_Right.position.x>.5;
 const width=n.Anchor_Right.position.x,depth=mint?.44:.348;
 const mid=n.Anchor_Right.position.z,face=mid+depth;
 for(const o of Object.values(n)){
   if(!o.isMesh)continue;
   o.material=o.material.clone();
   o.material.metalness=0;o.material.roughness=.78;
 }
 const panels=[n.Body,n.Bottom,n.Side_Panels,n.Front_Pocket,n.Zipper_Pocket];
 const straps=[n.Handle,n.Strap_Left,n.Strap_Right,n.BackPanel];
 for(const part of [...panels,...straps])panelUV(part);
 let lastFinish;
 function setFinish(name){
   if(name===lastFinish)return;
   lastFinish=name;
   const canvas=name==='Canvas',pu=name==='Da PU';
   for(const part of [...panels,...straps]){
     const m=part.material;
     m.map=m.bumpMap=canvas?cotton:null;
     m.bumpScale=.05;
     const detail=!canvas&&panels.includes(part);
     Object.assign(m,detail?(pu?leather:waterproof):{normalMap:null,roughnessMap:null});
     m.normalScale.setScalar(pu?1.05:.82);
     m.roughness=canvas ? .98 : detail ? (pu ? .68 : .65) : .78;
     m.needsUpdate=true;
   }
 }
 const cover=n.Rain_Cover;
 Object.assign(cover.material,{transparent:true,opacity:.55,depthWrite:false});
 cover.castShadow=false;cover.renderOrder=3;
 function decal(surface,w,h){
   surface.visible=false;
   return patch(root,w,h,surface.position.y,surface.position.z+.006);
 }
 const text=decal(n.Text_Surface,.43,.099),symbol=decal(n.Sticker_Surface,.21,.21);
 const layouts={'Hai tầng':'Double','Dọc nhanh':'Vertical','Đa ngăn':'Multiple'};
 const pockets={'Túi bình nước':n.Bottle_Pocket,'Túi khóa kéo':n.Zipper_Pocket,'Túi lưới':n.Mesh_Pocket,'Cổng sạc USB':n.USB_Port};
 // Deform coincident seam vertices together, always from their bind positions.
 const center=mint?-.425:-.31;
 const smooth=T.MathUtils.smoothstep;
 const updates=[];
 for(const part of [n.Body,n.Front_Pocket,n.Bottom,n.BackPanel,n.Strap_Left,n.Strap_Right,n.Side_Panels]){
   const g=part.geometry,p=g.attributes.position;
   const changes=[];
   for(let i=0;i<p.count;i++){
     const x=p.getX(i),y=p.getY(i),z=p.getZ(i);
     const front=smooth(z,mint?.625:.265,mint?.735:.445)
       *smooth(y,mint?-.935:-.79,center-.20)*(1-smooth(y,center+.29,center+.52))
       *(1-smooth(Math.abs(x),mint?.43:.31,mint?.55:.399));
     const rear=smooth(-z,mint?.26:.18,mint?.52:.35)*smooth(y,-.78,-.48)*(1-smooth(y,.6,.81));
     if(!front&&!rear)continue;
     const axis=Math.sign(x)*(mint?.30:.248);
     changes.push([i,x,y,z,front,rear*(x-axis)]);
   }
   if(!changes.length)continue;
   updates.push((a,b,shift)=>{
     for(const [i,x,y,z,f,r] of changes){
       p.setXYZ(i,x+x*f*a*.34+r*b,y+(y-center)*f*a+shift*f,z+.087*f*a);
     }
     p.needsUpdate=true;g.computeBoundingSphere();
   });
 }
 // Reuse the matching tracks, with a short vertical zip below the two rows.
 n.Zippers.clear();
 const basic=fitZip(n.Zippers,n.Front_Pocket,0,-.21,.6,mint?.85:.54);
 const extra=fitZip(n.Zippers,n.Front_Pocket,0,-.36,.55,mint?.85:.54);
 const vertical=fitZip(n.Zippers,n.Front_Pocket,.14,-.47,.18,mint?.85:.54,true);
 const single=fitZip(n.Zippers,n.Front_Pocket,0,-.36,.31,mint?.85:.54,true);
 const attachments=[n.Zippers,n.Reflective_Strip].map(o=>[o,o.position.clone()]);
 let previousFront,previousWidth,previousShift;
 function resizeParts(d){
   const a=T.MathUtils.clamp(d.frontPocketScale??1,.75,1.25)-1;
   const b=T.MathUtils.clamp(d.strapWidthScale??1,.75,1.30)-1;
   const shift=(d.frontShift??0)*.052;
   if(a!==previousFront||b!==previousWidth||shift!==previousShift){
     previousShift=shift;
     for(const update of updates)update(a,b,shift);
     previousFront=a;previousWidth=b;
     for(const [o,p] of attachments){
       o.scale.set(1+.34*a,1+a,1);
       o.position.set(p.x,p.y+(p.y-center)*a+shift,p.z+.087*a);
     }
   }
   return a;
 }
 const shellRay=new T.Raycaster();
 const sideHits=new Map();
 function sideAt(sign,y){
   const key=sign+':'+y;
   if(!sideHits.has(key)){
     shellRay.set(new T.Vector3(sign*2,y,mid),new T.Vector3(-sign,0,0));
     const hit=shellRay.intersectObject(n.Side_Panels,false)[0];
     sideHits.set(key,hit?Math.abs(hit.point.x):width);
   }
   return sideHits.get(key);
 }
 // Sample before the parent receives the camera rotation or display scale.
 n.Side_Panels.matrixWorld.identity();
 for(const sign of [-1,1])for(const y of [.14,-.145,-.395])sideAt(sign,y);
 return d=>{
   for(const o of n.Accessories.children)o.visible=false;
   setFinish(d.material);
   const frontDelta=resizeParts(d);
   n.Zippers.visible=d.frontPocket!==false;
   const layout=layouts[d.zipperLayout];
   basic.visible=layout!=='Vertical';
   extra.visible=layout==='Double'||layout==='Multiple';
   single.visible=layout==='Vertical';vertical.visible=layout==='Multiple';
   for(const o of n.Zippers.children)o.material.color.set(d.metal);
   for(const o of [n.Body,n.BackPanel,n.Handle,n.Front_Pocket,n.Side_Panels,n.Strap_Left,n.Strap_Right]){
     o.material.color.set(o===n.Body||o===n.Side_Panels?d.body:o.parent===n.Straps?d.straps:d.accent);
   }
   function place(o,side,pos){
     if(!o)return;
     const sign=d.swapSides?-side:side;
     const scale=T.MathUtils.clamp(side===1?d.rightScale:d.leftScale,.75,1.3);
     const y=pos==='Trên'?.14:pos==='Giữa'?-.145:-.395;
     const usb=o===n.USB_Port,bottle=o===n.Water_Bottle;
     o.visible=true;
     o.position.set(sign*(sideAt(sign,y)+(usb?.01:.045)*scale),y+(bottle?.226*scale:0),mid);
     o.scale.set((usb?-sign:sign)*scale,scale,scale*(mint?1:.86));
     if(!bottle)o.material.color.set(side===1?d.rightRGB:d.leftRGB);
   }
   place(pockets[d.pocket],1,d.pocketPos);
   place(pockets[d.leftPocket],-1,d.leftPocketPos);
   if(d.waterBottle&&d.pocket==='Túi bình nước')place(n.Water_Bottle,1,d.pocketPos);
   n.Chest_Strap.visible=!!d.chestStrap;n.Hidden_Zipper.visible=!!d.backZip;
   n.Reflective_Strip.visible=!!d.reflective;cover.visible=!!d.rainCover;
   const pendant=charm(d,root,.48);
   if(d.charmPos==='Đỉnh')pendant.position.set(0,.68,mint?.83:.62);
   else {
    const p=pendant.position.copy(d.charmPos==='Phải'?n.Anchor_Charm_Right.position:n.Anchor_Charm_Left.position);
    p.x*=1+.34*frontDelta;p.y+=-.07+(p.y-.07-center)*frontDelta+previousShift;p.z=(mint?.94:.63)+.087*frontDelta;
   }
   text(d.monogram.trim().toUpperCase(),d.ink);symbol(d.symbol,'#ffda68');
 };
}
