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
// Seamless height maps, in the model's 12 cm UV tiles.
function fabric(kind){
 const a=new Uint8Array(256*256);let seed=17;
 for(let j=0;j<a.length;j++){
  const x=j%256,y=j>>8;
  seed=(1664525*seed+1013904223)>>>0;
  const grain=seed/4294967296-.5;
  const twill=Math.cos(x*Math.PI/2)*Math.cos(y*Math.PI/2);
  a[j]=128+(kind===2?grain*95:kind===1?Math.sin((x+y)*Math.PI/2)*31+grain*37:twill*62+grain*65);
 }
 const t=new T.DataTexture(a,256,256,T.RedFormat);
 t.wrapS=t.wrapT=T.RepeatWrapping;t.minFilter=T.LinearMipmapLinearFilter;t.magFilter=T.LinearFilter;
 t.generateMipmaps=true;t.needsUpdate=true;return t;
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
 const nodes={},mats={},cloth=[fabric(0),fabric(1),fabric(2)];
 root.traverse(o=>{
  nodes[o.name]=o;if(!o.isMesh)return;
  o.castShadow=o.receiveShadow=true;
  const m=o.material;mats[m.name]=m;
  if(m.name==='Metal'){m.metalness=.81;m.roughness=.29}
  if(['Rubber','Bottle'].includes(m.name))m.roughness=.52;
  if(['Strap','Piping','Leather','Label'].includes(m.name)){
   m.bumpMap=cloth[m.name==='Strap'||m.name==='Piping'?0:2];m.bumpScale=.075;
  }
 });
 const school=!!nodes.Laptop_Backpack;
 let textile;
 if(!school){
 for(const [name,col] of Object.entries({Rubber:0x202833,Label:0xc69464,Bottle:0x507d92,Reflect:0xdde7ec,Cover:0x427299,Leather:0x875539,Lining:0x161b23,Charm:0xe6a338}))mats[name].color.setHex(col);
 Object.assign(mats.Cover,{transparent:true,opacity:.64,depthWrite:false,roughness:.28});
 nodes.Rain.castShadow=false;nodes.Rain.renderOrder=3;
 const weave=canvas(256,256),wc=weave.getContext('2d');
 let seed=13;
 for(let y=0;y<256;y+=2)for(let x=0;x<256;x+=2){
  seed=(seed*1664525+1013904223)>>>0;
  const n=229+Math.floor(seed/4294967296*26);
  wc.fillStyle='rgb('+n+','+n+','+n+')';
  wc.fillRect(x,y,2,2);
  wc.fillStyle='rgba(90,90,90,.13)';
  wc.fillRect(x,y,(x+y)%4?1:2,(x+y)%4?2:1);
 }
 textile=texture(weave);textile.wrapS=textile.wrapT=T.RepeatWrapping;
 for(const m of [mats.Strap,mats.Shell,mats.Pocket])m.map=textile;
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
   update=schoolViewer(root,nodes,patch,cloth);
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
  for(const m of [mats.Shell,mats.Pocket]){
   const surface=kind===2?null:textile;
   if(m.map!==surface){m.map=surface;m.needsUpdate=true}
   m.roughness=[.87,.52,.38][kind];m.bumpMap=cloth[kind];m.bumpScale=[.107,.035,.064][kind];
  }
  nodes.Front.scale.set(1+(a-1)*.65,a,1);nodes.Front.position.y=-7.25+2.8*(a-1);nodes.Upper.position.y=5.93+Math.max(0,a-1)*5;
  nodes.LeftStrap.scale.x=nodes.RightStrap.scale.x=d.strapWidthScale;
  nodes.Horizontal.visible=d.zipperLayout!=='Dọc nhanh';
  nodes.Upper.visible=['Hai tầng','Đa ngăn'].includes(d.zipperLayout);
  nodes.Vertical.visible=['Dọc nhanh','Đa ngăn'].includes(d.zipperLayout);
  nodes.Reflective.visible=!!d.reflective;nodes.BackZip.visible=!!d.backZip;nodes.Chest.visible=!!d.chestStrap;
  nodes.SideR.visible=d.pocket!=='Không gắn';nodes.SideL.visible=d.leftPocket!=='Không gắn';
  nodes.USB.visible=d.leftPocket==='Cổng sạc USB';nodes.PouchL.visible=!nodes.USB.visible;
  nodes.SideZip.visible=d.pocket==='Túi khóa kéo';
  nodes.Flask.visible=!!d.waterBottle&&d.pocket==='Túi bình nước';
  for(const side of [1,-1]){
   const p=side===1?nodes.SideR:nodes.SideL,sign=d.swapSides?-side:side;
   p.position.set(14.48*sign,slotY(side===1?d.pocketPos:d.leftPocketPos,b),0);
   p.rotation.y=sign*Math.PI/2;p.scale.setScalar(b);
  }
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
 window.setLaptop=(v)=>{last=v;request()};
 addEventListener('message',e=>{if(e.source===parent&&e.origin===location.origin&&typeof e.data==='string')window.setLaptop(JSON.parse(e.data))});
 addEventListener('resize',resize);resize();signal('ready');
}
start().catch(fail);

function schoolViewer(root,n,patch,cloth){
 root.scale.setScalar(22);
 const mint=n.Anchor_Right.position.x>.5;
 const width=n.Anchor_Right.position.x,depth=mint?.44:.348;
 const mid=n.Anchor_Right.position.z,face=mid+depth;
 for(const o of Object.values(n)){
   if(!o.isMesh)continue;
   o.material=o.material.clone();
   o.material.metalness=0;o.material.roughness=.78;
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
 third.position.set(0,mint?-.352:-.33,mint?.47:.30);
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
   const frontDelta=resizeParts(d);
   n.Zippers.visible=d.frontPocket!==false;
   for(const o of n.Zippers.children){
     o.visible=o.name==='Zipper_'+(layouts[d.zipperLayout]||'Basic');
     o.traverse(m=>{if(m.isMesh)m.material.color.set(d.metal)});
   }
   for(const o of [n.Body,n.BackPanel,n.Handle,n.Front_Pocket,n.Side_Panels,n.Strap_Left,n.Strap_Right]){
     o.material.color.set(o===n.Body||o===n.Side_Panels?d.body:o.parent===n.Straps?d.straps:d.accent);
     o.material.roughness=d.material==='Da PU'?.36:d.material==='Chống nước'?.53:.86;
   }
   function place(o,side,pos){
     if(!o)return;
     const sign=d.swapSides?-side:side;
     const scale=T.MathUtils.clamp(d.sidePocketScale??1,.75,1.3);
     const y=pos==='Trên'?.14:pos==='Giữa'?-.145:-.395;
     const usb=o===n.USB_Port,bottle=o===n.Water_Bottle;
     o.visible=true;
     o.position.set(sign*(sideAt(sign,y)+(usb?.01:.045)*scale),y+(bottle?.226*scale:0),mid);
     o.scale.set((usb?-sign:sign)*scale,scale,scale*(mint?1:.86));
     if(!usb&&!bottle)o.material.color.set(d.accent);
   }
   place(pockets[d.pocket],1,d.pocketPos);
   place(pockets[d.leftPocket],-1,d.leftPocketPos);
   if(d.waterBottle&&d.pocket==='Túi bình nước')place(n.Water_Bottle,1,d.pocketPos);
   n.Chest_Strap.visible=!!d.chestStrap;n.Hidden_Zipper.visible=!!d.backZip;
   n.Reflective_Strip.visible=!!d.reflective;cover.visible=!!d.rainCover;
   n.Keychain.visible=!!d.charm;
   if(d.charmPos==='Đỉnh')n.Keychain.position.set(0,.68,mint?.63:.56);
   else {
    const p=n.Keychain.position.copy(d.charmPos==='Phải'?n.Anchor_Charm_Right.position:n.Anchor_Charm_Left.position);
    p.x*=1+.34*frontDelta;p.y+=-.07+(p.y-.07-center)*frontDelta;p.z+=.04+.087*frontDelta;
   }
   text(d.monogram.trim().toUpperCase(),d.ink);symbol(d.symbol,'#ffda68');
 };
}
