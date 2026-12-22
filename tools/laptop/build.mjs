import {build} from 'esbuild';
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('.',import.meta.url)));
const out='../../assets/laptop/';
const result=await build({absWorkingDir:process.cwd(),entryPoints:['viewer.js'],loader:{'.glb':'binary','.jpg':'dataurl','.png':'dataurl'},bundle:true,minify:true,target:'es2020',write:false,legalComments:'inline'});
fs.mkdirSync(out,{recursive:true});
fs.copyFileSync('node_modules/three/LICENSE',out+'THREE-LICENSE.txt');
fs.writeFileSync(out+'index.html','<!doctype html><meta charset=utf-8><meta name="viewport" content="width=device-width,initial-scale=1"><style>html,body,canvas{margin:0;width:100%;height:100%;overflow:hidden;background:transparent}</style><body><script>'+result.outputFiles[0].text.replaceAll('</script','<\\/script')+'</script>');
