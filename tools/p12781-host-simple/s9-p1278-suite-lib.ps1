# Rev8 connected, opt-in pilot; no voltage writes, no offline energy claims.
function P78-CheckRevision {
    if(-not $P12754 -or (P12-Query 'p1278_revision') -ne '81' -or (P12-Query 'p1277_revision') -ne '7' -or (P12-Query 'p12754_revision') -ne '6'){throw 'Rev8/Rev7/ABI6 mismatch'}
}
function P1278-Status([string]$Stem){
    P78-CheckRevision
    $boot=P12-Query 'p1273_boot_identity'
    $values=[ordered]@{}
    foreach($n in @('p1277_auto_stats','p1277_panel_stats','p1278_panel_stats','p1278_irq_stats','p1278_active_stats','p1277_gpu_dvs_stats','p12753_guard','p127_status')){
        $values[$n]=P125-Fields (P12-Query $n)
    }
    if((P12-Query 'p1273_boot_identity') -cne $boot){throw 'Rev8Status boot changed'}
    $r=[ordered]@{version=1;revision=81;boot=$boot;power_qualified=$false;values=$values}
    $r|ConvertTo-Json -Depth 10|Set-Content -Encoding UTF8 -LiteralPath "$Stem.rev8-status.json"
    Write-Host "Rev8 read-only status: $Stem.rev8-status.json"
}
function P78-Save([string]$Module){
    P77-Identity
    if($Module -notin $script:P78Done){$script:P78Done+=@($Module)}
    $script:P77Report.completed=@($script:P78Done)
    P77-Record 'checkpoint' @{module=$Module;completed=@($script:P78Done);boot=$script:P77Boot}
    $r=[ordered]@{version=1;revision=81;boot=$script:P77Boot;completed=@($script:P78Done);power_qualified=$false}
    $tmp="$script:P78Checkpoint.tmp"
    $r|ConvertTo-Json -Depth 5|Set-Content -Encoding UTF8 -LiteralPath $tmp
    Move-Item -LiteralPath $tmp -Destination $script:P78Checkpoint -Force
}
function P78-StockWake {
    P77-Display 'ON'
    $until=(Life-Now).AddSeconds(20)
    do{
        $a=P77-Read 'p1277_auto_stats'
        if($a.fault -ne '0'){throw 'Auto Idle restore fault'}
        if($a.own_lease -eq '0' -and $a.live_mode -eq '0'){
            $s=P77-Read 'p127_status'
            if($s.mode -eq '0' -and $s.ufs_safe -eq '1' -and [int]$s.little_cur -ge 1053000){return}
        }
        P77-Wait 1 'ON'
    }while((Life-Now) -lt $until)
    throw 'Auto Idle wake restore not proven'
}
function P78-CoolOff {
    P77-Display 'OFF'
    $until=(Life-Now).AddSeconds(90)
    do{
        $g=P77-Guard
        if([int]$g.big -le 60000 -and [int]$g.lit -le 59000 -and [int]$g.gpu -le 60000){return}
        Life-Say 'REV8 cooling OFF; Auto Idle stays enabled if owned.'
        P77-Wait 5 'OFF'
    }while((Life-Now) -lt $until)
    throw 'Rev8 cooldown timeout; do not raise thermal limits'
}
function P78-Enable([string]$Name){
    P77-Identity;[void](P77-Guard)
    if($Name -in $script:P78Owned){throw 'Duplicate Rev8 owner'}
    $script:P78Owned+=@($Name);P77-Record 'enable_pending' $Name
    [void](P12-Query $Name '1')
}
# Kernel-retired policy is not a sleeping panel. Never issue an OFF-state
# write merely to clear host bookkeeping. Require explicit zero readback.
function P78-PanelClean($p,$d){
    return $p.request -eq '0' -and $p.persistent -eq '0' -and $p.asleep -eq '0' -and
        $p.pending -eq '0' -and $p.wake_uncertain -eq '0' -and $p.sleep_verified -eq '0' -and
        $d.pending -eq '0' -and $d.off_verified -eq '0' -and (([uint32]$d.refusal -band 32) -eq 0)
}
function P78-PanelSafeRefusal($p,$d){
    return (P78-PanelClean $p $d) -and $p.failed -eq '1' -and $d.failed -eq '1' -and
        $p.fault -eq '0' -and $d.reason -in @('1','2') -and [uint32]$d.refusal -ne 0 -and
        (([uint32]$d.refusal -band (32+512)) -eq 0)
}
function P78-Disable([string]$Name){
    if($Name -notin $script:P78Owned){return}
    P77-Identity -Cleanup
    if($Name -eq 'p1277_panel'){
        $p=P77-Read 'p1277_panel_stats' -Cleanup
        $d=P77-Read 'p1278_panel_stats' -Cleanup
        if(P78-PanelClean $p $d){
            $script:P78Owned=@($script:P78Owned|Where-Object {$_ -ne $Name})
            P77-Record 'already_retired' @{name=$Name;panel=$p;witness=$d}
            return
        }
        if($script:LifeState -ne 'ON' -or $p.asleep -ne '0' -or $p.pending -ne '0' -or $p.wake_uncertain -ne '0' -or (([uint32]$d.refusal -band 32) -ne 0)){throw 'Panel asleep or uncertain; do not force disarm'}
    }
    if($Name -eq 'p1277_auto_idle'){
        $script:P77Dirty=$Name
        P77-Disable
    }else{
        [void](P12-Query $Name '0' -Cleanup)
        switch($Name){
            'p1277_panel' {
                $p=P77-Read 'p1277_panel_stats' -Cleanup
                $d=P77-Read 'p1278_panel_stats' -Cleanup
                if(-not (P78-PanelClean $p $d)){throw 'Panel disarm not verified'}
            }
            'p1277_g2' {if((P77-Read 'p1278_active_stats' -Cleanup).g2_request -ne '0'){throw 'G2 restore unconfirmed'}}
            'p1277_active' {if((P77-Read 'p1278_active_stats' -Cleanup).active -ne '0'){throw 'CPU restore unconfirmed'}}
            'mali_irq' {if((P77-Read 'p1278_irq_stats' -Cleanup).enabled -ne '0'){throw 'IRQ restore unconfirmed'}}
            default {throw 'Unexpected Rev8 owner'}
        }
    }
    $script:P78Owned=@($script:P78Owned|Where-Object {$_ -ne $Name})
    P77-Record 'restore_verified' $Name
}
function P78-Panel([int]$Mode,[string]$Module){
    P78-CoolOff;P78-StockWake
    $before=P77-Read 'p1278_panel_stats'
    if($before.permission -ne '1' -or $before.failed -ne '0' -or ($Mode -eq 2 -and (([int]$before.reviewed -band 1) -eq 0))){throw 'Panel pilot is not eligible'}
    P77-Identity
    [void](P12-Query 'p1278_panel_mode' ([string]$Mode))
    P78-Enable 'p1277_panel'
    P77-Display 'OFF';P77-Wait 15 'OFF'
    $p=P77-Read 'p1277_panel_stats';$d=P77-Read 'p1278_panel_stats'
    P77-Record 'panel_off' @{mode=$Mode;panel=$p;witness=$d}
    if($p.asleep -ne '1' -or $d.off_verified -ne '1' -or [int]$d.off_mode -ne $Mode -or [uint64]$d.off_count -le [uint64]$before.off_count -or $d.failed -ne '0' -or ($Mode -eq 2 -and $p.sleep_verified -ne '1') -or ($Mode -eq 1 -and $p.sleep_verified -ne '0')){
        if((P78-PanelSafeRefusal $p $d) -and [uint64]$d.off_count -eq [uint64]$before.off_count -and
           $d.replays -eq $before.replays -and $d.clean -eq $before.clean){
            P78-Disable 'p1277_panel'
            $script:P78PanelRefused=$true
            $script:P77Report.panel_refusal=@{mode=$Mode;reason=$d.reason;mask=$d.refusal;panel=$p;witness=$d}
            P77-Record 'panel_preoff_refused' $script:P77Report.panel_refusal
            return
        }
        throw 'Panel OFF witness failed'
    }
    P78-CoolOff;P78-StockWake
    $until=(Life-Now).AddSeconds(8)
    do{
        $d=P77-Read 'p1278_panel_stats'
        if($d.failed -ne '0' -or $d.reason -ne '0'){throw 'Rev8 wake failed or fallback; no next cycle'}
        if($d.pending -eq '0' -and [uint64]$d.clean -gt [uint64]$before.clean){break}
        P77-Wait 1 'ON'
    }while((Life-Now) -lt $until)
    $p=P77-Read 'p1277_panel_stats';P77-Record 'panel_wake' @{mode=$Mode;panel=$p;witness=$d}
    if($p.asleep -ne '0' -or $p.wake_uncertain -ne '0' -or $p.pending -ne '0' -or $d.pending -ne '0' -or [uint64]$d.clean -le [uint64]$before.clean -or $d.first -eq $d.done -or $d.drain -ne '3' -or $d.refusal -ne '0' -or ($Mode -eq 2 -and [uint64]$d.replays -le [uint64]$before.replays)){throw 'Fresh transfer or decoder recovery not proven'}
    try{P77-Review 'No gray flash and no fixed black region? Check one gentle swipe. Y only if fully normal.' 15}
    catch{
        # Retire only, never force disarm an asleep/uncertain panel.
        P77-Identity
        [void](P12-Query 'p1278_panel_review' '2')
        P77-Record 'panel_visual_rejected' @{mode=$Mode}
        throw
    }
    P77-Identity;[void](P12-Query 'p1278_panel_review' '1')
    $d=P77-Read 'p1278_panel_stats'
    if(([int]$d.reviewed -band (1 -shl ($Mode-1))) -eq 0){throw 'Panel review not latched'}
    P78-Disable 'p1277_panel';P78-Save $Module
}
function P78-ActiveWindow([string]$Label,[bool]$IRQ,[bool]$G2,[bool]$CPU){
    P78-CoolOff;P78-StockWake;[void](P77-Guard -Cold:($IRQ -or $G2))
    $before=P77-Read 'p1278_irq_stats'
    $cpuBefore=P77-Read 'p1278_active_stats'
    if($script:P78PanelRefused -and -not $script:P78NormalAfterRefusal){
        P77-Review 'Panel pilot refused before DCS. Confirm ordinary wake and UI are normal before independent Active tests.' 15
        $script:P78NormalAfterRefusal=$true
    }
    $rootError=''
    try{
        if($IRQ){P78-Enable 'mali_irq'}
        if($G2){P78-Enable 'p1277_g2'}
        if($CPU){P78-Enable 'p1277_active'}
        Life-Say "REV8 ${Label}: same gentle UI motion for 5s; N abort."
        P77-Wait 5 'ON'
        $after=P77-Read 'p1278_irq_stats';$active=P77-Read 'p1278_active_stats'
        P77-Record 'foreground_window' @{label=$Label;before=$before;after=$after;active_before=$cpuBefore;active=$active;tail_observed=([uint64]$active.tail_hits -gt [uint64]$cpuBefore.tail_hits);guard=(P77-Guard)}
        if($after.fault -ne '0' -or [uint64]$after.fallback -gt [uint64]$before.fallback -or [uint64]$after.arm_fail -gt [uint64]$before.arm_fail){throw 'GPU IRQ or hardware fault'}
        if($IRQ -and ($after.enabled -ne '1' -or $after.attached -ne '1' -or [uint64]$after.waits -le [uint64]$before.waits)){throw 'IRQ delivery not witnessed'}
        if($G2 -and ($active.g2_request -ne '1' -or $active.g2_effective -ne '1')){throw 'G2 effective request not verified'}
        if($CPU -and ($active.active -ne '1' -or [int]$active.boost_ms -gt 150 -or [int]$active.burst_ms -gt 60 -or [int]$active.lit_touch -gt 1456000 -or $active.policy -ne '2' -or $active.tail -ne '1' -or [int]$active.lit_tail -gt 1053000 -or [int]$active.big_tail -gt 1261000)){throw 'Active CPU policy not verified'}
        P77-Review 'UI normal, no gray or black region, no stall?' 10
    }catch{
        $rootError=$_.Exception.Message;throw
    }finally{
        $errs=@()
        foreach($n in @('p1277_active','p1277_g2','mali_irq')){try{P78-Disable $n}catch{$errs+=@($_.Exception.Message)}}
        if($errs.Count){throw ("$rootError; foreground cleanup uncertain: "+($errs -join '; '))}
    }
    P78-Save $Label
}
# Simple host-only foreground pilot. No Auto Idle, panel, voltage or
# forced display writes. One ON session and one independently selected pilot.
function P81-Guard([switch]$Admission){
    $g=P77-Guard
    if($script:LifeState -eq 'ON' -and (
        [int]$g.big -ge 64000 -or [int]$g.lit -ge 63000 -or [int]$g.gpu -ge 65000)){
        P77-Record 'foreground_headroom_stop' $g
        throw 'Simple foreground headroom exhausted (64/63/65 C); no more testing'
    }
    if($Admission -and ([int]$g.big -gt 60000 -or [int]$g.lit -gt 59000 -or [int]$g.gpu -gt 60000)){
        P77-Record 'foreground_admission_refused' $g
        throw 'Simple insufficient headroom for pilot (requires <=60/59/60 C)'
    }
    return $g
}
function P81-Window([int]$Seconds,[string]$State){
    $until=(Life-Now).AddSeconds($Seconds);$next=Life-Now
    while((Life-Now) -lt $until){
        P77-Pump
        if($script:LifeState -ne $State){throw 'Simple unexpected screen change; no re-wake'}
        if((Life-Now) -ge $next){[void](P81-Guard);$next=(Life-Now).AddSeconds(1)}
    }
    [void](P81-Guard)
}
function P81-CoolAdmission {
    if($script:LifeState -eq 'ON'){
        $g=P81-Guard
        if([int]$g.big -gt 58000 -or [int]$g.lit -gt 57000 -or [int]$g.gpu -gt 58000){
            P77-Record 'warm_on_refused' $g
            throw 'Simple insufficient headroom at start; lock screen and let device cool'
        }
        return
    }
    if($script:LifeState -ne 'OFF'){throw 'Simple display state unknown; no writes'}
    Life-Say 'STEP 1/3 - COOLING. Keep screen OFF, USB connected. Do not touch until READY.'
    $until=(Life-Now).AddSeconds(120);$next=Life-Now;$stable=0;$last=$null
    while((Life-Now) -lt $until){
        P77-Pump
        if($script:LifeState -ne 'OFF'){throw 'Simple unexpected screen change during cooling; no re-wake'}
        if((Life-Now) -lt $next){continue}
        $g=P81-Guard
        # Require distinct fresh readbacks, spaced apart, with no rising trend.
        $ok=[int]$g.big -le 54000 -and [int]$g.lit -le 53000 -and [int]$g.gpu -le 54000 -and [int]$g.slope -le 0
        if($ok -and ($null -eq $last -or $last.at -ne $g.at)){
            if($null -ne $last -and ([int]$g.big -gt [int]$last.big -or [int]$g.lit -gt [int]$last.lit -or [int]$g.gpu -gt [int]$last.gpu)){$stable=0}
            $stable++
        }else{$stable=0}
        $last=$g;P77-Record 'cool_sample' @{stable=$stable;guard=$g}
        if($stable -ge 3){return}
        $next=(Life-Now).AddSeconds(2)
    }
    throw 'Simple cooldown plateau/timeout; no wake and no policy writes'
}
function P81-Ready {
    Life-Say 'STEP 2/3 - READY. If OFF, press power ONCE. Unlock to Home. When normal, press Y on PC. If abnormal press N. Keep screen ON.'
    $until=(Life-Now).AddSeconds(15);$next=Life-Now;$seenOn=$script:LifeState -eq 'ON'
    while((Life-Now) -lt $until){
        P77-Pump -IgnoreKeys
        if($script:LifeState -eq 'ON'){$seenOn=$true}
        elseif($seenOn){throw 'Simple unexpected screen change; no re-wake'}
        if((Life-Now) -ge $next){[void](P81-Guard);$next=(Life-Now).AddSeconds(1)}
        $k=P127542-ReadKey
        if($k -eq [ConsoleKey]::N){throw 'Simple operator rejected READY'}
        if($k -eq [ConsoleKey]::Y -and $script:LifeState -eq 'ON'){
            [void](P81-Guard -Admission)
            P77-Record 'ready' @{display='ON';visual='operator_confirmed_normal_home';panel_prior_refusal=$script:P78PanelRefused}
            return
        }
    }
    throw 'Simple READY timeout; no re-wake'
}
function P81-Snapshot {
    $i=P77-Read 'p1278_irq_stats'
    $u=P77-Read 'p1278_active_stats'
    $g=P81-Guard
    if($script:LifeState -ne 'ON'){throw 'Simple unexpected screen change; no re-wake'}
    return @{irq=$i;active=$u;guard=$g;at=(Life-Now).ToString('o')}
}
function P81-FinalReview {
    Life-Say 'STEP 3/3 - FINISH. Controls restored. UI normal throughout? Y=yes, N=no. Then lock screen.'
    $until=(Life-Now).AddSeconds(5);$next=Life-Now
    while((Life-Now) -lt $until){
        P77-Pump -IgnoreKeys
        if($script:LifeState -ne 'ON'){throw 'Simple unexpected screen change before review; no re-wake'}
        if((Life-Now) -ge $next){[void](P81-Guard);$next=(Life-Now).AddSeconds(1)}
        $k=P127542-ReadKey
        if($k -eq [ConsoleKey]::N){throw 'Simple operator rejected pilot'}
        if($k -eq [ConsoleKey]::Y){return}
    }
    throw 'Simple visual review timeout; results retained without visual PASS'
}
function P81-RunActive($a){
    $label="Simple$ActivePilot"
    if($label -in $script:P78Done){
        $script:P77Report.result='checkpoint_already_completed'
        Life-Say "SIMPLE: $label already completed in this boot checkpoint. No wake or policy writes."
        return
    }
    P77-Record 'auto_qualification' @{stage=$a.stage;abox=$a.abox_driver_ok;already_qualified=($a.stage -eq '5' -and $a.abox_driver_ok -eq '1');action='read_only_no_requalification'}
    P81-CoolAdmission
    P81-Ready
    $before=P81-Snapshot
    Life-Say 'BASELINE - one gentle swipe now, release. 3 seconds. No key needed.'
    $script:P12Phase='SIMPLE-BASELINE'
    P81-Window 3 'ON'
    $base=P81-Snapshot
    P77-Record 'simple_baseline' @{before=$before;after=$base;window_s=3}
    # Do not wake again or override temperature if the baseline spent the headroom.
    [void](P81-Guard -Admission)
    $name=switch($ActivePilot){'IRQ'{'mali_irq'};'CPU'{'p1277_active'};'G2'{'p1277_g2'}}
    P77-Identity
    [void](P81-Guard -Admission)
    if($script:LifeState -ne 'ON'){throw 'Simple unexpected screen change before pilot'}
    $script:P78Owned+=@($name);P77-Record 'enable_pending' $name
    $script:P12Phase="SIMPLE-$ActivePilot"
    [void](P12-Query $name '1')
    $start=P81-Snapshot
    Life-Say "PILOT $ActivePilot - one gentle swipe now, release. 5 seconds. N abort."
    P81-Window 5 'ON'
    $end=P81-Snapshot
    $i=$end.irq;$u=$end.active
    P77-Record 'simple_pilot' @{pilot=$ActivePilot;before=$base;start=$start;after=$end;window_s=5;tail_observed=([uint64]$u.tail_hits -gt [uint64]$base.active.tail_hits)}
    if($i.fault -ne '0' -or [uint64]$i.fallback -gt [uint64]$base.irq.fallback -or [uint64]$i.arm_fail -gt [uint64]$base.irq.arm_fail){throw 'Simple GPU IRQ/hardware fault'}
    $witness=$false
    switch($ActivePilot){
        'IRQ' {$witness=$i.enabled -eq '1' -and $i.attached -eq '1' -and [uint64]$i.waits -gt [uint64]$base.irq.waits}
        'CPU' {$witness=$u.active -eq '1' -and $u.policy -eq '2' -and $u.tail -eq '1' -and [int]$u.boost_ms -le 150 -and [int]$u.burst_ms -le 60 -and [int]$u.lit_tail -le 1053000 -and [int]$u.big_tail -le 1261000 -and [uint64]$u.tail_hits -gt [uint64]$base.active.tail_hits}
        'G2' {$witness=$u.g2_request -eq '1' -and $u.g2_effective -eq '1'}
    }
    P77-Record 'simple_witness' @{pilot=$ActivePilot;observed=$witness;scope=$(if($ActivePilot -eq 'G2'){'effective_request_only_not_skipped_binds'}else{'driver_counter_not_power_or_fps'})}
    P78-Disable $name
    if(-not $witness){throw 'Simple pilot witness incomplete; no additional run'}
    P81-FinalReview
    P78-Save $label
    $script:P77Report.result='completed_simple_driver_pilot'
}

function P1278-RunSuite([string]$Stem){
    if(-not $Execute -or -not $P12754){throw 'Rev8Suite requires -P12754 -Execute'}
    if(@($Rev8Modules|Select-Object -Unique).Count -ne $Rev8Modules.Count){throw 'Duplicate Rev8 module'}
    $script:P77Dirty='';$script:P78Owned=@();$script:P78Done=@();$script:P78PanelRefused=$false;$script:P78NormalAfterRefusal=$false
    $rootError=''
    $script:P77Boot=P12-Query 'p1273_boot_identity'
    $script:P77ReportPath="$Stem.rev8-suite.json"
    $script:P78Checkpoint="$Stem.rev8-checkpoint.json"
    $script:P77Report=[ordered]@{version=1;host_revision='rev81-simple1';boot=$script:P77Boot;modules=$Rev8Modules;completed=@();result='incomplete';cleanup='not_needed';error='';panel_refusal=$null;power_verified=$false;events=[Collections.Generic.List[object]]::new()}
    $script:P127542GpuAllowed=$true
    try{
        if($script:P81Simple){Life-Say "SIMPLE: $ActivePilot only. No panel, no Auto Idle qualification, no repeated wake. Keep USB connected."}
        P78-CheckRevision;P12754-Require
        if($Rev8Checkpoint){
            $c=Get-Content -Raw -LiteralPath $Rev8Checkpoint|ConvertFrom-Json
            if($c.version -ne 1 -or $c.revision -ne 81 -or $c.boot -cne $script:P77Boot){throw 'Checkpoint belongs to a different boot/revision'}
            $script:P78Done=@($c.completed|Where-Object {$_ -in @('AutoIdle','PanelShallow','PanelDeep','Baseline','IRQ','G2','CPU','Combined','SimpleIRQ','SimpleCPU','SimpleG2')})
            $script:P77Report.completed=@($script:P78Done)
        }
        $a=P77-Read 'p1277_auto_stats';$p=P77-Read 'p1277_panel_stats';$v=P77-Read 'p1278_panel_stats'
        $i=P77-Read 'p1278_irq_stats';$u=P77-Read 'p1278_active_stats';$d=P77-Read 'p1277_gpu_dvs_stats';$l=P77-Read 'p1277_layer2_stats';$b=P77-Read 'p1277_burst_stats'
        P77-Record 'baseline' @{auto=$a;panel=$p;v8=$v;irq=$i;active=$u;dvs=$d;guard=(P77-Guard)}
        if($a.permission -ne '1' -or $a.enabled -ne '0' -or $a.own_lease -ne '0' -or $a.fault -ne '0' -or $a.ufs_safe -ne '1' -or $p.request -ne '0' -or $p.persistent -ne '0' -or $p.asleep -ne '0' -or $p.pending -ne '0' -or $p.wake_uncertain -ne '0' -or $i.enabled -ne '0' -or $u.active -ne '0' -or $u.g2_request -ne '0' -or $d.active -ne '0' -or $d.failed -ne '0' -or $l.state -ne '0' -or $l.request -ne '0' -or $l.restored -ne '1' -or $b.request -ne '0' -or $b.trace_state -notin @('0','4')){throw 'Rev8 requires clean baseline; no takeover of existing owners'}
        if(-not (P78-PanelClean $p $v)){throw 'Rev8 requires clean panel baseline'}
        if($p.failed -ne '0' -or $v.failed -ne '0'){
            if(-not (P78-PanelSafeRefusal $p $v)){throw 'Panel fault is not a safe pre-DCS refusal'}
            $script:P78PanelRefused=$true
            $script:P77Report.panel_refusal=@{mode=$v.mode;reason=$v.reason;mask=$v.refusal;panel=$p;witness=$v}
            P77-Record 'panel_prior_refusal' $script:P77Report.panel_refusal
        }
        if((P77-Read 'p127_status').mode -ne '0' -or (P77-Read 'p126_status').mode -ne '0' -or (P1273-GateStatus).phase -ne '0' -or (P77-Read 'p12753_status').state -notin @('0','3') -or (P12-Query 'p127542_g2') -ne '0'){throw 'Another experiment is active'}
        if($script:P81Simple){
            if($KeepAutoIdle){throw 'Simple Active does not acquire Auto Idle'}
            if($i.fault -ne '0' -or $d.fault -ne '0' -or $p.fault -ne '0'){throw 'Simple hardware fault in baseline'}
            P81-RunActive $a
            return
        }
        if('AutoIdle' -in $Rev8Modules -or 'Panel' -in $Rev8Modules -or 'Active' -in $Rev8Modules){
            if($a.stage -ne '5'){
                P78-CoolOff;P78-StockWake;P77-Review 'Touch once, confirm normal baseline UI.' 20
            }
            P77-Display 'OFF';P78-Enable 'p1277_auto_idle';P77-AutoWait 120
            P78-Save 'AutoIdle'
        }
        if('Panel' -in $Rev8Modules){
            # On resume, a saved PASS alone is insufficient: require kernel review bits.
            if(-not $script:P78PanelRefused -and ('PanelShallow' -notin $script:P78Done -or (([int]$v.reviewed -band 1) -eq 0))){P78-Panel 1 'PanelShallow'}
            if(-not $script:P78PanelRefused -and ('PanelDeep' -notin $script:P78Done -or (([int]$v.reviewed -band 2) -eq 0))){P78-Panel 2 'PanelDeep'}
        }
        if('Active' -in $Rev8Modules){
            foreach($w in @(@{n='Baseline';i=$false;g=$false;c=$false},@{n='IRQ';i=$true;g=$false;c=$false},@{n='G2';i=$false;g=$true;c=$false},@{n='CPU';i=$false;g=$false;c=$true},@{n='Combined';i=$true;g=$true;c=$true})){
                if($w.n -notin $script:P78Done){P78-ActiveWindow $w.n $w.i $w.g $w.c}
            }
        }
        P77-Display 'OFF'
        if($script:P78PanelRefused -and 'Panel' -in $Rev8Modules){
            $script:P77Report.result='partial_panel_refused'
            throw 'Panel refused safely before DCS; independent requested Active results retained'
        }
        $script:P77Report.result='completed_driver_and_visual_pilots'
        if($KeepAutoIdle -and 'p1277_auto_idle' -in $script:P78Owned){
            P77-AutoWait 30
            $script:P78Owned=@($script:P78Owned|Where-Object {$_ -ne 'p1277_auto_idle'})
            P77-Record 'auto_idle_retained' 'Explicit -KeepAutoIdle, same-boot qualification verified'
        }
    }catch{
        $rootError=$_.Exception.Message;$script:P77Report.error=$rootError
        P77-Record 'stop' $rootError
        if($script:P81Simple -and $rootError -match '(thermal stop|invalid/hot thermal|headroom|cooldown plateau|operator abort|operator rejected|unexpected screen change|READY timeout|visual review timeout|pilot witness incomplete)'){
            $script:P77Report.result='stopped_incomplete'
            Life-Say "SIMPLE STOP: $rootError"
        }else{throw}
    }finally{
        $errors=@()
        foreach($n in @('p1277_active','p1277_g2','mali_irq','p1277_panel','p1277_auto_idle')){
            try{P78-Disable $n}catch{$errors+=@($_.Exception.Message)}
        }
        $script:P77Report.cleanup=if($errors.Count){'unconfirmed'}else{'verified'}
        P77-Record 'cleanup' @{errors=$errors;remaining=$script:P78Owned}
        $script:P127542GpuAllowed=$false
        if($errors.Count){throw ("$rootError; Rev8 cleanup uncertain: "+($errors -join '; '))}
        if($script:P81Simple){Life-Say "SIMPLE RESULT: $($script:P77Report.result); cleanup=verified. Test ended. Leave screen OFF. Send raw log and .rev8-suite.json."}
    }
}
