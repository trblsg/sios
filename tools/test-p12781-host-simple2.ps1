# Host-only transport/state mocks; never open a COM port.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'p12781-host-simple2/s9-p125-timer-serial.ps1') -LibraryOnly -P12754 -Scenario Rev8Suite -Execute
function Assert($ok,[string]$msg){if(-not $ok){throw $msg}}
function Refuse([scriptblock]$Action,[string]$Pattern){$ok=$false;try{& $Action}catch{if($_.Exception.Message -match $Pattern){$ok=$true}else{throw}};Assert $ok "expected refusal: $Pattern"}
Assert (P12-ReplyShape 'p1278_revision' '81' $true) 'revision'
Assert (-not (P12-ReplyShape 'p1278_revision' '8' $true)) 'wrong revision'
Assert (P12-ReplyShape 'p1278_panel_stats' 'version=1 permission=1 mode=2 off_mode=2 off_verified=0 off_count=2 replays=1 clean=2 reviewed=3 reason=0 first=11 done=12 diag=15 raw=00/00/00/00 id=910443 pending=0 failed=0 refusal=0 drain=3 irq_raw=23040000' $true) 'typed panel reply'
Assert (-not (P12-ReplyShape 'p1278_panel_stats' 'version=1 permission=1 mode=2' $true)) 'truncated reply'
Refuse {P12-Query 'p1278_panel_mode' '3'} 'only permits'
Refuse {P12-Query 'p1278_panel_review' '1' -Cleanup} 'Cleanup bypass'
$script:now=[datetime]::UtcNow
function Life-Now{$script:now=$script:now.AddMilliseconds(50);return $script:now}
function Life-Say($x){
    $script:messages.Add([string]$x)
    if($x -like 'START NOW:*'){
        $script:stage='START'
        if($script:LifeState -eq 'OFF' -and -not $script:noWake){
            if($script:ActivePilot -eq 'IRQ'){Assert ($script:controls.mali_irq -eq '1') 'IRQ must arm before wake'}
            $script:LifeState='ON';$script:wakes++
        }
    }
    if($x -like 'FINISH:*'){
        $script:stage='FINAL';$script:LifeState='OFF'
    }
    if($x -like 'PILOT *'){$script:stage='PILOT'}
}
function Life-Pump{
    $script:now=$script:now.AddMilliseconds(100)
    if($script:stage -eq 'PILOT'){
        if($script:controls.mali_irq -eq '1' -and -not $script:noWitness){$script:waits++}
        if($script:controls.p1277_active -eq '1' -and -not $script:noWitness){$script:tailHits++}
        if($script:heatPilot){$script:temp=67000}
        if($script:earlyHeat){$script:temp=64000}
        if($script:offPilot){$script:LifeState='OFF'}
    }
}
function Life-CheckSafety($x){}
function P12-EarlyThermalGuard{}
function P127542-ReadKey{
    if($script:stage -eq 'START' -and $script:rejectReady){return [ConsoleKey]::N}
    if($script:stage -eq 'FINAL'){if($script:rejectFinal){return [ConsoleKey]::N};return [ConsoleKey]::Y}
    return $null
}
function P12754-Require{}
function P1273-GateStatus{return @{phase='0'}}
$script:LifeState='ON'
$script:boot='version=1 nonce=0123456789abcdef'
$script:temp=52000
$script:stage='';$script:wakes=0;$script:messages=[Collections.Generic.List[string]]::new();$script:heatPilot=$false;$script:heatBaseline=$false;$script:offPilot=$false;$script:noWitness=$false;$script:rejectReady=$false;$script:failRestore=$false;$script:guardSeq=0;$script:autoStage=5;$script:noWake=$false;$script:earlyHeat=$false;$script:rejectFinal=$false;$script:stale=$false;$script:slope=0;$script:wakePreflight=$false;$script:writeState=@()
$script:writes=[Collections.Generic.List[string]]::new()
$script:controls=@{p1277_auto_idle='0';p1277_panel='0';p1277_active='0';p1277_gpu_dvs='0';p1277_g2='0';mali_irq='0';p127542_g2='0'}
$script:panelMode=1;$script:offMode=0;$script:offCount=0;$script:clean=0;$script:replays=0;$script:reviewed=0;$script:failed=0;$script:waits=0;$script:reject=$false;$script:rejectNormal=$false;$script:preoffRefuse=$false;$script:uncertain=$false;$script:reason=0;$script:refusal=0;$script:tailHits=0;$script:injectUncertain=$false
function P77-Display([string]$State,[int]$Seconds=20){
    throw 'Simple must never invoke legacy display transitions'
    if($script:controls.p1277_panel -eq '1'){
        if($State -eq 'OFF'){
            if($script:preoffRefuse){
                $script:failed=1;$script:reason=2;$script:refusal=4;$script:controls.p1277_panel='0'
                return
            }
            if($script:injectUncertain){$script:uncertain=$true;$script:failed=1;$script:reason=8;$script:refusal=32;return}
            $script:offCount++;$script:offMode=$script:panelMode
        }
        else{$script:clean++;if($script:offMode -eq 2){$script:replays++}}
    }
}
function P77-Review([string]$Message,[int]$Seconds=15){
    Assert ($script:LifeState -eq 'ON') 'review OFF'
    if($script:reject -and $Message -like '*gray flash*'){throw 'simulated visual rejection'}
    if($script:rejectNormal -and $Message -like '*ordinary wake*'){throw 'simulated normal wake rejection'}
}
function P77-Wait([int]$Seconds,[string]$State){
    Assert ($script:LifeState -eq $State) 'wait state'
    [void](P77-Guard);$script:now=$script:now.AddSeconds($Seconds)
    if($State -eq 'ON' -and $script:controls.mali_irq -eq '1'){$script:waits+=5}
    if($State -eq 'ON' -and $script:controls.p1277_active -eq '1'){$script:tailHits+=2}
}
function P12-Query([string]$Name,[string]$Value='',[switch]$Cleanup,[int]$ReadTimeoutSeconds=12,[switch]$NoReadRetry){
    if($Value -ne ''){
        $script:writes.Add("$Name=$Value");$script:writeState+=@("$Name=$Value/$script:LifeState")
        if($script:failRestore -and $Value -eq "0"){throw "simulated lost restore ACK"}
        if($Name -eq 'p1278_panel_mode'){
            Assert ($script:LifeState -eq 'ON') 'mode while OFF'
            Assert ($script:controls.p1277_auto_idle -eq '1') 'auto idle stays enabled'
            Assert ($Value -ne '2' -or ($script:reviewed -band 1)) 'deep before shallow visual'
            $script:panelMode=[int]$Value;return $Value
        }
        if($Name -eq 'p1278_panel_review'){
            if($Value -eq '2'){$script:failed=1;$script:reviewed=0;$script:controls.p1277_panel='0'}
            else{$script:reviewed=$script:reviewed -bor (1 -shl ($script:panelMode-1))}
            return $Value
        }
        Assert ($script:controls.ContainsKey($Name)) "unexpected write $Name"
        if($Name -eq 'p1277_auto_idle' -and $Value -eq '1'){Assert ($script:LifeState -eq 'OFF') 'Auto Idle must arm OFF'}
        $script:controls[$Name]=$Value;return $Value
    }
    if($script:controls.ContainsKey($Name)){return $script:controls[$Name]}
    $on=$script:LifeState -eq 'ON';$enabled=$script:controls.p1277_auto_idle -eq '1'
    $active=$enabled -and -not $on;$panel=$script:controls.p1277_panel -eq '1'
    $mode=if($active){69}else{0};$lease=if($active){123456}else{0};$floor=if($active){598000}else{1053000}
    switch($Name){
        p1273_boot_identity{return $script:boot}
        p1278_revision{return '81'}
        p1277_revision{return '7'}
        p12754_revision{return '6'}
        p12753_guard{if($script:wakePreflight -and $script:LifeState -eq 'OFF'){$script:LifeState='ON';$script:wakes++};Assert ($ReadTimeoutSeconds -eq 1 -and $NoReadRetry) "guard must be short/no retry";$script:guardSeq++;return "version=1 enabled=1 at=$script:guardSeq mask=0 big=$script:temp lit=$($script:temp-1000) gpu=$script:temp bat=36 age=$(if($script:stale){2001}else{100}) slope=$script:slope bcap=0 lcap=0 peak_big=59000 peak_lit=58000 changes=0"}
        p1277_auto_stats{return "version=1 permission=1 enabled=$([int]$enabled) state=$(if($active){4}else{3}) stage=$script:autoStage samples=2 retries=0 abox_driver_ok=1 fault=0 last_uv=637500 last_mhz=598 last_reason=0 own_lease=$lease live_mode=$mode ufs_safe=1 interactive_qualification=0"}
        p127_status{return "mode=$mode ufs_safe=1 little_cur=$floor"}
        p126_status{return 'mode=0'}
        p12753_status{return 'state=0'}
        p1277_panel_stats{return "version=1 permission=1 request=$([int]$panel) persistent=$([int]$panel) failed=$script:failed asleep=$([int]($panel -and -not $on)) pending=0 sleep=$script:offCount latch29=$script:clean fallback=0 fault=0 sleep_verified=$([int]($panel -and -not $on -and $script:offMode -eq 2)) wake_uncertain=$([int]$script:uncertain)"}
        p1278_panel_stats{return "version=1 permission=1 mode=$script:panelMode off_mode=$script:offMode off_verified=$([int]($panel -and -not $on -and -not $script:uncertain)) off_count=$script:offCount replays=$script:replays clean=$script:clean reviewed=$script:reviewed reason=$script:reason first=11 done=12 diag=15 raw=00/00/00/00 id=910443 pending=0 failed=$script:failed refusal=$script:refusal drain=3 irq_raw=23040000"}
        p1278_irq_stats{return "version=1 enabled=$($script:controls.mali_irq) attached=$($script:controls.mali_irq) waits=$script:waits late=0 spins=100 naps=100 fallback=0 arm_fail=0 fault=0"}
        p1278_active_stats{return "version=1 active=$($script:controls.p1277_active) boost_ms=150 burst_ms=60 lit_touch=1248000 big_touch=1469000 big_frame=1261000 g2_request=$($script:controls.p1277_g2) g2_effective=$($script:controls.p1277_g2) policy=2 tail=$($script:controls.p1277_active) lit_tail=1053000 big_tail=1261000 lit_floor=0 big_floor=0 tail_hits=$script:tailHits tail_bypass=0"}
        p1277_gpu_dvs_stats{return 'version=1 active=0 failed=0 fault=0'}
        p1277_layer2_stats{return 'state=0 request=0 restored=1'}
        p1277_burst_stats{return 'request=0 trace_state=0'}
        default{throw "unexpected read $Name"}
    }
}


$root=Join-Path ([IO.Path]::GetTempPath()) ('p12781-simple2-'+[guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $root)
function ResetSimple{
    $script:LifeState='OFF';$script:temp=59000;$script:stage='';$script:wakes=0;$script:writes.Clear();$script:messages.Clear();$script:writeState=@()
    $script:heatPilot=$false;$script:earlyHeat=$false;$script:offPilot=$false;$script:noWitness=$false;$script:rejectReady=$false;$script:rejectFinal=$false;$script:failRestore=$false
    $script:failed=0;$script:reason=0;$script:refusal=0;$script:uncertain=$false;$script:autoStage=5;$script:noWake=$false;$script:stale=$false;$script:slope=0;$script:wakePreflight=$false
    $script:controls.mali_irq='0';$script:controls.p1277_active='0';$script:controls.p1277_g2='0';$script:controls.p1277_auto_idle='0'
    $script:Rev8Checkpoint='';$script:ActivePilot='IRQ';$script:boot='version=1 nonce=0123456789abcdef'
}
function RunSimple([string]$tag){
    P1278-RunSuite (Join-Path $root $tag)
    return (Get-Content -Raw (Join-Path $root "$tag.rev8-suite.json")|ConvertFrom-Json)
}
Assert ($script:P81Simple -and $script:P81Quiet -and $Rev8Modules.Count -eq 1 -and $Rev8Modules[0] -eq 'Active') 'default simple mode'
ResetSimple
# Stable 59C is a realistic plateau that would never have passed Simple1.
$script:failed=1;$script:reason=2;$script:refusal=128
$r=RunSimple 'irq'
Assert ($r.result -eq 'completed_simple_driver_pilot' -and $r.cleanup -eq 'verified' -and -not $r.power_verified -and $r.host_revision -eq 'rev81-simple2') 'IRQ pilot complete'
Assert (($script:writes -join ',') -eq 'mali_irq=1,mali_irq=0' -and $script:wakes -eq 1) 'one pilot and one wake'
Assert ($script:writeState[0] -eq 'mali_irq=1/OFF') 'IRQ prearmed OFF'
Assert ($r.completed -contains 'Simple2IRQ' -and $r.panel_refusal.mask -eq '128') 'same-boot safe prior panel refusal retained'
Assert (@($script:messages|Where-Object {$_ -like 'START NOW:*'}).Count -eq 1) 'one wake prompt'
Assert (@($r.events|Where-Object step -eq 'cool_sample').Count -eq 0) 'no cooldown loop'
Assert (@($r.events|Where-Object step -eq 'simple_baseline')[0].data.window_s -eq 0) 'no matched foreground baseline claim'
ResetSimple
$script:Rev8Checkpoint=Join-Path $root 'irq.rev8-checkpoint.json'
$r=RunSimple 'resume'
Assert ($r.result -eq 'checkpoint_already_completed' -and $script:writes.Count -eq 0 -and $script:wakes -eq 0) 'checkpoint read-only skip'
$script:boot='version=1 nonce=1111111111111111'
Refuse {RunSimple 'wrong-boot'} 'different boot'
Assert ($script:writes.Count -eq 0 -and $script:wakes -eq 0) 'wrong boot no writes'
ResetSimple
$script:wakePreflight=$true
$r=RunSimple 'early-wake'
Assert ($r.result -eq 'completed_simple_driver_pilot' -and $script:wakes -eq 1 -and $script:writeState[0] -eq 'mali_irq=1/ON') 'ordinary wake during preflight accepted'
ResetSimple
$script:LifeState='ON';$script:autoStage=0;$script:ActivePilot='CPU'
$r=RunSimple 'cpu'
Assert ($r.result -eq 'completed_simple_driver_pilot' -and $script:wakes -eq 0 -and ($script:writes -join ',') -eq 'p1277_active=1,p1277_active=0') 'already ON CPU; idle qual not prerequisite'
ResetSimple
$script:ActivePilot='G2'
$r=RunSimple 'g2'
Assert ($r.result -eq 'completed_simple_driver_pilot' -and ($script:writes -join ',') -eq 'p1277_g2=1,p1277_g2=0' -and $script:writeState[0] -eq 'p1277_g2=1/ON') 'G2 ON only'
ResetSimple
$script:temp=61000
$r=RunSimple 'hot-off'
Assert ($r.result -eq 'stopped_incomplete' -and $r.error -match 'headroom.*BIG=61' -and $script:writes.Count -eq 0 -and $script:wakes -eq 0) 'hot OFF immediate refusal'
ResetSimple
$script:LifeState='ON';$script:temp=61000
$r=RunSimple 'warm-on'
Assert ($r.error -match 'headroom' -and $script:writes.Count -eq 0) 'warm ON no writes'
ResetSimple
$script:slope=2000
$r=RunSimple 'rising'
Assert ($r.error -match 'headroom' -and $script:writes.Count -eq 0) 'rising temperature no pilot'
ResetSimple
$script:stale=$true
$r=RunSimple 'stale'
Assert ($r.error -match 'invalid/hot thermal' -and $script:writes.Count -eq 0) 'stale guard refused'
ResetSimple
$script:noWake=$true
$r=RunSimple 'no-wake'
Assert ($r.error -match 'wake timeout' -and $r.cleanup -eq 'verified' -and ($script:writes -join ',') -eq 'mali_irq=1,mali_irq=0' -and $script:wakes -eq 0) 'bounded prearm rollback without wake'
ResetSimple
$script:heatPilot=$true
$r=RunSimple 'pilot-hot'
Assert ($r.error -match 'thermal stop' -and $r.cleanup -eq 'verified' -and ($script:writes -join ',') -eq 'mali_irq=1,mali_irq=0') 'hard thermal rollback'
Assert (@($r.events|Where-Object step -eq 'simple_restore_witness').Count -eq 1) 'partial IRQ counters retained on abort'
ResetSimple
$script:earlyHeat=$true
$r=RunSimple 'early-heat'
Assert ($r.error -match 'headroom exhausted' -and $r.cleanup -eq 'verified') 'early foreground thermal rollback'
ResetSimple
$script:offPilot=$true
$r=RunSimple 'unexpected-off'
Assert ($r.error -match 'unexpected screen change' -and $script:wakes -eq 1 -and ($script:writes -join ',') -eq 'mali_irq=1,mali_irq=0') 'unexpected OFF no re-wake'
ResetSimple
$script:rejectReady=$true;$script:noWake=$true
$r=RunSimple 'abort-wake'
Assert ($r.error -match 'operator abort' -and ($script:writes -join ',') -eq 'mali_irq=1,mali_irq=0') 'N during wake rolls back'
ResetSimple
$script:rejectFinal=$true
$r=RunSimple 'reject-final'
Assert ($r.error -match 'operator rejected' -and $r.cleanup -eq 'verified' -and $r.completed.Count -eq 0) 'visual N after restore'
ResetSimple
$script:noWitness=$true
$r=RunSimple 'no-witness'
Assert ($r.error -match 'witness incomplete' -and $r.cleanup -eq 'verified' -and $r.completed.Count -eq 0) 'no false IRQ PASS'
ResetSimple
$script:uncertain=$true
Refuse {RunSimple 'uncertain'} 'clean baseline'
Assert ($script:writes.Count -eq 0 -and $script:wakes -eq 0) 'uncertain panel no wake or write'
ResetSimple
$script:controls.p1277_auto_idle='1'
Refuse {RunSimple 'foreign-owner'} 'clean baseline'
Assert ($script:writes.Count -eq 0) 'no foreign owner takeover'
ResetSimple
$script:heatPilot=$true;$script:failRestore=$true
Refuse {RunSimple 'lost-restore'} 'cleanup uncertain'
$r=Get-Content -Raw (Join-Path $root 'lost-restore.rev8-suite.json')|ConvertFrom-Json
Assert ($r.cleanup -eq 'unconfirmed' -and $r.error -match 'thermal stop') 'lost restore cannot be reported verified'
Write-Host 'P12781 Simple2 mock PASS: 20 cases, no serial I/O'
