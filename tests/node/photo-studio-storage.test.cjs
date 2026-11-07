const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const vm=require('node:vm');
const script=fs.readFileSync('txData/server/resources/volia/server/features/admin/photo-studio-capture-storage.js','utf8');
test('large photo scenarios append one ordered record per image, remain valid JSON and roll back IO errors',()=>{
 const directory=fs.mkdtempSync(path.join(os.tmpdir(),'volia-photos-'));
 const registered={};let bytes=0,fail=false;
 const nativeFs=new Proxy(fs,{get(target,key){
  if(key==='writeSync')return (...args)=>{
   if(fail){fail=false;throw new Error('disk failure')}
   bytes+=args[3];return target.writeSync(...args);
  };
  return target[key];
 }});
 const context=vm.createContext({Buffer,process,require:id=>id==='node:fs'?nativeFs:require(id),
  GetCurrentResourceName:()=> 'volia',GetResourcePath:()=>directory});
 context.global=context;context.exports=(name,fn)=>registered[name]=fn;
 vm.runInContext(script,context);
 const image=Buffer.alloc(64);image.write('RIFF');image.write('WEBP',8);
 const dataUrl='data:image/webp;base64,'+image.toString('base64');
 const record=id=>JSON.stringify({id,metadata:{asset:{drawable:1,texture:2}},image:`images/${id}.webp`});
 const manifest=()=>JSON.parse(fs.readFileSync(path.join(directory,'captures/top_male/manifest.json'),'utf8'));
 try{
  assert.equal(registered.clearPhotoStudioScenario('top_male'),true);
  assert.equal(manifest().items.length,0);
  for(let i=0;i<1201;i++)registered.writePhotoStudioBatchCapture('top_male',`d${i}`,dataUrl,record(`d${i}`));
  const items=manifest().items;
  assert.equal(items.length,1201);assert.equal(items[0].id,'d0');assert.equal(items.at(-1).id,'d1200');
  assert.ok(bytes<1201*200,'Append work is linear in new metadata, not total previous manifest size');
  assert.throws(()=>registered.writePhotoStudioBatchCapture('top_male','d1',dataUrl,record('d1')));
  fail=true;
  assert.throws(()=>registered.writePhotoStudioBatchCapture('top_male','retry',dataUrl,record('retry')),/disk failure/);
  assert.equal(manifest().items.length,1201);
  assert.equal(fs.existsSync(path.join(directory,'captures/top_male/images/retry.webp')),false);
  assert.equal(registered.writePhotoStudioBatchCapture('top_male','retry',dataUrl,record('retry')),true);
  assert.equal(manifest().items.length,1202);
  assert.throws(()=>registered.clearPhotoStudioScenario('../escape'));
  registered.clearPhotoStudioScenario('top_male');assert.equal(manifest().items.length,0);
 }finally{fs.rmSync(directory,{recursive:true,force:true})}
});
