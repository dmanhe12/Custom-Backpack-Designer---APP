import {fitZip} from './frontZip.js';
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';

export function rolltopViewer(root,n,patch,panelUV,charm,applyFabric,{cotton,leather,waterproof}){
  root.scale.setScalar(26);
  root.position.y=0;
  const shell=[n.Body,n.BodyUnderL,n.BodyUnderR,n.Rolltop];
  // The original front pocket stays fitted for every zipper layout.
  n.BodyUnderFront.visible=false;
  const straps=[n.Shoulder_L,n.Shoulder_R,n.Webbing_L,n.Webbing_R];
  const sides=[n.SidePocket_L,n.SidePocket_R];
  const panels=[...shell,n.FrontPocket,...sides];
  for(const o of [...panels,...straps,n.Handle,n.Closure]){o.material=o.material.clone();panelUV(o);}
  for(const o of Object.values(n)) if(o.isMesh){
    o.material.metalness=0;
    o.material.roughness=.82;
    o.material.side=T.DoubleSide;
  }
  const hardware=new T.MeshStandardMaterial({metalness:.68,roughness:.34});
  const web=new T.MeshStandardMaterial({roughness:.85});
  const dark=new T.MeshStandardMaterial({color:0x232733});
  const silver=new T.MeshStandardMaterial({color:0xdedede,metalness:.35});
  n.FrontZip.material=n.Buckle.material=hardware;
  function piece(parent,geometry,mat,x,y,z){
    const o=new T.Mesh(geometry,mat);
    o.position.set(x,y,z);parent.add(o);o.castShadow=true;
    return o;
  }
  const box=(parent,w,h,l,m,x,y,z)=>piece(parent,new RoundedBoxGeometry(w,h,l,3,.018),m,x,y,z);
  const text=patch(root,.48,.102,-.105,.775);
  const stickerGroup=new T.Group();root.add(stickerGroup);
  const symbol=patch(stickerGroup,.19,.19,-.595,.85);
  const extra=fitZip(root,n.FrontPocket,0,-.465,.68,.84);
  const vertical=fitZip(root,n.FrontPocket,.31,-.61,.24,.825,true);
  const reflect=box(root,.57,.038,.013,silver,0,-.73,.84);
  const hidden=box(root,.55,.022,.014,hardware,0,-.43,.032);
  const chest=box(root,.91,.086,.036,web,0,.16,-.77);
  box(chest,.12,.096,.055,dark,0,0,0);
  const cover=piece(root,new RoundedBoxGeometry(1.62,1.84,1.01,5,.22),new T.MeshStandardMaterial({
    color:0x649adb,transparent:true,opacity:.48,depthWrite:false
  }),0,-.064,.396);
  cover.castShadow=false;cover.renderOrder=3;
  const bottle=new T.Group();root.add(bottle);
  piece(bottle,new T.CylinderGeometry(.105,.107,.38,36),new T.MeshStandardMaterial({color:0x479bd5}),0,0,0);
  piece(bottle,new T.CylinderGeometry(.077,.077,.064,32),dark,0,.218,0);
  const usb=box(root,.062,.137,.095,dark.clone(),0,0,0);
  box(usb,.008,.064,.03,silver,.032,0,0);
  const zip=box(root,.02,.022,.36,hardware,0,0,0);
  box(zip,.026,.091,.024,hardware,0,-.04,.153);
  const net=piece(root,new T.PlaneGeometry(.31,.36,14,17),
    new T.MeshStandardMaterial({wireframe:true,side:T.DoubleSide}),0,0,0);
  net.rotation.y=Math.PI/2;

  // Deform across the original joins so changing widths leaves no open seams.
  const movable=[...shell,...straps,n.FrontPocket,n.FrontZip].map(o=>{
    const p=o.geometry.attributes.position;
    return {p,base:p.array.slice(),strap:straps.includes(o)};
  });
  let lastSize,lastWidth,lastFinish,lastShift;
  function resize(size,width,shift){
    if(size===lastSize && width===lastWidth&&shift===lastShift)return;lastShift=shift;
    lastSize=size;lastWidth=width;
    const smooth=T.MathUtils.smoothstep;
    for(const {p,base,strap} of movable){
      for(let i=0;i<p.count;i++){
        const x=base[i*3],y=base[i*3+1],z=base[i*3+2];
        const weight=smooth(z,.7,.778)*(1-smooth(Math.abs(y+.515),.31,.425));const front=weight*(size-1);
        const back=strap?smooth(-z,.06,.38)*(width-1):0;
        p.setXYZ(i,x+(x-Math.sign(x)*.43)*back,y+(y+.515)*front+weight*shift,z+.028*front);
      }
      p.needsUpdate=true;
    }
  }
  return d=>{
    if(lastFinish!==d.material){
      lastFinish=d.material;
      const canvas=!['Da PU','Chống nước'].includes(d.material),pu=d.material==='Da PU';
      for(const o of panels){
        const m=o.material;
        m.map=m.bumpMap=canvas?cotton:null;m.bumpScale=.05;
        Object.assign(m,canvas?{normalMap:null,roughnessMap:null}:pu?leather:waterproof);
        m.normalScale.setScalar(pu?1.05:.82);
        m.roughness=canvas ? .98 : pu ? .68 : .65;m.needsUpdate=true;
      }
    }
    for(const o of shell)o.material.color.set(d.body);
    for(const o of [...straps,n.Handle,n.Closure])o.material.color.set(d.straps);
    web.color.set(d.straps);hardware.color.set(d.metal);
    n.FrontPocket.material.color.set(d.accent);
    const base=['Da PU','Chống nước'].includes(d.material)?null:cotton;
    for(const o of shell)applyFabric(o.material,d,'body',base);
    for(const o of [...straps,n.Handle,n.Closure])applyFabric(o.material,d,'straps',base);
    applyFabric(n.FrontPocket.material,d,'accent',base);
    const f=T.MathUtils.clamp(d.frontPocketScale??1,.75,1.25);
    const shift=(d.frontShift??0)*.04;resize(f,d.strapWidthScale??1,shift);
    const fy=y=>-.515+(y+.515)*f+shift;
    stickerGroup.position.set(0,fy(-.595)+.595,.028*(f-1));
    extra.visible=['Hai tầng','Đa ngăn'].includes(d.zipperLayout);
    vertical.visible=['Dọc nhanh','Đa ngăn'].includes(d.zipperLayout);
    for(const o of [extra,vertical]){
      o.material.color.set(d.metal);
      o.scale.y=f;o.position.set(0,.515*(f-1)+shift,.028*(f-1));
    }
    reflect.position.set(0,fy(-.73),.844+.028*(f-1));
    reflect.visible=!!d.reflective;hidden.visible=!!d.backZip;
    chest.visible=!!d.chestStrap;cover.visible=!!d.rainCover;
    const ring=charm(d,root,.425);
    if(d.charmPos==='Đỉnh')ring.position.set(0,.265,.915);
    else ring.position.set(d.charmPos==='Phải'?.412:-.412,fy(-.337),.892);
    text(d.monogram.trim().toUpperCase(),d.ink);symbol(d.symbol,'#ffda68');
    for(const o of [bottle,usb,net,zip])o.visible=false;

    function side(sign,type,pos){
      const s=T.MathUtils.clamp(sign>0?d.rightScale:d.leftScale,.75,1.3);
      const color=sign>0?d.rightRGB:d.leftRGB;
      const channel=sign>0?'rightRGB':'leftRGB';if(d.swapSides)sign=-sign;
      const pocket=sides[sign>0?1:0];
      const y=pos==='Trên' ? .42-.37*s:pos==='Giữa'?-.205:-.84+.38*s;
      pocket.visible=['Túi bình nước','Túi lưới','Túi khóa kéo'].includes(type);
      // The fitted sleeve seals the cut exactly. Its backing shares the
      // seam, so draw that layer only when the sleeve moves or is removed.
      const backing=sign>0?n.BodyUnderR:n.BodyUnderL;
      backing.visible=!pocket.visible || s!==1 || pos==='Trên' || pos==='Giữa';
      pocket.material.color.set(color);applyFabric(pocket.material,d,channel,base);
      pocket.scale.set(1,s,1);pocket.position.y=y+.46*s;
      function place(o,x,dy){
        o.visible=true;o.position.set(sign*x,y+dy*s,.385);o.scale.set(sign,s,1);
      }
      if(type==='Túi bình nước'&&d.waterBottle)place(bottle,.615,.36);
      if(type==='Túi khóa kéo')place(zip,.768,.237);
      if(type==='Túi lưới'){net.material.color.set(d.straps);place(net,.77,.041)}
      if(type==='Cổng sạc USB'){usb.material.color.set(color);place(usb,.678,0)}
    }
    side(1,d.pocket,d.pocketPos);side(-1,d.leftPocket,d.leftPocketPos);
  };
}
