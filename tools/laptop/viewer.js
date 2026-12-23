import leatherUrl from './textures/puGrain.png';
import canvasTile from './canvas.png';
import * as T from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';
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
let fabricMap=null,plainMap=null,fabricKey=null;
function applyFabric(m,d,channel,base=null){
 const synced=channel==='body'||(channel==='straps'?d.strapColor:d.accentColor)==='Đồng bộ';
 const use=!!fabricMap&&(!d.pattern||synced);
 const map=use?fabricMap:plainMap??base;
 if(m.map!==map){
   m.map=map;m.bumpMap=use&&d.pattern?null:map;
   m.bumpScale=use||plainMap ? .016 : .05;
   m.needsUpdate=true;
 }
 if(use&&d.pattern)m.color.setScalar(channel==='body'||d.model!=='Laptop'?1:.88);
}

function configureSides(n,d,place){
  const b=d.sidePocketScale;
  n.SideR.visible=d.pocket!=='Không gắn';n.SideL.visible=d.leftPocket!=='Không gắn';
  n.USB.visible=d.leftPocket==='Cổng sạc USB';n.SideZipL.visible=d.leftPocket==='Túi khóa kéo';
  n.PouchL.visible=!n.USB.visible&&!n.SideZipL.visible;
  n.SideZip.visible=d.pocket==='Túi khóa kéo';
  n.PouchR.visible=!n.SideZip.visible;
  n.Flask.visible=!!d.waterBottle&&d.pocket==='Túi bình nước';
  for(const side of [1,-1]){
   const p=side===1?n.SideR:n.SideL,sign=d.swapSides?-side:side;
   place(p,sign,side===1?d.pocketPos:d.leftPocketPos,b);
  }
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
 cotton=await new T.TextureLoader().loadAsync(canvasTile);
 cotton.wrapS=cotton.wrapT=T.RepeatWrapping;
 cotton.repeat.setScalar(school?5.9:2.55);cotton.rotation=Math.asin(.28);cotton.anisotropy=4;
 if(!school){
  // The GLB shares Pocket with bottle sleeves and Shell with the trim.
  bodyFabric=mats.Shell.clone();zipFabric=mats.Pocket.clone();
  strapRoughness=mats.Strap.roughness;
  for(const part of [nodes.Main,nodes.Pouch,nodes.VerticalPouch,nodes.SideZip,nodes.SideZipL]){
   part.traverse(o=>{
    if(o.material===mats.Shell)o.material=bodyFabric;
    if(o.material===mats.Pocket)o.material=zipFabric;
   });
  }
  for(const [name,col] of Object.entries({Rubber:0x202833,Label:0xc69464,Bottle:0x507d92,Reflect:0xdde7ec,Cover:0x427299,Leather:0x875539,Lining:0x161b23,Charm:0xe6a338}))mats[name].color.setHex(col);
  Object.assign(mats.Cover,{transparent:true,opacity:.64,depthWrite:false,roughness:.28});
  nodes.Rain.castShadow=false;nodes.Rain.renderOrder=3;
 }
 const sh=canvas(256,128),ctx=sh.getContext('2d');ctx.scale(2,1);
 const gradient=ctx.createRadialGradient(64,64,0,64,64,63);
 gradient.addColorStop(0,'rgba(13,22,36,.32)');gradient.addColorStop(1,'rgba(13,22,36,0)');
 ctx.fillStyle=gradient;ctx.fillRect(0,0,128,128);
 const shadow=new T.Mesh(new T.PlaneGeometry(46,6),new T.MeshBasicMaterial({map:texture(sh),transparent:true,depthWrite:false}));
 shadow.position.set(0,-23,-42);scene.add(shadow);
 function patch(parent,w,h,y,z){
  const c=canvas(512,Math.round(512*h/w)),map=texture(c);
  const o=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map,transparent:true,depthWrite:false}));
  parent.add(o);o.position.set(0,y,z);o.renderOrder=2;
  return (value,color)=>{
   o.visible=!!value;
   const a=c.getContext('2d');a.clearRect(0,0,c.width,c.height);a.fillStyle=color;
   a.font='bold '+Math.floor(c.height*.8)+'px Arial, sans-serif';a.textAlign='center';a.textBaseline='middle';
   a.fillText(value,c.width/2,c.height*.53,c.width*.94);map.needsUpdate=true;
  };
 }
 let update;
 if(school){
   update=schoolViewer(root,nodes,patch,cotton,leather,waterproof);
 }else{
 const label=patch(nodes.Pack,8.2,2.44,10.6,6.87);
 const emblem=patch(nodes.Front,5.9,5.9,-.4,3.77);
 const slotY=(p,s)=>p==='Trên'?9-6*s:p==='Giữa'?-2:-18+8*s;
 update=configure;
 function configure(d){
  const a=d.frontPocketScale,b=d.sidePocketScale;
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
   applyFabric(m,d,m===mats.Strap?'straps':m===mats.Pocket||m===zipFabric?'accent':'body',weave);
   if(m===bodyFabric||m===zipFabric){
    Object.assign(m,kind===0?{normalMap:null,roughnessMap:null}:kind===2?leather:waterproof);
    m.roughness=[.98,.65,.68][kind];
    m.normalScale.setScalar([1,.82,1.05][kind]);
   }else m.roughness=kind===0 ? .98 : strapRoughness;
  }
  nodes.Front.scale.set(1+(a-1)*.65,a,1);nodes.Front.position.y=-7.25+2.8*(a-1);nodes.Upper.position.y=5.93+Math.max(0,a-1)*5;
  nodes.LeftStrap.scale.x=nodes.RightStrap.scale.x=d.strapWidthScale;
  nodes.VerticalPouch.visible=d.zipperLayout==='Dọc nhanh';
  nodes.Pouch.visible=!nodes.VerticalPouch.visible;
  nodes.Upper.visible=['Hai tầng','Đa ngăn'].includes(d.zipperLayout);
  nodes.Vertical.visible=['Dọc nhanh','Đa ngăn'].includes(d.zipperLayout);
  nodes.Reflective.visible=!!d.reflective;nodes.BackZip.visible=!!d.backZip;nodes.Chest.visible=!!d.chestStrap;
  configureSides(nodes,d,(p,sign,pos,b)=>{
   p.position.set(14.48*sign,slotY(pos,b),0);
   p.rotation.y=sign*Math.PI/2;p.scale.setScalar(b);
  });
  const top=d.charmPos==='Đỉnh',ch=nodes.Keychain;
  (top?nodes.Pack:nodes.Front).add(ch);
  ch.visible=!!d.charm;ch.position.set(top?-1.1:d.charmPos==='Phải'?8.3:-8.3,top?18.3:4.96,top?7.13:4.55);
  ch.rotation.z=-.13;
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
 window.setLaptop=(v)=>{
   last=v;
   const key=v.design.fabricKey;
   if(key!==fabricKey){
     fabricKey=key;
     fabricMap?.dispose();plainMap?.dispose();
     fabricMap=plainMap=null;
     function decode(bytes,printed,save){
       if(!bytes)return;
       const image=new Image();
       image.onload=()=>{
         if(key!==fabricKey)return;
         const map=texture(image);
         if(!printed)map.colorSpace=T.NoColorSpace;
         map.wrapS=map.wrapT=T.MirroredRepeatWrapping;
         if(!school)map.repeat.setScalar(.43);
         save(map);prev='';request();
       };
       image.onerror=fail;
       image.src='data:image/png;base64,'+bytes;
     }
     decode(v.fabricPng,!!v.design.pattern,map=>fabricMap=map);
     decode(v.plainPng,false,map=>plainMap=map);
     delete v.fabricPng;delete v.plainPng;
   }
   request();
 };
 addEventListener('message',e=>{if(e.source===parent&&e.origin===location.origin&&typeof e.data==='string')window.setLaptop(JSON.parse(e.data))});
 addEventListener('resize',resize);resize();signal('ready');
}
start().catch(fail);

function schoolViewer(root,n,patch,cotton,leather,waterproof){
 root.scale.setScalar(22);
 const width=n.Anchor_Right.position.x,mid=.225,face=.69;
 const shell=[n.Body,n.Front_Pocket,n.Bottom,n.BackPanel,n.Strap_Left,n.Strap_Right,n.Side_Panels,n.Handle];
 for(const o of Object.values(n)){
   if(!o.isMesh)continue;
   o.material=o.material.clone();
   if(o.material.name!=='Metal'){o.material.metalness=0;o.material.roughness=.78;}
   if(!o.geometry.attributes.uv){
     const pos=o.geometry.attributes.position, uv=new Float32Array(pos.count*2);
     for(let i=0;i<pos.count;i++){
       const x=pos.getX(i),y=pos.getY(i),z=pos.getZ(i);
       // Use one continuous projection over all sewn edges.
       const u=x+T.MathUtils.clamp(x/width,-1,1)*(face-z)*.72;
       uv[2*i]=.5+u;uv[2*i+1]=.5+y;
     }
     o.geometry.setAttribute('uv',new T.BufferAttribute(uv,2));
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
 // Deform coincident seam vertices together, always from their bind positions.
 const center=-.425;
 const smooth=T.MathUtils.smoothstep;
 const updates=[];
 for(const part of shell){
   const g=part.geometry,p=g.attributes.position;
   const changes=[];
   for(let i=0;i<p.count;i++){
     const x=p.getX(i),y=p.getY(i),z=p.getZ(i);
     const front=smooth(z,.625,.735)
       *smooth(y,-.935,center-.20)*(1-smooth(y,center+.29,center+.52))
       *(1-smooth(Math.abs(x),.43,.55));
     const rear=smooth(-z,.26,.52)*smooth(y,-.78,-.48)*(1-smooth(y,.6,.81));
     if(!front&&!rear)continue;
     const axis=Math.sign(x)*.30;
     changes.push([i,x,y,z,front,rear*(x-axis)]);
   }
   if(!changes.length)continue;
   updates.push((a,b)=>{
     for(const [i,x,y,z,f,r] of changes){
       p.setXYZ(i,x+x*f*a*.34+r*b,y+(y-center)*f*a,z+.087*f*a);
     }
     p.needsUpdate=true;g.computeBoundingSphere();
   });
 }
 // Reuse the matching tracks, with a short vertical zip below the two rows.
 const multi=n.Zipper_Multiple;
 for(const child of [...multi.children])if(child.position.y<-.43)multi.remove(child);
 const third=n.Zipper_Vertical.clone();
 third.position.set(0,-.352,.47);
 third.scale.set(1,.48,.48);
 multi.add(third);
 const attachments=[n.Zippers,n.Reflective_Strip].map(o=>[o,o.position.clone()]);
 let previousFront,previousWidth;
 function resizeParts(d){
   const a=T.MathUtils.clamp(d.frontPocketScale??1,.75,1.25)-1;
   const b=T.MathUtils.clamp(d.strapWidthScale??1,.75,1.30)-1;
   if(a!==previousFront||b!==previousWidth){
     for(const update of updates)update(a,b);
     previousFront=a;previousWidth=b;
     for(const [o,p] of attachments){
       o.scale.set(1+.34*a,1+a,1);
       o.position.set(p.x,p.y+(p.y-center)*a,p.z+.087*a);
     }
   }
   return a;
 }
 // The laptop pockets are measured in centimetres. Rescale their UVs
 // with the geometry so the cloth has the same density as the main panels.
 const sides=[],scaledUVs=new Set();
 for(const group of [n.SideL,n.SideR])group.traverse(o=>{
   if(!o.isMesh)return;
   if(o.material.name==='Pocket'){
     const uv=o.geometry.attributes.uv;
     // Both sides can refer to the same GLB geometry.
     if(!scaledUVs.has(uv)){
       scaledUVs.add(uv);
       for(let i=0;i<uv.count;i++)uv.setXY(i,uv.getX(i)*.43,uv.getY(i)*.43);
     }
     sides.push(o);
   }
   if(o.material.name==='Bottle')o.material.color.setHex(0x507d92);
   if(o.material.name==='Rubber')o.material.color.setHex(0x202833);
   if(o.material.name==='Lining')o.material.color.setHex(0x161b23);
 });
 function finish(o,d,channel){
   const m=o.material;
   m.color.set(d[channel]);
   const detail=d.material==='Da PU'?leather:d.material==='Chống nước'?waterproof:null;
   applyFabric(m,d,channel,detail?null:cotton);
   if(m.normalMap!==(detail?.normalMap??null)){
     m.normalMap=detail?.normalMap??null;m.roughnessMap=detail?.roughnessMap??null;
     m.normalScale.setScalar(detail===leather?1.05:.82);m.needsUpdate=true;
   }
   m.roughness=detail===leather ? .68 : detail ? .65 : .98;
 }
 return d=>{
   for(const o of n.Accessories.children)o.visible=false;
   const frontDelta=resizeParts(d);
   n.Zippers.visible=d.frontPocket!==false;
   for(const o of n.Zippers.children){
     o.visible=o.name==='Zipper_'+(layouts[d.zipperLayout]||'Basic');
     o.traverse(m=>{if(m.isMesh)m.material.color.set(d.metal)});
   }
   for(const o of shell){
     const channel=o===n.Front_Pocket?'accent':o===n.Handle||o.parent===n.Straps?'straps':'body';
     finish(o,d,channel);
   }
   finish(n.Chest_Strap,d,'straps');
   for(const o of sides)finish(o,d,'accent');
   n.Hidden_Zipper.material.color.set(d.metal);
   n.Socket.material.color.set(d.metal);
   configureSides(n,d,(p,sign,pos,b)=>{
     const scale=.036*b;
     const y=pos==='Trên'?.37-6*scale:pos==='Giữa'?-.13:-.82+8*scale;
     p.position.set(sign*(.615-.06*Math.abs(y)),y,mid);
     p.rotation.y=sign*Math.PI/2;p.scale.setScalar(scale);
   });
   cover.scale.x=(n.SideL.visible||n.SideR.visible)?1+.22*Math.max(0,d.sidePocketScale-1):1;
   n.Chest_Strap.visible=!!d.chestStrap;n.Hidden_Zipper.visible=!!d.backZip;
   n.Reflective_Strip.visible=!!d.reflective;cover.visible=!!d.rainCover;
   n.Keychain.visible=!!d.charm;
   if(d.charmPos==='Đỉnh')n.Keychain.position.set(0,.68,.63);
   else {
    const p=n.Keychain.position.copy(d.charmPos==='Phải'?n.Anchor_Charm_Right.position:n.Anchor_Charm_Left.position);
    p.x*=1+.34*frontDelta;p.y+=-.07+(p.y-.07-center)*frontDelta;p.z+=.04+.087*frontDelta;
   }
   text(d.monogram.trim().toUpperCase(),d.ink);symbol(d.symbol,'#ffda68');
 };
}
