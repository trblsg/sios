import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,copyFileSync,rmSync} from 'node:fs';
import {resolve} from 'node:path';
import {spawnSync} from 'node:child_process';
const names=['gnss-esw-0-5fdf0.bin','gnss-esw-1-78000.bin','gnss-esw-2-5fff0.bin'];
const offsets=[0x1abff0,0x1ac200,0x1abfe4],sizes=[528,25844,12];
const hash=b=>createHash('sha256').update(b).digest('hex');
const pin=readFileSync('firmware/gnss/SHA256SUMS','utf8').trim().split(/\r?\n/);
assert.equal(pin.length,3);
for(let i=0;i<3;i++)assert.match(pin[i],new RegExp('^[a-f0-9]{64}  '+names[i].replaceAll('.','\\.')+'$'));
const real=process.argv[2];
const data=real?readFileSync(real):Buffer.alloc(0x1ac200+25844);
if(!real){for(let i=0;i<data.length;i++)data[i]=(i*31+(i>>>9))&255;}
const sums=names.map((name,i)=>hash(data.subarray(offsets[i],offsets[i]+sizes[i]))+'  '+name);
if(real){
 assert.equal(hash(data),'f533a3fd8f9479323b07796052a755804ef3e69ac88450bd4143faed36a2360b');
 assert.deepEqual(sums,pin);
}
const tmp=mkdtempSync(resolve('tools','.p1559-fw-test-'));
const bash=process.env.BASH_PATH||'bash';
const norm=p=>p.replaceAll('\\','/');
try{
 const fw=resolve(tmp,'firmware/gnss'),src=resolve(tmp,'source'),tool=resolve(tmp,'tools/fetch-firmware.sh');
 mkdirSync(fw,{recursive:true});mkdirSync(src);mkdirSync(resolve(tmp,'tools'));
 copyFileSync('tools/fetch-firmware.sh',tool);writeFileSync(resolve(fw,'SHA256SUMS'),sums.join('\n')+'\n');writeFileSync(resolve(src,'gpsd'),data);
 function run(args,ok){
  const r=spawnSync(bash,[norm(tool),...args],{encoding:'utf8',env:process.env});
  if(r.error)throw r.error;
  assert.equal(r.status===0,ok,r.stdout+r.stderr);
 }
 run(['--offline','--from',norm(src)],true);
 for(let i=0;i<3;i++)assert.deepEqual(readFileSync(resolve(fw,names[i])),data.subarray(offsets[i],offsets[i]+sizes[i]));
 run(['--check'],true);
 writeFileSync(resolve(src,'gpsd'),Buffer.alloc(16));
 run(['--offline','--force','--from',norm(src)],false);
 run(['--check'],true); // existing good destinations preserved
 writeFileSync(resolve(fw,names[0]),Buffer.alloc(16));
 run(['--check'],false);
 console.log('PASS P1559 '+(real?'pinned vendor gpsd':'synthetic')+' actual offline fetch, lengths, SHA256 and failed replacement containment');
}finally{rmSync(tmp,{recursive:true,force:true});}
