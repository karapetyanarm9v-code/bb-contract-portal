const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
// Use BB Mod Lab's existing, MIT-licensed Squirrel WASM runtime and bridge.
const lab=process.env.BB_MOD_LAB_PATH;
if(!lab)throw Error('Set BB_MOD_LAB_PATH to a local clone of https://github.com/karapetyanarm9v-code/bb-mod-lab');
global.fetch=async p=>new Response(fs.readFileSync(path.join(lab,'dist',p)));
const {processMessage}=require(path.resolve(lab,'dist/sq-worker.js'));
const files=['scripts/!mods_preload/mod_art_contract_teleport.nut','scripts/mods/art_contract_teleport/portal.nut'].map(p=>({path:p,text:fs.readFileSync(path.basename(p),'utf8')}));
async function exec(data){let done;await processMessage(data,r=>{if(r.done)done=r});assert(done);return done;}
(async()=>{let c=await exec({type:'compile',files});assert.equal(c.passes,2,JSON.stringify(c));assert.equal(c.failures.length,0);console.log('PASS both Squirrel sources compile');let count=0;for(let test of ['test_portal','test_registration']){const fixture=fs.readFileSync(test+'.nut','utf8');const r=await exec({type:'fixture',files,fixture});console.log(r.out);assert.equal(r.rc,0,r.error||r.out);count+=(r.out.match(/\bPASS[ :]/g)||[]).length;}console.log('PASS '+count+' fixture checks');})().catch(e=>{console.error(e);process.exit(1)});
