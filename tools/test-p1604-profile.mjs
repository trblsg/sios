import assert from 'node:assert/strict';
import {parseProfile} from './p1604-profile.mjs';
const u='a'.repeat(32),v='b'.repeat(32);
const image='p1588-image: pid=42 identity=123 at=12 proc=locationd main=1000 main_size=1000 unslid=100 uuid='+u+' cache=4000 cache_size=3000 cache_uuid='+v+' cache_valid=1 scope=main_and_cache_only';
const stack='p1588-stack: phase=1 snapshot=500 proc=locationd pid=42 identity=123 tid=3 at=100 code=4 n=2 repeat=2 flags=0 err=0 frames=1024,4128';
const pc='p1588-pc: phase=1 at=500 pid=42 identity=123 tid=3 mode=1 pc=fffffff000001234 lr=fffffff000001000 n=2 cpus=3 scope=64byte_bin_representative_not_stack';
const ipc='p1588-ipc: phase=1 snapshot=500 proc=locationd dir=1 id=99 sender=12 count=10 error=0 scope=send_or_dequeued_receive_result';
const index={version:1,mains:[{uuid:u,base:'100',size:'1000',path:'locationd',starts:[32],symbols:[[32,'main_fn']]}],cache:{uuid:v,base:'10000',status:'INDEXED',images:[{base:'10100',size:'1000',path:'libxpc',starts:[32],symbols:[[32,'ipc_fn']]}]}};
let r=parseProfile([image,stack,stack,stack.replace('snapshot=500','snapshot=600'),pc,ipc,stack.replace('n=2','n=3')],index);
assert.equal(r.duplicates,1);assert.equal(r.malformed,1);
assert.equal(r.stacks[0].resolved[0].symbol,'main_fn');assert.equal(r.stacks[0].resolved[1].symbol,'ipc_fn');
assert.equal(r.pc[0].resolvedPC.confidence,'kernel_unslid');assert.equal(r.ipc[0].sender,'12');assert.match(r.folded,/ 2$/);
r=parseProfile([image,stack.replace('identity=123','identity=124')],index);assert.equal(r.stacks[0].resolved[0].confidence,'no_unique_task_map');
r=parseProfile([image,stack],{...index,cache:{...index.cache,uuid:u}});assert.equal(r.stacks[0].resolved[1].confidence,'cache_uuid_unmatched');
r=parseProfile([image,image.replace('main=1000','main=2000'),stack],index);assert.equal(r.stacks[0].resolved[0].confidence,'no_unique_task_map');
console.log('PASS P1588 parser identity, UUID, stack dedup, kernel address and IPC');

const mod='p1589-module: pid=42 identity=123 at=50 base=8000 size=1000 unslid=0 uuid='+u+' module=libtest.dylib scope=dyld_noncache_add';
const stackMod=stack.replace('1024,4128','1024,8024');
const edge='p1589-edge: event=4 at=88 receiver=42 identity=123 sender=7 id=78 pre=1 scope=dequeued_receive_not_activation';
const pathname='p1589-path: phase=1 snapshot=500 proc=locationd class=var_db calls=123 scope=successful_path_copy_not_lookup_result';
const hid='p1589-hid: at=88 pid=42 op=placement_read numeric=1 exact=1 value=1 scope=existing_property';
const commit='0123456789abcdef0123456789abcdef01234567';
const kernel={commit,sections:[['__TEXT_EXEC','__text','fffffff000001000','1000','hash']],symbols:[['fffffff000001000','_test_kernel']]};
const idx={...index,kernel,modules:[{path:'libtest.dylib',uuid:u,base:'0',size:'1000',starts:[32],exports:[[32,'_test_export']]}]};
r=parseProfile([image,mod,stackMod,edge,pathname,hid,pc,'hakios_kver=2.1.13-g01234567 bootargs'],idx);
assert.equal(r.malformed,0);assert.equal(r.stacks[0].resolved[1].symbol,'_test_export');
assert.equal(r.edges.length,1);assert.equal(r.paths.length,1);assert.equal(r.hid.length,1);
assert.equal(r.pc[0].resolvedPC.symbol,'_test_kernel');
assert.equal(r.kernelIndex,'COMMIT_MATCHED');
r=parseProfile([image,mod,mod.replace('at=50','at=60'),stackMod,pc],idx);
assert.equal(r.stacks[0].resolved[1].confidence,'ambiguous_module_range');
assert.equal(r.pc[0].resolvedPC.confidence,'kernel_unslid');
console.log('PASS P1589 module UUID, event edges, path classes, HID and verified kernel map');

const mainRow='p1590-main: pid=42 identity=123 at=12 proc=locationd main=1000 main_size=1000 unslid=100 uuid='+u+' scope=exec_header';
const cacheRow='p1590-cache-map: pid=42 identity=123 at=12 cache=4000 cache_size=3000 cache_uuid='+v+' cache_valid=1 scope=shared_cache';
const user='p1590-user-cache: pid=42 at=100 enabled=1 calls=16 eligible=16 hit=14 miss=2 shadow=1 mismatch=0 bypass=0 reason=hit';
const group='p1590-edge-group: event=4 crossing=88 receiver=42 sender=7 pre=1 count=15 dropped=0 scope=bounded_receive_not_cause';
r=parseProfile([mainRow,cacheRow,cacheRow,stack,user,group],index);
assert.equal(r.malformed,0);assert.equal(r.duplicates,1);assert.equal(r.stacks[0].resolved[0].symbol,'main_fn');assert.equal(r.stacks[0].resolved[1].symbol,'ipc_fn');
assert.equal(r.usernameCache[0].hit,'14');assert.equal(r.edgeGroups[0].count,'15');
r=parseProfile([mainRow,cacheRow,cacheRow.replace('cache=4000','cache=5000'),stack],index);
assert.equal(r.stacks[0].resolved[0].symbol,'main_fn');assert.equal(r.stacks[0].resolved[1].confidence,'outside_main_and_cache');
const mainModule='p1589-module: pid=42 identity=123 at=50 base=1000 size=1000 unslid=100 uuid='+u+' module=unknown scope=dyld_noncache_add';
r=parseProfile([mainModule,stack],index);assert.equal(r.stacks[0].resolved[0].symbol,'main_fn');assert.equal(r.stacks[0].resolved[1].confidence,'no_unique_task_map');
console.log('PASS P1590 independent main/cache, exact UUID module recovery, cache and IPC summaries');

const username='p1591-username: at=100 pid=42 enabled=0 calls=33 eligible=32 hit=0 miss=32 confirmed=0 refused=32 observer=32 low_uid=32 other_uid=0 contention=0 reason=circuit_breaker';
const reserved='p1591-event: event=3 at=88 work=21 load=90 mask=7 scope=poster_syscall_receive_delta';
r=parseProfile([username,reserved],index);
assert.equal(r.malformed,0);assert.equal(r.usernameTrial[0].miss,'32');assert.equal(r.usernameTrial[0].reason,'circuit_breaker');assert.equal(r.posterEvents[0].event,'3');
console.log('PASS P1591 username refusal and reserved Poster event evidence');

const libinfo='p1592-libinfo: pid=42 identity=123 at=100 valid=1 l1=1 status=observed scope=readonly_export_not_cache_hit';
const registration='p1592-registration: pid=116 at_us=379675467 inserted=506 skipped=200 overflow=0 scope=successful_selector_dedup';
r=parseProfile([libinfo,registration],index);
assert.equal(r.malformed,0);assert.equal(r.libinfoPolicy[0].l1,'1');assert.equal(r.metalRegistration[0].skipped,'200');
console.log('PASS P1592 native policy and Metal dedup evidence');

const backend='p1593-backend: pid=42 at=100 sampled=128 root=128 system=0 mobile=0 other=0 nulls=0 esrch=0 othererr=0 reason=sample_complete scope=exact_cf_return_sample_not_backend_selection';
const skeleton='p1593-skeleton: kept=1 skipped=100 legacy=2 pre_errno=0 post_errno=0 same=1 scope=before_launchd_fixed_store';
const store='p1593-store: at=110 stage=1 item=1 valid=1 errno=0 open_errno=0 mode=448 mobile_owner=1 mobile_group=1 same=0 changed=0 fs=1 protect_errno=45 protect=-1 attr_errno=45 attr=0 scope=fixed_dir_readonly_root_context';
const fsrow='p1593-fs: phase=1 snapshot=200 proc=PosterBoard code=220 name=getattrlist calls=100 errors=10 denied=1 unsupported=8 invalid=1 io=0 scope=actual_syscall_results_not_attr_key';
r=parseProfile([backend,skeleton,store,fsrow],index);
assert.equal(r.malformed,0);assert.equal(r.nativeBackend[0].root,'128');assert.equal(r.bootSkeleton[0].skipped,'100');assert.equal(r.posterStore[0].protect,'-1');assert.equal(r.posterFs[0].unsupported,'8');
console.log('PASS P1593 backend, kept directory and actual filesystem result evidence');

const early='p1594-early: item=1 exists=1 errno=0 open_errno=0 mode=448 mobile_owner=1 mobile_group=1 protect_errno=45 protect=-1 attr_errno=22 attr=0 returned_errno=0 returned_mask=2147483648 returned_valid=0 returned_class=0 scope=before_launchd_readonly_root';
const bin='p1594-bin: phase=1 snapshot=200 category=1 k0=63 k1=92 k2=0 k3=0 k4=0 k5=0 calls=1104 errors=1104 unsupported=1104 invalid=0 noattr=0 noent=0 notty=0 denied=0 other=0 scope=bounded_request_result';
const coverage='p1594-bin-summary: phase=1 snapshot=200 category=1 calls=1104 printed=1 omitted=0 dropped=0 scope=relaxed_aggregate_coverage';
r=parseProfile([early,bin,coverage],index);
assert.equal(r.malformed,0);assert.equal(r.earlyStore[0].returned_valid,'0');assert.equal(r.fsBins[0].k0,'63');assert.equal(r.fsBins[0].unsupported,'1104');assert.equal(r.fsCoverage[0].dropped,'0');
console.log('PASS P1594 exact early store, command/attribute result and coverage evidence');

const scratch='p1595-scratch: gate_errno=0 gateclass=4 mkdir_errno=0 create_errno=0 reopen_errno=0 get_errno=0 class=4 dirclass=4 strict_errno=0 returned_errno=0 bulk_errno=0 strong_set_errno=45 strong_create_errno=45 cleanup=0 scope=exclusive_empty_root_test_not_encryption';
const wake='p1595-wake-pc: at=10000000000 wake=9999999999 load=52 big_mc=65000 little_mc=63644 left=3 scope=existing_irq_ring_not_cause';
r=parseProfile([scratch,wake],index);
assert.equal(r.malformed,0);assert.equal(r.classDScratch[0].class,'4');assert.equal(r.classDScratch[0].strong_set_errno,'45');assert.equal(r.wakePc[0].left,'3');
console.log('PASS P1595 scratch and wake evidence');

const st96='p1596-stage: at=100 big=63000 little=61000 age_ms=400 fresh=1 big_khz=650000 little_khz=1053000 big_mhz=649 little_mhz=1048 big_load=20 little_load=0 floor_state=5 floor_guard=32 refs=0 scope=cached_governor_not_watts';
const idle96='p1596-idle-core: slot=1 cpu=0 phys_valid=0 phys=0 wfi=8 wfi_ticks=50000 irq=9 timer_irq=7 timer_service=4 setpop=6 scope=completed_intervals';
const name96='p1596-name-cache: at=100 calls=200 reused=100 scope=within_same_look';
r=parseProfile([st96,idle96,name96,'backboardd[18:269] *** Terminating app due to uncaught exception \'NSInvalidArgumentException\', reason: \'-[NSNull applyUIMode:]\'','*** First throw call stack:','(0x100f406a4 0x1e29bdf3c)'],index);
assert.equal(r.malformed,0);assert.equal(r.thermalStages[0].little_khz,'1053000');assert.equal(r.idleCores[0].wfi,'8');assert.equal(r.nameCache[0].reused,'100');assert.equal(r.uiModeThrows[0].frames[0].confidence,'no_unique_task_map');
console.log('PASS P1596 thermal, idle and first-throw refusal without task map');

const rows97=['p1597-timer: slot=2 cpu=3 idle=1 queue=8 running=2 none=3 early=4 overdue=5 lt100us=6 lt500us=7 lt1ms=8 lt5ms=9 ge5ms=10 scope=overlapping_reasons_programmed_bins','p1597-callback: slot=2 cpu=3 layer=0 func=fffffff007001234 count=17 scope=callback_not_irq','p1597-callback-summary: slot=2 cpu=3 layer=0 count=20 printed=17 dropped=2 scope=bounded_distinct_keys','p1597-cmu: slot=2 at=123 error=0 valid=63 busc=534000 bus1=400000 disp=400000 mif_pll=800000 ddrphy2x=800000 fsys0=200000 scope=stable_cmu_not_domain_opp','gnssd 11:23:45: p1597-gnss-wait: saved=7 scope=unchanged_starting_wait4s_no_fix'];
const rr97=parseProfile(rows97);
assert.equal(rr97.malformed,0);assert.equal(rr97.timerReasons[0].queue,'8');assert.equal(rr97.timerCallbacks[0].resolved.confidence,'kernel_unslid');assert.equal(rr97.timerCoverage[0].dropped,'2');assert.equal(rr97.cmuLeaves[0].valid,'63');assert.equal(rr97.gnssWaiting[0].saved,'7');
console.log('PASS P1597 timer reasons, callback identity refusal, CMU and GNSS rows');

const rows98=['p1598-hsi: at=123 pa=10470000 calls=4 bytes=8 polls=10 stop_polls=2 ticks=500 errors=0 saved=2 scope=cumulative_wall_not_cpu','p1598-hsi-summary: at=123 dropped=0 scope=bounded_controller_keys','p1598-spi: at=123 calls=2 bytes=70 polls=6 saved=67 ticks=500 errors=0 scope=cumulative_all_spi_wall_not_cpu','p1598-idle-refuse: slot=1 at=123 reasons=3 scope=first_denial_not_terminal','p1598-idle-skip: slot=1 at=456 reasons=11 scope=never_admitted_union'];
const rr98=parseProfile(rows98);assert.equal(rr98.malformed,0);assert.equal(rr98.hsiBus[0].pa,'10470000');assert.equal(rr98.spiBus[0].saved,'67');assert.equal(rr98.idleRefusals[0].reasons,'3');assert.equal(rr98.idleSkipped[0].reasons,'11');
console.log('PASS P1598 serial bus counts and idle admission evidence');

const rows99=['p1599-wait: slot=1 cpu=3 tid=123 owner=456 pid=99 site=fffffff007123abc arms=4 expires=3 stale=1 short_arms=2 zero_leeway=4 scope=target_thread_not_current','p1599-wait-coverage: slot=1 cpu=3 arms=4 expires=3 stale=1 printed=3 printed_arms=4 drop_arms=0 drop_expire=0 scope=bounded_distinct_threads','p1599-usb: at=123 slow=100 fast=50 restore=1 scope=cumulative_chosen_schedule_not_irq','p1599-touch-wait: at=123 sleeps=900 stop_sleeps=90 scope=boot_probe_only_not_cpu_time','p1599-camera-wait: at=123 stop_sleeps=80 scope=failed_readonly_scan_only','p1599-spi-bus: at=123 pa=10470000 calls=2 bytes=70 polls=6 saved=67 ticks=500 errors=0 scope=cumulative_wall_not_cpu','p1599-spi-coverage: at=123 dropped=0 scope=bounded_controller_keys'];
const rr99=parseProfile(rows99);assert.equal(rr99.malformed,0);assert.equal(rr99.waitOwners[0].tid,'123');assert.equal(rr99.waitOwners[0].expires,'3');assert.equal(rr99.waitOwners[0].site,'fffffff007123abc');assert.equal(rr99.waitCoverage[0].printed_arms,'4');assert.equal(rr99.usbCadence[0].slow,'100');assert.equal(rr99.touchWait[0].sleeps,'900');assert.equal(rr99.cameraWait[0].stop_sleeps,'80');assert.equal(rr99.spiControllers[0].pa,'10470000');console.log('PASS P1599 timed wait ownership and bus cadence evidence');

const rows1600=['p1600-bt: at=123 attaches=1 fallbacks=0 polls=10 waits=100 scope=cumulative_transport_choices','p1600-haptic: at=123 waits=100 fast=50 wakes=1 scope=motor_worker_only','p1600-wifi: at=123 worker_wait=100 slow=90 scope=chosen_waits_not_irq','p1600-abox: at=123 pauses=2 waits=50 resumes=1 scope=guarded_silent_stream','p1600-shub: at=123 yields=900 gnss_waits=100 scope=host_req_low_and_gnss_readiness','p1600-lx: tid=217 name=brcmfmac-irq entry=fffffff007123abc scope=created_lx_worker'];
const rr1600=parseProfile(rows1600);assert.equal(rr1600.malformed,0);assert.equal(rr1600.btIdle[0].attaches,'1');assert.equal(rr1600.hapticIdle[0].waits,'100');assert.equal(rr1600.wifiIdle[0].slow,'90');assert.equal(rr1600.aboxIdle[0].pauses,'2');assert.equal(rr1600.shubIdle[0].gnss_waits,'100');assert.equal(rr1600.lxWorkers[0].entry,'fffffff007123abc');console.log('PASS P1600 driver waits and lx thread identity');

const rows1601=['p1601-bt: at=123 waits=100 wakes=3 timeouts=97 scope=no_owner_wait_only','p1601-ticker: at=123 waits=100 due=50 wakes=10 faults=0 scope=deadline_ticker_choices','p1601-touch: at=123 slow=100 fast=90 scope=awake_no_finger_poll','p1601-net: at=123 slow=50 scope=no_poll_hook_only','p1601-spi: at=123 empty=900 final_saved=100 scope=hub_fifo_reads_not_cpu'];
const rr1601=parseProfile([...rows1600,...rows1601]);assert.equal(rr1601.malformed,0);assert.equal(rr1601.btIdle[0].attaches,'1');assert.equal(rr1601.ownerlessBt[0].timeouts,'97');assert.equal(rr1601.wifiTicker[0].faults,'0');assert.equal(rr1601.touchCadence[0].slow,'100');assert.equal(rr1601.netCadence[0].slow,'50');assert.equal(rr1601.hubSpi[0].final_saved,'100');console.log('PASS P1601 ownerless, ticker, touch, net and SPI evidence');

const rows1602=['p1602-shub: at=123 irqs=100 waits=120 timeouts=20 missed=0 fallbacks=0 flow_sleeps=5 admissions=1 qualified=1 scope=host_req_irq_wait','p1602-usb: at=123 mid=50 last=256 scope=overlapping_admission_reasons','p1602-usb-deny: at=123 bit=256 count=900 scope=cumulative_overlapping','p1602-wifi: at=123 slow=10 scope=unassociated_quiet_8ms','p1602-hid: bundle_present=0 scope=real_main_bundle_only_no_identity_override','p1602-hid-rates: motion=20 other=5 scope=changed_interval_callbacks','gnssd 15:00:00: p1602-gnss: phase_ms=500 period_ms=1000 scope=status_timer_phase_only'];
const rr1602=parseProfile([...rows1600,...rows1601,...rows1602]);assert.equal(rr1602.malformed,0);assert.equal(rr1602.shubIdle[0].yields,'900');assert.equal(rr1602.shubIrq[0].qualified,'1');assert.equal(rr1602.usbAdmission[0].mid,'50');assert.equal(rr1602.usbDenials[0].bit,'256');assert.equal(rr1602.wifi8[0].slow,'10');assert.equal(rr1602.hidBundle[0].bundle_present,'0');assert.equal(rr1602.hidRates[0].other,'5');assert.equal(rr1602.gnssPhase[0].phase_ms,'500');console.log('PASS P1602 distinct IRQ, USB admission, WiFi, HID and GNSS phase evidence');

const rows1603=['p1603-shub: at=123 boundary=1 retry=1 hard=0 last_at=120 deadline=119 flags=15 scope=rollback_then_single_requalification','p1603-usb: at=123 stalled=900 mid=650 bytes_in=1024 events=20 backlog=4096 flags=5 scope=preconsole_stalled_log_poll','p1603-spi: at=123 gaps=8 gap_ticks=208 scope=bounded_counter_spin_not_cpu_sleep','p1603-hid-client: type=4 attrs=1 created=1 scope=real_bundle_id_pilot','p1603-mag-notify: type=2 dictionary=1 keys=3 scope=notification_not_subscriber_count'];
const rr1603=parseProfile([...rows1600,...rows1601,...rows1602,...rows1603]);assert.equal(rr1603.malformed,0);assert.equal(rr1603.shubRequal[0].retry,'1');assert.equal(rr1603.usbStall[0].backlog,'4096');assert.equal(rr1603.spiGaps[0].gap_ticks,'208');assert.equal(rr1603.hidClient[0].attrs,'1');assert.equal(rr1603.magNotify[0].keys,'3');console.log('PASS P1603 separate requalification, USB progress, SPI gaps and HID client evidence');

const rr1604=parseProfile(['p1604-shub-rearm: at=123 pre=1 post=2 pending_low=3 clean=4 scope=before_wait_w1c_readback','p1604-wait-total: slot=2 begin=100 closed=200 reason=2 cpumask=120 arms=11 expires=10 stale=1 drop_arms=0 drop_expire=0 scope=immutable_bins_before_verbose','p1604-path-repeat: phase=5 snapshot=123 seen=32 sampled=2 retained=2 distinct=1 top=2 cls=18 dropped=0 scope=sampled_absolute_spelling_not_inode','p1604-fs-result: phase=5 snapshot=123 code=234 calls=10 noattr=8 noent=1 other=0 restart=0 scope=syscall_result_not_object_identity']);assert.equal(rr1604.malformed,0);assert.equal(rr1604.shubRearm[0].post,'2');assert.equal(rr1604.waitTotals[0].expires,'10');assert.equal(rr1604.pathRepeat[0].top,'2');assert.equal(rr1604.fsResults[0].noattr,'8');const x1604=parseProfile(['p1604-xattr-repeat: phase=1 snapshot=123 seen=160 sampled=10 retained=8 distinct=2 top=6 cls=7 errors=6 noattr=5 top_noattr=4 dropped=2 scope=sampled_vnode_generation_name_not_inode']);assert.equal(x1604.malformed,0);assert.equal(x1604.xattrRepeat[0].top_noattr,'4');console.log('PASS P1604 evidence');
