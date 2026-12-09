#requires -Version 5.1
# Host-only tests: load functions from AST, never execute entry point/open COM.
$ErrorActionPreference='Stop'
$t=$null;$e=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev1545-auto.ps1'),[ref]$t,[ref]$e)
if($e.Count){throw ($e|Out-String)}
foreach($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$true)){
    . ([scriptblock]::Create($f.Extent.Text))
}
function Fail-Expected([scriptblock]$Action){
    $failed=$false
    try{& $Action}catch{$failed=$true}
    if(!$failed){throw 'expected failure'}
}
# Real USB setter shape, not a fake readback.
$r=Get-Reply "prefix usb: sysctl kern.hakios.p1271467_arm=1: set (0)`r`n" 'p1271467_arm' '1'
Assert-Value $r.Kind 'ack' 'ACK'
$r=Get-Reply "usb: sysctl kern.hakios.p1271467_arm=1: Device busy (16)`n" 'p1271467_arm' '1'
Assert-Value $r.Kind 'error' 'refusal'
if(Get-Reply "usb: kern.hakios.p1271467_arm = 0`n" 'p1271467_arm' '1'){throw 'getter cannot certify arm'}
if(Get-Reply "usb: sysctl kern.hakios.p127147_mode=1: set (0)`n" 'p127147_mode' '2'){throw 'wrong ACK'}
if(Get-Reply 'usb: kern.hakios.p127147_stats = version=1 attempted=0' 'p127147_stats'){throw 'partial reply'}
$r=Get-Reply "log noise usb: kern.hakios.p127147_revision = 147`n" 'p127147_revision'
Assert-Value $r.Value 147 'read'
foreach($bad in @('p1271465_vendor_probe','p1271469_restore','p127147_reset','p1277_panel')){
    if(Test-WriteAllowed $bad 1){throw "Unexpected write allowlist $bad"}
}
if(Test-WriteAllowed 'p127147_mode' 0){throw 'Deep is not supported by harness'}
if(Test-WriteAllowed 'p127147_mode' 3){throw 'hardware mode allowed'}
if(!(Test-ThermalStop 'p12714-thermal: critical stop reason=1 SoC=93000')){throw 'thermal miss'}
if(!(Test-ThermalStop 'p127141-thermal: ticks=1 stop=1')){throw 'thermal periodic miss'}
if(Test-ThermalStop 'p127141-thermal: ticks=1 stop=0'){throw 'false thermal stop'}
Fail-Expected {Parse-Fields 'a=1 a=2'}
'PASS protocol, exact ACK, allowlist and thermal classifier'

# Exercise the real Read-Chunk with fragmented serial marker and raw capture.
$script:sp=[pscustomobject]@{IsOpen=$true}
$script:chunks=[Collections.Generic.Queue[string]]::new()
$script:sp|Add-Member ScriptMethod ReadExisting {if($script:chunks.Count){return $script:chunks.Dequeue()};return ''}
$script:log=[IO.StringWriter]::new();$script:events=$null
$script:tail='';$script:stopSeen=$false;$script:monitor=$true;$script:selector=2;$script:guard=1;$script:offSeen=$false;$script:wakeSeen=$false
$script:chunks.Enqueue('noise p127147-of');$script:chunks.Enqueue("f: selector=2 guard=1 at=123 frame=44`n")
[void](Read-Chunk);if($script:offSeen){throw 'early marker'}
[void](Read-Chunk);if(!$script:offSeen){throw 'split OFF missing'}
$script:chunks.Enqueue("p127147-wake: selector=1 guard=0 off_ms=5000 at=111`n")
[void](Read-Chunk);if($script:wakeSeen){throw 'wrong-mode wake'}
$script:chunks.Enqueue("p127147-wake: selector=2 guard=1 off_ms=5100 at=112`n")
[void](Read-Chunk);if(!$script:wakeSeen){throw 'wake missing'}
$script:chunks.Enqueue('p127141-thermal: ticks=1 st');$script:chunks.Enqueue("op=1`n")
[void](Read-Chunk);[void](Read-Chunk);if(!$script:stopSeen){throw 'split thermal stop missed'}
if($script:log.ToString() -notmatch 'p127147-off: selector=2'){throw 'raw stream not preserved'}
Fail-Expected {Assert-Thermal}
$script:sp.IsOpen=$false;Fail-Expected {Read-Chunk}
$script:log.Dispose()
'PASS fragmented serial phase markers, raw log and disconnect'

# The actual setter issues exactly one write in each ACK/refused/timeout case.
$script:stopSeen=$false;$script:monitor=$false;$script:events=$null;$script:writes=0;$script:response='';$script:replyMode='ack'
$script:sp=[pscustomobject]@{IsOpen=$true}
$script:sp|Add-Member ScriptMethod Write {
    param([string]$cmd)
    $script:writes++
    $script:response=switch($script:replyMode){
        'ack'{"usb: sysctl kern.hakios.p1271467_arm=1: set (0)`n"}
        'error'{"usb: sysctl kern.hakios.p1271467_arm=1: EPERM (1)`n"}
        default{''}
    }
}
function Read-Chunk {$v=$script:response;$script:response='';return $v}
Set-Once 'p1271467_arm' 1 80
Assert-Value $script:writes 1 'write count'
$script:replyMode='error';Fail-Expected {Set-Once 'p1271467_arm' 1 80}
Assert-Value $script:writes 2 'refused write count'
$script:replyMode='missing';Fail-Expected {Set-Once 'p1271467_arm' 1 80}
Assert-Value $script:writes 3 'missing ACK count'
Fail-Expected {Set-Once 'p127147_mode' 3 80}
Assert-Value $script:writes 3 'denied write count'
'PASS one-shot writes, no automatic retry'

$before=@{
    p1545_revision='1545';p1544_revision='1544';p1543_revision='1543';p1542_revision='1542';p1541_revision='1541';p1540_revision='1540';p1539_revision='1539';p1538_revision='1538';p15371_revision='15371';p1537_revision='1537';p1536_revision='1536';p1535_revision='1535';p1534_revision='1534';p1533_revision='1533';p1532_revision='1532';p1531_revision='1531';p1530_revision='1530';p1529_revision='1529';p1528_revision='1528';p1527_revision='1527';p1526_revision='1526';p1525_revision='1525';p1524_revision='1524';p1523_revision='1523';p1522_revision='1522';p1522_disp_hold_stats='qual=0 active=0 fault=0 pending_ms=0 composite=0';p1521_revision='1521';p152_revision='152';p152_disp_stats='fault=0 active=0 pending=0 persistent=0 transport_uncertain=0 qual=0';p150_revision='150';p127149_revision='149';p127148_revision='148';p127148_panel_stats='version=1 rearms=0 cycles=0 reviewed=0 attempted=0 armed=0 fenced=0 pending=0 host_reviews=0';p127148_auto_stats='owner=0 enabled=0 lease=0 timeout=0 fault=0 starts=0 restores=0 stage=0';p127147_revision='147';p9_panel_stats='mode=0 panel_sleep=0 panel_asleep=0 display_requested=1 panel_ready=1 DCS_only=1 DECON_DSIM_gated=unproven';p1273_boot_identity='version=1 nonce=1234567890abcdef';panel_id='9503811';
    p1271462_rx_stats='version=1 id=910443 source=1 attempts=1 id_reason=0 boot_vendor_skipped=1';
    p127147_stats='version=1 attempted=0 armed=0 dcs28=0 dcs29=0 phase=0 clean=0 visual_pass=0 visual_fail=0 fenced=0 review_pending=0 hardware_modes=0';
    p1271462_guard_stats='version=1 phase=0 gate=0 epoch=0 parks=0 adopts=0 releases=0 samples=0 violations=0 reason=0 seen=1';
    p1271467_recovery_stats='version=1 direct=1 attempted=0 armed=0 disabled=0';
    p1277_panel_stats='request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 sleep_verified=0';
    p1278_panel_stats='permission=1 off_count=0 clean=0 failed=0 pending=0';
    p127144_panel_stats='pending=0 fenced=0 post_active=0';
    p12714_thermal_stats='stop=0 stop_reason=0';
    p1277_auto_stats='enabled=0 own_lease=0 live_mode=0 fault=0 ufs_safe=1';
    p12711_pilot_owner='0'
}
Assert-Preflight $before
Assert-ScreenOn $before.p9_panel_stats
Fail-Expected {Assert-ScreenOn ($before.p9_panel_stats -replace 'display_requested=1','display_requested=0')}
Fail-Expected {Assert-ScreenOn ($before.p9_panel_stats -replace 'panel_asleep=0','panel_asleep=1')}
Fail-Expected {Assert-ScreenOn 'panel_ready=1 panel_asleep=0'}
foreach($case in @(@('p127147_revision','1469'),@('p127147_stats',($before.p127147_stats -replace 'attempted=0','attempted=1')),@('p1271467_recovery_stats',($before.p1271467_recovery_stats -replace 'armed=0','armed=1')),@('p1271462_rx_stats',($before.p1271462_rx_stats -replace 'id=910443','id=910444')),@('p12714_thermal_stats','stop=1 stop_reason=2'),@('p12711_pilot_owner','2'))){
    $b=$before.Clone();$b[$case[0]]=$case[1];Fail-Expected {Assert-Preflight $b}
}
$after=@{
    p1273_boot_identity=$before.p1273_boot_identity;
    p127148_auto_stats=$before.p127148_auto_stats;
    p127147_stats='version=1 selector=2 mode=3 guard=1 attempted=1 armed=0 dcs28=1 dcs29=1 sleep_in_attempts=0 sleep_out_attempts=0 decoder_attempts=0 replay_attempts=0 off_ms=5100 sleep_verified=0 off_verified=0 phase=0 profile=0 applied=0 brightness_updates=0 brightness_blocked=0 clean=1 post_result=1 visual_pass=0 visual_fail=0 review_pending=1 fenced=0 hardware_modes=0';
    p1271462_guard_stats='version=1 phase=0 gate=1 epoch=1 parks=1 adopts=1 releases=1 samples=3 violations=0 reason=0 start_frame=44 end_frame=44 start_shadow=0 end_shadow=0 start_trig=1011 end_trig=1011 seen=1';
    p1277_panel_stats='request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 fallback=0 sleep=0 sleep_verified=0 latch29=1';
    p1278_panel_stats='off_mode=3 off_count=1 clean=1 replays=0 reason=0 refusal=0 failed=0 pending=0';
    p127144_panel_stats='pending=1 fenced=0 post_active=0 post_result=1 host_clean=1 visual_pass=0 visual_fail=0';
    p12714_thermal_stats='stop=0 stop_reason=0';
    p12711_pilot_owner='2'
}
Assert-Completed $before $after 2 5
$shallow=$after.Clone()
$shallow.p127147_stats=$after.p127147_stats -replace 'selector=2 mode=3 guard=1','selector=1 mode=1 guard=0'
$shallow.p1271462_guard_stats=$before.p1271462_guard_stats
$shallow.p1278_panel_stats=$after.p1278_panel_stats -replace 'off_mode=3','off_mode=1'
Assert-Completed $before $shallow 1 5
foreach($field in @('sleep_in_attempts','sleep_out_attempts','decoder_attempts','replay_attempts','brightness_updates','fenced','phase')){
    $b=$after.Clone();$b.p127147_stats=$after.p127147_stats -replace "\b$field=0\b","$field=1"
    Fail-Expected {Assert-Completed $before $b 2 5}
}
foreach($pair in @(@('end_frame=44','end_frame=45'),@('parks=1','parks=0'),@('violations=0','violations=1'),@('end_trig=1011','end_trig=1001'))){
    $b=$after.Clone();$b.p1271462_guard_stats=$after.p1271462_guard_stats.Replace($pair[0],$pair[1])
    Fail-Expected {Assert-Completed $before $b 2 5}
}
$b=$after.Clone();$b.p1273_boot_identity='version=1 nonce=0000000000000001';Fail-Expected {Assert-Completed $before $b 2 5}
$b=$after.Clone();$b.p127147_stats=$after.p127147_stats -replace 'off_ms=5100','off_ms=200';Fail-Expected {Assert-Completed $before $b 2 5}
$b=$after.Clone();$b.p127144_panel_stats=$after.p127144_panel_stats -replace 'post_result=1','post_result=2';Fail-Expected {Assert-Completed $before $b 2 5}
'PASS preflight, guarded/shallow completion, reboot identity and negative gates'

$lines=@('p127147-off: selector=2 guard=1 at=1 frame=44')
for($i=0;$i -lt 11;$i++){$lines+="max77705: fg: t $($i*10) s, 80.0%, 1000 mAh, current -100 mA, avg -100 mA, QH 1, voltage_uv 4000000, external 1, charger_state 11"}
$lines+='p127147-wake: selector=2 guard=1 off_ms=110000 at=2'
$power=Get-PowerReport ($lines -join "`n") 2
Assert-Value $power.qualified $true 'power qualified'
Assert-Value $power.steadySamples 7 'steady samples'
if([Math]::Abs($power.batteryMeanSignedW+0.4) -gt 0.00001 -or $null -ne $power.usbInputW){throw 'power arithmetic or USB inference'}
$power=Get-PowerReport (($lines -join "`n") -replace 'off_ms=110000','off_ms=5000') 2
Assert-Value $power.qualified $false 'short power refused'
$power=Get-PowerReport ($lines[0..10] -join "`n") 2
Assert-Value $power.qualified $false 'missing wake refused'
$lines[6]=$lines[6].Replace('external 1','external 0')
$power=Get-PowerReport ($lines -join "`n") 2
Assert-Value $power.qualified $false 'changed charger refused'
'PASS power report trimming, signed battery watts, incomplete and mixed-source refusal'
# Wait for the actual post29 outcome, not a fixed sleep on the lock screen.
$script:postReads=0;$script:postPumps=0
function Read-Field([string]$Name,[int]$Attempts,[int]$TimeoutMs){
    Assert-Value $Name 'p127147_stats' 'post poll key'
    $script:postReads++
    if($script:postReads -eq 1){return 'post_result=0'}
    return 'post_result=1'
}
function Pump([int]$Milliseconds){$script:postPumps++}
Wait-Post29
Assert-Value $script:postReads 2 'post poll reads'
Assert-Value $script:postPumps 1 'post poll wait'
Wait-Post29
Assert-Value $script:postPumps 1 'completed post no wait'
'PASS live awake admission and immediate post29 readiness'
# Reviewed first cycle -> exact cumulative second cycle.
$prior=$before.Clone()
$prior.p127148_panel_stats='rearms=0 cycles=1 reviewed=1 attempted=1 armed=0 fenced=0 pending=0 host_reviews=0'
$prior.p127147_stats=$before.p127147_stats -replace 'attempted=0','attempted=1' -replace 'dcs28=0','dcs28=1' -replace 'dcs29=0','dcs29=1' -replace 'clean=0','clean=1' -replace 'visual_pass=0','visual_pass=1'
$prior.p1271462_guard_stats=$after.p1271462_guard_stats
$prior.p1271467_recovery_stats=$before.p1271467_recovery_stats -replace 'attempted=0','attempted=1'
$prior.p1278_panel_stats=$before.p1278_panel_stats -replace 'off_count=0','off_count=1' -replace 'clean=0','clean=1'
Assert-Preflight $prior 1
$second=$after.Clone()
$second.p127147_stats=$after.p127147_stats -replace 'dcs28=1','dcs28=2' -replace 'dcs29=1','dcs29=2' -replace 'clean=1','clean=2' -replace 'visual_pass=0','visual_pass=1'
$second.p1271462_guard_stats=$after.p1271462_guard_stats -replace 'epoch=1','epoch=2' -replace 'parks=1','parks=2' -replace 'adopts=1','adopts=2' -replace 'releases=1','releases=2'
$second.p1277_panel_stats=$after.p1277_panel_stats -replace 'latch29=1','latch29=2'
$second.p1278_panel_stats=$after.p1278_panel_stats -replace 'off_count=1','off_count=2' -replace 'clean=1','clean=2'
$second.p127144_panel_stats=$after.p127144_panel_stats -replace 'host_clean=1','host_clean=2' -replace 'visual_pass=0','visual_pass=1'
Assert-Completed $prior $second 2 5 1
Fail-Expected {Assert-Completed $prior $after 2 5 1}
$b=$second.Clone();$b.p127148_auto_stats='owner=1 enabled=0 lease=1 timeout=1 fault=0';Fail-Expected {Assert-Completed $prior $b 2 5 1}
foreach($bad in @('p127148_fvp_plan','p127148_pd_stats','p127148_mif','p127148_int','p127148_pd_off')){if(Test-WriteAllowed $bad 1){throw "unsafe write $bad"}}
if(!(Test-WriteAllowed 'p127148_rearm' 1) -or !(Test-WriteAllowed 'p127148_auto' 1)){throw 'missing explicit controls'}
'PASS cumulative same-boot review, stale cycle and failed rollback rejection'
# Exercise new auto-resume from a source-faithful cumulative witness.
# p1278.reviewed is the guarded-mode bitmask 4, NOT the number of cycles.
# post_gen is retained after review; only post_active must be zero.
function New-ResumeFixture([int]$n,[int]$stage){
    $b=$before.Clone()
    $b.p127148_panel_stats="version=1 rearms=$([Math]::Max(0,$n-1)) cycles=$n reviewed=$n attempted=$([int]($n -gt 0)) armed=0 fenced=0 pending=0 host_reviews=0"
    $b.p127148_auto_stats="version=1 owner=0 starts=$n restores=$n timeout=0 enabled=0 lease=0 stage=$stage fault=0"
    $b.p1271462_rx_stats+=' rx_fenced=0 rx_reason=0'
    $b.p1271467_recovery_stats="version=1 armed=0 consumed=$n expired=0 rejected=0 resync_fail=0 direct=1 attempted=$([int]($n -gt 0)) reason=0 disabled=0"
    $b.p127147_stats="version=1 selector=$(if($n){2}else{0}) mode=$(if($n){3}else{0}) guard=$([int]($n -gt 0)) attempted=$([int]($n -gt 0)) armed=0 dcs28=$n dcs29=$n sleep_in_attempts=0 sleep_out_attempts=0 decoder_attempts=0 replay_attempts=0 sleep_verified=0 phase=0 brightness_updates=0 brightness_blocked=0 clean=$n post_result=$([int]($n -gt 0)) visual_pass=$n visual_fail=0 review_pending=0 fenced=0 hardware_modes=0"
    $b.p1271462_guard_stats="version=1 phase=0 gate=0 epoch=$n parks=$n adopts=$n releases=$n samples=78 violations=0 reason=0 start_frame=1866 end_frame=1866 start_shadow=0 end_shadow=0 start_trig=1011 end_trig=1011 seen=1 awake_abort_faults=0"
    $b.p1277_panel_stats="permission=1 request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 sleep_verified=0 sleep=0 fallback=0 latch29=$n"
    $b.p1278_panel_stats="permission=1 off_mode=$(if($n){3}else{0}) off_verified=0 off_count=$n clean=$n reviewed=$(if($n){4}else{0}) reason=0 refusal=0 replays=0 failed=0 pending=0"
    $b.p127144_panel_stats="host_clean=$n visual_pass=$n visual_fail=0 pending=0 fenced=0 post_gen=$(if($n){3*$n}else{0}) post_active=0 post_result=$([int]($n -gt 0))"
    $b.p1277_auto_stats="permission=0 enabled=0 state=0 stage=$stage abox_driver_ok=$([int]($stage -ge 5)) own_lease=0 live_mode=0 fault=0 ufs_safe=1"
    return $b
}
Assert-Value (Get-ResumePrior (New-ResumeFixture 0 0)) 0 'fresh boot'
$resume=New-ResumeFixture 1 4
Assert-Value (Get-ResumePrior $resume) 1 'reviewed stage4 resume'
Assert-Value (Get-ResumePrior (New-ResumeFixture 3 5)) 3 'review bitmask remains 4'
Assert-Value (Get-ResumePrior (New-ResumeFixture 63 5)) 63 'last allowed rearm'
Fail-Expected {Get-ResumePrior (New-ResumeFixture 64 5)}
Fail-Expected {Get-ResumePrior $resume -FreshOnly}
foreach($case in @(
    @('p127148_panel_stats','reviewed=1','reviewed=0'),
    @('p127148_panel_stats','rearms=0','rearms=1'),
    @('p127148_auto_stats','restores=1','restores=0'),
    @('p127148_auto_stats','stage=4','stage=5'),
    @('p127147_stats','visual_pass=1','visual_pass=0'),
    @('p127147_stats','review_pending=0','review_pending=1'),
    @('p127147_stats','dcs29=1','dcs29=0'),
    @('p1271462_guard_stats','end_frame=1866','end_frame=1867'),
    @('p1271462_guard_stats','adopts=1','adopts=0'),
    @('p1271462_guard_stats','awake_abort_faults=0','awake_abort_faults=1'),
    @('p1271462_rx_stats','rx_fenced=0','rx_fenced=1'),
    @('p1271467_recovery_stats','consumed=1','consumed=0'),
    @('p1278_panel_stats','reviewed=4','reviewed=1'),
    @('p127144_panel_stats','post_active=0','post_active=3'),
    @('p1277_auto_stats','own_lease=0','own_lease=3')
)){
    $b=$resume.Clone();$b[$case[0]]=$b[$case[0]].Replace($case[1],$case[2])
    Fail-Expected {Get-ResumePrior $b}
}
# Use the actual 120316 snapshot bundle when present. The reviewed mode mask
# is reconstructed from the recorded successful review and exact source semantics.
$actualDir=Join-Path (Split-Path $PSScriptRoot -Parent) 'logs/rev15-20261203-120316/cycle-01-Rev15-75s'
if(Test-Path -LiteralPath $actualDir){
    $actual=@{}
    foreach($file in @('snapshot-before.txt','snapshot-after.txt','snapshot-reviewed.txt','platform-after.txt')){
        foreach($line in Get-Content -LiteralPath (Join-Path $actualDir $file)){
            if($line -match '^([a-zA-Z0-9_]+) = (.*)$'){$actual[$Matches[1]]=$Matches[2]}
        }
    }
    $actual.p1278_panel_stats=$actual.p1278_panel_stats.Replace('reviewed=0','reviewed=4')
    # Rev152-only fields are synthetic; legacy capture cannot prove new hardware.
    $actual.p1545_revision='1545';$actual.p1544_revision='1544';$actual.p1543_revision='1543';$actual.p1542_revision='1542';$actual.p1541_revision='1541';$actual.p1540_revision='1540';$actual.p1539_revision='1539';$actual.p1538_revision='1538';$actual.p15371_revision='15371';$actual.p1537_revision='1537';$actual.p1536_revision='1536';$actual.p1535_revision='1535';$actual.p1534_revision='1534';$actual.p1533_revision='1533';$actual.p1532_revision='1532';$actual.p1531_revision='1531';$actual.p1530_revision='1530';$actual.p1529_revision='1529';$actual.p1528_revision='1528';$actual.p1527_revision='1527';$actual.p1526_revision='1526';$actual.p1525_revision='1525';$actual.p1524_revision='1524';$actual.p127148_panel_stats+=' host_reviews=0';$actual.p1523_revision='1523';$actual.p1522_revision='1522';$actual.p1522_disp_hold_stats='qual=0 active=0 fault=0 pending_ms=0 composite=0';$actual.p1521_revision='1521';$actual.p152_revision='152';$actual.p152_disp_stats='fault=0 active=0 pending=0 persistent=0 transport_uncertain=0 qual=0'
    Assert-Value (Get-ResumePrior $actual) 1 '120316 reconstructed live resume witness'
    Assert-Value (Get-FieldNumber (Parse-Fields $actual.p127148_auto_stats) 'stage') 4 '120316 stage preserved'
}
'PASS fresh/reviewed auto-resume, retained post generation, mode bitmask, interrupted rearm and 64-cycle limit'
$t0=@{p150_transport_stats='channel=0 uncertain=0 write_allowed=0 answers=79';p127149_transport_stats='uncertain=0 timeouts=0'}
$t1=$t0.Clone();$t1.p150_transport_stats='channel=0 uncertain=0 write_allowed=0 answers=122'
Assert-Value (Get-TransportObservation $t0 $t1 @{}) 'CLEAN_OBSERVED' 'clean response'
Assert-Value (Get-TransportObservation $t0 $t0 @{}) 'NOT_EXERCISED' 'no responses'
Assert-Value (Get-TransportObservation $t0 @{} @{}) 'UNKNOWN' 'missing response'
$bad=$t1.Clone();$bad.p127149_transport_stats='uncertain=1 timeouts=1'
Assert-Value (Get-TransportObservation $t0 $bad @{}) 'UNCERTAIN' 'timeout'
$r1=[pscustomobject]@{status='pass';kernelReview='confirmed';module=@{stageQualified=$true;floor598_ms=70000;presenterExercised=$true;ufsFastStatus='NOT_EXERCISED';transportStatus='CLEAN_OBSERVED';dvfs_answers=43}}
$r2=[pscustomobject]@{status='pass';kernelReview='confirmed';module=@{stageQualified=$true;floor598_ms=90000;presenterExercised=$true;ufsFastStatus='EXERCISED';transportStatus='CLEAN_OBSERVED';dvfs_answers=42}}
Assert-Value (Get-SuiteEvidence @($r1) 'Rev152').requestedEvidenceComplete $false 'single clean cycle insufficient'
$r1.module.dispQual=1;$r2.module.dispQual=3
Assert-Value (Get-SuiteEvidence @($r1,$r2) 'Rev152' $false $true).requestedEvidenceComplete $true 'two clean cycles and reviewed pulses'
$r2.module.ufsFastStatus='NOT_EXERCISED'
Assert-Value (Get-SuiteEvidence @($r1,$r2) 'Rev152' $false $true).ufsFastStatus 'NOT_EXERCISED' 'no false fast pass'
Assert-Value (Get-SuiteEvidence @($r1,$r2) 'Rev152' $false $true).requestedEvidenceComplete $true 'natural UFS event not required'
Assert-Value (Get-SuiteEvidence @($r1,$r2) 'Rev152Control').requestedEvidenceComplete $true 'control'
$r2.module.transportStatus='UNCERTAIN'
Assert-Value (Get-SuiteEvidence @($r1,$r2) 'Rev152Control').requestedEvidenceComplete $false 'uncertain transport'
'PASS independent panel, qualification, UFS event and multi-cycle transport evidence'
$ds='fault=0 active=0 pending=0 persistent=0 transport_uncertain=0 qual=0'
Assert-Value (Select-DispPulse $ds 4 $false) 0 'stage4 refuses pilot'
Assert-Value (Select-DispPulse $ds 5 $false) 0 'all low pulses blocked'
Assert-Value (Select-DispPulse ($ds.Replace('qual=0','qual=1')) 5 $false) 0 '134 blocked'
Assert-Value (Select-DispPulse ($ds.Replace('qual=0','qual=3')) 5 $false) 0 'both qualified'
Assert-Value (Select-DispPulse ($ds.Replace('transport_uncertain=0','transport_uncertain=1')) 5 $false) 0 'uncertain refuses'
Assert-Value (Select-DispPulse $ds 5 $true) 0 'skip'
Fail-Expected {Select-DispPulse ($ds.Replace('pending=0','pending=200000')) 5 $false}
Fail-Expected {Select-DispPulse ($ds.Replace('fault=0','fault=1')) 5 $false}
foreach($v in @(0,1,400000,640000)){if(Test-WriteAllowed 'p152_disp_probe' $v){throw 'illegal DISP rate'}}
foreach($v in @(200000,134000)){if(Test-WriteAllowed 'p152_disp_probe' $v){throw 'unexpected low pulse authority'}}
'PASS bounded DISP pilot selection and no raw writes'
Assert-Value (Get-DeltaField @{x='v=100'} @{x='v=150'} 'x' 'v') 50 'delta'
Fail-Expected {Get-DeltaField @{x='v=100'} @{x='v=50'} 'x' 'v'}
if($null -ne (Get-DeltaField @{} @{x='v=150'} 'x' 'v')){throw 'missing evidence treated as zero'}
foreach($key in @('p127149_bus_plan','p127149_transport_stats','p127149_owner_names','p127149_pd_off','p127149_mif','p127149_int','p12713_ufs_hold')){if(Test-WriteAllowed $key 1){throw "unsafe write $key"}}
foreach($key in @('p127149_present_wait','p127149_retry','p150_ufs_retry','p152_cpu_retry')){if(!(Test-WriteAllowed $key 1) -or !(Test-WriteAllowed $key 0) -or (Test-WriteAllowed $key 2)){throw "incorrect opt-in $key"}}
'PASS module evidence deltas and safety allowlist'
if(Test-WriteAllowed 'p127148_wifi_pm' 1){throw 'PM test deliberately skipped, no PM writes'}
$on=Parse-Fields 'display_requested=1 panel_asleep=0 panel_ready=1'
$off=Parse-Fields 'display_requested=0'
$armed=Parse-Fields 'selector=2 armed=1 attempted=0 fenced=0'
$parked=Parse-Fields 'selector=2 guard=1 off_verified=1 phase=2 fenced=0'
Test-PowerPrecondition off $on $armed $false $false
Test-PowerPrecondition wake $off $parked $true $false
Fail-Expected {Test-PowerPrecondition off $on $armed $true $false}
Fail-Expected {Test-PowerPrecondition wake $off $parked $true $true}
Fail-Expected {Test-PowerPrecondition wake $on $parked $true $false}
Fail-Expected {Test-PowerPrecondition wake $off $parked $false $false}
Assert-Value (Get-ButtonReply ("usb: button: pressed and let go"+[char]10)) 'ack' 'button release'
Assert-Value (Get-ButtonReply ("usb: button: no thread for it"+[char]10)) 'error' 'button refusal'
Assert-Value (Get-ButtonReply 'usb: button: pressed and let go') '' 'partial ACK'
# Real Rev15 capture L12081: userland text precedes the USB marker.
$interleaved="2026-12-03 19:01:58.512806+0000 backboardd[18:2870] [UISensor]   send mode pockeusb: button: pressed and let go`r`nt/3 to proximity service 100A250900004"
Assert-Value (Get-ButtonReply $interleaved) 'ack' 'interleaved release ACK'
Assert-Value (Get-ButtonReply ('noiseusb: button: no thread for it'+[char]10)) 'error' 'interleaved refusal'
Assert-Value (Get-ButtonReply ('noiseusb: button: pressed and let go'+[char]10+'noiseusb: button: no thread for it'+[char]10)) 'error' 'refusal precedence'
Assert-Value (Get-ButtonReply 'noiseusb: button: pressed and let go') '' 'interleaved partial ACK'
Assert-Value (Get-ButtonReply ('noiseusb: button: pressed and let go unexpectedly'+[char]10)) '' 'exact suffix required'
$script:powerSent=@{};$script:offSeen=$false;$script:wakeSeen=$false;$script:stopSeen=$false;$script:powerWrites=0;$script:buttonReply=''
function Read-Field([string]$Name,[int]$Attempts,[int]$TimeoutMs){
    if($Name -eq 'p9_panel_stats'){return 'display_requested=1 panel_asleep=0 panel_ready=1'}
    if($Name -eq 'p127147_stats'){return 'selector=2 armed=1 attempted=0 fenced=0'}
    throw 'unexpected read'
}
function Read-Chunk {$r=$script:buttonReply;$script:buttonReply='';return $r}
$script:sp=[pscustomobject]@{}
$script:sp|Add-Member ScriptMethod Write {
    param([string]$cmd)
    if($cmd -cne ("button lock"+[char]10)){throw 'wrong console button'}
    $script:powerWrites++
    $script:buttonReply="backboardd [UISensor] send mode pockeusb: button: pressed and let go"+[char]10
}
Send-PowerOnce off
Assert-Value $script:powerWrites 1 'one power event'
Fail-Expected {Send-PowerOnce off}
Assert-Value $script:powerWrites 1 'no repeat after release'
$script:powerSent=@{};$script:offSeen=$true
Fail-Expected {Send-PowerOnce off}
Assert-Value $script:powerWrites 1 'no toggle after earlier OFF'
'PASS automatic button guard, interleaved ACK regression, and no duplicate command'
'Rev15 serial host mocks PASS (no physical device)'

# Replay the actual state pattern: WARM, NORMAL, duplicate, distinct NORMAL.
$x=@{ms=0;count=0}
$x=Update-DispReady $x 'sample_ms=463854 valid=1 state=2 stop_reason=0'
Assert-Value $x.count 0 'WARM no admission'
$x=Update-DispReady $x 'sample_ms=486000 valid=1 state=0 stop_reason=0'
Assert-Value $x.count 1 'first fresh NORMAL'
$x=Update-DispReady $x 'sample_ms=486000 valid=1 state=0 stop_reason=0'
Assert-Value $x.count 1 'duplicate no progress'
$x=Update-DispReady $x 'sample_ms=487000 valid=1 state=0 stop_reason=0'
Assert-Value $x.count 2 'second fresh NORMAL'
$x=Update-DispReady $x 'sample_ms=0 valid=0 state=4 stop_reason=0'
Assert-Value $x.count 0 'blind reset'
Fail-Expected {Update-DispReady $x 'sample_ms=488000 valid=1 state=5 stop_reason=1'}
$x=Update-DispReady @{ms=1000;count=1} 'sample_ms=5000 valid=1 state=0 stop_reason=0'
Assert-Value $x.count 1 'gap reset'
Fail-Expected {Update-DispReady @{ms=5000;count=1} 'sample_ms=4000 valid=1 state=0 stop_reason=0'}
'PASS deferred pilot thermal sequence, stale/duplicate rejection and bounded readiness'
$raw='p150-ufs-owner: lease=10529162245 at=10046629308 gen=957 pid=30 tid=284 task=89 op=1 part=24 bytes=106496 begin=10046616122 end=10046631319 error=0 scope=native_submit_overlap'
$hits=@(Get-UfsOverlapEvidence $raw 'version=1 scope=live_identity_match rows=30:89:var_sync')
Assert-Value $hits.Count 1 'real overlap row'
Assert-Value $hits[0].name 'var_sync' 'task identity'
Assert-Value $hits[0].bytes 106496 'write size'
Assert-Value @(Get-UfsOverlapEvidence ($raw.Replace('at=10046629308','at=10046631320')) '').Count 0 'reject nonoverlap'
Assert-Value (@(Get-UfsOverlapEvidence $raw 'rows=30:90:wrong')[0]).name '?' 'PID reuse not attributed'
'PASS native UFS exact overlap and PID/task join'
# Actual deferred wait, with a fake monotonic clock and read-only serial.
$script:offSeen=$true;$script:wakeSeen=$false;$script:stopSeen=$false
$script:fakeClock=[pscustomobject]@{ElapsedMilliseconds=0}
$script:thermalQueue=@()
$script:thermalIndex=0
function Read-Field([string]$Name,[int]$Attempts,[int]$TimeoutMs){
    switch($Name){
        'p152_thermal_stats' {
            $i=[Math]::Min($script:thermalIndex,$script:thermalQueue.Count-1)
            $script:thermalIndex++
            return $script:thermalQueue[$i]
        }
        'p127147_stats' {return 'off_verified=1 guard=1 phase=2 fenced=0'}
        'p127148_auto_stats' {return 'owner=0 enabled=0 lease=0 stage=5 fault=0'}
        default {throw "unexpected read $Name"}
    }
}
function Pump([int]$Milliseconds){$script:fakeClock.ElapsedMilliseconds+=$Milliseconds}
function Add-Content {param($LiteralPath,$Encoding,$Value)}
$script:thermalQueue=@('sample_ms=1000 valid=1 state=2 stop_reason=0','sample_ms=3000 valid=1 state=0 stop_reason=0','sample_ms=3000 valid=1 state=0 stop_reason=0','sample_ms=5000 valid=1 state=0 stop_reason=0')
$w=Wait-DispReady $script:fakeClock 110 '.'
Assert-Value $w.ready $true 'deferred loop readiness'
Assert-Value $w.reads 4 'cached sample not counted'
Assert-Value $w.elapsed_ms 6000 'bounded polling'
$script:fakeClock.ElapsedMilliseconds=0;$script:thermalIndex=0
$script:thermalQueue=@('sample_ms=1000 valid=1 state=2 stop_reason=0')
$w=Wait-DispReady $script:fakeClock 110 '.'
Assert-Value $w.ready $false 'no forced pilot'
Assert-Value $w.elapsed_ms 35000 '35s deadline'
$script:fakeClock.ElapsedMilliseconds=0
$w=Wait-DispReady $script:fakeClock 30 '.'
Assert-Value $w.elapsed_ms 15000 'reserve remainder of short OFF'
$script:fakeClock.ElapsedMilliseconds=0;$script:wakeSeen=$true
Fail-Expected {Wait-DispReady $script:fakeClock 110 '.'}
'PASS actual deferred wait, bounded timeout and early wake stop'

$ps='qual=3 transport_uncertain=0'
$hs='qual=0 active=0 fault=0 pending_ms=0 composite=0 stock_control=3 worker_control=3'
$cmds=@(0,0,0,0,0,0)
$qs=@(0,1,3,7,15,31)
for($i=0;$i -lt $qs.Count;$i++){
    Assert-Value (Select-DispHold $ps ($hs.Replace('qual=0',('qual='+$qs[$i]))) 5 $false 110) $cmds[$i] 'ordered hold'
}
Assert-Value (Select-DispHold 'qual=1 transport_uncertain=0' $hs 5 $false 110) 0 'needs both pulses'
Assert-Value (Select-DispHold $ps $hs 4 $false 110) 0 'stage4'
Assert-Value (Select-DispHold $ps ($hs.Replace('qual=0','qual=3')) 5 $false 60) 0 'insufficient OFF budget'
Assert-Value (Select-DispHold $ps $hs 5 $true 110) 0 'skip'
Assert-Value (Select-DispHold $ps ($hs.Replace('qual=0','qual=1').Replace('stock_control=3','stock_control=0')) 5 $false 110) 0 '20s needs stock20'
Assert-Value (Select-DispHold $ps ($hs.Replace('qual=0','qual=3').Replace('stock_control=3','stock_control=1')) 5 $false 110) 0 '60s needs stock60'
Fail-Expected {Select-DispHold $ps ($hs.Replace('qual=0','qual=2')) 5 $false 110}
Fail-Expected {Select-DispHold $ps ($hs.Replace('fault=0','fault=1')) 5 $false 110}
foreach($v in @(420020,430005,440005)){if(!(Test-WriteAllowed 'p1522_disp_hold' $v)){throw 'hold/control allowlist missing'}}
foreach($v in @(200005,200020,200060,134005,134020,134060)){if(Test-WriteAllowed 'p1522_disp_hold' $v){throw 'blocked low hold allowed'}}
foreach($v in @(200000,134000,200001,134120)){if(Test-WriteAllowed 'p1522_disp_hold' $v){throw 'unbounded hold allowed'}}
if(Test-WriteAllowed 'p12711_hash_policy' 2){throw 'unqualified hash skip allowed'}
$script:wakeSeen=$false;$script:fakeClock.ElapsedMilliseconds=0;$script:thermalIndex=0
$w=Wait-DispReady $script:fakeClock 110 '.' 60
Assert-Value $w.elapsed_ms 32000 '60s hold + reserve'
'PASS hold ladder, bounded duration, and independent allowlist'
# Exercise the actual experiment profile constructor with real switch
# parameter objects, including omitted and explicitly false switches.
$off=[System.Management.Automation.SwitchParameter]::new($false)
$on=[System.Management.Automation.SwitchParameter]::new($true)
foreach($flag in @($off,$on)){
    $extra=Get-ExperimentProfile 0 1 -Exact:$flag
    Assert-Value $extra.p12711_hash_policy ([int]([bool]$flag)) 'GL exact switch conversion'
    if($extra.p12711_hash_policy -isnot [int]){throw 'GL policy must be integer'}
    foreach($key in $extra.Keys){if(!(Test-WriteAllowed $key $extra[$key])){throw "profile not allowed: $key"}}
}
$extra=Get-ExperimentProfile 0 1
Assert-Value $extra.p12711_hash_policy 0 'default omitted switch'
$extra=Get-ExperimentProfile 100 256 -Exact
Assert-Value $extra.p12711_hash_policy 1 'explicit switch'
Assert-Value $extra.p1522_ufs_irq 100 'IRQ value'
Assert-Value $extra.p1522_gl_timing_stride 256 'timing value'
'PASS Windows PowerShell 5.1 experiment profile switch conversion'

$default=@(Get-IntegratedPlan $false)
Assert-Value $default.Count 2 'stock-only default'
Assert-Value @($default|Where-Object kind -eq 'varcoord').Count 0 'VarCoord opt-in only'
$plan=@(Get-IntegratedPlan $false $false $false $true)
Assert-Value $plan.Count 5 'focused A/B/A plan'
Assert-Value $plan[0].name 'A0-stock' 'initial stock'
Assert-Value @($plan|Where-Object kind -eq 'varcoord').Count 2 'two bounded planned-flush trials'
Assert-Value @($plan|Where-Object kind -eq 'apfs').Count 0 'APFS now independent awake'
for($i=1;$i -lt $plan.Count;$i+=2){Assert-Value $plan[$i+1].kind 'stock' 'B followed by A'}
$irqPlan=@(Get-IntegratedPlan $true)
Assert-Value $irqPlan.Count 2 'IRQ100 now independent awake'
Assert-Value @($irqPlan|Where-Object kind -eq 'irq').Count 0 'no late IRQ candidate'
Assert-Value @(Get-IntegratedPlan $true $true).Count 4 'explicit worker controls'
$extra=Get-ExperimentProfile 0 1 -QuietMs:750 -Cursor:$false
Assert-Value $extra.p1523_ufs_quiet_ms 750 'shorter retry candidate'
Assert-Value $extra.p1523_apfs_cursor 0 'cursor default'
$extra=Get-ExperimentProfile 0 1 -Cursor
Assert-Value $extra.p1523_apfs_cursor 2 'probe-only cursor opt-in'
foreach($v in @(750,1000,1500)){if(!(Test-WriteAllowed 'p1523_ufs_quiet_ms' $v)){throw 'quiet allowlist'}}
foreach($v in @(0,500,749,1499)){if(Test-WriteAllowed 'p1523_ufs_quiet_ms' $v){throw 'unsafe quiet allowed'}}
if(!(Test-WriteAllowed 'p1523_apfs_cursor' 2) -or !(Test-WriteAllowed 'p1523_apfs_cursor' 3) -or (Test-WriteAllowed 'p1523_apfs_cursor' 4)){throw 'bounded cursor allowlist'}
Assert-ReadFingerprints @('a','b','c') @('a','b','c')
Fail-Expected {Assert-ReadFingerprints @('a','b','c') @('a','b','d')}
Fail-Expected {Assert-ReadFingerprints @('a','b','c') @('a','b')}
Assert-Value (Get-PhaseExercise 'retry' @{fast_count=0}) 'NOT_EXERCISED' 'no event'
Assert-Value (Get-PhaseExercise 'retry' @{fast_count=1;ufsFastStatus='EXERCISED'}) 'OBSERVED' 'retry observed'
Assert-Value (Get-PhaseExercise 'irq' @{ufsReadIntegrity='SAMPLED_READ_MATCH';ufsIrqDelta=2;ufsIrqWaitDelta=0}) 'NOT_EXERCISED' 'IRQ wait absent'
Assert-Value (Get-PhaseExercise 'apfs' @{apfsHitDelta=0}) 'NOT_EXERCISED' 'no cursor hit'
if(Get-Reply "usb: p1522 hold worker queued value=200020; completion ACK follows rollback`n" 'p1522_disp_hold' '200020'){throw 'queue not completion'}
if(Get-Reply "usb: p1523 hold worker running value=200020; transport live, not clock proof`n" 'p1522_disp_hold' '200020'){throw 'heartbeat not completion'}
'PASS integrated schedule, scope, exact sampled read comparison and USB progress isolation'

$h=New-ResumeFixture 1 5
$h.p127148_panel_stats=$h.p127148_panel_stats.Replace('host_reviews=0','host_reviews=1')
$h.p127147_stats=$h.p127147_stats.Replace('visual_pass=1','visual_pass=0')
$h.p127144_panel_stats=$h.p127144_panel_stats.Replace('visual_pass=1','visual_pass=0')
Assert-Value (Get-ResumePrior $h) 1 'host-only prior without optical approval'
$bad=$h.Clone();$bad.p127148_panel_stats=$bad.p127148_panel_stats.Replace('host_reviews=1','host_reviews=2')
Fail-Expected {Get-ResumePrior $bad}
if(!(Test-WriteAllowed 'p1278_panel_review' 3)){throw 'host closure missing'}
if(!(Test-WriteAllowed 'p1522_disp_hold' 400020)){throw 'stock control missing'}
if(Test-WriteAllowed 'p1522_disp_hold' 400005){throw 'unsupported stock duration'}
$rr=[pscustomobject]@{status='pass';kernelReview='confirmed';visual='not_observed';module=@{stageQualified=$true;floor598_ms=1;presenterExercised=$true;transportStatus='CLEAN_OBSERVED';dvfs_answers=1}}
$ss=Get-SuiteEvidence @($rr) 'Rev152' $true $true
Assert-Value $ss.hostPass $true 'host pass'
Assert-Value $ss.panelPass $false 'no fabricated optical pass'
$g="p1524-gl-epoch: ctx=0x1 epoch=1 mode=1 stride=1 compares=360`n"
Assert-Value @(Get-GlEpochEvidence $g 1 1).Count 0 'no applied epoch'
$g="p1524-gl-applied: ctx=0x1 epoch=1 mode=1 stride=1`n"+$g
Assert-Value @(Get-GlEpochEvidence $g 1 1).Count 1 'matched applied epoch'
$a=@{hash='abcd';entries='5';bytes='120';offset='120';calls='2';eof='1'}
Assert-DirFingerprint $a $a
$b=$a.Clone();$b.hash='ffff';Fail-Expected {Assert-DirFingerprint $a $b}
'PASS host-only closure, stock control allowlist, epoch evidence and directory fingerprint'
# Regression: the real Rev1524 failure had a reviewed guarded cycle and
# ordinary iOS blank (mode=0, not panel_asleep). Never loosen strict preflight.
$blank=New-ResumeFixture 1 5
$blank.p127148_panel_stats=$blank.p127148_panel_stats.Replace('host_reviews=0','host_reviews=1')
$blank.p127147_stats=$blank.p127147_stats.Replace('visual_pass=1','visual_pass=0')
$blank.p127144_panel_stats=$blank.p127144_panel_stats.Replace('visual_pass=1','visual_pass=0')
$blank.p9_panel_stats=$blank.p9_panel_stats.Replace('display_requested=1','display_requested=0')
$blank.p152_disp_stats+=' attempts=0'
Fail-Expected {Get-ResumePrior $blank}
Assert-Value (Get-ResumePrior $blank -AllowReviewedBlank) 1 'ordinary blank after confirmed closure'
foreach($case in @(
    @('p9_panel_stats','panel_asleep=0','panel_asleep=1'),
    @('p9_panel_stats','mode=0','mode=1'),
    @('p127148_panel_stats','pending=0','pending=1'),
    @('p127148_panel_stats','armed=0','armed=1'),
    @('p127148_auto_stats','lease=0','lease=1'),
    @('p1271462_guard_stats','violations=0','violations=1'),
    @('p12714_thermal_stats','stop=0','stop=1')
)){
    $bad=$blank.Clone();$bad[$case[0]]=$bad[$case[0]].Replace($case[1],$case[2])
    Fail-Expected {Get-ResumePrior $bad -AllowReviewedBlank}
}
$fresh=New-ResumeFixture 0 0
$fresh.p9_panel_stats=$blank.p9_panel_stats
Fail-Expected {Get-ResumePrior $fresh -AllowReviewedBlank}
# Check ordinary wake actual function under mocks. No arbitrary resend.
$script:navCommands=@();$script:fixture=$blank.Clone();$script:screen=$blank.p9_panel_stats
function Read-Field([string]$Name,[int]$Attempts=3,[int]$TimeoutMs=2000){
    if($Name -eq 'p9_panel_stats'){return $script:screen}
    return $script:fixture[$Name]
}
function Send-NavigationOnce([string]$Button,[string]$Purpose){
    $script:navCommands+=("$Purpose="+$Button)
    if($Button -eq 'lock'){$script:screen=$script:screen.Replace('display_requested=0','display_requested=1')}
}
function Pump([int]$Milliseconds){}
Assert-Value (Restore-ReviewedAwake $blank 'resume') 1 'ordinary wake count'
Assert-Value ($script:navCommands -join ',') 'resume-wake=lock,resume-home=home' 'exact normal wake and Home'
$script:navCommands=@();$script:screen=$blank.p9_panel_stats
Assert-Value (Invoke-ReviewedHome 'postreview') 'SKIPPED_IOS_BLANK' 'do not press Home on already blank display'
Assert-Value $script:navCommands.Count 0 'no blind Home'
$w=Observe-WakeWindow 16
Assert-Value $w.status 'TRUNCATED_IOS_BLANK' 'clean blank preserves evidence'
$script:screen=$script:screen.Replace('panel_asleep=0','panel_asleep=1')
Fail-Expected {Observe-WakeWindow 16}
$script:screen=$blank.p9_panel_stats
$bad=$blank.Clone();$bad.p152_disp_stats=$bad.p152_disp_stats.Replace('attempts=0','attempts=1').Replace('pending=0','pending=200000')
Fail-Expected {Restore-ReviewedAwake $bad 'unsafe'}
Assert-Value $script:navCommands.Count 0 'pending clock pilot must not trigger ordinary wake'
$restored=$blank.Clone();$restored.p152_disp_stats=$restored.p152_disp_stats.Replace('attempts=0','attempts=1')
$script:fixture=$restored.Clone();$script:screen=$blank.p9_panel_stats
Assert-Value (Restore-ReviewedAwake $restored 'restored-clock') 1 'restored clock pilot ordinary wake'
Assert-Value ($script:navCommands -join ',') 'restored-clock-wake=lock,restored-clock-home=home' 'one restored wake and Home'
'PASS Rev1524 ordinary blank regression, one-shot normal wake, no fake panel PASS and strict fault gates'

# Actual PS5.1 JSON array regression with two reviewed cycles, plus singleton.
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('rev1524-json-'+[guid]::NewGuid().ToString('N')+'.json')
try{
    $rows=@([pscustomobject]@{status='pass';bootCycle=2},[pscustomobject]@{status='pass';bootCycle=3})
    ConvertTo-Json -InputObject $rows|Set-Content -LiteralPath $tmp -Encoding UTF8
    $parsed=@(Read-CycleResults $tmp)
    Assert-Value $parsed.Count 2 'PS5.1 decoded rows'
    Assert-Value $parsed[-1].status 'pass' 'scalar last status'
    Assert-Value $parsed[-1].bootCycle 3 'last boot cycle'
    ConvertTo-Json -InputObject @($rows[0])|Set-Content -LiteralPath $tmp -Encoding UTF8
    $parsed=@(Read-CycleResults $tmp)
    Assert-Value $parsed.Count 1 'singleton result'
    Assert-Value $parsed[0].bootCycle 2 'singleton identity'
    '[]'|Set-Content -LiteralPath $tmp -Encoding UTF8
    Fail-Expected {Read-CycleResults $tmp}
    '[{"status":"pass"}]'|Set-Content -LiteralPath $tmp -Encoding UTF8
    Fail-Expected {Read-CycleResults $tmp}
}finally{[IO.File]::Delete($tmp)}
'PASS PS5.1 multi-cycle and singleton JSON result extraction'

# Rev15.2.5: transport-only warm admission, bounded cooldown and late epoch.
Assert-Value (Get-ExperimentProfile 0 1 -CooldownMode 2).p1525_cooldown 2 'ABOX option'
if(!(Test-WriteAllowed 'p1525_cooldown' 1) -or (Test-WriteAllowed 'p1525_cooldown' 3)){throw 'cooldown allowlist'}
if(!(Test-WriteAllowed 'p1522_disp_hold' 410020) -or (Test-WriteAllowed 'p1522_disp_hold' 410005)){throw 'worker allowlist'}
$warm='version=1 sample_ms=1000 valid=1 state=2 stop_reason=0'
Assert-Value (Update-DispReady @{ms=0;count=0} $warm).count 0 'stock refuses WARM'
Assert-Value (Update-DispReady @{ms=0;count=0} $warm -Worker).count 1 'worker permits WARM'
Assert-Value (Update-DispReady @{ms=1000;count=1} ($warm.Replace('1000','2000')) -Worker).count 2 'distinct samples'
Assert-Value (Get-PhaseExercise 'cooldown' @{cooldownStatus='OBSERVED_ISOLATED'}) 'OBSERVED_ISOLATED' 'cooldown witnessed'
$ledger=@{}
Merge-GlPhaseEvidence $ledger @{name='B2';kind='timing'} "p1524-gl-applied: ctx=aa epoch=4 mode=0 stride=256`np1524-gl-epoch: ctx=aa epoch=4 mode=0 stride=256 why=periodic hashes=16 timed=1"
Merge-GlPhaseEvidence $ledger @{name='A4';kind='stock'} "p1524-gl-epoch: ctx=aa epoch=4 mode=0 stride=256 why=transition hashes=4494 timed=299"
Assert-Value $ledger['aa:4'].rows.Count 2 'late epoch rows'
Assert-Value $ledger['aa:4'].rows[1].source 'A4' 'late source'
Assert-Value $ledger['aa:4'].closed $true 'transition witness'
'PASS Rev15.2.5 cooldown and worker isolation, cross-phase GL epoch'

$beforeEndpoint=@{seq='4'}
$afterEndpoint=@{version='1';seq='6';cmd='410020';elapsed_ms='20001';samples='400';ok='1';no_set='1';no_gate='1';no_mmio='1'}
Assert-ControlEndpoint $beforeEndpoint $afterEndpoint 410020 20 $true
$bad=$afterEndpoint.Clone();$bad.seq='4';Fail-Expected {Assert-ControlEndpoint $beforeEndpoint $bad 410020 20 $true}
$bad=$afterEndpoint.Clone();$bad.elapsed_ms='19999';Fail-Expected {Assert-ControlEndpoint $beforeEndpoint $bad 410020 20 $true}
$bad=$afterEndpoint.Clone();$bad.cmd='400020';Fail-Expected {Assert-ControlEndpoint $beforeEndpoint $bad 410020 20 $true}
$late=@([ordered]@{phase='B2';kind='timing';exercise='NOT_EXERCISED';module=[pscustomobject]@{}})
Update-GlVerdicts $late $ledger
Assert-Value $late[0].exercise 'OBSERVED_CLOSED_EPOCH' 'late verdict'
Assert-Value $late[0].module.glClosedEpochOperations 300 'late timed count'
'PASS Rev15.2.6 retained endpoint and closed epoch verdict'

$pages=@{p1527_owner_page0='version=1 scope=live_identity_match page=0 gen=8 rows=30:89:var_sync,67:235:dasd';p1527_owner_page1='version=1 scope=live_identity_match page=1 gen=8 rows=-';p1527_owner_page2='version=1 scope=live_identity_match page=2 gen=8 rows=76:338:healthd'}
$joined=Join-OwnerPages $pages
Assert-Value (Parse-Fields $joined).rows '30:89:var_sync,67:235:dasd,76:338:healthd' 'paged identities'
$raw="p12714-cpu-guard: lease=100 at_ticks=90 big_sum=180 lit_sum=20`np127142-owner: lease=100 cpu=4 rank=1 pid=67 tid=8 task=235 kind=2 ticks=123`np127142-owner: lease=100 cpu=4 rank=1 pid=67 tid=8 task=235 kind=2 ticks=123`np12714-cpu-guard: lease=99 at_ticks=95 big_sum=200 lit_sum=10`np127142-owner: lease=99 cpu=4 rank=1 pid=76 tid=9 task=338 kind=2 ticks=456"
$rows=@(Get-CpuAbortEvidence $raw $joined)
Assert-Value $rows.Count 2 'unique lease/cpu/rank'
Assert-Value $rows[0].name 'dasd' 'owner join'
Assert-Value $rows[1].name 'healthd' 'fresh owner join'
$pages.p1527_owner_page2=$pages.p1527_owner_page2.Replace('gen=8','gen=9')
Assert-Value (Parse-Fields (Join-OwnerPages $pages)).scope 'unavailable' 'mixed owner generation rejected'
$stock=[pscustomobject]@{ufsLatencyDelta=[pscustomobject]@{waits=100;polls=8000;spin_us=9000;sleep_us=0;read_n=1;write_n=99}}
$candidate=[pscustomobject]@{ufsLatencyDelta=[pscustomobject]@{waits=200;polls=6000;spin_us=8000;sleep_us=12000;read_n=2;write_n=198}}
$perf=Get-IntegratedPerformance @(@{kind='stock';module=$stock},@{phase='B5';kind='irq';exercise='OBSERVED_SAMPLED_READ_MATCH';module=$candidate},@{kind='stock';module=$stock}) $PSScriptRoot
Assert-Value $perf.irq[0].stockPollsPerWait 80 'normalized stock'
Assert-Value $perf.irq[0].candidatePollsPerWait 30 'normalized IRQ'
Assert-Value $perf.irq[0].candidateSpinSleepUsPerWait 100 'elapsed wait'
'PASS Rev15.2.7 earlier stock controls, IRQ ladder, paged owners, deduplicated CPU abort and normalized performance evidence'
Assert-Value (Get-Median @(309,27,26,24,33,26)) 26.5 'median rejects first-sample distortion'
$wa=Parse-Fields 'version=1 mode=50 bins=1,0,0,0,0,0,0,0 errors=0 transition=0 scope=hc_wait_observation'
$wb=Parse-Fields 'version=1 mode=50 bins=19,1,1,0,0,0,0,0 errors=0 transition=0 scope=hc_wait_observation'
$wd=Get-WaitHistogramDelta $wa $wb 50
Assert-Value $wd.count 20 'wait count'
Assert-Value $wd.p95UpperUs 100 'histogram p95 bound'
Assert-Value $wd.p99UpperUs 250 'histogram p99 bound'
Fail-Expected {Get-WaitHistogramDelta $wb $wa 50}
Fail-Expected {Get-WaitHistogramDelta $wa $wb 100}
$histA=@{mode=0;bins=@(0,0,60,0,0,0,0,0);count=60;errors=0;transition=0;p95UpperUs=250}
$histB=@{mode=100;bins=@(0,0,59,1,0,0,0,0);count=60;errors=0;transition=0;p95UpperUs=250}
$histZ=@{mode=0;bins=@(0,0,61,0,0,0,0,0);count=61;errors=0;transition=0;p95UpperUs=250}
$w1=@{mode=0;rows=@(1..60|ForEach-Object {@{read_us=$_}});waitHistogram=$histA}
$w2=@{mode=100;rows=@(2..61|ForEach-Object {@{read_us=$_}});waitHistogram=$histB}
$w3=@{mode=0;rows=@(3..62|ForEach-Object {@{read_us=$_}});waitHistogram=$histZ}
$summary=Get-ReadWindowSummary $w1 $w2 $w3
Assert-Value $summary.samplesPerLeg 60 'equal read windows'
Assert-Value $summary.candidateMedianUs 31.5 'timed read median'
Assert-Value $summary.candidateP95Us 58 'nearest rank p95'
Assert-Value $summary.histograms.Count 3 'preserve histogram legs'
Assert-Value $summary.histograms[0].count 60 'stock before histogram'
Assert-Value $summary.histograms[1].mode 100 'candidate histogram'
Assert-Value $summary.histograms[1].bins[3] 1 'candidate histogram bin'
Assert-Value $summary.histograms[2].count 61 'stock after histogram'
$serialized=$summary|ConvertTo-Json -Depth 8|ConvertFrom-Json
Assert-Value $serialized.histograms[1].bins[3] 1 'serialized histogram'
Fail-Expected {Get-ReadWindowSummary $w1 @{rows=@()} $w3}
$bad=$w2.Clone();$bad.waitHistogram=$null
Fail-Expected {Get-ReadWindowSummary $w1 $bad $w3}
$bad=$w2.Clone();$bad.waitHistogram=$histB.Clone();$bad.waitHistogram.errors=1
Fail-Expected {Get-ReadWindowSummary $w1 $bad $w3}
Assert-Value (Get-ExperimentProfile 0 1 -Qualified).p1523_apfs_cursor 3 'qualified cursor opt-in'
Assert-Value (Get-ExperimentProfile 0 1 -Coord).p1529_var_coord 1 'coordination opt-in'
Assert-Value (Get-ExperimentProfile 0 1).p1529_var_coord 0 'coordination stock'
Assert-Value (Get-PhaseExercise 'varcoord' @{varCoordStops=2;varCoordRestores=2;varCoordEvidence=@{status='BOUNDED_EXACT'}}) 'OBSERVED_BOUNDED_EXACT_PLANNED_RESTORE' 'exact planned restoration'
Assert-Value (Get-PhaseExercise 'varcoord' @{varCoordStops=2;varCoordRestores=1}) 'NOT_EXERCISED_OR_UNMATCHED' 'unmatched restore not pass'
if(Test-WriteAllowed 'p1529_var_flush_hint' 1){throw 'host must not impersonate var_sync'}
foreach($key in @('p1528_ufs_read0','p1528_ufs_wait0','p1528_revision','p1529_revision','p1529_apfs_qual0','p1529_apfs_stats','p1529_var_stats','p1529_wake_name0')){if(Test-WriteAllowed $key 1){throw 'new read-only node is writable'}}
'PASS Rev15.2.9 preserved histogram legs, focused schedule, and exact planned restoration'


$nl=[Environment]::NewLine
$hintRaw='p127142-var: coord=1 coord_errno=0 hint_ticks=10'+$nl+'p127142-var: coord=2 coord_errno=16 hint_ticks=12'+$nl
$hm=@{varCoordHints=2;varCoordStops=1;varCoordRefused=1;varCoordEntries=2;varCoordBusy=0;varCoordRate=0;varCoordExhausted=0}
Assert-Value (Get-VarHintEvidence $hintRaw $hm).status 'BOUNDED_EXACT' 'exact user/kernel hint join'
$bad=$hm.Clone();$bad.varCoordEntries=216754
Fail-Expected {Get-VarHintEvidence $hintRaw $bad}
$bad=$hm.Clone();$bad.varCoordRefused=0
Fail-Expected {Get-VarHintEvidence $hintRaw $bad}
Assert-Value (Get-PhaseExercise 'varcoord' @{varCoordStops=1;varCoordRestores=1;varCoordEvidence=@{status='INCOMPLETE_USERLAND_JOIN'}}) 'NOT_EXERCISED_OR_UNMATCHED' 'missing userland proof'
$plan=@(Get-IntegratedPlan $true $false $true)
if(@($plan|Where-Object kind -eq 'irq').Count){throw 'scratch must be early only'}
if('-IncludeScratch' -in @((Get-IntegratedPlan $true)|Where-Object kind -eq 'irq').args){throw 'scratch by default'}
foreach($name in @('p1530_work_claim','p1530_work_done','p1530_var_ready','p1530_work_pending')){if(Test-WriteAllowed $name 1){throw "unexpected write $name"}}
foreach($cmd in 0..4){if(!(Test-WriteAllowed 'p1530_work_ctl' $cmd)){throw 'work ticket not allowed'}}
if(Test-WriteAllowed 'p1530_work_ctl' 5){throw 'arbitrary command'}
function New-DirRaw($ticket,$mode){
    $lines=@()
    foreach($slot in 0..1){foreach($round in 1..3){$lines+="p1530-apfs-user: ticket=$ticket mode=$mode slot=$slot round=$round entries=200 hash=0123456789abcdef ino=123 dev=456 us=10"}}
    $lines+="p1530-apfs-user: ticket=$ticket mode=$mode complete=6 result=PASS scope=normal_userland_readdir"
    $lines+="p1530-work: ticket=$ticket exit=PASS"
    return (($lines -join $nl)+$nl)
}
$raw=New-DirRaw 9 0
$rows=@(Get-FixedWorkRows $raw 9 1)
Assert-Value $rows.Count 6 'APFS exact rows'
Fail-Expected {Get-FixedWorkRows $raw 17 1}
Fail-Expected {Get-FixedWorkRows ($raw.Replace('exit=PASS','exit=FAIL')) 9 1}
Fail-Expected {Get-FixedWorkRows ($raw+$raw) 9 1}
$a=@{status='PASS';ticket=9;rows=$rows;normalHits=0}
$b=@{status='PASS';ticket=18;rows=@(Get-FixedWorkRows (New-DirRaw 18 3) 18 2);normalHits=3}
$z=@{status='PASS';ticket=25;rows=@(Get-FixedWorkRows (New-DirRaw 25 0) 25 1);normalHits=0}
Assert-Value (Get-FixedWorkSummary $a $b $z $true).status 'OBSERVED_NORMAL_USERLAND_HITS' 'real userland hit delta'
$b.normalHits=0
Assert-Value (Get-FixedWorkSummary $a $b $z $true).status 'MATCHED_NO_NORMAL_HIT' 'no fabricated hit'
$b.rows[0].hash='ffffffffffffffff'
Fail-Expected {Get-FixedWorkSummary $a $b $z $true}
$scratch=@(1..32|ForEach-Object {"p1529-ufs-verify: ticket=12 mode=100 round=$_ bytes=16384 match=1 write_us=10 flush_us=20 read_us=30"})
$scratch+=@('p1529-ufs-verify: ticket=12 mode=100 completed=32 expected=32 result=PASS scope=scratch_file_fullfsync_reopen_not_power_loss','p1530-work: ticket=12 exit=PASS')
$raw=($scratch -join $nl)+$nl
Assert-Value @(Get-FixedWorkRows $raw 12 4).Count 32 'scratch exact rows'
Fail-Expected {Get-FixedWorkRows ($raw.Replace('match=1','match=0')) 12 4}
$tm=@{temperatureStart=@{valid='1';state='0';big='40000';little='40000';gpu='39000';battery='30'};off_ms=120000;hot_ms=0}
Assert-Value (Get-ThermalComparison $tm $tm $tm) 'SIMILAR_OBSERVED_THERMAL_NOT_CAUSAL_OR_POWER' 'temperature matched'
$hot=$tm.Clone();$hot.hot_ms=12000
Assert-Value (Get-ThermalComparison $tm $hot $tm) 'UNMATCHED_HOT_EXPOSURE' 'thermal mismatch'
$bank=Parse-Fields 'valid=1 deadline_reached=1 cpu=1 gen=2 total_ticks=50 dropped_ticks=5 omitted_ticks=5 rows=20:30:40'
$names=Parse-Fields 'valid=1 cpu=1 gen=2 scope=live_identity_match rows=20:30:CollectionsPoster'
$joined=Get-WakeNameSummary @($bank) @($names)
Assert-Value $joined.tasks[0].name 'CollectionsPoster' 'named wake task'
Assert-Value $joined.tasks[0].ticks 40 'wake ticks'
$names.gen='3'
Assert-Value (Get-WakeNameSummary @($bank) @($names)).unmatchedBanks 1 'generation mismatch'
$back=@{p12712_backing0='r0=1,abcdef,1,2,3,4,5'}
$bw=Get-BackingWitnessComparison $back $back
Assert-Value $bw.sameDescriptorIds 1 'stable descriptor observation'
Assert-Value $bw.freshnessAuthority 'NOT_QUALIFIED' 'not a freshness authority'
'PASS P1530 bounded hint joins, userland fingerprints, scratch opt-in, thermal and wake/backing witnesses'

# P1531: state 5 is skippable only with exact identity, valid reason and no claim.
$cancel=Parse-Fields 'state=5 ticket=9 cmd=1 reason=4 heat=1 queued=100 claimed=0 terminal=101'
if(!(Test-PreclaimCancelled $cancel 9 1)){throw 'safe cancellation missed'}
Fail-Expected {Test-PreclaimCancelled $cancel 17 1}
$bad=$cancel.Clone();$bad.claimed='100';Fail-Expected {Test-PreclaimCancelled $bad 9 1}
$bad=$cancel.Clone();$bad.reason='5';Fail-Expected {Test-PreclaimCancelled $bad 9 1}
$bad=$cancel.Clone();$bad.terminal='99';Fail-Expected {Test-PreclaimCancelled $bad 9 1}
$bad=$cancel.Clone();$bad.state='4';if(Test-PreclaimCancelled $bad 9 1){throw 'claimed failure skipped'}
$temp=Parse-Fields 'valid=1 state=0 big=64000 little=63000 gpu=65000 battery=40 sample=100'
if(!(Test-WorkHeadroom $temp)){throw 'cool sample rejected'}
$temp.big='65000';if(Test-WorkHeadroom $temp){throw 'insufficient headroom admitted'}
$temp.big='64000';$temp.sample='0';if(Test-WorkHeadroom $temp){throw 'missing sample accepted'}
$render=Get-WakeRenderWitness ("p127147-wake: selector=2 guard=1 off_ms=120000 at=1 frame=2`n"+"fps: 3 presented, 3 drawn, 3 flips, 0 lost, 0 held;`n"+"p127144-post29: at=2`n"+"usb> button home`n"+"fps: 2 presented, 2 drawn, 2 flips, 0 lost, 0 held;`n"+"hi: scene home=1 ready=1`n")
Assert-Value $render.status 'OBSERVED' 'wake marker group'
Assert-Value $render.segments.Count 3 'wake phases'
Assert-Value $render.segments[0].presented 3 'prepost frame count'
Assert-Value $render.segments[2].drawn 2 'home frame count'
Assert-Value (Get-WakeRenderWitness '').status 'NOT_QUALIFIED_WAKE_MARKER' 'no invented wake'

# Exercise the actual bounded admission loop before later mocks replace it.
$script:coolRemainingMs=0
$script:sampleIx=0
$script:samples=@(
    'valid=1 state=0 big=64000 little=63000 gpu=65000 battery=40 sample=100',
    'valid=1 state=0 big=64000 little=63000 gpu=65000 battery=40 sample=101'
)
function Pump([int]$Milliseconds){}
function Assert-Thermal {}
function Read-Field([string]$Name,[int]$Attempts=3,[int]$TimeoutMs=2000){
    if($Name -eq 'p9_panel_stats'){return 'display_requested=1 panel_asleep=0 panel_ready=1'}
    if($Name -ne 'p1530_temperature'){throw "unexpected $Name"}
    $i=[Math]::Min($script:sampleIx,$script:samples.Count-1);$script:sampleIx++
    return $script:samples[$i]
}
$adm=Get-CoolAdmission
if(!$adm.ready -or $adm.samples.Count -ne 2){throw 'two fresh samples not admitted'}
$script:sampleIx=0;$script:samples=@('valid=1 state=0 big=66000 little=64000 gpu=65000 battery=40 sample=100')
$adm=Get-CoolAdmission
if($adm.ready -or $adm.samples.Count -ne 1){throw 'warm sample admitted or polled beyond exhausted budget'}
$script:sampleIx=0;$script:samples=@('valid=1 state=0 big=64000 little=63000 gpu=65000 battery=40 sample=100')
$adm=Get-CoolAdmission
if($adm.ready -or $adm.samples.Count -ne 2){throw 'stale sample admitted'}

# Test actual early module helpers with deterministic mock admission and mode.
$script:tempDir=Join-Path ([IO.Path]::GetTempPath()) ('p1531-test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $script:tempDir|Out-Null
$script:mode=0;$script:sets=@();$script:legs=@();$script:workMode='skipA';$script:gen=0;$script:workState=0
function Read-Field([string]$Name,[int]$Attempts=3,[int]$TimeoutMs=2000){
    switch -Regex ($Name){
        '^p1523_apfs_cursor$'{return "$script:mode"}
        '^p9_panel_stats$'{return 'display_requested=1 panel_asleep=0 panel_ready=1'}
        '^p1530_work_stats$'{return "state=$script:workState"}
        '^p1530_temperature$'{return 'valid=1 state=0 big=60000 little=60000 gpu=60000 battery=36 sample=123'}
        '^p1529_apfs_stats$'{return "gen=$script:gen"}
        '^p1529_apfs_qual[01]$'{return ('version=1 slot='+$Name[-1]+' streams=2 legs=3 approved=1 error=0 entries=200 probe_hits=4')}
        default{throw "unexpected field $Name"}
    }
}
function Set-Once([string]$Name,[int]$Value){$script:sets+=@($Value);$script:mode=$Value;$script:gen++}
function Get-CoolAdmission {return @{ready=$true}}
function Assert-Thermal {}
function Run-FixedWork([int]$Command,[string]$Dir,[string]$Leg){
    $script:legs+=$Leg
    if($script:workMode -eq 'skipA' -or ($script:workMode -eq 'skipB' -and $Command -eq 2)){return @{status='NOT_EXERCISED_PRECLAIM_CANCELLED'}}
    if($script:workMode -eq 'failB' -and $Command -eq 2){$script:workState=2;throw 'child unresolved'}
    $rows=@();foreach($slot in 0..1){foreach($round in 1..3){$rows+=@{slot="$slot";round="$round";entries=200;hash='0123456789abcdef';ino=1;dev=2;us=10}}}
    return @{status='PASS';rows=$rows;normalHits=$(if($Command -eq 2){2}else{0});ticket=$Command}
}
try{
    Save-IntegratedCheckpoint @() $script:tempDir @{status='safe_complete'}
    $cp=Get-Content (Join-Path $script:tempDir 'performance-summary.json') -Raw|ConvertFrom-Json
    Assert-Value $cp.awake.status 'safe_complete' 'checkpoint before OFF'
    $v=Invoke-EarlyApfs $script:tempDir
    Assert-Value $v.status 'NOT_EXERCISED_BASELINE' 'safe baseline skip'
    Assert-Value $script:sets.Count 0 'no mode on baseline skip'
    $script:workMode='skipB';$script:sets=@();$script:legs=@()
    $v=Invoke-EarlyApfs $script:tempDir
    Assert-Value $v.status 'NOT_EXERCISED_ALL_LEGS' 'safe candidate skip'
    Assert-Value ($script:sets -join ',') '3,0' 'cancel rolled back'
    Assert-Value ($script:legs -join ',') 'apfs-A,apfs-B' 'no A-after if B skipped'
    $script:workMode='pass';$script:sets=@();$script:legs=@()
    $v=Invoke-EarlyApfs $script:tempDir
    Assert-Value $v.status 'OBSERVED_NORMAL_USERLAND_HITS' 'awake ABA'
    Assert-Value ($script:sets -join ',') '3,0' 'ABA restore'
    Assert-Value ($script:legs -join ',') 'apfs-A,apfs-B,apfs-A-after' 'all legs before OFF'
    $script:workMode='failB';$script:sets=@();$script:legs=@()
    Fail-Expected {Invoke-EarlyApfs $script:tempDir}
    Assert-Value ($script:sets -join ',') '3' 'unresolved child no rollback write'
}finally{[IO.Directory]::Delete($script:tempDir,$true)}
'PASS P1531 exact preclaim witness, cool admission and independent awake APFS rollback'

# P1533 terminal checks: exact command generation, physical stock/low/restore,
# no overlap authority and no false qualification on short/missing witness.
$good=Parse-Fields 'version=1 state=4 seq=1 mode=1 pass949=1 reason=0 samples=4 stock_mhz=1052 low_mhz=948 restore_mhz=1051 restore_khz=1053000 sample_span_ms=1600 overlap=0 io_abort=0 transition=0 dvfs_error=0'
Assert-Value (Get-FloorTerminal $good 1 1) 'OBSERVED_QUIET_PULSE' 'clean measured 949'
$bad=$good.Clone();$bad.seq='2';Fail-Expected {Get-FloorTerminal $bad 1 1}
$bad=$good.Clone();$bad.overlap='1';Fail-Expected {Get-FloorTerminal $bad 1 1}
$bad=$good.Clone();$bad.restore_mhz='949';Fail-Expected {Get-FloorTerminal $bad 1 1}
$bad=$good.Clone();$bad.samples='2';Fail-Expected {Get-FloorTerminal $bad 1 1}
$bad=$good.Clone();$bad.state='6';Fail-Expected {Get-FloorTerminal $bad 1 1};Fail-Expected {Assert-FloorIdle $bad}
$abort=$good.Clone();$abort.state='5';$abort.reason='128';$abort.io_abort='1';$abort.overlap='1';$abort.pass949='0'
Assert-Value (Get-FloorTerminal $abort 1 1) 'NOT_QUALIFIED_RESTORED' 'overlap not qualified'
$skip=Parse-Fields 'version=1 state=5 seq=1 mode=1 pass949=0 reason=256 samples=0 stock_mhz=0 low_mhz=0 restore_mhz=0 restore_khz=0 sample_span_ms=0 overlap=0 io_abort=0 transition=0 dvfs_error=0'
Assert-Value (Get-FloorTerminal $skip 1 1) 'NOT_EXERCISED_PRESTART' 'queue expiry no floor'
$bad=$skip.Clone();$bad.low_mhz='949';Fail-Expected {Get-FloorTerminal $bad 1 1}
Assert-FloorIdle $good
foreach($v in 0..2){if(!(Test-WriteAllowed 'p1533_floor_ctl' $v)){throw 'floor allowlist'}}
foreach($v in @(-1,3,949,832)){if(Test-WriteAllowed 'p1533_floor_ctl' $v){throw 'unsafe floor allowlist'}}
if(Test-WriteAllowed 'p1533_boot_trace_off' 1){throw 'boot-only observation switch not runtime'}

# Bounded retries require exact clean restored I/O and the same ticket.
$d=Parse-Fields 'version=1 seq=1 attempts949=1 attempts832=0 retry=1 flush=100 begin=150 restore=300 ack_low_us=20 abort_restore_us=10 io_ready=2 io_errors=0'
$i=Parse-Fields 'version=1 seq=1 ready=2 pid=1 tid=2 task=3 op=1 part=24 bytes=4096 at=200 end=250 error=0'
if(!(Test-FloorRetry $abort $d $i 1)){throw 'valid retry rejected'}
$AdaptiveSeconds=0;$mixed=$abort.Clone();$mixed.reason='160'
if(Test-FloorRetry $mixed $d $i 1){throw 'mixed abort outside adaptive accepted'}
$AdaptiveSeconds=180
if(!(Test-FloorRetry $mixed $d $i 1)){throw 'adaptive mixed abort not retryable'}
$mixed.mode='2';if(Test-FloorRetry $mixed $d $i 2){throw '832 mixed abort retry accepted'}
$AdaptiveSeconds=0
$bad=$d.Clone();$bad.seq='2';if(Test-FloorRetry $abort $bad $i 1){throw 'stale generation retry'}
$bad=$d.Clone();$bad.retry='0';if(Test-FloorRetry $abort $bad $i 1){throw 'exhausted budget retry'}
$bad=$i.Clone();$bad.error='5';if(Test-FloorRetry $abort $d $bad 1){throw 'I/O failure retry'}
$bad=$i.Clone();$bad.ready='1';if(Test-FloorRetry $abort $d $bad 1){throw 'incomplete I/O retry'}
$bad=$abort.Clone();$bad.reason='130';if(Test-FloorRetry $bad $d $i 1){throw 'thermal abort retry'}
$bad=$abort.Clone();$bad.dvfs_error='1';if(Test-FloorRetry $bad $d $i 1){throw 'DVFS fault retry'}
$script:floorCalls=@();$script:floorTest='abort'
function Invoke-FloorPulse([int]$Mode,[string]$Dir,[bool]$AllowRetry=$false){
    $script:floorCalls+=@("$Mode/$AllowRetry")
    $pass=$script:floorTest -eq 'pass' -or ($script:floorTest -eq 'recover' -and $AllowRetry) -or ($script:floorTest -eq 'recover' -and $Mode -eq 2)
    if($script:floorTest -eq 'skipThird' -and $script:floorCalls.Count -eq 3){return @{status='NOT_EXERCISED_ADMISSION';retry=$false;issued=$false;skipReason='LIVE_GATE=16 REFS=1'}}
    return @{status=$(if($pass){'OBSERVED_QUIET_PULSE'}else{'NOT_QUALIFIED_RESTORED'});retry=(!$pass -and $script:floorTest -ne 'unsafe');issued=$true;skipReason=''}
}
$script:testFloorDir=Join-Path ([IO.Path]::GetTempPath()) ('p1534-floor-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $script:testFloorDir|Out-Null
try{
    $f=Invoke-AwakeFloor $script:testFloorDir
    Assert-Value ($script:floorCalls -join ',') '1/False,1/True,1/True' 'max 3 then no 832'
    Assert-Value $f.floor832.status 'NOT_EXERCISED_949_PREREQUISITE' 'explicit skip'
    $script:floorCalls=@();$script:floorTest='recover';$f=Invoke-AwakeFloor $script:testFloorDir
    Assert-Value ($script:floorCalls -join ',') '1/False,1/True,2/False' 'retry then conditional 832'
    Assert-Value $f.status 'OBSERVED_BOTH_QUIET_PULSES' 'both observed not power'
    $script:floorCalls=@();$script:floorTest='unsafe';$f=Invoke-AwakeFloor $script:testFloorDir
    Assert-Value ($script:floorCalls -join ',') '1/False' 'no unsafe retry'
    $script:floorCalls=@();$script:floorTest='skipThird';$f=Invoke-AwakeFloor $script:testFloorDir
    Assert-Value $f.floor949.attempts 2 'third not issued must not count'
    Assert-Value $f.floor949.admissionChecks 3 'three checks'
    Assert-Value $f.floor949.status 'NOT_QUALIFIED_RESTORED' 'preserve last actual terminal'
    Assert-Value $f.floor949.last.skipReason 'LIVE_GATE=16 REFS=1' 'explicit skip reason'
    Assert-Value $f.floor832.status 'NOT_EXERCISED_949_PREREQUISITE' 'no 832 after skipped retry'
}finally{[IO.Directory]::Delete($script:testFloorDir,$true)}
$r=Parse-Fields 'version=1 on=0 linked=0 epoch=3 req0=0 req1=0 start0=0 start1=0'
Assert-RadioOffStable $r $r
$bad=$r.Clone();$bad.epoch='4';Fail-Expected {Assert-RadioOffStable $r $bad}
foreach($v in @(120,300)){if(!(Test-WriteAllowed 'p1534_apfs_lease' $v)){throw 'lease allowlist'}}
foreach($v in @(0,1,60,301)){if(Test-WriteAllowed 'p1534_apfs_lease' $v){throw 'unsafe lease duration'}}
if(Test-WriteAllowed 'p1534_flush_done' 1){throw 'host cannot fake var_sync flush hint'}
'PASS P1534 bounded same-run retry, radio isolation, lease duration and host cannot fake flush'

# Distinct floor admission, not the APFS/IRQ headroom.
$ta=Parse-Fields 'version=1 valid=1 state=0 sample=100 age_ms=80 big=65677 little=64661 gpu=64000 battery=37'
$tz=$ta.Clone();$tz.sample='200'
if(!(Test-FloorPair $ta $tz)){throw 'valid floor-specific samples rejected'}
if(Test-WorkHeadroom $tz){throw 'workload margin relaxed'}
$bad=$tz.Clone();$bad.big='67000';if(Test-FloorPair $ta $bad){throw 'hard limit accepted'}
$bad=$tz.Clone();$bad.gpu='65500';if(Test-FloorPair $ta $bad){throw 'rising temperature accepted'}
$bad=$tz.Clone();$bad.age_ms='2001';if(Test-FloorPair $ta $bad){throw 'stale temperature accepted'}
if(Test-FloorPair $ta $ta){throw 'same sample accepted'}
$bad=$tz.Clone();$bad.Remove('big');if(Test-FloorHeadroom $bad){throw 'missing temperature accepted'}
$p=Parse-Fields 'version=3 exercised=1 seq=1 exposed=1 part=17 slot=0 offset=0 bytes=16384 hash=0102030405060708 scope=ack_rate_no_transition'
$f=$abort.Clone();$f.samples='1';$f.low_mhz='948'
$di=$d.Clone();$di.ack_low_us='400392'
$ii=$i.Clone();$ii.part='17';$ii.bytes='16384';$ii.op='0'
if(!(Test-LowReadEvidence $p $f $di $ii)){throw 'valid read overlap rejected'}
$bad=$p.Clone();$bad.exposed='0';if(Test-LowReadEvidence $bad $f $di $ii){throw 'missing rate exposure accepted'}
$bad=$ii.Clone();$bad.op='1';if(Test-LowReadEvidence $p $f $di $bad){throw 'write accepted'}
$bad=$f.Clone();$bad.samples='0';if(Test-LowReadEvidence $p $bad $di $ii){throw 'no physical sample accepted'}
$bad=$f.Clone();$bad.overlap='2';if(Test-LowReadEvidence $p $bad $di $ii){throw 'extra overlap accepted'}
$bad=$di.Clone();$bad.restore='225';if(Test-LowReadEvidence $p $f $bad $ii){throw 'restore during read accepted'}
$stock=Parse-Fields 'version=2 part=17 slot=0 offset=0 bytes=16384 hash=0102030405060708'
Assert-SentinelMatch $stock $p
$bad=$p.Clone();$bad.hash='ffffffffffffffff';Fail-Expected {Assert-SentinelMatch $stock $bad}
if(Test-WriteAllowed 'p1535_ufs_read0' 1){throw 'read sentinel must not be writable'}
'PASS P1535 separate floor admission, exact read-only overlap, hash and no false qualification'

# P1536: exact scratch result, kernel payload, and no escalation without proof.
$UfsLowWrite=$true
if(!(Test-WriteAllowed 'p1530_work_ctl' 5)){throw 'explicit scratch ticket not allowed'}
if(Test-WriteAllowed 'p1536_write_claim' 13){throw 'host must not claim worker identity'}
if(Test-WriteAllowed 'p1536_write_finish' 13){throw 'host must not certify worker data'}
$line='p1536-write: ticket=13 seq=1 armed=1 claimed=1 wrote=1 durable=1 baseline=1 after=1 bytes=16384 hashA=1111111111111111 hashB=2222222222222222 hashZ=3333333333333333 result=PASS scope=scratch_fullfsync_reopen_not_power_loss'
$wr=Get-ScratchWriteRow $line 13
$ws=Parse-Fields 'version=1 used=1 stage=4 ticket=13 seq=1 qualified=1 payload_seen=1 payload=2222222222222222 long=0 scope=fixed_file_not_power_loss'
$wf=Parse-Fields 'version=1 state=5 seq=1 mode=1 used=2 pass949=0 reason=128 samples=1 stock_mhz=1048 low_mhz=948 restore_mhz=1048 restore_khz=1053000 sample_span_ms=439 cur=1053000 refs=0 io_abort=1 overlap=1 transition=0 dvfs_error=0 gate=0'
$wd=Parse-Fields 'version=1 seq=1 attempts949=1 attempts832=0 retry=1 flush=100 begin=150 restore=300 ack_low_us=400392 abort_restore_us=10 io_ready=2 io_errors=0'
$wi=Parse-Fields 'version=1 seq=1 ready=2 pid=9 tid=2 task=3 op=1 part=24 bytes=16384 at=200 end=250 error=0'
if(!(Test-ScratchExposure $wr $ws $wf $wd $wi)){throw 'valid scratch exposure rejected'}
$bad=$ws.Clone();$bad.payload='0000000000000000';if(Test-ScratchExposure $wr $bad $wf $wd $wi){throw 'wrong native bytes accepted'}
$bad=$ws.Clone();$bad.qualified='0';if(Test-ScratchExposure $wr $bad $wf $wd $wi){throw 'unreaped worker accepted'}
$bad=$wi.Clone();$bad.bytes='8192';if(Test-ScratchExposure $wr $ws $wf $wd $bad){throw 'split write accepted'}
$bad=$wi.Clone();$bad.op='0';if(Test-ScratchExposure $wr $ws $wf $wd $bad){throw 'read accepted as write'}
$bad=$wf.Clone();$bad.samples='0';if(Test-ScratchExposure $wr $ws $bad $wd $wi){throw 'missing physical sample accepted'}
$bad=$wf.Clone();$bad.overlap='2';if(Test-ScratchExposure $wr $ws $bad $wd $wi){throw 'extra overlap accepted'}
$bad=$wr.Clone();$bad.durable='0';if(Test-ScratchExposure $bad $ws $wf $wd $wi){throw 'unflushed scratch accepted'}
Fail-Expected {Get-ScratchWriteRow ($line+"`n"+$line) 13}
Fail-Expected {Get-ScratchWriteRow ($line.Replace('durable=1','durable=0')) 13}
$script:scratchStatus='NOT_EXERCISED_NATIVE_WRITE_EXPOSURE';$script:nextFloor=@()
function Invoke-Scratch949([string]$Dir){return @{status=$script:scratchStatus}}
function Get-RadioOff {return @{}}
function Get-FloorAdmission {return @{ready=$true}}
function Invoke-FloorSeries([int]$Mode,[string]$Dir,[bool]$ContinueScratch=$false){$script:nextFloor+=@("$Mode/$ContinueScratch");return @{status='OBSERVED_QUIET_PULSE'}}
$CoolQualification=$true;$UfsLowRead=$false
$res=Invoke-AwakeFloor '.'
Assert-Value $res.status 'INCOMPLETE_949_SCRATCH' 'incomplete scratch'
Assert-Value $script:nextFloor.Count 0 'no floor after incomplete scratch'
$script:scratchStatus='OBSERVED_949_SCRATCH_WRITE_MATCH'
$res=Invoke-AwakeFloor '.'
Assert-Value $res.status 'OBSERVED_WRITE_AND_BOTH_PULSES' 'all bounded stages'
Assert-Value ($script:nextFloor -join ',') '1/True,2/False' 'same-run scratch continuation'
$UfsLowWrite=$false
if(Test-WriteAllowed 'p1530_work_ctl' 5){throw 'scratch needs explicit opt-in'}
$power=Get-AwakeBatteryWitness '' 90
if($power.qualifiedBatterySamples -or $null -ne $power.usbInputW){throw 'missing battery samples fabricated power'}
'PASS P1536 exact scratch result, no false native qualification, conditional continuation and no fabricated watts'

# P1537 new write authority and actual job witness.
$AdaptiveSeconds=0;$GpuAwakeSeconds=0
if(Test-WriteAllowed 'p1537_adaptive' 120){throw 'adaptive requires explicit opt-in'}
if(Test-WriteAllowed 'p1537_gpu' 60){throw 'GPU requires explicit opt-in'}
$AdaptiveSeconds=120;$GpuAwakeSeconds=60
foreach($v in @(0,60,120)){if(!(Test-WriteAllowed 'p1537_adaptive' $v) -or !(Test-WriteAllowed 'p1537_gpu' $v)){throw 'valid new bounded control refused'}}
foreach($v in @(1,30,121)){if((Test-WriteAllowed 'p1537_adaptive' $v) -or (Test-WriteAllowed 'p1537_gpu' $v)){throw 'unsupported duration accepted'}}
$g=Parse-Fields 'version=1 used=1 active=0 result=2 off_delta=1 job_ok=1 wake_failed=0 mode=2 auto=1 domain=1 safe=1 fault=0 eligible=0'
if(!(Test-GpuAwakeTerminal $g)){throw 'verified GPU job wake rejected'}
foreach($k in @('active','result','off_delta','job_ok','wake_failed','mode','auto','domain','safe','fault')){
    $bad=$g.Clone();$bad[$k]='99';if(Test-GpuAwakeTerminal $bad){throw "invalid GPU witness accepted: $k"}
}
$bad=$g.Clone();$bad.result='3';$bad.job_ok='0';if(Test-GpuAwakeTerminal $bad){throw 'watchdog wake counted as job'}
$AdaptiveSeconds=0;$GpuAwakeSeconds=0
'PASS P1537 bounded controls and exact actual-job GPU terminal'

# P15371 actual scoped work witnesses, separate opt-in and unchanged stock.
$ExpandedApfs=$false;$PosterCacheSeconds=0;$WifiReuseSeconds=0
foreach($k in @('p15371_poster','p15371_wifi_reuse','p15371_apfs_lease')){if(Test-WriteAllowed $k 120){throw "unrequested $k accepted"}}
$ExpandedApfs=$true;$PosterCacheSeconds=120;$WifiReuseSeconds=120
foreach($k in @('p15371_poster','p15371_wifi_reuse','p15371_apfs_lease')){if(!(Test-WriteAllowed $k 120)){throw "requested $k rejected"}}
if(Test-WriteAllowed 'p15371_wifi_reuse' 300){throw 'unbounded wifi lease accepted'}
$hit='p15371-metal-hit: pid=9 proc=PosterBoard ticks=12 hits=1 avoided_compile=1 scope=exact_live_function_pipeline'
if(!(Get-PosterWakeWitness $hit).observed){throw 'explicit poster hit missing'}
if((Get-PosterWakeWitness ($hit.Replace('PosterBoard','SpringBoard'))).observed){throw 'wrong process accepted'}
$a=Parse-Fields 'version=1 linked=1 on=1 active=0 epoch=4 strict=3 real=2 replay=0 cancelled=0 pending_same=0 pending_saved=0'
$z=$a.Clone();$z.replay='1';$z.strict='4'
Assert-Value (Get-WifiReuseWitness $a $z).status 'OBSERVED_RF_SCAN_AVOIDED' 'exact replay'
$z.epoch='5';Assert-Value (Get-WifiReuseWitness $a $z).status 'NOT_COMPARABLE_LINK_EPOCH' 'epoch mismatch'
$z=$a.Clone();$z.pending_saved='1';Assert-Value (Get-WifiReuseWitness $a $z).status 'OBSERVED_PENDING_ONLY' 'pending is not RF avoided'
$z.strict='2';Fail-Expected {Get-WifiReuseWitness $a $z}
'PASS P15371 separate lease authority, poster hit and Wi-Fi evidence'
$complete=@{homeNavigation='ONE_NORMAL_HOME_ACK';wakeWindow=@{status='OBSERVED_ON'};posterRollback='READBACK_CONFIRMED'}
if(!(Test-PosterWindowComplete $complete)){throw 'full reviewed awake window rejected'}
$bad=$complete.Clone();$bad.homeNavigation='SKIPPED_IOS_BLANK';if(Test-PosterWindowComplete $bad){throw 'blank Home accepted'}
$bad=$complete.Clone();$bad.wakeWindow=@{status='TRUNCATED_IOS_BLANK'};if(Test-PosterWindowComplete $bad){throw 'truncated wake counted as full window'}
$bad=$complete.Clone();$bad.posterRollback='UNCONFIRMED';if(Test-PosterWindowComplete $bad){throw 'unconfirmed lease accepted'}
'PASS P15371 reviewed Home and complete postwake window gate'

# P1538 unattended authority and preserved optical evidence
$VisualReview=$false
if(!(Test-WriteAllowed 'p1278_panel_review' 4)){throw 'unattended kernel closure missing'}
$VisualReview=$true
if(Test-WriteAllowed 'p1278_panel_review' 4){throw 'manual trial must not use kernel-only closure'}
$VisualReview=$false
$AdaptiveSeconds=180
if(!(Test-WriteAllowed 'p1537_adaptive' 180)){throw 'progressive floor refused'}
$AdaptiveSeconds=0
if(Test-WriteAllowed 'p1537_adaptive' 180){throw 'progressive floor opt-in missing'}
'PASS P1538 kernel-only closure and progressive lease opt-in'

# P1539 isolated lease authorization and complete terminal evidence
$GpuLeaseSeconds=0
if(Test-WriteAllowed 'p1539_gpu_lease' 300){throw 'unrequested GPU lease accepted'}
$GpuLeaseSeconds=300
if(!(Test-WriteAllowed 'p1539_gpu_lease' 300)){throw 'requested GPU lease refused'}
if(Test-WriteAllowed 'p1539_gpu_lease' 120){throw 'unsupported lease duration allowed'}
$s=Parse-Fields 'version=1 used=1 active=0 stop=1 gates=4 jobs=3 limit=12 forced=1 elapsed_ms=300100 remaining_ms=0 off_ms=180000 mode=2 auto=1 domain=1 safe=1 fault=0 wake_failed=0'
if(!(Test-GpuLeaseTerminal $s 300)){throw 'verified repeated gate lease rejected'}
$bad=$s.Clone();$bad.jobs='2';if(Test-GpuLeaseTerminal $bad 300){throw 'unpaired OFF accepted'}
$bad=$s.Clone();$bad.stop='3';if(Test-GpuLeaseTerminal $bad 300){throw 'early thermal exit accepted'}
$bad=$s.Clone();$bad.elapsed_ms='299000';if(Test-GpuLeaseTerminal $bad 300){throw 'short window accepted'}
$bad=$s.Clone();$bad.mode='3';if(Test-GpuLeaseTerminal $bad 300){throw 'unrestored GPU accepted'}
'PASS P1539 lease terminal and independent authority'

# P1540 host hotfix: real log pattern and conservative queue witness.
function New-TransportFixture([int]$arrivals,[int]$answers){
    return @{transport=@{version='1';uncertain='0';answers="$answers";arrivals_after_snapshot="$arrivals";mismatch='0';retry_fail='0';retry_ok='0';stale_drained='0';queue_full='0'};timeout=@{version='1';uncertain='0';timeouts='0'}}
}
$a=New-TransportFixture 0 65
$z=New-TransportFixture 1 117
$v=New-TransportFixture 1 118
$qa=Parse-Fields 'version=1 valid=1 len=15 arrivals=0 live_front=13 live_rear=13 seq=0 rear=0 front=0 next=0 found=0 head_seq=0 scope=observed_not_retired'
$qz=Parse-Fields 'version=1 valid=1 len=15 arrivals=1 live_front=1 live_rear=1 seq=56 rear=14 front=14 next=0 found=0 head_seq=56 scope=observed_not_retired'
$qv=$qz.Clone();$qv.live_front='2';$qv.live_rear='2'
Assert-Value (Get-GpuLeaseTransportEvidence $a $z $qa $qz $v $qv).status 'SINGLE_MATCHED_PUBLICATION_OBSERVED' 'wrap-safe empty snapshot race'
Assert-Value (Get-GpuLeaseTransportEvidence $a $a $qa $qa $a $qa).status 'CLEAN_OBSERVED' 'unchanged arrivals'
foreach($key in @('mismatch','retry_fail','retry_ok','stale_drained','queue_full','uncertain')){
    $bad=New-TransportFixture 1 117;$bad.transport[$key]='1'
    Fail-Expected {Get-GpuLeaseTransportEvidence $a $bad $qa $qz $v $qv}
}
$bad=New-TransportFixture 1 117;$bad.timeout.timeouts='1'
Fail-Expected {Get-GpuLeaseTransportEvidence $a $bad $qa $qz $v $qv}
foreach($pair in @(@('head_seq','57'),@('found','1'),@('rear','13'),@('next','1'),@('live_rear','2'),@('arrivals','2'))){
    $bad=$qz.Clone();$bad[$pair[0]]=$pair[1]
    Assert-Value (Get-GpuLeaseTransportEvidence $a $z $qa $bad $v $qv).status 'UNPROVEN_RESTORED' "ambiguous $($pair[0])"
}
$bad=$qz.Clone();$bad.live_front='15'
Fail-Expected {Get-GpuLeaseTransportEvidence $a $z $qa $bad $v $qv}
$z2=New-TransportFixture 2 117;$v2=New-TransportFixture 2 118;$q2=$qz.Clone();$q2.arrivals='2'
Assert-Value (Get-GpuLeaseTransportEvidence $a $z2 $qa $q2 $v2 $q2).status 'UNPROVEN_RESTORED' 'latest-only ABI cannot prove two events'
Assert-Value (Get-GpuLeaseTransportEvidence $a $z $qa $qz $v2 $q2).status 'UNPROVEN_RESTORED' 'counter changed after snapshot'
Assert-Value (Get-GpuLeaseTransportEvidence $a (New-TransportFixture 1 65) $qa $qz $v $qv).status 'UNPROVEN_RESTORED' 'no matching answer'
'PASS P1540 bounded late-publication classifier and fail-closed hard guards'
$ra=Parse-Fields 'version=1 valid=1 len=15 arrivals=0 matched=0 unclassified=0 pending=0 live_front=13 live_rear=13 scope=exact_retired_publication'
$rz=Parse-Fields 'version=1 valid=1 len=15 arrivals=2 matched=2 unclassified=0 pending=0 live_front=1 live_rear=1 scope=exact_retired_publication'
$rv=$rz.Clone();$rv.live_front='2';$rv.live_rear='2'
Assert-Value (Get-GpuLeaseRetiredEvidence $a $z2 $ra $rz $v2 $rv).status 'MATCHED_RETIREMENTS_OBSERVED' 'two exact retirements'
Assert-Value (Get-GpuLeaseRetiredEvidence $a $a $ra $ra $a $ra).status 'CLEAN_OBSERVED' 'zero arrivals'
foreach($pair in @(@('pending','1'),@('matched','1'),@('unclassified','1'),@('live_rear','3'),@('arrivals','3'))){
    $bad=$rz.Clone();$bad[$pair[0]]=$pair[1]
    Assert-Value (Get-GpuLeaseRetiredEvidence $a $z2 $ra $bad $v2 $rv).status 'UNPROVEN_RESTORED' "retirement ambiguous $($pair[0])"
}
$bad=$rz.Clone();$bad.matched='1';$bad.unclassified='1'
Assert-Value (Get-GpuLeaseRetiredEvidence $a $z2 $ra $bad $v2 $bad).status 'UNPROVEN_RESTORED' 'unclassified event'
$bad=New-TransportFixture 2 117;$bad.timeout.timeouts='1'
Fail-Expected {Get-GpuLeaseRetiredEvidence $a $bad $ra $rz $v2 $rv}
$tb=Parse-Fields 'ticket=3'
$tt=Parse-Fields 'version=1 scope=hold_phase_not_ack ticket=4 cmd=200020 phase=12 result=1 seen=200000 restored=400000 samples=400 elapsed_ms=20000 reason=0 ticks=100 deadline=101'
$dd=Parse-Fields 'pending=200000 seen=200000 restored=400000'
$hh=Parse-Fields 'samples=400 elapsed_ms=20000'
Assert-DispTraceTerminal $tb $tt $dd $hh 200020
foreach($pair in @(@('ticket','3'),@('phase','11'),@('result','3'),@('restored','200000'),@('ticks','102'))){
    $bad=$tt.Clone();$bad[$pair[0]]=$pair[1]
    Fail-Expected {Assert-DispTraceTerminal $tb $bad $dd $hh 200020}
}
'PASS P1540 exact retirement and independent terminal trace gates'

$ps='qual=3 transport_uncertain=0'
$hs='qual=1 active=0 fault=0 pending_ms=0 composite=0 stock_control=1 worker_control=0'
Assert-Value (Select-DispHold $ps $hs 5 $false 120) 0 'long hold blocked before worker control'
Assert-Value (Select-DispControl $hs 120) 410020 'worker20 before low hold'
Assert-Value (Select-DispControl ($hs.Replace('qual=1','qual=0')) 120) 410020 'stock control works without low qualification'
$hs=$hs.Replace('worker_control=0','worker_control=1')
Assert-Value (Select-DispHold $ps $hs 5 $false 120) 0 'long low locked even with both controls'
Assert-Value (Select-DispControl $hs 120) 420020 'stock periodic sampling first'
$diag='version=1 qual=1 gate_closed=0 fault=0 scope=stock_only'
Assert-Value (Select-DispControl $hs 120 $diag) 430005 'short stock gate next'
Assert-Value (Select-DispControl $hs 120 ($diag.Replace('qual=1','qual=3'))) 440005 'combined stock next'
Assert-Value (Select-DispControl $hs 120 ($diag.Replace('qual=1','qual=7'))) 0 'diagnostics complete'
Assert-Value (Select-DispControl $hs 39) 0 'not enough OFF time'
Fail-Expected {Select-DispControl $hs 120 ($diag.Replace('gate_closed=0','gate_closed=1'))}
$beforeEndpoint=@{seq='0'}
$afterEndpoint=@{version='1';seq='2';cmd='430005';elapsed_ms='5006';samples='100';ok='1';no_set='1';no_gate='0';no_mmio='0'}
Assert-ControlEndpoint $beforeEndpoint $afterEndpoint 430005 5 $false
$afterEndpoint.no_gate='1'
Fail-Expected {Assert-ControlEndpoint $beforeEndpoint $afterEndpoint 430005 5 $false}
$AutoFloor=$true;$AdaptiveSeconds=180
if(!(Test-WriteAllowed 'p1541_floor_auto' 180) -or (Test-WriteAllowed 'p1537_adaptive' 180)){throw 'auto floor explicit authority'}
$AutoFloor=$false
if(Test-WriteAllowed 'p1541_floor_auto' 180){throw 'unexpected autonomous authority'}
$af=Parse-Fields 'version=1 active=0 stop=0 quiet=7 attempts=8 seq=8 scope=auto_bounded_949'
$ad=Parse-Fields 'version=1 used=1 active=0 progressive=1 attempts=8 ack_low_us=23578662'
$fl=Parse-Fields 'version=1 state=4 seq=8 transition=0 dvfs_error=0 cur=1053000 refs=0 stock_mhz=1050 restore_mhz=1050'
if(!(Test-AutoFloorTerminal $af $ad $fl)){throw 'auto qualification'}
$af.quiet='1';if(Test-AutoFloorTerminal $af $ad $fl){throw 'unexercised auto qualified'}
$af.active='1';Fail-Expected {Test-AutoFloorTerminal $af $ad $fl}
$CpuRetryExtra=$false
if(Test-WriteAllowed 'p152_cpu_retry' 2){throw 'extra CPU retry must be opt-in'}
$CpuRetryExtra=$true
if(!(Test-WriteAllowed 'p152_cpu_retry' 2) -or (Test-WriteAllowed 'p152_cpu_retry' 3)){throw 'bounded CPU retry extra authority'}
$CpuRetryExtra=$false
$GpuAdaptive=$false;$GpuLeaseSeconds=600
if(Test-WriteAllowed 'p1539_gpu_lease' 601){throw 'adaptive GPU must be explicit'}
$GpuAdaptive=$true
if(!(Test-WriteAllowed 'p1539_gpu_lease' 601) -or (Test-WriteAllowed 'p1539_gpu_lease' 602)){throw 'adaptive GPU bounded code'}
$GpuLeaseSeconds=300
if(Test-WriteAllowed 'p1539_gpu_lease' 601){throw 'adaptive GPU duration mismatch'}
$raw="p1542-gpu-job: ticket=1 off_at=100 wake_begin=200 wake_end=230 job_end=250 owner=4 queued=195 fragment=0 input_quiet=1 next_grace=10000 scope=first_completed_job_not_producer`np1542-gpu-present: ticket=1 signal_at=270 gen=1 scope=first_notification_after_job_not_scanout`n"
$w=Get-GpuRuntimeWitness $raw 1
if(!$w.complete -or $w.observedSignals -ne 1){throw 'complete runtime witness'}
$w=Get-GpuRuntimeWitness ($raw.Replace('signal_at=270','signal_at=0')) 1
if(!$w.complete -or $w.observedSignals -ne 0){throw 'missing signal is not scanout'}
if((Get-GpuRuntimeWitness ($raw.Replace('signal_at=270','signal_at=220')) 1).complete){throw 'inverted timestamp accepted'}
if((Get-GpuRuntimeWitness $raw 2).complete){throw 'missing job accepted'}
$WakeGraphics=$false;$WakeGraphicsSuite=$false
if(Test-WriteAllowed 'p1543_wake_arm' 1){throw 'wake arm requires explicit profile'}
$WakeGraphics=$true
if(!(Test-WriteAllowed 'p1543_wake_arm' 1) -or (Test-WriteAllowed 'p1543_wake_arm' 2)){throw 'wake arm allowlist'}
$window=@{gen='9';start='100';until='200'}
$raw="p1543-gl-wake: gen=9 pid=18 ctx=0x1 instance=1 first=101 last=130 start=100 until=200 final=0 partial=0 frames=10 scope=completed_frames`np1543-gl-wake: gen=9 pid=18 ctx=0x1 instance=1 first=101 last=190 start=100 until=200 final=1 partial=0 frames=25 scope=completed_frames`np1543-gl-cost: gen=9 pid=18 ctx=0x1 instance=1 last=190 scope=nested_sampled_not_GPU_time`n"
$w=Get-ShortWakeRender $raw $window
Assert-Value $w.status 'OBSERVED_CLOSED_CONTEXTS' 'cumulative latest not sum'
Assert-Value $w.contexts[0].render.frames 25 'latest checkpoint'
Assert-Value (Get-ShortWakeRender ($raw.Replace('gen=9','gen=8')) $window).status 'NOT_EXERCISED' 'stale generation'
$g=@{p1543_gpu_exec_stats='version=1 gen=9 dropped=0 scope=serialized_submit_service rows=1:3:0:1234'}
foreach($i in 0..3){$g['p1543_gpu_owner'+$i]="version=1 gen=9 page=$i dropped=0 scope=live_identity_checked rows=-"}
$g.p1543_gpu_owner0='version=1 gen=9 page=0 dropped=0 scope=live_identity_checked rows=1:18:42:2:1:backboardd'
$w=Get-ShortWakeGpu $window $g
Assert-Value $w.status 'OBSERVED' 'named GPU rows'
Assert-Value $w.owners[0].name 'backboardd' 'checked name'
$g.p1543_gpu_owner1=$g.p1543_gpu_owner1.Replace('gen=9','gen=8')
Assert-Value (Get-ShortWakeGpu $window $g).status 'PARTIAL' 'missing page'
$WakeGraphics=$false;$AutoFloor=$true;$FloorExtended=$false
if(Test-WriteAllowed 'p1541_floor_auto' 181){throw 'extended auto not explicit'}
$FloorExtended=$true
if(!(Test-WriteAllowed 'p1541_floor_auto' 181)){throw 'extended auto not allowed'}
$WakeGraphics=$true
if(!(Test-WriteAllowed 'p1544_hash_lease' 1) -or (Test-WriteAllowed 'p1544_hash_lease' 2)){throw 'exact only'}
$raw="p1543-gl-wake: gen=9 pid=18 ctx=0x1 instance=1 first=101 last=190 start=100 until=200 final=1 partial=0 frames=25 scope=completed_frames`np1543-gl-cost: gen=9 pid=18 ctx=0x1 instance=1 last=190 g2_fault=0 scope=nested_sampled_not_GPU_time`np1544-gl-freshness: gen=9 pid=18 ctx=0x1 instance=1 last=190 mode=1 mode0_frames=0 mode1_frames=25 mode2_frames=0 compares=13 equal=12 audit_dirty=0 scope=completed_frame_deltas`n"
$render=Get-ShortWakeRender $raw $window
$f=Get-WakeFreshness $raw $window $render 1
Assert-Value $f.status 'OBSERVED' 'exact mode observed'
Assert-Value $f.compares 13 'exact compares'
Assert-Value (Get-WakeFreshness $raw $window $render 0).status 'PARTIAL' 'mixed mode rejected'
Assert-Value (Get-WakeFreshness ($raw.Replace('compares=13','compares=0').Replace('equal=12','equal=0')) $window $render 1).status 'NOT_EXERCISED_EXACT' 'no compare not qualified'
Assert-Value (Get-WakeFreshness ($raw.Replace('instance=1 last=190 mode=1','instance=2 last=190 mode=1')) $window $render 1).status 'PARTIAL' 'wrong context'
$sr="p1544-gl-surface: gen=9 pid=18 ctx=0x1 instance=1 last=190 id=125 tex=341 status=10501 span=8192 hash_n=1 hash_bytes=8192 hash_us=2 same=1 dirty=0 compares=1 compare_bytes=8192 compare_us=1 equal=1 snapshot_bytes=8192 snapshot_us=1 dropped=0 scope=large_backend_reject_completed_frames"
Assert-Value (Get-WakeSurfaceRows ($sr+"`n"+$sr) $window $render).rows.Count 1 'deduplicate surface checkpoint'
Assert-Value (Get-WakeSurfaceRows ($sr.Replace('last=190','last=189')) $window $render).rows.Count 0 'stale surface excluded'
$metal=Get-WakeMetalWindow @('p1543-metal-open: pid=149 begin=10 end=20','p1543-metal-open: pid=149 begin=110 end=150','p1543-metal-alignment: pid=149 ticks=190','p127141-metal-cost: pid=149 ticks=201') $window
Assert-Value $metal.inWindow.Count 2 'metal window'
Assert-Value $metal.outside.Count 2 'boot backlog excluded'
$WakeGraphics=$false
if(Test-WriteAllowed 'p1544_hash_lease' 1){throw 'no exact authority outside wake mode'}
$AutoFloor=$true;$FloorExtended=$false;$FloorQuiet=$false
if(Test-WriteAllowed 'p1541_floor_auto' 182){throw 'quiet floor requires explicit optin'}
$FloorQuiet=$true
if(!(Test-WriteAllowed 'p1541_floor_auto' 182) -or (Test-WriteAllowed 'p1541_floor_auto' 181)){throw 'quiet floor scope'}
$FloorQuiet=$false;$FloorFresh=$false
if(Test-WriteAllowed 'p1541_floor_auto' 183){throw 'fresh profile requires explicit optin'}
$FloorFresh=$true
if(!(Test-WriteAllowed 'p1541_floor_auto' 183) -or (Test-WriteAllowed 'p1541_floor_auto' 182)){throw 'fresh floor scope'}
$WakeGraphics=$true;$WakeProfile='StaticHome'
if(!(Test-WriteAllowed 'p1543_wake_arm' 2)){throw 'static window allowlist'}
$WakeProfile='WakeOnly'
if(Test-WriteAllowed 'p1543_wake_arm' 2){throw 'static window not explicit'}
$base="p1543-gl-wake: gen=9 pid=18 ctx=0x1 instance=1 first=101 last=190 start=100 until=200 final=1 partial=0 frames=25 retained=1 scope=completed_frames"
$cost="p1543-gl-cost: gen=9 pid=18 ctx=0x1 instance=1 last=190 g2_fault=0 retained=1 scope=nested_sampled_not_GPU_time"
$fresh="p1544-gl-freshness: gen=9 pid=18 ctx=0x1 instance=1 last=190 mode=0 mode0_frames=25 mode1_frames=0 mode2_frames=0 compares=0 equal=0 audit_dirty=0 retained=1 scope=completed_frame_deltas"
$all=$base+"`n"+$cost+"`n"+$fresh+"`n"+$base.Replace('retained=1','retained=0')+"`n"+$fresh.Replace('retained=1','retained=0').Replace('mode=0','mode=1')
$render=Get-ShortWakeRender $all $window
Assert-Value $render.contexts[0].render.retained 1 'immutable final preferred'
Assert-Value (Get-WakeFreshness $all $window $render 0).rows[0].mode 0 'immutable freshness preferred'
$target='p1545-gl-target: gen=9 pid=18 ctx=0x1 instance=1 last=190 mirror_us=200 mirror_bytes=1000 geom_ok=0 invert=25 other=0 fbo_probe=1 fbo_bad=0 retained=1 scope=cpu_wall_mirror_not_gpu_execution'
Assert-Value @(Get-P1545TargetRows $target $window $render).Count 1 'mirror target match'
Assert-Value @(Get-P1545TargetRows ($target.Replace('last=190','last=189')) $window $render).Count 0 'stale target'
function Read-Field([string]$Name){
 if($Name -eq 'p1545_provenance0'){return 'version=1 page=0 count=1 dropped=0 scope=wrapped_lifecycle_not_write_seal rows=132:1:18:80:backboardd:1271:1823:5088:42475241:9275420:9275420:9275420:1:0:0:2:1:7:22:1:2:0:1'}
 throw "unexpected read $Name"
}
$prov=Get-ProducerPages
Assert-Value $prov.status 'OBSERVED' 'provenance page'
Assert-Value $prov.rows[0].path 2 'wrap path'
Assert-Value $prov.rows[0].consumer_pid 7 'consumer identity'
$sc=@{rows=@(@{id='132';span='9275420'})}
Assert-Value @(Get-ProducerMatches $prov $prov $sc)[0].status 'MATCHED_LIVE_LIFETIME' 'same lifetime'
$prov.rows[0].live='0'
Assert-Value @(Get-ProducerMatches $prov $prov $sc)[0].status 'UNPROVEN_IDENTITY' 'dead record rejected'
# Reproduce 034447: valid static observer, zero GPU/GL/target rows.
# Missing coverage must not stop the suite as a hardware fault.
$trial=@{
    profile='StaticHome';rollback='READBACK_CONFIRMED'
    transportEvidence=@{status='CLEAN_OBSERVED'}
    surfaceDelta=@{timeout=0};gpu=@{status='NOT_EXERCISED';service=@()}
    render=@{status='NOT_EXERCISED';contexts=@()}
    hashEvidence=@{status='PARTIAL';auditDirty=0};g2Evidence='OBSERVATION_ONLY'
    targetCosts=$null
}
Assert-Value (Get-P1545WakeStatus $trial) 'PARTIAL_SHORT_WAKE_RESTORED' 'static null is not FBO fault'
$trial.targetCosts=@()
Assert-Value (Get-P1545WakeStatus $trial) 'PARTIAL_SHORT_WAKE_RESTORED' 'empty target list'
$trial.targetCosts=@($null)
Assert-Value (Get-P1545WakeStatus $trial) 'PARTIAL_SHORT_WAKE_RESTORED' 'explicit null row'
$trial.targetCosts=@(@{fbo_bad='1'})
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'actual FBO failure'
$trial.targetCosts=@(@{fbo_bad='0'},$null,@{fbo_bad=2})
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'actual failure after null row'
$trial.targetCosts=@(@{fbo_bad='0'})
$trial.gpu=@{status='OBSERVED';service=@(@{failed=0})}
$trial.render=@{status='OBSERVED_CLOSED_CONTEXTS';contexts=@(@{cost=@{g2_fault='0'}})}
$trial.hashEvidence=@{status='OBSERVED';auditDirty=0}
Assert-Value (Get-P1545WakeStatus $trial) 'OBSERVED_SHORT_WAKE_RESTORED' 'complete healthy wake'
$trial.targetCosts=@(@{})
Assert-Value (Get-P1545WakeStatus $trial) 'PARTIAL_SHORT_WAKE_RESTORED' 'missing FBO field is not qualification'
$trial.targetCosts=@(@{fbo_bad='bad'})
Assert-Value (Get-P1545WakeStatus $trial) 'PARTIAL_SHORT_WAKE_RESTORED' 'invalid FBO field is not qualification'
$trial.targetCosts=@(@{fbo_bad='0'})
$trial.surfaceDelta.timeout=1
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'surface timeout still stops'
$trial.surfaceDelta.timeout=0;$trial.gpu.service[0].failed=1
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'GPU failure still stops'
$trial.gpu.service[0].failed=0;$trial.render.contexts[0].cost.g2_fault='1'
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'G2 failure still stops'
$trial.render.contexts[0].cost.g2_fault='0';$trial.hashEvidence.auditDirty=1
Assert-Value (Get-P1545WakeStatus $trial) 'FAULT_EVIDENCE_RESTORED' 'audit dirty still stops'
$trial.hashEvidence.auditDirty=0;$trial.transportEvidence.status='PARTIAL'
Assert-Value (Get-P1545WakeStatus $trial) 'TRANSPORT_EVIDENCE_INCOMPLETE_RESTORED' 'transport gate unchanged'
'PASS P1545 static observer, provenance, retained final, target and fresh floor opt-in'
'PASS P1545 wake status: absent target vs real FBO failure, missing coverage, preserved fault guards'
