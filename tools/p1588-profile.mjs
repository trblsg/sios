import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import {fileURLToPath} from 'node:url';
const schemas={
 phase:'at phase previous scope',burst:'at event load scope',
 'pc-summary':'phase at span samples unstable dropped irq_seen kept idle scope',
 pc:'phase at pid identity tid mode pc lr n cpus scope',
 'sys-total':'phase snapshot proc pid_first identity_first mixed calls returned cont errors sys_drop send send_drop recv recv_drop',
 sys:'phase snapshot proc metric code name calls ret cont err enoent eagain timed cpu_ticks wall_ticks cpu_bad',
 ipc:'phase snapshot proc dir id sender count error scope',
 'stack-summary':'phase snapshot proc ready reserved skip overhead_ticks scope',
 stack:'phase snapshot proc pid identity tid at code n repeat flags err frames',
 image:'pid identity at proc main main_size unslid uuid cache cache_size cache_uuid cache_valid scope'
};
const hexKeys=new Set('pc lr cpus flags main main_size unslid cache cache_size'.split(' '));
const stringKeys=new Set('scope proc name'.split(' '));
const h=x=>BigInt('0x'+x);
const hex=x=>x.toString(16);
const inRange=(a,b,s)=>a>=b&&a-b<s;
const identity=r=>r.pid+':'+r.identity;
function parseLine(line){
 const m=line.match(/\bp1588-([a-z-]+):\s+(.*)$/);
 if(!m||!schemas[m[1]])return null;
 const kind=m[1],r={kind};
 for(const field of m[2].trim().split(/\s+/)){
  const p=field.indexOf('=');if(p<1)throw Error('bad field');
  const k=field.slice(0,p),v=field.slice(p+1);
  if(Object.hasOwn(r,k))throw Error('duplicate field');
  if(!v||(!stringKeys.has(k)&&!(k==='frames'?/^[0-9a-f]+(?:,[0-9a-f]+)*$/i:k==='uuid'||k==='cache_uuid'?/^[0-9a-f]{32}$/i:hexKeys.has(k)?/^[0-9a-f]+$/i:/^-?\d+$/).test(v)))throw Error('bad value');
  r[k]=v;
 }
 const keys=schemas[kind].split(' ');
 if(keys.some(k=>!Object.hasOwn(r,k))||Object.keys(r).length!==keys.length+1)throw Error('incomplete or extra fields');
 if(kind==='stack'&&(r.frames.split(',').length!==Number(r.n)||Number(r.n)>10||Number(r.repeat)<1))throw Error('invalid frames');
 if(kind==='pc'&&!['0','1'].includes(r.mode))throw Error('invalid mode');
 return r;
}
function floorIndex(a,x,key=v=>v){let lo=0,hi=a.length;while(lo<hi){const mid=(lo+hi)>>1;if(key(a[mid])<=x)lo=mid+1;else hi=mid;}return lo-1;}
function label(img,offset){
 const off=Number(offset),starts=img.starts||[],symbols=img.symbols||[];
 const i=floorIndex(starts,off),j=floorIndex(symbols,off,v=>v[0]);
 if(i>=0){const start=starts[i],s=floorIndex(symbols,start,v=>v[0]);return {image:img.path,offset:hex(offset),functionStart:hex(BigInt(start)+h(img.base)),symbol:s>=0&&symbols[s][0]===start?symbols[s][1]:'sub_'+hex(BigInt(start)+h(img.base)),confidence:'function_start'};}
 return {image:img.path,offset:hex(offset),symbol:j>=0?symbols[j][1]:null,confidence:j>=0?'nearest_symbol_candidate':'image_only'};
}
export function parseProfile(lines,index=null){
 const rows=[],seen=new Set();let malformed=0,duplicates=0;
 for(const line of lines){try{const r=parseLine(line);if(!r)continue;const k=JSON.stringify(r);if(seen.has(k)){duplicates++;continue;}seen.add(k);rows.push(r);}catch{malformed++;}}
 const by=k=>rows.filter(r=>r.kind===k);
 const maps=new Map();
 for(const r of by('image')){if(r.identity==='0')continue;const k=identity(r),old=maps.get(k);if(old===null)continue;if(old&&['main','main_size','unslid','uuid','cache','cache_size','cache_uuid','cache_valid'].some(f=>old[f]!==r[f]))maps.set(k,null);else maps.set(k,r);}
 const ix=index?.version===1?index:null,cache=ix?.cache,imgs=cache?.images||[];
 function resolve(r,raw,kernel=false){
  const a=h(raw);
  if(kernel)return {address:raw,confidence:'kernel_unslid'};
  const m=maps.get(identity(r));
  if(!m)return {address:raw,confidence:'no_unique_task_map'};
  if(inRange(a,h(m.main),h(m.main_size))){
   const off=a-h(m.main),c=(ix?.mains||[]).filter(i=>i.uuid===m.uuid&&i.base===m.unslid&&i.size===m.main_size);
   return {address:raw,...(c.length===1?label(c[0],off):{image:m.proc,offset:hex(off),confidence:'runtime_main_only'})};
  }
  if(m.cache_valid==='1'&&inRange(a,h(m.cache),h(m.cache_size))){
   if(!cache||cache.uuid!==m.cache_uuid)return {address:raw,offset:hex(a-h(m.cache)),confidence:'cache_uuid_unmatched'};
   const u=h(cache.base)+a-h(m.cache),i=floorIndex(imgs,u,v=>h(v.base));
   if(i>=0&&inRange(u,h(imgs[i].base),h(imgs[i].size)))return {address:raw,unslid:hex(u),...label(imgs[i],u-h(imgs[i].base))};
   return {address:raw,unslid:hex(u),confidence:'cache_image_unresolved'};
  }
  return {address:raw,confidence:'outside_main_and_cache'};
 }
 const stacks=by('stack').map(r=>({...r,resolved:r.frames.split(',').map(a=>resolve(r,a))}));
 const pc=by('pc').map(r=>({...r,resolvedPC:resolve(r,r.pc,r.mode==='1'),resolvedLR:resolve(r,r.lr,r.mode==='1')}));
 const unique=new Map();
 for(const r of stacks){const k=[r.phase,r.pid,r.identity,r.tid,r.at,r.code,r.frames].join(':');const old=unique.get(k);if(!old||BigInt(r.repeat)>BigInt(old.repeat))unique.set(k,r);}
 const folded=new Map();
 const clean=s=>String(s).replace(/[;\r\n]/g,'_');
 for(const r of unique.values()){
  const key=[r.proc,'syscall_'+r.code,...r.resolved.slice().reverse().map(a=>clean((a.image||a.confidence)+':'+(a.confidence==='function_start'?a.symbol:a.offset||a.address)))].map(clean).join(';');
  folded.set(key,(folded.get(key)||0n)+BigInt(r.repeat));
 }
 return {version:1,scope:'sampled_syscall_cpu_and_wall_irq_biased_pc_not_cpu_flame',indexStatus:cache?.status||'MISSING',malformed,duplicates,phases:by('phase'),bursts:by('burst'),images:by('image'),totals:by('sys-total'),syscalls:by('sys'),ipc:by('ipc'),stackCoverage:by('stack-summary'),pcCoverage:by('pc-summary'),pc,stacks,folded:[...folded].map(([k,v])=>k+' '+v).join('\n')};
}
if(process.argv[1]&&path.resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 const [log,out,indexPath]=process.argv.slice(2);if(!log||!out)throw Error('usage: p1588-profile.mjs serial.log outdir [index.gz]');
 let index=null,indexError=null;if(indexPath)try{index=JSON.parse(zlib.gunzipSync(fs.readFileSync(indexPath)));}catch(e){indexError=e.message;}
 const r=parseProfile(fs.readFileSync(log,'utf8').split(/\r?\n/),index);const folded=r.folded;delete r.folded;r.indexError=indexError;
 fs.writeFileSync(path.join(out,'cpu-profile.json'),JSON.stringify(r,null,2));fs.writeFileSync(path.join(out,'syscall-stacks.folded'),folded+(folded?'\n':''));
 console.log('P1588 profile: syscall rows='+r.syscalls.length+' IPC='+r.ipc.length+' PC='+r.pc.length+' stacks='+r.stacks.length+' malformed='+r.malformed+' index='+r.indexStatus);
}
