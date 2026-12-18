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
 image:'pid identity at proc main main_size unslid uuid cache cache_size cache_uuid cache_valid scope',
 module:'pid identity at base size unslid uuid module scope',
 edge:'event at receiver identity sender id pre scope',
 'edge-summary':'event crossing before after unstable dropped scope',
 path:'phase snapshot proc class calls scope',
 hid:'at pid op numeric exact value scope',
 main:'pid identity at proc main main_size unslid uuid scope',
 'cache-map':'pid identity at cache cache_size cache_uuid cache_valid scope',
 'user-cache':'pid at enabled calls eligible hit miss shadow mismatch bypass reason',
 'edge-group':'event crossing receiver sender pre count dropped scope',
 username:'at pid enabled calls eligible hit miss confirmed refused observer low_uid other_uid contention reason',
 event:'event at work load mask scope',
 libinfo:'pid identity at valid l1 status scope',
 registration:'pid at_us inserted skipped overflow scope',
 backend:'pid at sampled root system mobile other nulls esrch othererr reason scope',
 skeleton:'kept skipped legacy pre_errno post_errno same scope',
 store:'at stage item valid errno open_errno mode mobile_owner mobile_group same changed fs protect_errno protect attr_errno attr scope',
 fs:'phase snapshot proc code name calls errors denied unsupported invalid io scope',
 early:'item exists errno open_errno mode mobile_owner mobile_group protect_errno protect attr_errno attr returned_errno returned_mask returned_valid returned_class scope',
 bin:'phase snapshot category k0 k1 k2 k3 k4 k5 calls errors unsupported invalid noattr noent notty denied other scope',
 'bin-summary':'phase snapshot category calls printed omitted dropped scope',
 scratch:'gate_errno gateclass mkdir_errno create_errno reopen_errno get_errno class dirclass strict_errno returned_errno bulk_errno strong_set_errno strong_create_errno cleanup scope',
 'wake-pc':'at wake load big_mc little_mc left scope',
 stage:'at big little age_ms fresh big_khz little_khz big_mhz little_mhz big_load little_load floor_state floor_guard refs scope',
 ufs:'at req native loader writes read_ticks write_ticks flags inflight last_io scope',
 bus:'at sample valid mif int intcam cam disp aud scope',
 'idle-window':'slot at begin end closed reason scope',
 'idle-core':'slot cpu phys_valid phys wfi wfi_ticks irq timer_irq timer_service setpop scope',
 'cpu-burst':'at prior span ticks count shown scope',
 'cpu-top':'at pid proc ticks identity scope',
 'name-cache':'at calls reused scope',
 'hid-ready':'at pid client scope',
 timer:'slot cpu idle queue running none early overdue lt100us lt500us lt1ms lt5ms ge5ms scope',
 callback:'slot cpu layer func count scope',
 'callback-summary':'slot cpu layer count printed dropped scope',
 cmu:'slot at error valid busc bus1 disp mif_pll ddrphy2x fsys0 scope',
 'gnss-wait':'saved scope',
 hsi:'at pa calls bytes polls stop_polls ticks errors saved scope',
 'hsi-summary':'at dropped scope',
 spi:'at calls bytes polls saved ticks errors scope',
 'idle-refuse':'slot at reasons scope',
 'idle-skip':'slot at reasons scope',
 wait:'slot cpu tid owner pid site arms expires stale short_arms zero_leeway scope',
 'wait-coverage':'slot cpu arms expires stale printed printed_arms drop_arms drop_expire scope',
 usb:'at slow fast restore scope',
 'touch-wait':'at sleeps stop_sleeps scope',
 'camera-wait':'at stop_sleeps scope',
 'spi-bus':'at pa calls bytes polls saved ticks errors scope',
 'spi-coverage':'at dropped scope',
 bt:'at attaches fallbacks polls waits scope',
 haptic:'at waits fast wakes scope',
 wifi:'at worker_wait slow scope',
 abox:'at pauses waits resumes scope',
 shub:'at yields gnss_waits scope',
 lx:'tid name entry scope',
 'ownerless-bt':'at waits wakes timeouts scope',
 ticker:'at waits due wakes faults scope',
 touch:'at slow fast scope',
 net:'at slow scope',
 'hub-spi':'at empty final_saved scope',
 'shub-irq':'at irqs waits timeouts missed fallbacks flow_sleeps admissions qualified scope',
 'usb-admission':'at mid last scope',
 'usb-deny':'at bit count scope',
 'wifi8':'at slow scope',
 'hid-bundle':'bundle_present scope',
 'hid-rates':'motion other scope',
 'gnss':'phase_ms period_ms scope',
 'shub-requal':'at boundary retry hard last_at deadline flags scope',
 'usb-stall':'at stalled mid bytes_in events backlog flags scope',
 'spi-gaps':'at gaps gap_ticks scope',
 'hid-client':'type attrs created scope',
 'mag-notify':'type dictionary keys scope',
 'shub-rearm':'at pre post pending_low clean scope',
 'wait-total':'slot begin closed reason cpumask arms expires stale drop_arms drop_expire scope',
 'path-repeat':'phase snapshot seen sampled retained distinct top cls dropped scope',
 'fs-result':'phase snapshot code calls noattr noent other restart scope',
 'xattr-repeat':'phase snapshot seen sampled retained distinct top cls errors noattr top_noattr dropped scope'
};
const hexKeys=new Set('pc lr cpus flags func pa site entry main main_size unslid cache cache_size base size mask'.split(' '));
const stringKeys=new Set('scope proc name module class op reason status'.split(' '));
const h=x=>BigInt('0x'+x);
const hex=x=>x.toString(16);
const inRange=(a,b,s)=>a>=b&&a-b<s;
const identity=r=>r.pid+':'+r.identity;
function parseLine(line){
 const m=line.match(/\bp(?:158[89]|159[0123456789]|160[01234])-([a-z-]+):\s+(.*)$/);
 if(!m||!schemas[m[1]])return null;
 const kind=line.includes('p1601-bt:')?'ownerless-bt':line.includes('p1601-spi:')?'hub-spi':line.includes('p1602-shub:')?'shub-irq':line.includes('p1602-usb:')?'usb-admission':line.includes('p1602-wifi:')?'wifi8':line.includes('p1602-hid:')?'hid-bundle':line.includes('p1603-shub:')?'shub-requal':line.includes('p1603-usb:')?'usb-stall':line.includes('p1603-spi:')?'spi-gaps':m[1],r={kind};
 for(const field of m[2].trim().split(/\s+/)){
  const p=field.indexOf('=');if(p<1)throw Error('bad field');
  const k=field.slice(0,p),v=field.slice(p+1);
  if(Object.hasOwn(r,k))throw Error('duplicate field');
  if(!v||(!stringKeys.has(k)&&!(k==='frames'?/^[0-9a-f]+(?:,[0-9a-f]+)*$/i:k==='uuid'||k==='cache_uuid'?/^[0-9a-f]{32}$/i:hexKeys.has(k)?/^[0-9a-f]+$/i:/^-?\d+$/).test(v)))throw Error('bad value');
  r[k]=v;
 }
 const keys=schemas[kind].split(' ');if(kind==='sys'&&Object.hasOwn(r,'esrch'))keys.push('esrch');
 if(keys.some(k=>!Object.hasOwn(r,k))||Object.keys(r).length!==keys.length+1)throw Error('incomplete or extra fields');
 if(kind==='stack'&&(r.frames.split(',').length!==Number(r.n)||Number(r.n)>10||Number(r.repeat)<1))throw Error('invalid frames');
 if(kind==='pc'&&!['0','1'].includes(r.mode))throw Error('invalid mode');
 return r;
}
function floorIndex(a,x,key=v=>v){let lo=0,hi=a.length;while(lo<hi){const mid=(lo+hi)>>1;if(key(a[mid])<=x)lo=mid+1;else hi=mid;}return lo-1;}
function label(img,offset){
 const off=Number(offset),starts=img.starts||[],symbols=[...(img.symbols||[]),...(img.exports||[])].sort((a,b)=>a[0]-b[0]);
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
 // Join the split main/cache witnesses independently. A corrupted or
 // conflicting cache row never invalidates an otherwise exact main map.
 function collect(kind,fields){
  const result=new Map();
  for(const r of by(kind)){
   if(r.identity==='0')continue;
   const k=identity(r),old=result.get(k);
   if(old===null)continue;
   if(old&&fields.some(f=>old[f]!==r[f]))result.set(k,null);else result.set(k,r);
  }
  return result;
 }
 const mainRows=collect('main',['main','main_size','unslid','uuid']);
 const cacheRows=collect('cache-map',['cache','cache_size','cache_uuid','cache_valid']);
 for(const k of new Set([...mainRows.keys(),...cacheRows.keys()])){
  const a=mainRows.get(k),b=cacheRows.get(k);
  maps.set(k,{main:'0',main_size:'0',unslid:'0',uuid:'0'.repeat(32),proc:'unknown',
   cache:'0',cache_size:'0',cache_uuid:'0'.repeat(32),cache_valid:'0',...a,...b});
 }
 const ix=index?.version===1?index:null,cache=ix?.cache,imgs=cache?.images||[];
 const commit=ix?.kernel?.commit;
 const banners=[...new Set(lines.flatMap(l=>[...l.matchAll(/hakios_kver=\S*?-g([0-9a-f]{7,40})(?=\s|$)/g)].map(m=>m[1])))];
 const kernel=commit&&banners.length===1&&commit.startsWith(banners[0])?ix.kernel:null;
 const mods=new Map();
 for(const m of by('module')){
  const k=identity(m);if(!mods.has(k))mods.set(k,[]);mods.get(k).push(m);
 }
 function resolve(r,raw,kernelMode=false){
  const a=h(raw);
  if(kernelMode){
   if(!kernel)return {address:raw,confidence:'kernel_unslid'};
   const sec=(kernel.sections||[]).find(v=>inRange(a,h(v[2]),h(v[3])));
   if(!sec)return {address:raw,confidence:'kernel_outside_exec'};
   const i=floorIndex(kernel.symbols,a,v=>h(v[0]));
   if(i>=0&&inRange(h(kernel.symbols[i][0]),h(sec[2]),h(sec[3])))return {address:raw,image:'XNU',symbol:kernel.symbols[i][1],offset:hex(a-h(kernel.symbols[i][0])),confidence:'kernel_nearest_symbol_candidate'};
   return {address:raw,confidence:'kernel_no_symbol'};
  }
  const m=maps.get(identity(r));
  if(m&&inRange(a,h(m.main),h(m.main_size))){
   const off=a-h(m.main),c=(ix?.mains||[]).filter(i=>i.uuid===m.uuid&&i.base===m.unslid&&i.size===m.main_size);
   return {address:raw,...(c.length===1?label(c[0],off):{image:m.proc,offset:hex(off),confidence:'runtime_main_only'})};
  }
  if(m&&m.cache_valid==='1'&&inRange(a,h(m.cache),h(m.cache_size))){
   if(!cache||cache.uuid!==m.cache_uuid)return {address:raw,offset:hex(a-h(m.cache)),confidence:'cache_uuid_unmatched'};
   const u=h(cache.base)+a-h(m.cache),i=floorIndex(imgs,u,v=>h(v.base));
   if(i>=0&&inRange(u,h(imgs[i].base),h(imgs[i].size)))return {address:raw,unslid:hex(u),...label(imgs[i],u-h(imgs[i].base))};
   return {address:raw,unslid:hex(u),confidence:'cache_image_unresolved'};
  }
  const candidates=(mods.get(identity(r))||[]).filter(v=>inRange(a,h(v.base),h(v.size)));
  // No removal witness: repeated or overlapping mappings are deliberately
  // refused, and a mapping must exist before the sample/dump timestamp.
  if(candidates.length===1&&BigInt(candidates[0].at)<=BigInt(r.at)){
   const v=candidates[0],off=a-h(v.base),matches=[...(ix?.mains||[]),...(ix?.modules||[])].filter(i=>i.uuid===v.uuid&&i.base===v.unslid&&i.size===v.size);
   return {address:raw,...(matches.length===1?label(matches[0],off):{image:v.module,offset:hex(off),confidence:'runtime_module_candidate'}),moduleLifetime:'add_only_no_unload_witness'};
  }
  return {address:raw,confidence:candidates.length>1?'ambiguous_module_range':m?'outside_main_and_cache':'no_unique_task_map'};
 }
 // First-throw stack is materially different from the later abort stack.
 // Refuse to infer an executable slide from a different PID. The optional
 // same-boot shared-cache witness is explicitly weaker than a task map.
 const uiModeThrows=[];
 for(let j=0;j<lines.length&&uiModeThrows.length<4;j++){
  const ex=lines[j].match(/backboardd\[(\d+):(\d+)\].*Terminating app due to uncaught exception .*NSNull applyUIMode:/);
  if(!ex)continue;
  const near=lines.slice(j+1,j+10),head=near.findIndex(l=>l.includes('First throw call stack:'));
  const stack=head>=0?near[head+1]?.trim().match(/^\((0x[0-9a-f]+(?:\s+0x[0-9a-f]+){0,31})\)$/i):null;
  if(!stack)continue;
  const pid=ex[1],tid=ex[2],frames=stack[1].split(/\s+/).map(a=>a.slice(2));
  const candidates=[...maps.entries()].filter(([k,v])=>v&&k.startsWith(pid+':')&&v.proc==='backboardd'&&v.main!=='0');
  const prior=lines.slice(0,j).filter(l=>l.includes('p1590-main: pid='+pid+' '));
  const unique=candidates.length===1&&prior.some(l=>l.includes('identity='+candidates[0][1].identity+' '))?candidates[0][1]:null;
  const witness=lines.slice(j+1,j+48).map(l=>l.match(new RegExp('userabort: backboardd\\['+pid+'\\] aborts, shared cache slide 0x([0-9a-f]+)','i'))).find(Boolean);
  const slide=witness?h(witness[1]):null;
  const shared=kernel&&cache&&slide!==null&&[...maps.values()].some(m=>m&&m.cache_valid==='1'&&m.cache_uuid===cache.uuid&&h(m.cache)===h(cache.base)+slide);
  const resolved=frames.map(raw=>{
   if(unique)return {...resolve(unique,raw),provenance:'same_pid_prior_main_map'};
   if(shared){
    const a=h(raw),u=a-slide,i=floorIndex(imgs,u,v=>h(v.base));
    if(i>=0&&inRange(u,h(imgs[i].base),h(imgs[i].size)))return {address:raw,unslid:hex(u),...label(imgs[i],u-h(imgs[i].base)),provenance:'same_boot_cache_slide_not_task_map'};
   }
   return {address:raw,confidence:'no_unique_task_map'};
  });
  const bb=unique?(ix?.mains||[]).filter(m=>m.uuid===unique.uuid&&m.base===unique.unslid&&m.size===unique.main_size&&m.p1597Callsites):[];
  uiModeThrows.push({pid,tid,selector:'applyUIMode:',frames:resolved,callsiteWitness:bb.length===1?{uuid:bb[0].uuid,callsites:bb[0].p1597Callsites,functions:bb[0].p1597Functions,scope:'static_call_graph_not_receiver'}:null,scope:'first_throw_not_abort_stack'});
 }
 const stacks=by('stack').map(r=>({...r,resolved:r.frames.split(',').map(a=>resolve(r,a))}));
 const pc=by('pc').map(r=>({...r,resolvedPC:resolve(r,r.pc,r.mode==='1'),resolvedLR:resolve(r,r.lr,r.mode==='1')}));
 // Static evidence only on a resolved frame with exact task cache UUID; no receiver/semantic inference.
 const posterStatic=[];const witnessKeys=new Set();
 for(const r of stacks.filter(r=>r.proc==='PosterBoard'))for(const f of r.resolved){
  const m=maps.get(identity(r));if(!m||m.cache_valid!=='1'||m.cache_uuid!==cache?.uuid||!f.unslid||!f.offset)continue;
  const img=imgs.find(i=>i.path===f.image&&['9c2136c2e64031c98b01dee1a4e3926a','4ebc9e886226357bb30f513fb25503a0'].includes(i.uuid));if(!img)continue;
  const site=img.p1590Callsites?.find(s=>s.offset===f.offset),fun=img.p1592Functions?.find(s=>f.functionStart&&h(s.offset)+h(img.base)===h(f.functionStart));
  if(!site&&!fun)continue;const key=[r.phase,r.pid,r.identity,r.code,img.uuid,f.offset].join(':');if(witnessKeys.has(key))continue;witnessKeys.add(key);
  posterStatic.push({phase:r.phase,pid:r.pid,identity:r.identity,code:r.code,image:img.path,uuid:img.uuid,offset:f.offset,site:site||null,function:fun||null,scope:'static_call_graph_not_runtime_receiver'});
 }
 const idleRates=by('idle-window').map(w=>{
  const cores=by('idle-core').filter(c=>c.slot===w.slot),owners=by('wait-total').filter(c=>c.slot===w.slot&&c.begin===w.begin&&c.closed===w.closed);
  const span=BigInt(w.closed)-BigInt(w.begin),valid=span>0n&&cores.length===8&&new Set(cores.map(c=>c.cpu)).size===8;
  const seconds=span>0n?Number(span)/26000000:null;
  return {slot:w.slot,seconds,complete:w.reason==='0'&&BigInt(w.closed)>=BigInt(w.end),timerIrqPerSecond:valid?cores.reduce((n,c)=>n+Number(c.timer_irq),0)/seconds:null,ownerExpiresPerSecond:seconds&&owners.length===1?Number(owners[0].expires)/seconds:null,ownerCoverage:owners.length===1?'RETAINED_AGGREGATE_NOT_ALL_EXPIRES':'UNAVAILABLE',scope:'closed_window_not_equal_workload'};
 });
 const magDemand=lines.flatMap(l=>{const m=l.match(/p1554-demand: type=3 interval_us=(-?\d+) desired=(\d+) queued=(\d+) accepted=(\d+) failures=(\d+) scope=callback_not_subscriber_count/);return m?[{intervalUs:m[1],desired:m[2],queued:m[3],accepted:m[4],failures:m[5],state:m[1]==='-1'?'UNKNOWN':m[1]==='0'?'EXPLICIT_ZERO':'REQUESTED'}]:[];});
 const chargeGuard=lines.flatMap(l=>{const m=l.match(/p1569-source: at=(\d+) guard=(\d+) why=(\d+) stable=(\d+) bc=([0-9a-f]{2}) cc=([0-9a-f]{2})\/([0-9a-f]{2}) pd=([0-9a-f]{2}) pd_valid=([01]) wired=([01]) path=(\d+) bc_epoch=(\d+) cc_epoch=(\d+) irq_epoch=(\d+) usb=(\d+) scope=existing_snapshot_no_permission/);return m?[{at:m[1],guard:m[2],why:m[3],stable:m[4],bc:m[5],cc0:m[6],cc1:m[7],path:m[11],ccEpoch:m[13],irqEpoch:m[14],scope:'existing_snapshot_no_permission'}]:[];});
 const unique=new Map();
 for(const r of stacks){const k=[r.phase,r.pid,r.identity,r.tid,r.at,r.code,r.frames].join(':');const old=unique.get(k);if(!old||BigInt(r.repeat)>BigInt(old.repeat))unique.set(k,r);}
 const folded=new Map();
 const clean=s=>String(s).replace(/[;\r\n]/g,'_');
 for(const r of unique.values()){
  const key=[r.proc,'syscall_'+r.code,...r.resolved.slice().reverse().map(a=>clean((a.image||a.confidence)+':'+(a.confidence==='function_start'?a.symbol:a.offset||a.address)))].map(clean).join(';');
  folded.set(key,(folded.get(key)||0n)+BigInt(r.repeat));
 }
 return {version:1,scope:'sampled_syscall_cpu_and_wall_irq_biased_pc_not_cpu_flame',indexStatus:cache?.status||'MISSING',malformed,duplicates,phases:by('phase'),bursts:by('burst'),images:by('image'),mainMaps:by('main'),cacheMaps:by('cache-map'),usernameCache:by('user-cache'),usernameTrial:by('username'),posterEvents:by('event'),libinfoPolicy:by('libinfo'),metalRegistration:by('registration'),nativeBackend:by('backend'),bootSkeleton:by('skeleton'),posterStore:by('store'),posterFs:by('fs'),earlyStore:by('early'),fsBins:by('bin'),fsCoverage:by('bin-summary'),classDScratch:by('scratch'),wakePc:by('wake-pc'),thermalStages:by('stage'),ufsStages:by('ufs'),busStages:by('bus'),idleWindows:by('idle-window'),idleCores:by('idle-core'),cpuBursts:by('cpu-burst'),cpuTop:by('cpu-top'),nameCache:by('name-cache'),hidReady:by('hid-ready'),uiModeThrows,timerReasons:by('timer'),timerCallbacks:by('callback').map(r=>({...r,resolved:resolve(r,r.func,true)})),timerCoverage:by('callback-summary'),cmuLeaves:by('cmu'),gnssWaiting:by('gnss-wait'),hsiBus:by('hsi'),hsiCoverage:by('hsi-summary'),spiBus:by('spi'),idleRefusals:by('idle-refuse'),idleSkipped:by('idle-skip'),waitOwners:by('wait').map(r=>({...r,resolvedSite:r.site!=='0'&&r.pid==='0'?resolve(r,r.site,true):null})),waitCoverage:by('wait-coverage'),usbCadence:by('usb'),touchWait:by('touch-wait'),cameraWait:by('camera-wait'),spiControllers:by('spi-bus'),spiControllerCoverage:by('spi-coverage'),btIdle:by('bt'),hapticIdle:by('haptic'),wifiIdle:by('wifi'),aboxIdle:by('abox'),shubIdle:by('shub'),lxWorkers:by('lx').map(r=>({...r,resolvedEntry:resolve(r,r.entry,true)})),ownerlessBt:by('ownerless-bt'),wifiTicker:by('ticker'),touchCadence:by('touch'),netCadence:by('net'),hubSpi:by('hub-spi'),shubIrq:by('shub-irq'),usbAdmission:by('usb-admission'),usbDenials:by('usb-deny'),wifi8:by('wifi8'),hidBundle:by('hid-bundle'),hidRates:by('hid-rates'),gnssPhase:by('gnss'),shubRequal:by('shub-requal'),usbStall:by('usb-stall'),spiGaps:by('spi-gaps'),hidClient:by('hid-client'),magNotify:by('mag-notify'),shubRearm:by('shub-rearm'),waitTotals:by('wait-total'),pathRepeat:by('path-repeat'),fsResults:by('fs-result'),xattrRepeat:by('xattr-repeat'),posterStatic,idleRates,magDemand,chargeGuard,edgeGroups:by('edge-group'),modules:by('module'),edges:by('edge'),edgeCoverage:by('edge-summary'),paths:by('path'),hid:by('hid'),kernelIndex:kernel?'COMMIT_MATCHED':'UNVERIFIED_OR_MISSING',totals:by('sys-total'),syscalls:by('sys'),ipc:by('ipc'),stackCoverage:by('stack-summary'),pcCoverage:by('pc-summary'),pc,stacks,folded:[...folded].map(([k,v])=>k+' '+v).join('\n')};
}
if(process.argv[1]&&path.resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 const [log,out,indexPath]=process.argv.slice(2);if(!log||!out)throw Error('usage: p1604-profile.mjs serial.log outdir [index.gz]');
 let index=null,indexError=null;if(indexPath)try{index=JSON.parse(zlib.gunzipSync(fs.readFileSync(indexPath)));}catch(e){indexError=e.message;}
 const r=parseProfile(fs.readFileSync(log,'utf8').split(/\r?\n/),index);const folded=r.folded;delete r.folded;r.indexError=indexError;
 fs.writeFileSync(path.join(out,'cpu-profile.json'),JSON.stringify(r,null,2));fs.writeFileSync(path.join(out,'syscall-stacks.folded'),folded+(folded?'\n':''));
 console.log('P1604 profile: syscall rows='+r.syscalls.length+' IPC='+r.ipc.length+' PC='+r.pc.length+' stacks='+r.stacks.length+' malformed='+r.malformed+' index='+r.indexStatus);
}
