#requires -Version 5.1
$ErrorActionPreference='Stop'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev1604-auto.ps1'),[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors|Out-String)}
foreach($f in $ast.FindAll({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($f.Extent.Text))}
function Check($a,$z){if([string]$a -cne [string]$z){throw "expected $z got $a"}}
$t=@{big='62000';little='61000';gpu='61000';battery='35';age_ms='600';valid='1';state='0';sample='26000000'}
Check (Get-CoolStop $t) ''
foreach($k in @('big','little','gpu','battery')){
 $z=$t.Clone();$z[$k]=@{big=70000;little=68000;gpu=70000;battery=42}[$k];Check (Get-CoolStop $z) 'THERMAL_LIMIT'
}
$z=$t.Clone();$z.age_ms='2001';Check (Get-CoolStop $z) 'INVALID_OR_STALE_TMU'
$z=$t.Clone();$z.valid='0';Check (Get-CoolStop $z) 'INVALID_OR_STALE_TMU'
$z=$t.Clone();$z.state='3';Check (Get-CoolStop $z) 'THERMAL_LIMIT'
$z=$t.Clone();$z.sample='52000000';$z.big='64000';Check (Get-CoolStop $z $t) 'RAPID_RISE'
$trace1604=New-P1604ThermalTrace $z $t 'RAPID_RISE'
Check $trace1604.triggerZone 'big'
Check $trace1604.deltaSeconds 1
Check $trace1604.slopesMilliCPerSecond.big 2000
Check ($null -eq (New-P1604ThermalTrace $t $t 'RAPID_RISE').triggerZone) $true
$end1604=[uint64](350*26000000L)
$inside1604=$end1604-26000000
$l1604="p1591-event: event=3 at=$inside1604 work=104 load=353 path=private"
$events1604=@($l1604,$l1604,"p1591-event: event=3 at=$($end1604+1) work=1 load=1",'p1591-event: event=3 at=1 work=1 load=1','p1590-main: observed','p1585-xpc-clock: observed')
$window1604=Get-P1604PreStopWindow $events1604 $end1604
Check $window1604.rows.Count 1
Check $window1604.rows[0].secondsBeforeStop 1
Check $window1604.rows[0].data.load 353
Check ($window1604.rows[0].data.Contains('path')) $false
Check $window1604.markerCounts.mainRows 1
Check $window1604.markerCounts.cacheRows 0
Check $window1604.markerCounts.xpcClockRows 1
$native1604=Get-P1604PreStopWindow @(
 "p1604-burst-start: at=$($inside1604-100) event=3 big_mc=62000 little_mc=60600 big_load=41 little_load=2 scope=cached_not_cause",
 "p1604-burst-work: at=$inside1604 start=$($inside1604-100) event=3 stage=1 read=130 rename=15 getattr=169 xattr=5 noattr=2 ulock=9 kevent=3 fs_cpu=55 fs_timed=2 rb_cpu=20 rb_timed=1 rb_kevent_cpu=80 rb_kevent_timed=2 pb_mixed=0 rb_mixed=0 forbidden=22 scope=relaxed_sampled_not_cause"
) $end1604
Check $native1604.rows.Count 2
Check $native1604.rows[0].data.big_mc 62000
Check $native1604.rows[1].data.ulock 9
Check $native1604.rows[1].data.kevent 3
Check $native1604.rows[1].data.rb_kevent_cpu 80
Check $native1604.rows[1].data.rb_kevent_timed 2
Check $native1604.rows[1].data.rb_cpu 20
Check $native1604.rows[1].data.start ($inside1604-100)
Check ($native1604.rows[1].data.Contains('forbidden')) $false
$over1604=0..40|ForEach-Object {"p1604-fs-result: phase=5 snapshot=$($inside1604+$_) code=234 calls=$_ noattr=0"}
$bounded1604=Get-P1604PreStopWindow @($over1604) $end1604
Check $bounded1604.rows.Count 32
Check $bounded1604.omittedRows 9
'PASS P1604 supplemental thermal decision and bounded offline pre-stop trace'

# Offline evidence uses mach ticks, never display uptime or line order.
$near1604=$end1604-13000000
$modern1604=@(
 "p1591-event: event=3 at=$near1604 work=104 load=353 scope=poster_syscall_receive_delta",
 "p1589-edge: event=3 at=$($near1604-26000) receiver=117 identity=431 sender=0 id=78 pre=1 cohort=posterboard scope=dequeued_receive_not_activation",
 "p1589-edge: event=3 at=$($near1604+26000) receiver=7 identity=0 sender=6 id=1073741824 pre=0 cohort=runningboardd scope=dequeued_receive_not_activation",
 "p1589-edge: event=3 at=$($near1604-26000) receiver=117 identity=431 sender=0 id=78 pre=1 cohort=posterboard scope=dequeued_receive_not_activation",
 "p1589-edge: event=3 at=$($near1604-26001) receiver=117 identity=431 sender=0 id=78 pre=0 cohort=posterboard scope=dequeued_receive_not_activation",
 "p1589-edge: event=3 at=$($near1604+26002) receiver=117 identity=431 sender=6 id=78 pre=0 cohort=arbitrary scope=dequeued_receive_not_activation",
 "p1604-ipc-window: event=3 crossing=$near1604 at=$($near1604+3000000) scanned=256 oldest=$($near1604-20000000) ring_wrapped=1 pre_floor_retained=1 unstable=2 dropped=3 pb_pre=2 pb_post=0 pb_printed_pre=1 pb_printed_post=0 rb_pre=0 rb_post=4 rb_printed_pre=0 rb_printed_post=1 scope=retained_dequeues_not_activation",
 "p1596-cpu-burst: at=$($end1604-26000) prior=$($end1604-13026000) span=13000000 ticks=26000000 count=6 shown=5",
 "p1596-cpu-burst: at=$($end1604+26000) prior=$($end1604-12974000) span=13000000 ticks=13000000 count=6 shown=5",
 "p1603-shub: at=$($end1604-52000000) boundary=1 retry=1 hard=0 last_at=$($end1604-78000000) deadline=$($end1604-78000100) flags=12",
 "p1604-shub-rearm: at=$($end1604-52000000) pre=1 post=0 pending_low=7 clean=17",
 "p1604-shub-rearm: at=$($end1604+1) pre=1 post=1 pending_low=8 clean=18"
)
$temp1604=@(@{values=@{sample=$end1604;age_ms=29;valid=1}})
$aligned1604=Get-P1604AlignedEvidence $modern1604 @{sampleTicks=$end1604;ageMs=29} $temp1604
Check $aligned1604.anchor.source 'THERMAL_DECISION_SAMPLE'
Check $aligned1604.anchor.freshness 'VALID_AND_FRESH'
Check $aligned1604.anchor.ageMs 29
Check $aligned1604.ipc.events.Count 1
Check $aligned1604.ipc.events[0].coverage 'BOUNDED_RETAINED_DEQUEUES'
Check $aligned1604.ipc.events[0].window.pb_pre 2
Check $aligned1604.ipc.events[0].window.unstable 2
Check $aligned1604.ipc.events[0].window.dropped 3
Check $aligned1604.ipc.malformedRows 1
Check $aligned1604.ipc.events[0].receives.Count 2
Check $aligned1604.ipc.events[0].receives[0].msFromMarker -1
Check $aligned1604.ipc.events[0].receives[0].receiverCohort 'posterboard'
Check ($null -eq $aligned1604.ipc.events[0].receives[0].senderPid) $true
Check $aligned1604.ipc.events[0].receives[1].msFromMarker 1
Check ($null -eq $aligned1604.ipc.events[0].receives[1].receiverIdentity) $true
Check $aligned1604.cpu.windows[0].position 'ENDED_AT_OR_BEFORE_SAMPLE'
Check $aligned1604.cpu.windows[0].combinedProcessCpuPercent 200
Check $aligned1604.cpu.windows[1].position 'STRADDLES_SAMPLE'
Check $aligned1604.ssp.snapshots.Count 2
Check (@($aligned1604.ssp.snapshots|Where-Object kind -eq 'p1603-shub')[0].lastRecoverySecondsBeforeSample) 3
$legacy1604=@(
 "p1591-event: event=3 at=$near1604 work=104 load=353 scope=poster_syscall_receive_delta",
 "p1589-edge: event=3 at=$($near1604-26000) receiver=117 identity=431 sender=6 id=78 pre=1 scope=dequeued_receive_not_activation",
 "p1590-edge-group: event=3 crossing=$near1604 receiver=7 sender=1 pre=1 count=4 dropped=0",
 "p1589-edge-summary: event=3 crossing=$near1604 before=1 after=0 unstable=0 dropped=0"
)
$legacyEvidence1604=Get-P1604AlignedEvidence $legacy1604 $null @(@{values=@{sample=$end1604;age_ms=2001;valid=1}})
Check $legacyEvidence1604.anchor.source 'LAST_RETAINED_TMU_SAMPLE_NOT_STOP'
Check $legacyEvidence1604.anchor.freshness 'INVALID_OR_STALE'
Check $legacyEvidence1604.ipc.events[0].coverage 'LEGACY_BOUNDED_SUMMARY'
Check $legacyEvidence1604.ipc.events[0].receives[0].receiverCohort 'LEGACY_UNREPORTED'
Check $legacyEvidence1604.ipc.events[0].legacyGroups[0].count 4
Check (Get-P1604AlignedEvidence $legacy1604 $null @()).ipc.coverage 'UNKNOWN_NO_TMU_ANCHOR'
Check (Get-P1604AlignedEvidence @($legacy1604[0]) $null $temp1604).ipc.events[0].coverage 'UNKNOWN_NO_WINDOW_SUMMARY'
'PASS P1604 bridge keeps legacy IPC, bounded cohort windows, thermal age, CPU interval overlap and SSP snapshots distinct'

# Temporary host artifact fixture, entirely offline.
$kit1604=[IO.Path]::Combine([IO.Path]::GetTempPath(),('p1604-provenance-'+[guid]::NewGuid().ToString('N')))
[void][IO.Directory]::CreateDirectory($kit1604)
try{
 $ps1604=Join-Path $kit1604 's9-rev1604-auto.ps1'
 $js1604=Join-Path $kit1604 'p1604-profile.mjs'
 $manifest1604=Join-Path $kit1604 'P1604-HOST-MANIFEST.json'
 $audit1604=Join-Path $kit1604 'P1604-JOB-AUDIT.txt'
 [IO.File]::WriteAllText($ps1604,'ps1 bytes')
 [IO.File]::WriteAllText($js1604,'parser bytes')
 $hash1604=(Get-FileHash -LiteralPath $ps1604 -Algorithm SHA256).Hash.ToLowerInvariant()
 $presence1604=Get-P1604KitPresence $kit1604
 Check $presence1604['p1604-profile.mjs'] $true
 Check $presence1604['P1604-SYMBOLS.json.gz'] $false
 Check $presence1604['P1604-HOST-MANIFEST.json'] $false
 $host1604=Get-P1604HostProvenance $ps1604 $kit1604
 Check $host1604.manifestStatus 'MISSING'
 Check (Get-P1604OfflineSymbolizerRefusal $host1604) ''
 Check $host1604.artifacts['s9-rev1604-auto.ps1'].status 'OBSERVED_NO_EXPECTATION'
 $kern1604='a'*40;$ins1604='b'*40
 $manifestData1604=@{version=1;runId='1234';kernelCommit=$kern1604;installerCommit=$ins1604;files=@{'s9-rev1604-auto.ps1'=$hash1604;'p1604-profile.mjs'=('0'*64);'P1604-SYMBOLS.json.gz'=('1'*64)}}
 [IO.File]::WriteAllText($manifest1604,($manifestData1604|ConvertTo-Json -Depth 4))
 [IO.File]::WriteAllText($audit1604,"p1604-build: kernel_commit=$kern1604 installer_commit=$ins1604")
 $host1604=Get-P1604HostProvenance $ps1604 $kit1604
 Check $host1604.runId 1234
 Check $host1604.sourceClaimStatus 'HOST_CLAIMS_AGREE'
 Check $host1604.artifacts['s9-rev1604-auto.ps1'].actualSha256 $hash1604
 Check $host1604.artifacts['s9-rev1604-auto.ps1'].status 'MATCH'
 Check $host1604.artifacts['p1604-profile.mjs'].status 'MISMATCH'
 Check (Get-P1604OfflineSymbolizerRefusal $host1604) 'PARSER_MANIFEST_MISMATCH'
 Check $host1604.artifacts['P1604-SYMBOLS.json.gz'].status 'MISSING'
 Check $host1604.artifacts['P1604-SYMBOLS.json.gz'].expectedSha256 ('1'*64)
 $manifestData1604.files['p1604-profile.mjs']=(Get-FileHash -LiteralPath $js1604 -Algorithm SHA256).Hash.ToLowerInvariant()
 [IO.File]::WriteAllText($manifest1604,($manifestData1604|ConvertTo-Json -Depth 4))
 Check (Get-P1604OfflineSymbolizerRefusal (Get-P1604HostProvenance $ps1604 $kit1604)) ''
 [IO.File]::WriteAllText((Join-Path $kit1604 'P1604-SYMBOLS.json.gz'),'mismatched index bytes')
 Check (Get-P1604OfflineSymbolizerRefusal (Get-P1604HostProvenance $ps1604 $kit1604)) 'INDEX_MANIFEST_MISMATCH'
 [IO.File]::WriteAllText($manifest1604,'{ broken')
 $host1604=Get-P1604HostProvenance $ps1604 $kit1604
 Check $host1604.manifestStatus 'INVALID_OR_UNREADABLE'
 Check $host1604.sourceClaimStatus 'AUDIT_ONLY'
}finally{[IO.Directory]::Delete($kit1604,$true)}
'PASS P1604 host file bytes, expected claims, missing encrypted index and mismatch handling'

# Reprocess the three retained logs when present; CI can run fixtures without private history.
$history1604=[ordered]@{
 'rev1604-20261218-100935'=@(9072938700L,9063601999L,20,79,'STRADDLES_SAMPLE')
 'rev1604-20261218-121522'=@(8865070974L,8851464660L,13,77,'STRADDLES_SAMPLE')
 'rev1604-20261218-123137'=@(8943015290L,8927784816L,24,71,'ENDED_AT_OR_BEFORE_SAMPLE')
}
$fixtureLogs1604=Join-Path (Split-Path -Parent $PSScriptRoot) 'logs'
foreach($capture1604 in $history1604.Keys){
 $base1604=Join-Path $fixtureLogs1604 $capture1604
 $raw1604=Join-Path $base1604 'serial.log'
 $json1604=Join-Path $base1604 'charger-protect.json'
 if(!(Test-Path -LiteralPath $raw1604 -PathType Leaf) -or !(Test-Path -LiteralPath $json1604 -PathType Leaf)){continue}
 $old1604=Get-Content -LiteralPath $json1604 -Raw|ConvertFrom-Json
 $alignedOld1604=Get-P1604AlignedEvidence @(Get-Content -LiteralPath $raw1604) $old1604.thermalDecision1604 $old1604.temperatures
 $expectedOld1604=$history1604[$capture1604]
 Check $alignedOld1604.anchor.sampleTicks $expectedOld1604[0]
 $burstOld1604=@($alignedOld1604.ipc.events|Where-Object event -eq 3)[0]
 Check $burstOld1604.ticks $expectedOld1604[1]
 Check $burstOld1604.coverage 'LEGACY_BOUNDED_SUMMARY'
 Check $burstOld1604.legacySummary.before $expectedOld1604[2]
 Check $burstOld1604.legacySummary.after $expectedOld1604[3]
 Check $alignedOld1604.cpu.windows[-1].position $expectedOld1604[4]
 Check $alignedOld1604.ipc.controls.status 'INCONCLUSIVE_NO_MATCHED_NO_BURST_WINDOW'
 if($capture1604 -eq 'rev1604-20261218-100935'){Check $alignedOld1604.ipc.controls.genericMarkerTicks[0] 8943914341}
 "PASS P1604 offline historical $capture1604"
}

$g=@{fault='0';wake_failed='0';active='1';domain='0';safe='0';mode='3';auto='0';limit='24';gates='1';jobs='0';off_ms='1000'}
Assert-GpuObserved $g
$g.domain='1';$g.safe='1';$g.jobs='1';Assert-GpuObserved $g
$g.active='0';$g.mode='2';$g.auto='1';Assert-GpuObserved $g
$g.fault='1';$caught=$false;try{Assert-GpuObserved $g}catch{$caught=$true};if(!$caught){throw 'GPU fault not stopped'}
$scriptText=Get-Content (Join-Path $PSScriptRoot 's9-rev1604-auto.ps1') -Raw
if($scriptText -match 'sysctl kern\.hakios\.[^"\r\n]+=' -or $scriptText -match 'Send-Navigation|Set-Once'){throw 'unexpected device write/navigation'}
# Initial receive-only settle is required before first thermal command.
if($scriptText -notmatch '\.Open\(\)\s+Receive-Startup\s+\$script:lastTemp=Read-Temperature'){throw 'missing serial settle'}
if($scriptText -notmatch '\$timeout=if\(\$first\)\{5000\}else\{2000\}'){throw 'first read deadline'}
if(([regex]::Matches($scriptText,'\$script:sp\.Write\(')).Count -ne 1){throw 'unexpected extra serial command path'}
foreach($hint in @('NO_SERIAL_RX','NO_RX_AFTER_REQUEST','RX_WITHOUT_MATCHED_REPLY')){if(!$scriptText.Contains($hint)){throw "missing $hint"}}
'PASS P1546 read-only smoke, cold/heat/slope guards and active/OFF GPU observation'
# Replay the exact captured 127-character PuTTY buffer with the
# source-defined usbacm_line_feed semantics (DEL removes a byte).
function Invoke-LineModel([string]$Initial,[string]$Bytes){
 $line=$Initial;$commands=@()
 foreach($ch in $Bytes.ToCharArray()){
  $b=[int]$ch
  if($b -eq 10 -or $b -eq 13){if($line.Length){$commands+=@($line);$line=''};continue}
  if($b -eq 8 -or $b -eq 127){if($line.Length){$line=$line.Substring(0,$line.Length-1)};continue}
  if($b -ge 32 -and $b -le 126 -and $line.Length -lt 127){$line+=$ch}
 }
 return $commands
}
$stale=('PuTTY'*26).Substring(0,127)
$cmd='sysctl kern.hakios.p1530_temperature'
Check (Invoke-LineModel $stale ($cmd+[char]10)) $stale
$wire=New-ReadCommand 'p1530_temperature' $true
Check $wire.Length (128+$cmd.Length+1)
foreach($pending in @('', 'return', 'sysctl kern.hakios.p1541_floor_auto=183', $stale)){
 $out=@(Invoke-LineModel $pending $wire)
 Check $out.Count 1
 Check $out[0] $cmd
}
Check (New-ReadCommand 'p1546_revision' $false) ("sysctl kern.hakios.p1546_revision"+[char]10)
'PASS P1546 startup drain, single request and bounded transport diagnostics'
$g.fault='0';$g.active='1';$g.mode='3';$g.auto='0';$g.limit='23';Assert-GpuObserved $g
$g.limit='0';$caught=$false;try{Assert-GpuObserved $g}catch{$caught=$true};if(!$caught){throw 'zero budget accepted'}
$l=@{enabled=1;job_fail_boot=0;wake_fail_boot=0;sessions=2;closed_ms=35001;closed_gates=1;closed_off_ms=27814;last_clean=1;stop=0;stop_mask=0;active=1;madvise_unlocked=100}
Assert-GpuLifecycle $l
$l.closed_gates=25;$caught=$false;try{Assert-GpuLifecycle $l}catch{$caught=$true};if(!$caught){throw 'cumulative budget accepted'}
$l.closed_gates=1;$l.job_fail_boot=1;$caught=$false;try{Assert-GpuLifecycle $l}catch{$caught=$true};if(!$caught){throw 'boot job fault accepted'}
$c=@{version='1';enabled='1';raise_writes='0';enable_writes='0';seq='4';at='100';age_ms='100';epoch='1';valid='1';cc_valid='1';temp_valid='1';host='1';state='1';input_ma='500';charge_ma='450';rp_ma='0';cdp_preview='900';stable='3';guard='1024';action='1';result='4';writes='2';verified='2';errors='0';kicks='2';downs='0';offs='0';flags='0';session='1';source='2';bc='82';charging_s='15'}
Assert-Charger $c
$c.bc='85';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'unknown source CDP preview accepted'}
$c.cdp_preview='0';$c.stable='0';$c.source='4';$c.input_ma='475';$c.downs='1';$c.writes='3';$c.verified='3';Assert-Charger $c
$c.raise_writes='1';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'raise accepted'}
$c.raise_writes='0';$c.state='11';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'expired WDT accepted'}
$c.state='1';$c.errors='1';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'error accepted'}
$c.errors='0';$c.flags='16';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'terminal accepted'}
$c.flags='64';$c.offs='1';$c.writes='4';$c.verified='4';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'protective off did not stop'}
$f=@{state='2';mode='1';transition='1';dvfs_error='0';cur='949000';reason='0';seq='1'}
Assert-Floor $f
$f.state='3';Assert-Floor $f
$f.state='5';$f.cur='1053000';$f.transition='0';Assert-Floor $f
$f.state='6';$caught=$false;try{Assert-Floor $f}catch{$caught=$true};if(!$caught){throw 'unresolved restore accepted'}
$f.state='5';$f.dvfs_error='1';$caught=$false;try{Assert-Floor $f}catch{$caught=$true};if(!$caught){throw 'floor error accepted'}
Check (Wifi-Coverage @{on='1';linked='0';epoch='2'}) 'NOT_ELIGIBLE_WIFI_ON'
Check (Wifi-Coverage @{on='0';linked='0';epoch='2'} @{on='0';linked='0';epoch='3'}) 'NOT_ELIGIBLE_WIFI_CHANGED'
Check (Wifi-Coverage @{on='0';linked='0';epoch='2'} @{on='0';linked='0';epoch='2'}) 'OFF_OBSERVED'
$i=@{version='1';enabled='1';scope='qualified_source_lease';age_ms='100';guard='260';input_ma='500';stable='0';attempted='0';active='0';raised='0';rollback_attempted='0';rollback_verified='0';fault='0'}
Assert-Input $i
Check (Input-Observation $i) 'BLOCKED_CC_NOT_COHERENT'
$i.guard='0';$i.input_ma='900';$i.stable='3';$i.attempted='1';$i.active='1';$i.raised='1';Assert-Input $i
Check (Input-Observation $i) 'INPUT_900_REGISTER_VERIFIED'
$i.age_ms='1501';$caught=$false;try{Assert-Input $i}catch{$caught=$true};if(!$caught){throw 'stale monitor accepted'}
$i.age_ms='100';$i.active='0';$i.rollback_attempted='1';$i.rollback_verified='1';$i.input_ma='475';$i.guard='512';Assert-Input $i
Check (Input-Observation $i) 'INPUT_LEASE_CLOSED_ROLLBACK_VERIFIED'
$i.input_ma='900';$caught=$false;try{Assert-Input $i}catch{$caught=$true};if(!$caught){throw 'high rollback accepted'}
$i.input_ma='0';$i.fault='1';$caught=$false;try{Assert-Input $i}catch{$caught=$true};if(!$caught){throw 'rollback fault accepted'}
$src=@{version='1';enabled='1';scope='raw_status_not_permission';valid='1';match='1';path='0';id_valid='1';watching='0';cnfg12_valid='1';wired_ok='1';st1='2f';sysmsg='00';bc='82';cc0='00';cc1='08';pd0='00';pd1='00';hw='03';fw='01';uic_mask='04';cc_mask='20';pd_mask='1c';vdm_mask='ff';cnfg12='60';int_ok='df';dtls00='e0'}
Check (Source-Observation $src) 'NO_COHERENT_SOURCE_PATH'
$src.path='1';$src.cc0='51';$src.cc1='00';Check (Source-Observation $src) 'CDP_COHERENT_CLASS_NOT_PERMISSION'
$src.path='2';$src.bc='81';$src.cc0='61';Check (Source-Observation $src) 'HIGH_RP_SDP_CLASS_NOT_PERMISSION'
$src.wired_ok='0';Check (Source-Observation $src) 'WIRED_PHYSICAL_GUARD_BLOCKED'
$src.match='0';Check (Source-Observation $src) 'SOURCE_SNAPSHOT_MISMATCH'
$src.valid='0';Check (Source-Observation $src) 'SOURCE_READ_UNAVAILABLE'
$life=@{version='1';scope='raw_status_and_owned_latch';seen='1';blocked='0';sysmsg='05';pdmsg='00';changes='0';hardreset_edges='0';por_edges='0';invalid='0';irq_identity='1';irq_block='0';irq_gen='2';irq_valid='1';irq_uic_or='40';irq_cc_or='00';irq_pd_or='00';irq_por='0';irq_hardreset='0';initial_por='1'}
Check (Lifecycle-Observation $life) 'LATCH_OBSERVED_NOT_SOURCE_PERMISSION'
$life.irq_identity='0';Check (Lifecycle-Observation $life) 'IRQ_LATCH_COVERAGE_UNAVAILABLE'
$life.irq_identity='1';$life.irq_block='1';$life.pdmsg='19';Check (Lifecycle-Observation $life) 'SOURCE_LIFECYCLE_BLOCKED'
$irq=Parse-Fields 'version=1 page=0 observed=1 scope=latch_not_live_fault rows=0:1:100:0:1:1:8:1:845100:2f0582:00080007'
Validate-Retained $irq 'latch_not_live_fault' 0
$ext=Parse-Fields 'version=1 page=0 count=4 dropped=0 scope=extent_not_ownership rows=129:3:18:9275420:16384:0:14308:1'
Validate-Retained $ext 'extent_not_ownership' 0
$caller=Parse-Fields 'version=1 page=0 count=4 sid=129 gen=3 pid=18 valid=1 flags=1 prot=3 max=3 frames=1 scope=producer_report_not_seal rows=QuartzCore:102030'
Validate-Retained $caller 'producer_report_not_seal' 0
$caller.frames='4';$caught=$false;try{Validate-Retained $caller 'producer_report_not_seal' 0}catch{$caught=$true};if(!$caught){throw 'caller bounds not enforced'}
if($scriptText -match 'p1554_producer_publish'){throw 'host must never publish'}
$vm=Parse-Fields 'version=1 page=0 count=1 scope=vm_region_not_ownership rows=129:1:1:32:2:9289728:0:14308:0:3:3:1:2:1:0:0:0:0 diag=129:0:0:12:1:1:9275420:0:0:12:1:1:9275420'
Validate-Retained $vm 'vm_region_not_ownership' 0
$mag=Parse-Fields 'version=1 used=0 admitted=0 restored=0 block=4 owned=0 fault=0 applied=20 scope=one_off_only_pilot'
Check (Mag-Observation $mag) 'NO_OFF_PILOT_OBSERVED'
$mag.used='1';$mag.admitted='1';$mag.owned='1';$mag.applied='200';Check (Mag-Observation $mag) 'OFF_PILOT_ACK_OBSERVED'
$mag.restored='1';$mag.owned='0';$mag.applied='20';Check (Mag-Observation $mag) 'STOCK_RESTORE_ACK_OBSERVED'
$mag.fault='1';$caught=$false;try{Mag-Observation $mag}catch{$caught=$true};if(!$caught){throw 'MAG fault not stopped'}
'PASS P1555 VM region and bounded OFF MAG report mocks'

$vm=Parse-Fields 'version=1 page=0 count=1 scope=vm_region_not_ownership rows=129:1:1:32:3:0:0:0:0:0:0:0:0:0:0:0:0:0 diag=129:0:0:12:1:2:9275420:0:0:12:1:2:9275420'
Validate-Retained $vm 'vm_region_not_ownership' 0
$vm.diag='129:0:0:12:1:9:9275420:0:0:12:1:2:9275420';$caught=$false;try{Validate-Retained $vm 'vm_region_not_ownership' 0}catch{$caught=$true};if(!$caught){throw 'VM budget accepted'}
foreach($k in @('p1556_revision','p1556_profile','p1556_input_stats','p152_ufs_latency_stats','p1528_ufs_wait0','p1534_floor_io','p1540_floor_timing')){if(!$scriptText.Contains($k)){throw "missing $k"}}
'PASS P1556 read-only lifecycle/VM span/UFS report mocks'

$leaf=Parse-Fields 'version=1 page=0 count=1 sid=195 gen=1 pre=2 post=2 pre_rel=1 post_rel=2 scope=leaf_attrs_not_ownership rows=0:0:0:16384:0:0:0:3:7:42:2:1:0:0:0,0:1:16384:4096:0:12288:0:3:7:42:2:1:0:0:0,1:0:0:16384:0:0:0:3:7:42:2:1:0:0:0,1:1:16384:4096:0:12288:0:3:7:42:2:1:0:0:0'
Validate-Retained $leaf 'leaf_attrs_not_ownership' 0
$leaf.pre='1';$caught=$false;try{Validate-Retained $leaf 'leaf_attrs_not_ownership' 0}catch{$caught=$true};if(!$caught){throw 'leaf count not enforced'}
foreach($k in @('p1557_revision','p1557_profile','p1557_cc_handoff','p1557_cc_audit','p1557_leaf')){if(!$scriptText.Contains($k)){throw "missing $k"}}
$empty=Parse-Fields 'version=1 page=0 count=1 sid=195 gen=1 birth_at=100 pre=0 post=0 pre_rel=0 post_rel=0 scope=leaf_attrs_not_ownership rows=-'
Validate-Retained $empty 'leaf_attrs_not_ownership' 0
'PASS P1557 read-only handoff/leaf/paired thread reporting'

$empty.pre_rel='3';$caught=$false;try{Validate-Retained $empty 'leaf_attrs_not_ownership' 0}catch{$caught=$true};if(!$caught){throw 'invalid object relation accepted'}
foreach($k in @('p1558_revision','p1558_profile','p1558_cc_reason','gnssStatusRows','hidDispatchRows','wrapEntryRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
'PASS P1558 audit reason, object token relation and GNSS/HID summaries'

foreach($k in @('p1560_revision','p1560_profile','p1559_cc_battery','gnssFwRows','ccBatteryFirst','ccBatteryLast')){if(!$scriptText.Contains($k)){throw "missing $k"}}
'PASS P1559 firmware presence and early battery audit reporting'

foreach($k in @('ccAuditFirst','evidencePhase','evidenceBudgetEnd','posterRows','gnssSessionRows','irqHistoryLast')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText.IndexOf('$script:report.evidencePhase') -ge $scriptText.IndexOf('while($script:clock.ElapsedMilliseconds -lt 1000*$Seconds)')){throw 'retained evidence not before smoke loop'}
if($scriptText.IndexOf('$script:report.ccAuditFirst') -ge $scriptText.IndexOf('while($script:clock.ElapsedMilliseconds -lt 1000*$Seconds)')){throw 'CC audit not captured early'}
'PASS P1560 early retained evidence and stopped-thermal serial summaries'

foreach($k in @('p1561_revision','p1561_profile','ccTransactionRows','gnssIoRows','drmDenyRows','lateWindowObserved','Get-ObservationSeconds')){if(!$scriptText.Contains($k)){throw "missing $k"}}
$obsAst=[System.Management.Automation.Language.Parser]::ParseInput($scriptText,[ref]$null,[ref]$null)
$obsFn=$obsAst.Find({param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -eq 'Get-ObservationSeconds'},$true)
. ([scriptblock]::Create($obsFn.Extent.Text))
if((Get-ObservationSeconds 3718000000 3000 260 $false) -ne 340){throw 'late observation floor'}
if((Get-ObservationSeconds 520000000 3000 260 $false) -ne 463){throw 'early boot extension'}
if((Get-ObservationSeconds 520000000 3000 60 $true) -ne 60){throw 'explicit duration override'}
'PASS P1561 bounded boot-age observation and transaction evidence'

foreach($k in @('p1562_revision','p1562_profile','drmRouteRows','posterFaultRows','posterMpsRows','cacheCadenceRows','hotWatchSamples')){if(!$scriptText.Contains($k)){throw "missing $k"}}
'PASS P1562 retains fault, cache and actual DRM route evidence even on thermal stop'

foreach($k in @('p1563_revision','p1563_profile','p1563_window','p12711_ro_stats','p12712_backing','windowDuring','scheduledWatchSamples','p1563-poster-exception:','cacheReasonRows','attachRows','floorMid','drmBackingMid')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText.IndexOf('$script:report.drmBackingFirst') -ge $scriptText.IndexOf('while($script:clock.ElapsedMilliseconds -lt 1000*$Seconds)')){throw 'DRM retained evidence not early'}
'PASS P1563 scheduled thermal watch and retained pre-burst evidence'

foreach($k in @('p1564_revision','p1564_profile','p1564_switch','ccAuditMid','ccAuditRaw','switchMid','switchRows','initRows','firstUploadRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText.IndexOf('$script:report.ccAuditMid') -le $scriptText.IndexOf('if($scheduled -or $hot)')){throw 'audit poll must be after thermal priority branch'}
$rawFn=$obsAst.Find({param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -eq 'Convert-RawCcSummary'},$true)
. ([scriptblock]::Create($rawFn.Extent.Text))
$a=Convert-RawCcSummary 'p1558-cc-controls: request=3 ccctrl1=17 ccctrl2=4 ccctrl3=255 scope=diagnostic_not_permission'
if($a.request -ne 3 -or $a.ccctrl1 -ne 17 -or $a.ccctrl2 -ne 4 -or $a.ccctrl3 -ne 255){throw 'raw audit success'}
$a=Convert-RawCcSummary 'p1558-cc-controls: request=2 ccctrl1=-4 ccctrl2=-8 ccctrl3=-8 scope=diagnostic_not_permission'
if($a.ccctrl1 -ne -4 -or $a.ccctrl2 -ne -8){throw 'raw audit failure lost'}
if(Convert-RawCcSummary 'p1557_cc_audit attempted=0'){throw 'initial snapshot mistaken for transaction'}
'PASS P1564 mid-audit and separate raw transaction evidence, initialization and upload rows'

foreach($k in @('p1565_revision','p1565_profile','p1565_window','p1565_attach_stats','dualWindowDuring','attachStatsMid','mirrorProbeRows','p1565-open-coord:','p1565-stagger:')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if(!$scriptText.Contains('$scheduled=($bootSec -ge 315 -and $bootSec -lt 380)')){throw 'dual cap scheduled watch mismatch'}
'PASS P1565 bounded dual cap observation, retained attach and mirror qualification'

foreach($k in @('p1566_revision','p1566_profile','p1566_bg_stats','p1566_wait_stats','bgFirst','bgMid','waitFirst','waitMid','bgRows','priorityRows','cacheRows','mirrorDeferRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText.IndexOf('$script:report.bgMid') -le $scriptText.IndexOf('if($scheduled -or $hot)')){throw 'background polling must be after thermal priority branch'}
'PASS P1566 paired profile, safe preburst snapshots and retained priority/mirror/cache rows'

foreach($k in @('p1568_revision','p1568_profile','p1567_account_stats','p1567_wait_stats','accountFirst','waitKindsFirst','earlyEvidence','wdtRows','accountMid','charger-protect.json')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText.IndexOf('if($bootSec -ge $earlyNext') -le $scriptText.IndexOf('$script:report.lastCharger=$ch;Assert-Charger $ch')){throw 'early evidence must be after charger safety guard'}
'PASS P1567 compact early snapshots and retained watchdog reasons'

foreach($k in @('p1568_revision','p1568_profile','p1568_span_stats','p1568_fast_stats','spanFirst','fastFirst','protectRows','handoffRows','charger-protect.json')){if(!$scriptText.Contains($k)){throw "missing $k"}}
'PASS P1568 retained protection/handoff and bracket/private-wait snapshots'

foreach($k in @('p1569_revision','p1569_rate_stats','p1569_wait_stats','rateFirst','rateMid','rateLast','waitDetailFirst','waitDetailMid','waitDetailLast','p1569SourceRows','p1569LoaderRows','p1569GnssRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1569_revision'\) -ne '1569'"){throw 'missing exact P1569 kernel revision gate'}
'PASS P1569 revision and retained evidence fields; inherited stop guards unchanged'

$b=@{version='1';streak='3';attempted='1';owned='1';retired='0';scope='nearfull_buck_only_not_pd_recovery';hard_gen='7';kicks='2'}
Assert-Buck $b
foreach($k in @('retired','hard_gen','kicks','owned')){
 $bad=$b.Clone();$bad[$k]=@{retired='1';hard_gen='0';kicks='18';owned='0'}[$k]
 $caught=$false;try{Assert-Buck $bad}catch{$caught=$true};if(!$caught){throw "invalid buck accepted: $k"}
}
foreach($k in @('p1570_revision','p1570_buck_stats','p1570_rate_stats','p1570BuckRows','p1570EarlyRows','p1570UploadRows','p1570GnssRows','OBSERVED_SHORT_SMOKE_BUCK_ONLY_NOT_CHARGING')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1570_revision'\) -ne '1570'"){throw 'missing exact P1570 revision'}
$script:report=@{};$script:buckMock=$b;$script:buckReadCount=0
function Read-Checked([string]$Name){Check $Name 'p1570_buck_stats';$script:buckReadCount++;return $script:buckMock}
$c.state='8';$c.cc0='71';$c.cc1='08';$c.bc='82';$c.source='2';$c.flags='68'
Assert-Charger $c
Check $script:report.buckObserved 'True'
Check $script:buckReadCount 1
$c.state='11';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'terminal state accepted'}
Check $script:buckReadCount 1
$c.state='8';$script:buckMock=$b.Clone();$script:buckMock.retired='1'
$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'retired buck accepted'}
Check $script:buckReadCount 2
'PASS P1570 buck-only evidence and lease refusals'

foreach($k in @('p1571_revision','p1571_gate_stats','gateDetailFirst','gateDetailMid','gateDetailLast','p1571CoreRows','p1571PosterRows','p1571BackendRows','p1571CcRows','p1571GnssRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1571_revision'\) -ne '1571'"){throw 'missing exact P1571 revision'}
if(!$scriptText.Contains('$scheduled=$scheduled -or ($bootSec -ge 380 -and $bootSec -lt 440)') -or !$scriptText.Contains('if($bootSec -ge $criticalNext){Read-CriticalWatch;')){throw 'missing bounded late guard'}
$script:criticalNames=@()
function Read-Checked([string]$Name){
 $script:criticalNames+=@($Name)
 if($Name -eq 'p1549_charger_stats'){return $script:badCharger}
 throw 'unexpected read after terminal charger fault'
}
$script:badCharger=$c.Clone();$script:badCharger.state='11'
$caught=$false;try{Read-CriticalWatch}catch{if($_.Exception.Message -match 'CHARGER_WDT_OR_LATCHED_FAULT'){$caught=$true}else{throw}}
if(!$caught -or $script:criticalNames.Count -ne 1){throw 'late critical guard did not stop'}
'PASS P1571 paired event and backend evidence fields and late critical stop'

foreach($k in @('p1572_revision','p1572BoRows','p1572OtherRows','p1572FloorRows','dualWindowExtended')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1572_revision'\) -ne '1572'"){throw 'missing exact P1572 revision'}
if(!$scriptText.Contains('$scheduled=$scheduled -or ($bootSec -ge 440 -and $bootSec -lt 470)')){throw 'missing extended thermal watch'}
'PASS P1572 private BO evidence and extended cap watch'

foreach($k in @('p1573_revision','p1573_bo_stats','p1573_close_stats','p1573_mfc_stats','boFirst','boMid','boLast','p1573VtRows','p1573MfcRows','p1573NativeRows','P1573_VT_ALIGNMENT_MISMATCH')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1573_revision'\) -ne '1573'"){throw 'missing exact P1573 revision'}
Assert-VtAlignmentEvidence 'p1573-vt-compare: pid=148 deferred=1 expected=16 actual=16 match=1 scope=real_open'
$caught=$false;try{Assert-VtAlignmentEvidence 'p1573-vt-compare: pid=148 deferred=1 expected=16 actual=32 match=0 scope=real_open'}catch{if($_.Exception.Message -eq 'P1573_VT_ALIGNMENT_MISMATCH'){$caught=$true}else{throw}}
if(!$caught){throw 'alignment mismatch not stopped'}
'PASS P1573 VT alignment guard and cumulative BO/MFC evidence'

foreach($k in @('p1574_revision','p1574_lifetime_stats','lifetimeFirst','lifetimeMid','lifetimeLast','lifetimeWatch','P1574_VT_CAPABILITY_MISMATCH')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1574_revision'\) -ne '1574'"){throw 'missing exact P1574 revision'}
Assert-VtAlignmentEvidence 'p1574-vt-compare: selector=vendorName count=1 match=1'
$caught=$false;try{Assert-VtAlignmentEvidence 'p1574-vt-compare: selector=vendorName count=1 match=0'}catch{if($_.Exception.Message -eq 'P1574_VT_CAPABILITY_MISMATCH'){$caught=$true}else{throw}}
if(!$caught){throw 'P1574 mismatch did not stop'}
if(!$scriptText.Contains('$scheduled=$scheduled -or ($bootSec -ge 300 -and $bootSec -lt 315)')){throw 'missing early burst watch'}
'PASS P1574 capability mismatch guard, lifetime snapshots and early burst watch'

foreach($k in @('p1575_revision','p1575_hot_stats','hotFirst','hotMid','hotLast','p1575SamplerRows','p1575IcdRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1575_revision'\) -ne '1575'"){throw 'missing exact P1575 revision'}
if(!$scriptText.Contains("Require `$script:report.hotFirst @{version=1;ready=1;profile=1}")){throw 'missing P1575 profile readiness'}
'PASS P1575 immutable profile and hot path evidence'

foreach($k in @('p1576_revision','p1576_map_stats','mapFirst','mapMid','mapLast','p1576QueueRows','p1576AdmissionRows','p1576QueryRows','p1576LaunchRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1576_revision'\) -ne '1576'"){throw 'missing exact P1576 revision'}
'PASS P1576 map and admission evidence'

foreach($k in @('p1577_revision','p1577_cap','p1577CapFirst','p1577CapDuring','p1577ReactivationRows','p1577NativeRows','p1577HashRows','p1577SamplerKeyRows','big_cap=858000')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1577_revision'\) -ne '1577'"){throw 'missing exact P1577 revision'}
'PASS P1577 lower-only cap and reactivation evidence'

foreach($k in @('p1578_revision','p1578_cc_stats','p1578CcFirst','p1578CcMid','p1578NativeRows','p1578QueueWarmRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1578_revision'\) -ne '1578'"){throw 'missing exact P1578 revision'}
'PASS P1578 independent CC and nested runtime evidence'

foreach($k in @('p1579_revision','p1579_handoff','p1579Handoff','p1579NativeRows','p1579QueueWarmRows','p1579PosterInitRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1579_revision'\) -ne '1579'"){throw 'missing exact P1579 revision'}
'PASS P1579 persistent handoff and prime/cache evidence'

foreach($k in @('p1580_revision','p1580_close_sizes','p1580CloseFirst','p1580CloseMid','p1580NativeRows','p1580PosterDispatchRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1580_revision'\) -ne '1580'"){throw 'missing exact P1580 revision'}
'PASS P1580 recording, driver meta and close size evidence'

foreach($k in @('p1581_revision','p1581_small_unmap','p1581UnmapFirst','p1581UnmapMid','p1581NativeRows','smallUnmap')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1581_revision'\) -ne '1581'"){throw 'missing exact P1581 revision'}
'PASS P1581 scoped meta cache and small unmap evidence'

foreach($k in @('p1582_revision','p1582_iobmd','p1582_job_lock','p1582IobmdFirst','p1582IobmdMid','p1582JobLockFirst','p1582JobLockMid','p1582ContextRows','startupDrainMs')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1582_revision'\) -ne '1582'"){throw 'missing exact P1582 revision'}
if(!$scriptText.Contains('while($c.ElapsedMilliseconds -lt 1500)') -or !$scriptText.Contains('$c.ElapsedMilliseconds -ge 500 -and $low -ge 3')){throw 'startup drain bound'}
'PASS P1582 backing, lock owner and bounded serial drain evidence'

foreach($k in @('p1583_revision','p1583_iomd','p1583_reclaim','p1583_submit','p1583IomdFirst','p1583ReclaimFirst','p1583SubmitFirst','p1583IomdMid','p1583ReclaimMid','p1583SubmitMid','p1583ContextHistoryRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1583_revision'\) -ne '1583'"){throw 'missing exact P1583 revision'}
'PASS P1583 descriptor, deferred reclaim and submit phase evidence'

foreach($k in @('p1584_revision','p1584_ref','p1584_vm_entry','p1584_reclaim','p1584_medium_unmap','p1584RefFirst','p1584VmFirst','p1584ReclaimFirst','p1584UnmapFirst','p1584RefMid','p1584VmMid','p1584ReclaimMid','p1584UnmapMid','p1584PosterThreadRows')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1584_revision'\) -ne '1584'"){throw 'missing exact P1584 revision'}
'PASS P1584 named entry, medium reclaim and PosterBoard thread evidence'

foreach($k in @('p1586_revision','p1586_gpu_wait','p1586GpuWaitFirst','p1586GpuWaitMid','p1586PosterGuardRows','serviceTotals','p1585_revision','p1585_pmap_wc','p1585_reclaim_age','p1585PmapFirst','p1585AgeMid','p1585PosterRows','bootXpc85','reclaimCoverage85','boot-xpc.json')){if(!$scriptText.Contains($k)){throw "missing $k"}}
if($scriptText -notmatch "Read-Field 'p1586_revision'\) -ne '1586'"){throw 'missing exact P1586 revision'}
if($scriptText -notmatch "Read-Field 'p1585_revision'\) -ne '1585'"){throw 'missing exact P1585 revision'}
function Clock85($s,$prior,$wall,$valid=1){
 $a=[uint64]($s*26000000);$b=[uint64]($prior*26000000)
 return "p1585-xpc-clock: at=$a before=$b clock_begin=$a clock_end=$a wall_sec=$wall wall_usec=0 offset_sec=0 valid=$valid numer=500 denom=13 sample_end=$($a+26000) processes=12 names=12 name_miss=0 targets=1 truncated=0 scope=existing_cpu_look"
}
function Cpu85($s,$prior,$id,$valid=1){
 return "p1585-xpc-cpu: at=$([uint64]($s*26000000)) before=$([uint64]($prior*26000000)) pid=8 proc=SpringBoard identity=$id valid=$valid user_ticks=26000000 sys_ticks=13000000 msg_valid=1 sent=4 recv=3 scope=taskinfo_delta_not_xpc_count"
}
function Xpc85($stamp,$proc='SpringBoard',$procId=8,$svc='com.apple.wifi.manager'){
 return "com.apple.xpc.launchd|1970-01-01 00:16:$stamp (user/501) <Warning>: failed lookup: name = $svc, flags = 0x1, requestor = $proc[$procId], error = 3: No such process"
}
# Local wall=1000 + boot-14 => seconds 40,45,50,55 for boot14,19,24,29.
$l=@((Clock85 14 9 1000),(Clock85 19 14 1005),(Clock85 24 19 1010),(Clock85 29 24 1015),(Cpu85 19 14 55),(Cpu85 24 19 56 0),(Cpu85 29 24 56),(Xpc85 '42.000000'),(Xpc85 '42.000000'),(Xpc85 '47.000000'),(Xpc85 '52.000000'),(Xpc85 '43.000000' 'Other' 8),(Xpc85 '40.010000'),(Xpc85 '59.000000'))
$x=Get-BootXpc85 $l
Check $x.usableClockSegments 3;Check $x.duplicates 1;Check $x.inWindow 4;Check $x.boundary 1;Check $x.unmapped 1
Check @($x.events|Where-Object classification -eq 'IN_WINDOW_CPU_INTERVAL').Count 2
Check @($x.cpuTotalsFullIntervalsOnly).Count 2
Check $x.cpuTotalsFullIntervalsOnly[0].userSeconds 1
# A wall-clock jump refuses to correlate across the discontinuity.
$y=Get-BootXpc85 @((Clock85 14 9 1000),(Clock85 19 14 1006),(Xpc85 '42.000000'))
Check $y.usableClockSegments 0;Check $y.unmapped 1
$z=Get-BootXpc85 @((Clock85 14 9 1000),(Clock85 19 14 1005),(Cpu85 19 14 55),((Xpc85 '42.000000' 'SpringBoard' 8 'com.apple.dmd.policy') -replace ', flags = 0x1',''),'p12753-guard: at=416000000 mask=256 big=65000 lit=60000 gpu=55000 bat=35 slope=2000')
Check $z.inWindow 1;Check $z.priority[0].service 'com.apple.dmd.policy';Check $z.priority[0].matchedCount 1;Check $z.thermalGuardEventsOnly.Count 1
'PASS P1585 XPC offline window, duplicate, PID identity validity, boundary, clock-jump, optional flags and guard event tests'
$kvs=Get-BootXpc85 @((Clock85 14 9 1000),(Clock85 19 14 1005),(Cpu85 19 14 55),(Xpc85 '42.000000' 'SpringBoard' 8 'com.apple.kvsd'),(Xpc85 '43.000000' 'Other' 9 'com.apple.kvsd'))
Check $kvs.serviceTotals.Count 1;Check $kvs.serviceTotals[0].service 'com.apple.kvsd';Check $kvs.serviceTotals[0].count 2;Check $kvs.serviceTotals[0].matchedCount 1
Check $kvs.priority.Count 2
'PASS P1586 service totals, kvsd priority, exact revision and retained safety guards'
foreach($key in @('p1587_revision','p1587_cap','p1587_iobmd','p1587IobmdFirst','p1587CapDuring','p1587CapExtended','p1587RateRows','p1587ColdOpenRows','P1604-JOB-AUDIT.txt')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText -notmatch "Read-Field 'p1587_revision'\) -ne '1587'"){throw 'missing exact P1587 revision'}
foreach($ms in @(324999,325000,375897,399999,400000,469999,470000)){
 $active=[int]($ms -ge 325000 -and $ms -lt 470000)
 $cap=if($active){741000}else{0}
 $m=@{version=1;enabled=1;scope='lower_only_poster_trial_not_physical_rate';uptime_ms=$ms;active=$active;big_cap=$cap;big_effective=$cap;little_effective=1053000}
 Assert-PosterCap87 $m
 if($active){$m.big_effective=858000;$caught=$false;try{Assert-PosterCap87 $m}catch{$caught=$true};if(!$caught){throw 'missing effective cap refusal'}}
}
$l87=Get-BootXpc85 @((Clock85 14 9 1000),(Clock85 19 14 1005),(Cpu85 19 14 55),(Xpc85 '42.000000' 'SpringBoard' 8 'com.apple.routined.registration'))
Check $l87.priority[0].service 'com.apple.routined.registration'
$work87=(Cpu85 19 14 55) -replace ' scope=', ' work_valid=1 faults=32 pageins=2 cow=4 csw=100 mach_calls=80 unix_calls=40 scope='
$parsed87=Get-BootXpc85 @((Clock85 14 9 1000),(Clock85 19 14 1005),$work87)
Check $parsed87.cpuIntervals[0].workValid $true
Check $parsed87.cpuIntervals[0].faults 32
Check $parsed87.cpuIntervals[0].machCalls 80
Check $parsed87.cpuIntervals[0].unixCalls 40
Check $l87.cpuIntervals[0].workValid $false
'PASS retained P1587 cap boundary, XPC and audit'
if($scriptText -notmatch "Read-Field 'p1588_revision'\) -ne '1588'"){throw 'missing P1588 exact revision'}
foreach($key in @('cpu-profile-raw.txt','p1604-profile.mjs','P1604-SYMBOLS.json.gz','cpu-profile.json','PARSER_FAILED_RAW_RETAINED')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText.IndexOf('$script:log.Dispose()') -gt $scriptText.IndexOf('$profileRaw=')){throw 'offline parser before serial close'}
if($scriptText.IndexOf('=Get-P1604KitPresence $PSScriptRoot') -gt $scriptText.IndexOf('$script:sp.Open()')){throw 'missing pre-open kit presence check'}
if($scriptText.IndexOf('$script:log.Dispose()') -gt $scriptText.IndexOf('=Get-P1604HostProvenance $script:p1604HostPath')){throw 'host manifest hash attempted before serial close'}
'PASS P1588 exact revision, host-only parsing and raw retention'

if($scriptText -notmatch "Read-Field 'p1589_revision'\) -ne '1589'"){throw 'missing P1589 exact revision'}
foreach($key in @('p1589_cc_partition','p1589CcFirst','p1589CcMid','p1589BootLifecycle','p1589-(module|edge|path|hid)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1589 extended cap, CC read-only partition, boot lifecycle and raw evidence'

if($scriptText -notmatch "Read-Field 'p1590_revision'\) -ne '1590'"){throw 'missing P1590 exact revision'}
foreach($key in @('p1590UserCache','p1590ChargeEvidence','p1590-(main|cache-map|user-cache|edge-group)','com.apple.system.libinfo.muser')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1590 exact revision, user-cache raw evidence and retained CC comparison'

if($scriptText -notmatch "Read-Field 'p1591_revision'\) -ne '1591'"){throw 'missing P1591 exact revision'}
foreach($key in @('p1591Username','p1591Events','p1591IndexPresent','p1591-(username|event)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1591 exact revision, username/burst raw evidence and missing-index warning'

if($scriptText -notmatch "Read-Field 'p1592_revision'\) -ne '1592'"){throw 'missing P1592 exact revision'}
foreach($key in @('p1592Libinfo','p1592Registration','p1592-(libinfo|registration)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1592 exact revision, native Libinfo and selector reduction evidence'

if($scriptText -notmatch "Read-Field 'p1593_revision'\) -ne '1593'"){throw 'missing P1593 exact revision'}
foreach($key in @('p1593Backend','p1593Skeleton','p1593Store','p1593Fs','p1593-(backend|skeleton|store|fs)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1593 exact revision and native backend/store evidence'

if($scriptText -notmatch "Read-Field 'p1594_revision'\) -ne '1594'"){throw 'missing P1594 exact revision'}
foreach($key in @('p1594Early','p1594Bins','p1594Coverage','p1594-(early|bin)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1594 exact revision, VFS request/result and early store evidence'

if($scriptText -notmatch "Read-Field 'p1595_revision'\) -ne '1595'"){throw 'missing P1595 exact revision'}
foreach($key in @('p1595Scratch','p1595WakePc','p1595-(scratch|wake-pc)')){if(!$scriptText.Contains($key)){throw "missing $key"}}
'PASS P1595 exact revision, exclusive scratch and wake PC evidence'

if($scriptText -notmatch "Read-Field 'p1596_revision'\) -ne '1596'"){throw 'missing P1596 exact revision'}
foreach($key in @('p1596Thermal','p1596Idle','p1596Burst','p1596NameCache','p1596Hid')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText -notmatch "Read-Field 'p1597_revision'\) -ne '1597'"){throw 'missing P1597 exact revision'}
foreach($key in @('p1597Timer','p1597Cmu','p1597Gnss')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText -notmatch "Read-Field 'p1598_revision'\) -ne '1598'"){throw 'missing P1598 exact revision'}
foreach($key in @('p1598Bus','p1598IdleAdmission')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText -notmatch "Read-Field 'p1599_revision'\) -ne '1599'"){throw 'missing P1599 exact revision'}
foreach($key in @('p1599Wait','p1599Bus')){if(!$scriptText.Contains($key)){throw "missing $key"}}
if($scriptText -notmatch "Read-Field 'p1600_revision'\) -ne '1600'"){throw 'missing P1600 exact revision'}
if(!$scriptText.Contains('p1600Drivers')){throw 'missing P1600 driver evidence'}
if($scriptText -notmatch "Read-Field 'p1601_revision'\) -ne '1601'"){throw 'missing P1601 exact revision'}
if(!$scriptText.Contains('p1601Drivers')){throw 'missing P1601 owner wait evidence'}
if($scriptText -notmatch "Read-Field 'p1602_revision'\) -ne '1602'"){throw 'missing P1602 exact revision'}
if(!$scriptText.Contains('p1602Drivers')){throw 'missing P1602 IRQ admission evidence'}
if($scriptText -notmatch "Read-Field 'p1604_revision'\) -ne '1604'"){throw 'missing P1604 exact revision'}
if(!$scriptText.Contains('p1604Evidence')){throw 'missing P1603 requalification evidence'}
'PASS P1604 revision and Poster/rearm evidence, original guards unchanged'
