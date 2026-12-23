import {build} from 'esbuild';
import {schoolModel} from './school.mjs';
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('.',import.meta.url)));
const out='../../assets/laptop/';
for(const file of ['index','Mint']){
const result=await build({plugins:[{name:'choose-model',setup(api){
 if(file==='Mint')api.onLoad({filter:/Mint\.glb$/},async()=>({contents:await schoolModel(),loader:'binary'}));
 api.onResolve({filter:/laptop\.glb$/},()=>({path:fileURLToPath(new URL((file==='index'?'laptop':file)+'.glb',import.meta.url))}));
}}],absWorkingDir:process.cwd(),entryPoints:['viewer.js'],loader:{'.glb':'binary','.jpg':'dataurl','.png':'dataurl'},bundle:true,minify:true,target:'es2020',write:false,legalComments:'inline'});
fs.mkdirSync(out,{recursive:true});
fs.copyFileSync('node_modules/three/LICENSE',out+'THREE-LICENSE.txt');
fs.writeFileSync(out+file+'.html','<!doctype html><meta charset=utf-8><meta name="viewport" content="width=device-width,initial-scale=1"><style>html,body,canvas{margin:0;width:100%;height:100%;overflow:hidden;background:transparent}</style><body><script>'+result.outputFiles[0].text.replaceAll('</script','<\\/script')+'</script>');

}
