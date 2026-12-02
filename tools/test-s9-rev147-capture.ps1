#requires -Version 5.1
# Host-only tests: load functions from AST, never execute entry point/open COM.
$ErrorActionPreference='Stop'
$t=$null;$e=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev147-capture.ps1'),[ref]$t,[ref]$e)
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
    p127147_revision='147';p9_panel_stats='mode=0 panel_sleep=0 panel_asleep=0 display_requested=1 panel_ready=1 DCS_only=1 DECON_DSIM_gated=unproven';p1273_boot_identity='version=1 nonce=1234567890abcdef';panel_id='9503811';
    p1271462_rx_stats='version=1 id=910443 source=1 attempts=1 id_reason=0 boot_vendor_skipped=1';
    p127147_stats='version=1 attempted=0 armed=0 dcs28=0 dcs29=0 phase=0 clean=0 fenced=0 review_pending=0 hardware_modes=0';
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
'Rev14.7 serial host mocks PASS (no physical device)'
