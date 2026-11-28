# Host-only transport/state mocks; never open a COM port.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'p12781-host-harvest/s9-p125-timer-serial.ps1') -LibraryOnly -P12754 -Scenario Harvest -Execute
function Assert($ok,[string]$msg){if(-not $ok){throw $msg}}
function Refuse([scriptblock]$Action,[string]$Pattern){$ok=$false;try{& $Action}catch{if($_.Exception.Message -match $Pattern){$ok=$true}else{throw}};Assert $ok "expected refusal: $Pattern"}
Assert (P12-ReplyShape 'p1278_revision' '81' $true) 'revision'
Assert (-not (P12-ReplyShape 'p1278_revision' '8' $true)) 'wrong revision'
Assert (P12-ReplyShape 'p1278_panel_stats' 'version=1 permission=1 mode=2 off_mode=2 off_verified=0 off_count=2 replays=1 clean=2 reviewed=3 reason=0 first=11 done=12 diag=15 raw=00/00/00/00 id=910443 pending=0 failed=0 refusal=0 drain=3 irq_raw=23040000' $true) 'typed panel reply'
Assert (-not (P12-ReplyShape 'p1278_panel_stats' 'version=1 permission=1 mode=2' $true)) 'truncated reply'
Refuse {P12-Query 'p1278_panel_mode' '3'} 'Harvest permits only'
Refuse {P12-Query 'p1278_panel_review' '1' -Cleanup} 'Harvest permits only'
Refuse {P12-Query 'p1277_auto_idle' '1'} 'Harvest permits only'
Refuse {P12-Query 'p1277_gpu_dvs' '1'} 'Harvest permits only'
$script:now=[datetime]::UtcNow
function Life-Now{$script:now=$script:now.AddMilliseconds(50);return $script:now}
function Life-Say($x){
    $script:messages.Add([string]$x)
    if($x -like 'HARVEST READY:*'){
        $script:stage='START'
        if($script:LifeState -eq 'OFF' -and -not $script:noWake){
            Assert ($script:controls.mali_irq -eq '1' -or $script:refuseIRQ) 'IRQ requested before wake'
            Assert ($script:controls.p1277_active -eq '1' -or $script:refuseCPU) 'CPU requested before wake'
            $script:LifeState='ON';$script:wakes++
        }
    }
    if($x -like 'HARVEST CAPTURE:*'){$script:stage='PILOT'}
    if($x -like 'HARVEST: read-only capture*'){$script:stage='PASSIVE'}
}
function Life-Pump{
    $script:now=$script:now.AddMilliseconds(100)
    if($script:stage -eq 'PILOT'){
        if($script:controls.mali_irq -eq '1' -and -not $script:noWitness){$script:waits++}
        if($script:controls.p1277_active -eq '1' -and -not $script:noWitness){$script:tailHits++}
        if($script:earlyHeat){$script:temp=64000}
        if($script:heatPilot -and $script:waits -ge 4){$script:temp=67000}
        if($script:offPilot){$script:LifeState='OFF'}
        if($script:dropG2 -and $script:waits -ge 3){$script:g2Effective=$false}
        if($script:irqFallback -and $script:waits -ge 3){$script:fallback=1}
    }
    if($script:stage -eq 'PASSIVE' -and $script:passiveWake -and $script:LifeState -eq 'OFF'){$script:LifeState='ON';$script:wakes++}
}
function Life-CheckSafety($x){}
function P12-EarlyThermalGuard{}
function P127542-ReadKey{
    if($script:stage -eq 'START' -and $script:rejectReady){return [ConsoleKey]::N}
    if($script:stage -eq 'PILOT' -and $script:abortPilot){return [ConsoleKey]::N}
    return $null
}
function P12754-Require{}
function P1273-GateStatus{return @{phase='0'}}
$script:LifeState='ON'
$script:boot='version=1 nonce=0123456789abcdef'
$script:temp=52000
$script:stage='';$script:wakes=0;$script:messages=[Collections.Generic.List[string]]::new();$script:heatPilot=$false;$script:heatBaseline=$false;$script:offPilot=$false;$script:noWitness=$false;$script:rejectReady=$false;$script:failRestore=$false;$script:guardSeq=0;$script:autoStage=5;$script:noWake=$false;$script:earlyHeat=$false;$script:rejectFinal=$false;$script:stale=$false;$script:slope=0;$script:wakePreflight=$false;$script:writeState=@();$script:refuseCPU=$false;$script:refuseIRQ=$false;$script:refuseG2=$false;$script:lostEnable=$false;$script:g2Effective=$true;$script:dropG2=$false;$script:irqFallback=$false;$script:fallback=0;$script:abortPilot=$false;$script:passiveWake=$false;$script:bootChanged=$false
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
        if($Value -eq '1'){
            if($Name -eq 'p1277_g2'){Assert ($script:LifeState -eq 'ON') 'G2 ON only'}
            if(($Name -eq 'p1277_active' -and $script:refuseCPU) -or ($Name -eq 'mali_irq' -and $script:refuseIRQ) -or ($Name -eq 'p1277_g2' -and $script:refuseG2)){throw 'P12 sysctl rejected: simulated native refusal'}
            if($Name -eq 'p1277_active' -and $script:lostEnable){$script:controls[$Name]='1';throw 'Missing echo and sysctl readback'}
        }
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
        p1273_boot_identity{if($script:bootChanged -and $script:stage -eq 'PILOT'){return 'version=1 nonce=1111111111111111'};return $script:boot}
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
        p1278_irq_stats{return "version=1 enabled=$($script:controls.mali_irq) attached=$([int]($script:controls.mali_irq -eq '1' -and $on)) waits=$script:waits late=0 spins=100 naps=100 fallback=$script:fallback arm_fail=0 fault=0"}
        p1278_active_stats{return "version=1 active=$($script:controls.p1277_active) boost_ms=150 burst_ms=60 lit_touch=1248000 big_touch=1469000 big_frame=1261000 g2_request=$($script:controls.p1277_g2) g2_effective=$([int]($script:controls.p1277_g2 -eq '1' -and $script:g2Effective -and $on)) policy=2 tail=$($script:controls.p1277_active) lit_tail=1053000 big_tail=1261000 lit_floor=0 big_floor=0 tail_hits=$script:tailHits tail_bypass=0"}
        p1277_gpu_dvs_stats{return 'version=1 active=0 failed=0 fault=0'}
        p1277_layer2_stats{return 'state=0 request=0 restored=1'}
        p1277_burst_stats{return 'request=0 trace_state=0'}
        default{throw "unexpected read $Name"}
    }
}



$root=Join-Path ([IO.Path]::GetTempPath()) ('p12781-harvest-'+[guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $root)
function ResetHarvest{
    $script:LifeState='OFF';$script:temp=62000;$script:stage='';$script:wakes=0;$script:writes.Clear();$script:messages.Clear();$script:writeState=@()
    $script:heatPilot=$false;$script:earlyHeat=$false;$script:offPilot=$false;$script:noWitness=$false;$script:rejectReady=$false;$script:failRestore=$false
    $script:failed=0;$script:reason=0;$script:refusal=0;$script:uncertain=$false;$script:autoStage=0;$script:noWake=$false;$script:stale=$false;$script:slope=0;$script:wakePreflight=$false
    $script:refuseCPU=$false;$script:refuseIRQ=$false;$script:refuseG2=$false;$script:lostEnable=$false;$script:g2Effective=$true;$script:dropG2=$false;$script:irqFallback=$false;$script:fallback=0;$script:abortPilot=$false;$script:passiveWake=$false;$script:bootChanged=$false
    $script:controls.mali_irq='0';$script:controls.p1277_active='0';$script:controls.p1277_g2='0';$script:controls.p1277_auto_idle='0'
    $script:HarvestPassive=$false;$script:Rev8Checkpoint='';$script:boot='version=1 nonce=0123456789abcdef';$script:waits=0;$script:tailHits=0
}
function RunHarvest([string]$tag){
    P1278-RunSuite (Join-Path $root $tag)
    return (Get-Content -Raw (Join-Path $root "$tag.rev8-suite.json")|ConvertFrom-Json)
}
Assert ($script:P81Harvest -and -not $script:P81Simple -and $script:P81Quiet) 'Harvest scenario'
ResetHarvest
$script:earlyHeat=$true
$r=RunHarvest 'combined'
Assert ($r.result -eq 'harvest_window_finished' -and $r.cleanup -eq 'verified' -and $r.host_revision -eq 'rev81-harvest1') 'combined at 62/64C no artificial cold stop'
Assert (($script:writes -join ',') -eq 'p1277_active=1,mali_irq=1,p1277_g2=1,p1277_active=0,p1277_g2=0,mali_irq=0') 'exact owned writes'
Assert ($script:wakes -eq 1 -and $script:writeState[0] -eq 'p1277_active=1/OFF' -and $script:writeState[1] -eq 'mali_irq=1/OFF' -and $script:writeState[2] -eq 'p1277_g2=1/ON') 'prearm and native G2 gate'
Assert ($r.harvest_evidence.irq_delivery_observed -and $r.harvest_evidence.cpu_tail_hit_observed -and $r.harvest_evidence.g2_effective_observed -and -not $r.harvest_evidence.g2_actual_skips_verified -and -not $r.power_verified -and -not $r.matched_AB) 'honest driver witnesses'
Assert (@($script:messages|Where-Object {$_ -like 'HARVEST READY:*'}).Count -eq 1) 'one prompt'
ResetHarvest
$script:heatPilot=$true
$r=RunHarvest 'thermal'
Assert ($r.result -eq 'harvest_stopped_partial' -and $r.error -match '67/66/68' -and $r.cleanup -eq 'verified' -and $r.harvest_evidence.irq_delivery_observed) 'hard stop preserves IRQ evidence'
Assert ($script:controls.Values -notcontains '1') 'thermal all restored'
ResetHarvest
$script:temp=67000
$r=RunHarvest 'hot'
Assert ($r.error -match 'thermal stop' -and $script:writes.Count -eq 0 -and $script:wakes -eq 0) 'no hot admission writes'
ResetHarvest
$script:stale=$true
$r=RunHarvest 'stale'
Assert ($r.error -match 'invalid/hot' -and $script:writes.Count -eq 0) 'stale no writes'
ResetHarvest
$script:LifeState='ON'
$r=RunHarvest 'already-on'
Assert ($r.result -eq 'harvest_window_finished' -and $script:wakes -eq 0) 'already ON no wake'
ResetHarvest
$script:wakePreflight=$true
$r=RunHarvest 'early-wake'
Assert ($r.result -eq 'harvest_window_finished' -and $script:wakes -eq 1) 'early wake accepted'
ResetHarvest
$script:refuseCPU=$true;$script:refuseG2=$true
$r=RunHarvest 'native-refused'
Assert ($r.result -eq 'harvest_window_finished' -and $r.cleanup -eq 'verified' -and $r.harvest_evidence.irq_delivery_observed) 'independent native refusal allows safe IRQ'
Assert ($script:writes -notcontains 'p1277_active=0' -and $script:writes -notcontains 'p1277_g2=0') 'already-zero explicit refusal no needless restore'
ResetHarvest
$script:refuseIRQ=$true
$r=RunHarvest 'irq-refused'
Assert ($r.cleanup -eq 'verified' -and -not $r.harvest_evidence.irq_delivery_observed -and $r.harvest_evidence.cpu_tail_hit_observed) 'native IRQ refusal independent CPU'
ResetHarvest
$script:dropG2=$true
$r=RunHarvest 'g2-inactive'
Assert ($r.cleanup -eq 'verified' -and @($r.events|Where-Object step -eq 'harvest_g2_inactive').Count -eq 1 -and @($script:writes|Where-Object {$_ -eq 'p1277_g2=1'}).Count -eq 1) 'G2 retire no rearm'
ResetHarvest
$script:noWake=$true
$r=RunHarvest 'no-wake'
Assert ($r.result -eq 'harvest_partial_no_wake' -and $r.cleanup -eq 'verified' -and $script:writes -notcontains 'p1277_g2=1' -and $script:controls.Values -notcontains '1') 'wake timeout restores'
ResetHarvest
$script:offPilot=$true
$r=RunHarvest 'normal-off'
Assert ($r.result -eq 'harvest_partial_screen_off' -and $r.cleanup -eq 'verified' -and $script:wakes -eq 1) 'normal OFF no repeat'
ResetHarvest
$script:abortPilot=$true
$r=RunHarvest 'abort'
Assert ($r.error -match 'operator abort' -and $r.cleanup -eq 'verified') 'N restore'
ResetHarvest
$script:irqFallback=$true
$r=RunHarvest 'irq-fallback'
Assert ($r.error -match 'fallback' -and $r.harvest_evidence.irq_fault_or_fallback_observed -and $r.cleanup -eq 'verified') 'fault stop'
ResetHarvest
$script:lostEnable=$true
Refuse {RunHarvest 'lost-enable'} 'Missing echo'
$r=Get-Content -Raw (Join-Path $root 'lost-enable.rev8-suite.json')|ConvertFrom-Json
Assert ($r.cleanup -eq 'verified' -and ($script:writes -join ',') -eq 'p1277_active=1,p1277_active=0') 'uncertain enable restore then stop'
ResetHarvest
$script:heatPilot=$true;$script:failRestore=$true
Refuse {RunHarvest 'lost-restore'} 'cleanup uncertain'
$r=Get-Content -Raw (Join-Path $root 'lost-restore.rev8-suite.json')|ConvertFrom-Json
Assert ($r.cleanup -eq 'unconfirmed' -and $r.error -match 'thermal stop') 'uncertain restore retains original fault'
ResetHarvest
$script:bootChanged=$true
Refuse {RunHarvest 'wrong-boot'} 'cleanup uncertain'
Assert (@($script:writes|Where-Object {$_ -like '*=0'}).Count -eq 0) 'do not write to changed boot'
ResetHarvest
$script:uncertain=$true
Refuse {RunHarvest 'uncertain-panel'} 'clean baseline'
Assert ($script:writes.Count -eq 0) 'uncertain panel blocks'
ResetHarvest
$script:controls.p1277_auto_idle='1'
Refuse {RunHarvest 'foreign-owner'} 'clean baseline'
Assert ($script:writes.Count -eq 0) 'foreign owner no takeover'
ResetHarvest
$script:HarvestPassive=$true;$script:controls.p1277_auto_idle='1';$script:passiveWake=$true
$r=RunHarvest 'passive'
Assert ($r.result -eq 'passive_capture_finished' -and $script:writes.Count -eq 0 -and $script:wakes -eq 1 -and $script:controls.p1277_auto_idle -eq '1') 'passive read-only natural transitions'
Write-Host 'P12781 Harvest mock PASS: 19 cases, no serial I/O'
