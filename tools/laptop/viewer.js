import * as T from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';
import binary from './laptop.glb';
import canvasTile from './canvas.png';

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
 const textile=texture(weave);textile.wrapS=textile.wrapT=T.RepeatWrapping;
 // Match the Flutter weave: 18 crossings per tile, roughly 46 per 12 cm.
 const cotton=await new T.TextureLoader().loadAsync(canvasTile);
 cotton.wrapS=cotton.wrapT=T.RepeatWrapping;
 cotton.repeat.setScalar(2.55);cotton.rotation=Math.asin(.28);cotton.anisotropy=4;
 const strapRoughness=mats.Strap.roughness;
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
 const label=patch(nodes.Pack,8.2,2.44,10.6,6.87);
 const emblem=patch(nodes.Front,5.9,5.9,-.4,3.77);
 const slotY=(p,s)=>p==='Trên'?9-6*s:p==='Giữa'?-2:-18+8*s;
 let prev='',last,frame;
 function configure(d){
  const a=d.frontPocketScale,b=d.sidePocketScale;
  for(const [m,color] of Object.entries({Shell:d.body,Pocket:d.accent,Strap:d.straps,Metal:d.metal}))mats[m].color.set(color);
  mats.Thread.color.copy(mats.Pocket.color).lerp(new T.Color(0xf4ecda),.39);
  mats.Piping.color.copy(mats.Strap.color).multiplyScalar(.64);
  const kind=d.material==='Da PU'?2:d.material==='Chống nước'?1:0;
  for(const m of [mats.Shell,mats.Pocket]){
   const surface=[cotton,textile,null][kind];
   if(m.map!==surface){m.map=surface;m.needsUpdate=true}
   m.roughness=[.98,.52,.38][kind];m.bumpMap=kind===0?cotton:cloth[kind];m.bumpScale=[.05,.035,.064][kind];
  }
  const strap=mats.Strap;
  strap.map=kind===0?cotton:textile;
  strap.bumpMap=kind===0?cotton:cloth[0];
  strap.bumpScale=kind===0 ? .05 : .075;
  strap.roughness=kind===0 ? .98 : strapRoughness;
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
 function draw(){
  frame=0;if(!last||!innerWidth||!innerHeight)return;
  try{
   const {angle,pitch,design}=last,hash=JSON.stringify(design);
   if(hash!==prev){configure(design);prev=hash}
   pivot.rotation.set(.105+pitch,angle,0,'XYZ');
   const aspect=innerWidth/innerHeight,h=Math.max(29.8,27/aspect)/design.sizeScale;
   Object.assign(cam,{left:-h*aspect,right:h*aspect,top:h,bottom:-h});cam.updateProjectionMatrix();
   renderer.render(scene,cam);
   if(document.body.dataset.status!=='rendered')signal('rendered');
  }catch(e){fail(e)}
 }
 function request(){if(!frame)frame=requestAnimationFrame(draw)}
 function resize(){renderer.setSize(innerWidth,innerHeight,false);request()}
 window.laptopShot=()=>{
  renderer.render(scene,cam);
  return renderer.domElement.toDataURL('image/png').split(',')[1];
 };
 window.setLaptop=(v)=>{last=v;request()};
 addEventListener('message',e=>{if(e.source===parent&&e.origin===location.origin&&typeof e.data==='string')window.setLaptop(JSON.parse(e.data))});
 addEventListener('resize',resize);resize();signal('ready');
}
start().catch(fail);
