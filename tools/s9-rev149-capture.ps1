#requires -Version 5.1
# Rev14.9 serial harness: qualified profiles, low-disturbance OFF, generation checks.
[CmdletBinding()]
param(
    [ValidatePattern('^COM[0-9]+$')][string]$Port,
    [ValidateRange(0,64)][int]$ShortCycles=1,
    [ValidateRange(0,64)][int]$LongCycles=1,
    [ValidateRange(90,120)][int]$PowerSeconds=110,
    [string]$Profiles='Baseline',
    [switch]$UsbMeter,
    [switch]$SampleDuringOff,
    [ValidateRange(0,8)][int]$WarmupAuto=0,
    [string]$OutDir=(Join-Path $PWD ('rev149-'+(Get-Date -Format yyyyMMdd-HHmmss)))
)
$ErrorActionPreference='Stop'
$script:ReadKeys=@('p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_mode','p127147_stats','p127147_board_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats','p127148_revision','p127148_panel_stats','p127148_auto_stats','p127148_fvp_plan','p127148_pd_stats','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices','p127545_cmu','p127545_int_bounds','p127545_ect_mif','p127545_ect_int','p127143_bus_plan','p127148_wifi_pm','p127148_wifi_backoff','p127148_touch_sense','p127148_abox_clocks','p127148_gov_window','p9_touch_off_ms','p127149_revision','p127149_present_wait','p127149_present_stats','p127149_retry','p127149_idle_stats','p127149_bus_plan','p127149_transport_stats','p127149_wifi_stats','p127149_poll_stats','p127149_owner_names','p127142_burst','p12712_idle_stats','p12710_auto_stats','p12713_ufs_stats')
function Assert-Value($Actual,$Expected,[string]$Label){
    if([string]$Actual -cne [string]$Expected){throw "$Label expected $Expected, got $Actual"}
}
function Parse-Fields([string]$Value){
    $h=@{}
    foreach($m in [regex]::Matches($Value,'(?:^|\s)([a-zA-Z0-9_]+)=([^\s]+)')){
        $k=$m.Groups[1].Value
        if($h.ContainsKey($k)){throw "duplicate field $k"}
        $h[$k]=$m.Groups[2].Value
    }
    return $h
}
function Assert-Fields($Map,$Expected,[string]$Label){
    foreach($k in $Expected.Keys){
        if(!$Map.ContainsKey($k)){throw "$Label missing $k"}
        Assert-Value $Map[$k] $Expected[$k] "$Label.$k"
    }
}
function Get-FieldNumber($Map,[string]$Key){
    if(!$Map.ContainsKey($Key) -or $Map[$Key] -notmatch '^\d+$'){throw "Missing numeric field $Key"}
    return [uint64]$Map[$Key]
}
function Get-Reply([string]$Buffer,[string]$Name,[string]$WriteValue=''){
    $prefix='usb:[ \t]+(?:sysctl[ \t]+)?kern\.hakios\.'+[regex]::Escape($Name)
    if($WriteValue -ne ''){
        $m=[regex]::Match($Buffer,$prefix+'\s*=\s*'+[regex]::Escape($WriteValue)+'\s*:\s*([^\r\n]+)[\r\n]')
        if($m.Success){
            $v=$m.Groups[1].Value.Trim()
            if($v -ceq 'set (0)'){return @{Kind='ack';Value=$v}}
            return @{Kind='error';Value=$v}
        }
    }else{
        $m=[regex]::Match($Buffer,$prefix+'\s*=\s*([^\r\n]+)[\r\n]')
        if($m.Success){return @{Kind='read';Value=$m.Groups[1].Value.Trim()}}
    }
    $m=[regex]::Match($Buffer,$prefix+':\s*([^\r\n]+)[\r\n]')
    if($m.Success){return @{Kind='error';Value=$m.Groups[1].Value.Trim()}}
    return $null
}
function Test-WriteAllowed([string]$Name,[int]$Value){
    return (($Name -eq 'p127147_mode' -and $Value -eq 2) -or
        ($Name -in @('p127148_rearm','p127148_auto') -and $Value -eq 1) -or
        ($Name -in @('p127148_wifi_backoff','p127148_touch_sense','p127148_abox_clocks','p127148_gov_window','p127149_present_wait','p127149_retry') -and $Value -in @(0,1)) -or
        ($Name -eq 'p127148_wifi_pm' -and $Value -in @(1,2)) -or
        ($Name -eq 'p9_touch_off_ms' -and $Value -in @(0,32)) -or
        ($Name -in @('p127147_board_probe','p127147_scanout_probe','p1271467_arm') -and $Value -eq 1) -or
        ($Name -eq 'p1278_panel_review' -and $Value -in @(1,2)))
}
function Test-ThermalStop([string]$Text){
    return $Text -match 'p12714-thermal: critical stop reason=[1-9][0-9]*\b|p127141-thermal:[^\r\n]*\bstop=1\b|(?i)\bpanic\('
}
function Read-Chunk {
    if(!$script:sp -or !$script:sp.IsOpen){throw 'SERIAL_DISCONNECTED: port closed'}
    try{$t=$script:sp.ReadExisting()}catch{throw "SERIAL_DISCONNECTED: $($_.Exception.Message)"}
    if($t.Length){
        $script:log.Write($t)
        $script:tail+=$t
        if(Test-ThermalStop $script:tail){$script:stopSeen=$true}
        # Preserve phase markers independently of rolling serial tail.
        if($script:monitor){
            $offPattern='p127147-off: selector='+$script:selector+' guard='+$script:guard+' at=\d+ frame=\d+'
            $wakePattern='p127147-wake: selector='+$script:selector+' guard='+$script:guard+' off_ms=\d+ at=\d+'
            if($script:tail -match $offPattern){$script:offSeen=$true}
            if($script:tail -match $wakePattern){$script:wakeSeen=$true}
        }
        if($script:tail.Length -gt 32768){$script:tail=$script:tail.Substring($script:tail.Length-16384)}
    }
    return $t
}
function Assert-Thermal {
    if($script:stopSeen){throw 'THERMAL_STOP/PANIC: stop trial; do not repeat; retain logs and recover safely'}
}
function Note([string]$Message){
    $line='['+(Get-Date -Format HH:mm:ss)+'] '+$Message
    Write-Host $line
    if($script:events){$script:events.WriteLine($line)}
}
function Read-Field([string]$Name,[int]$Attempts=3,[int]$TimeoutMs=2000){
    if($Name -notin $script:ReadKeys){throw "read not allowed: $Name"}
    for($i=0;$i -lt $Attempts;$i++){
        [void](Read-Chunk);Assert-Thermal
        $script:sp.Write("sysctl kern.hakios.$Name"+[char]10)
        $buf='';$clock=[Diagnostics.Stopwatch]::StartNew()
        do{
            $buf+=Read-Chunk;Assert-Thermal
            $r=Get-Reply $buf $Name
            if($r){
                if($r.Kind -eq 'read'){return $r.Value}
                if($r.Value -notmatch '\(16\)$'){throw "$Name refused: $($r.Value)"}
                break
            }
            if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
            Start-Sleep -Milliseconds 30
        }while($clock.ElapsedMilliseconds -lt $TimeoutMs)
    }
    throw "$Name unavailable: read timeout/EBUSY"
}
function Set-Once([string]$Name,[int]$Value,[int]$TimeoutMs=3000){
    if(!(Test-WriteAllowed $Name $Value)){throw "write not allowed: $Name=$Value"}
    [void](Read-Chunk);Assert-Thermal
    Note "SET $Name=$Value (one attempt)"
    $script:sp.Write("sysctl kern.hakios.$Name=$Value"+[char]10)
    $buf='';$clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        $buf+=Read-Chunk;Assert-Thermal
        $r=Get-Reply $buf $Name ([string]$Value)
        if($r){
            if($r.Kind -eq 'ack'){Note "ACK $Name=$Value";return}
            throw "$Name refused: $($r.Value)"
        }
        if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
        Start-Sleep -Milliseconds 30
    }while($clock.ElapsedMilliseconds -lt $TimeoutMs)
    throw "UNCERTAIN $Name=${Value}: ACK missing; do not resend or press Power. Arm expires after 30s; reboot before another test."
}
function Snapshot([string[]]$Names,[string]$File,[switch]$Optional){
    $h=@{}
    foreach($n in $Names){
        try{$v=Read-Field $n;$h[$n]=$v;Add-Content -LiteralPath $File -Encoding UTF8 -Value "$n = $v"}
        catch{
            if(!$Optional -or $script:stopSeen -or !$script:sp.IsOpen){throw}
            Add-Content -LiteralPath $File -Encoding UTF8 -Value "$n ERROR = $($_.Exception.Message)"
            Note "Optional field unavailable: $n"
        }
    }
    return $h
}
function Assert-Boot([string]$Before,[string]$After){
    if(!$Before -or $Before -notmatch '(?:^|\s)nonce=[0-9a-f]+(?:\s|$)'){throw 'Invalid boot identity'}
    Assert-Value $After $Before 'boot identity'
}
function Assert-ScreenOn([string]$Stats){
    $s=Parse-Fields $Stats
    Assert-Fields $s @{display_requested=1;panel_asleep=0;panel_ready=1} 'awake screen'
}
function Assert-Preflight($Rows,[int]$Prior=0){
    Assert-Value $Rows.p127149_revision 149 'revision'
    Assert-Value $Rows.p127148_revision 148 'panel baseline revision'
    Assert-Value $Rows.p127147_revision 147 'baseline revision'
    Assert-ScreenOn $Rows.p9_panel_stats
    Assert-Boot $Rows.p1273_boot_identity $Rows.p1273_boot_identity
    $id=[uint32]0
    if(![uint32]::TryParse($Rows.panel_id,[ref]$id) -or $id -notin @(0x910443,0x910453,0x910444)){throw 'Unsupported panel ID'}
    $rx=Parse-Fields $Rows.p1271462_rx_stats
    Assert-Fields $rx @{source=1;id=('{0:x6}' -f $id);id_reason=0;boot_vendor_skipped=1} 'ID'
    if($rx.attempts -notin @('1','2','3')){throw 'Invalid panel ID attempts'}
    $s=Parse-Fields $Rows.p127147_stats
    $attempted=[int]($Prior -gt 0)
    Assert-Fields $s @{attempted=$attempted;armed=0;dcs28=$Prior;dcs29=$Prior;phase=0;clean=$Prior;visual_pass=$Prior;visual_fail=0;fenced=0;review_pending=0;hardware_modes=0} 'Rev148 preflight'
    Assert-Fields (Parse-Fields $Rows.p127148_panel_stats) @{cycles=$Prior;reviewed=$Prior;rearms=[Math]::Max(0,$Prior-1);attempted=$attempted;armed=0;fenced=0;pending=0} 'rearm preflight'
    Assert-Fields (Parse-Fields $Rows.p127148_auto_stats) @{owner=0;enabled=0;lease=0;timeout=0;fault=0} 'platform idle'
    $g=Parse-Fields $Rows.p1271462_guard_stats
    Assert-Fields $g @{phase=0;violations=0;reason=0;seen=1} 'guard'
    if($g.gate -notin @('0','1')){throw 'Presenter gate not open'}
    Assert-Fields (Parse-Fields $Rows.p1271467_recovery_stats) @{direct=1;attempted=$attempted;armed=0;disabled=0} 'direct'
    Assert-Fields (Parse-Fields $Rows.p1277_panel_stats) @{request=0;persistent=0;asleep=0;pending=0;failed=0;fault=0;wake_uncertain=0;sleep_verified=0} 'panel'
    Assert-Fields (Parse-Fields $Rows.p1278_panel_stats) @{permission=1;off_count=$Prior;clean=$Prior;failed=0;pending=0} 'witness'
    Assert-Fields (Parse-Fields $Rows.p127144_panel_stats) @{pending=0;fenced=0;post_active=0} 'review'
    Assert-Fields (Parse-Fields $Rows.p12714_thermal_stats) @{stop=0;stop_reason=0} 'thermal'
    Assert-Fields (Parse-Fields $Rows.p1277_auto_stats) @{enabled=0;own_lease=0;live_mode=0;fault=0;ufs_safe=1} 'auto idle'
    Assert-Value $Rows.p12711_pilot_owner 0 'pilot owner'
}
function Assert-Completed($Before,$After,[int]$Selector,[int]$Seconds,[int]$Prior=0){
    $count=$Prior+1
    Assert-Boot $Before.p1273_boot_identity $After.p1273_boot_identity
    $guard=if($Selector -eq 2){1}else{0}
    $internal=if($guard){3}else{1}
    $s=Parse-Fields $After.p127147_stats
    Assert-Fields $s @{selector=$Selector;mode=$internal;guard=$guard;attempted=1;armed=0;dcs28=$count;dcs29=$count;sleep_in_attempts=0;sleep_out_attempts=0;decoder_attempts=0;replay_attempts=0;sleep_verified=0;phase=0;profile=0;applied=0;brightness_blocked=0;brightness_updates=0;clean=$count;post_result=1;review_pending=1;fenced=0;hardware_modes=0} 'Rev147 completion'
    if((Get-FieldNumber $s 'off_ms') -lt (($Seconds-1)*1000)){throw 'OFF duration too short'}
    $g=Parse-Fields $After.p1271462_guard_stats
    $b=Parse-Fields $Before.p1271462_guard_stats
    Assert-Fields $g @{phase=0;violations=0;reason=0;seen=1} 'guard completion'
    if($g.gate -notin @('0','1')){throw 'Presenter gate not open'}
    foreach($k in @('epoch','parks','adopts','releases')){
        Assert-Value (Get-FieldNumber $g $k) ((Get-FieldNumber $b $k)+$guard) "guard delta $k"
    }
    if($guard){
        Assert-Fields $g @{end_frame=$g.start_frame;start_shadow=0;end_shadow=0;end_trig=$g.start_trig} 'retained frame'
        if((Get-FieldNumber $g 'samples') -lt 3 -or ([Convert]::ToUInt32($g.start_trig,16) -band 16) -eq 0){throw 'Insufficient sleep mask/drain evidence'}
    }
    Assert-Fields (Parse-Fields $After.p1277_panel_stats) @{request=0;persistent=0;asleep=0;pending=0;failed=0;fault=0;wake_uncertain=0;fallback=0;sleep=0;sleep_verified=0;latch29=$count} 'panel completion'
    Assert-Fields (Parse-Fields $After.p1278_panel_stats) @{off_mode=$internal;off_count=$count;clean=$count;replays=0;reason=0;refusal=0;failed=0;pending=0} 'witness completion'
    Assert-Fields (Parse-Fields $After.p127144_panel_stats) @{pending=1;fenced=0;post_active=0;post_result=1;host_clean=$count;visual_pass=$Prior;visual_fail=0} 'post29'
    Assert-Fields (Parse-Fields $After.p127148_auto_stats) @{owner=0;enabled=0;lease=0;timeout=0;fault=0} 'platform restored'
    Assert-Fields (Parse-Fields $After.p12714_thermal_stats) @{stop=0;stop_reason=0} 'thermal'
    Assert-Value $After.p12711_pilot_owner 2 'review pilot owner'
}
function Pump([int]$Milliseconds){
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{[void](Read-Chunk);Assert-Thermal;Start-Sleep -Milliseconds 40}while($clock.ElapsedMilliseconds -lt $Milliseconds)
}
function Ask-Key([string]$Message,[string[]]$Allowed,[int]$TimeoutSeconds=120){
    Note $Message
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        [void](Read-Chunk);Assert-Thermal
        if([Console]::KeyAvailable){
            $key=[Console]::ReadKey($true).KeyChar.ToString().ToUpperInvariant()
            if($key -in $Allowed){Note "Operator: $key";return $key}
        }
        Start-Sleep -Milliseconds 50
    }while($clock.Elapsed.TotalSeconds -lt $TimeoutSeconds)
    throw 'Operator response timeout; no review write'
}
# Stop waiting as soon as a terminal post29 result exists. Avoid a fixed
# delay consuming the short iOS lock-screen wake interval.
function Wait-Post29 {
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        $s=Parse-Fields (Read-Field 'p127147_stats' 1 1500)
        $result=Get-FieldNumber $s 'post_result'
        if($result -ne 0){return}
        Pump 100
    }while($clock.Elapsed.TotalSeconds -lt 4)
    Note 'Post29 still pending: capture final evidence; no speculative review.'
}
function Wait-Flag([string]$Name,[int]$Seconds){
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        [void](Read-Chunk);Assert-Thermal
        if(Get-Variable -Scope Script -Name $Name -ValueOnly){return}
        Start-Sleep -Milliseconds 40
    }while($clock.Elapsed.TotalSeconds -lt $Seconds)
    throw "Timed out waiting for $Name. Do not repeat OFF/ON; retain log and recover."
}
# Same battery-side method as kernel tools/p127147-power-report.mjs.
# No USB input estimate, even when external=1.
function Get-PowerReport([string]$Text,[int]$Selector){
    $active=$false;$duration=0;$samples=@();$completed=$false
    $guard=[int]($Selector -eq 2)
    foreach($line in ($Text -split '\r?\n')){
        if($line -match ('p127147-off: selector='+$Selector+' guard='+$guard+' at=\d+ frame=\d+')){
            $active=$true;$samples=@();continue
        }
        if($line -match ('p127147-wake: selector='+$Selector+' guard='+$guard+' off_ms=(\d+) at=\d+')){
            if($active){$duration=[uint64]$Matches[1];$completed=$true;break}
        }
        if($active -and $line -match 'max77705: fg: t (\d+) s, .*?current (-?\d+) mA, avg (-?\d+) mA, .*?voltage_uv (\d+), external (\d+), charger_state (\d+)'){
            $samples+= [pscustomobject]@{t=[uint64]$Matches[1];current=[double]$Matches[2];uv=[double]$Matches[4];external=$Matches[5];charger=$Matches[6]}
        }
    }
    $steady=@()
    if($samples.Count -gt 4){$steady=@($samples|Select-Object -Skip 2 -First ($samples.Count-4))}
    $span=0;$consistent=$false;$monotonic=$true
    if($steady.Count){
        $consistent=@($steady|Where-Object {$_.external -ne $steady[0].external -or $_.charger -ne $steady[0].charger}).Count -eq 0
        for($i=1;$i -lt $steady.Count;$i++){if($steady[$i].t -le $steady[$i-1].t){$monotonic=$false}}
        $span=[double]$steady[-1].t-[double]$steady[0].t
    }
    $ok=$completed -and $duration -ge 90000 -and $steady.Count -ge 5 -and $span -ge 40 -and $consistent -and $monotonic
    $mean=$null
    if($ok){$mean=($steady|ForEach-Object {$_.current*$_.uv/1e9}|Measure-Object -Average).Average}
    return [ordered]@{selector=$Selector;guard=$guard;durationMs=$duration;rawSamples=$samples.Count;steadySamples=$steady.Count;spanSeconds=$span;qualified=$ok;batteryMeanSignedW=$mean;external=$(if($consistent){$steady[0].external}else{$null});chargerState=$(if($consistent){$steady[0].charger}else{$null});usbInputW=$null;scope='battery_only; external meter required for USB watts; visual and thermal qualification separate'}
}
function Test-PMReady($Map,[uint64]$Generation,[uint64]$JoinBefore,[int]$Mode,[uint64]$CounterBefore){
    $key=if($Mode -eq 1){'pm_fast_ok'}else{'pm_off_ok'}
    $actual=if($Mode -eq 1){2}else{0}
    if((Get-FieldNumber $Map 'request_gen') -ne $Generation -or (Get-FieldNumber $Map 'request') -ne $Mode){throw 'PM request changed during wait'}
    if((Get-FieldNumber $Map 'applied_gen') -ne $Generation -or (Get-FieldNumber $Map 'applied_join') -le $JoinBefore){return $false}
    if((Get-FieldNumber $Map 'link_up') -ne 1){return $false}
    Assert-Fields $Map @{applied_mode=$Mode;readback_valid=1;set_error=0;get_error=0;pm_actual=$actual} 'firmware PM'
    if((Get-FieldNumber $Map 'applied_join') -ne (Get-FieldNumber $Map 'join_gen')){return $false}
    if((Get-FieldNumber $Map $key) -le $CounterBefore){throw 'PM success counter did not advance'}
    return $true
}
function Wait-PMReady([int]$Mode,$Old,[string]$Dir){
    $req=Parse-Fields (Read-Field 'p127149_wifi_stats')
    $generation=Get-FieldNumber $req 'request_gen'
    Assert-Value $generation ((Get-FieldNumber $Old 'request_gen')+1) 'PM request generation'
    $beforeJoin=Get-FieldNumber $Old 'join_gen'
    $counter=Get-FieldNumber $Old $(if($Mode -eq 1){'pm_fast_ok'}else{'pm_off_ok'})
    if((Ask-Key 'Turn Wi-Fi OFF then ON in Settings; reconnect to the same network. Y after initiating reconnect, Q stop.' @('Y','Q')) -ne 'Y'){throw 'Wi-Fi reconnect cancelled'}
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        $raw=Read-Field 'p127149_wifi_stats' 1 1500
        Add-Content -LiteralPath (Join-Path $Dir 'wifi-pm-wait.txt') -Encoding UTF8 -Value $raw
        if(Test-PMReady (Parse-Fields $raw) $generation $beforeJoin $Mode $counter){
            if((Ask-Key 'New association and firmware PM verified. Confirm Internet works and screen ON. Y=ready, Q=stop.' @('Y','Q')) -ne 'Y'){throw 'Wi-Fi connectivity not confirmed'}
            $latest=Parse-Fields (Read-Field 'p127149_wifi_stats')
            if(!(Test-PMReady $latest $generation $beforeJoin $Mode $counter)){throw 'PM evidence changed after connectivity check'}
            return
        }
        Pump 500
    }while($clock.Elapsed.TotalSeconds -lt 60)
    throw 'No fresh join with matching firmware PM in 60s; no OFF trial'
}
function Get-DeltaField($Before,$After,[string]$Name,[string]$Key){
    if(!$Before.ContainsKey($Name) -or !$After.ContainsKey($Name)){return $null}
    $a=Get-FieldNumber (Parse-Fields $Before[$Name]) $Key
    $b=Get-FieldNumber (Parse-Fields $After[$Name]) $Key
    if($b -lt $a){throw "counter regressed: $Name.$Key"}
    return $b-$a
}
function Configure-Profile([string]$Profile,[string]$Dir){
    $values=[ordered]@{p127149_present_wait=[int]($Profile -in @('Presenter','AutoPresenter','Composite149'));p127149_retry=[int]($Profile -in @('Retry','Composite149'));p127148_abox_clocks=[int]($Profile -in @('Audio','Composite','Composite149'));p127148_wifi_backoff=[int]($Profile -in @('WifiBackoff','Composite','Composite149'));p127148_touch_sense=[int]($Profile -eq 'TouchSense');p127148_gov_window=[int]($Profile -eq 'Governor');p9_touch_off_ms=$(if($Profile -in @('TouchPoll','Composite','Composite149')){32}else{0})}
    foreach($k in $values.Keys){
        if((Read-Field $k) -ne [string]$values[$k]){Set-Once $k $values[$k]}
        Assert-Value (Read-Field $k) $values[$k] $k
    }
    if($Profile -in @('WifiPMOn','WifiPMOff')){
        $pm=if($Profile -eq 'WifiPMOn'){1}else{2}
        $old=Parse-Fields (Read-Field 'p127149_wifi_stats')
        Set-Once 'p127148_wifi_pm' $pm
        Wait-PMReady $pm $old $Dir
    }
    $values|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $Dir 'profile.json') -Encoding UTF8
}
function Run-Trial([int]$Selector,[string]$PreviousBoot,[int]$Prior,[int]$Seconds,[string]$Profile){
    $name=('cycle-{0:D2}-{1}-{2}s' -f ($Prior+1),$Profile,$Seconds)
    $dir=Join-Path $OutDir $name
    New-Item -ItemType Directory -Path $dir | Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null
    $script:stopSeen=$false;$script:tail='';$script:monitor=$false
    $script:selector=$Selector;$script:guard=[int]($Selector -eq 2);$script:offSeen=$false;$script:wakeSeen=$false
    $status='incomplete';$detail='';$boot='';$visual='unreviewed';$hostPass=$false;$kernelReview='not_attempted'
    $Power=$Seconds -ge 90
    $auto=$Profile -in @('Auto','Audio','Composite','AutoPresenter','Retry','Composite149')
    $evidence=[ordered]@{}
    try{
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false))
        $script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false))
        $script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000
        $script:sp.Open()
        Note "REV14.9 $name; keep screen ON, Home Screen, fixed brightness. Do not use PuTTY simultaneously."
        Pump 500
        $preNames=@('p127149_revision','p127148_revision','p127148_panel_stats','p127148_auto_stats','p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats')
        $before=Snapshot $preNames (Join-Path $dir 'snapshot-before.txt')
        Assert-Preflight $before $Prior
        $boot=$before.p1273_boot_identity
        if($PreviousBoot){Assert-Boot $PreviousBoot $boot}
        if($Prior -eq 0){Set-Once 'p127147_mode' $Selector}else{Set-Once 'p127148_rearm' 1}
        Configure-Profile $Profile $dir
        Assert-Value (Read-Field 'p127147_mode') $Selector 'selector'
        Set-Once 'p127147_board_probe' 1
        $board=Snapshot @('p127147_board_stats') (Join-Path $dir 'snapshot-board.txt')
        Assert-Fields (Parse-Fields $board.p127147_board_stats) @{valid='f';ownership=0;pmic_read=0;reset_write=0;rail_write=0} 'board'
        Set-Once 'p127147_scanout_probe' 1
        [void](Snapshot @('p127147_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats') (Join-Path $dir 'snapshot-before-extra.txt') -Optional)
        $platformKeys=@('p127149_bus_plan','p127149_transport_stats','p127149_present_stats','p127149_wifi_stats','p127149_poll_stats','p127149_idle_stats','p12712_idle_stats','p12713_idle_stats','p12710_auto_stats','p12713_ufs_stats','p127148_fvp_plan','p127545_ect_mif','p127545_ect_int','p127545_int_bounds','p127143_bus_plan','p127545_cmu','p127148_pd_stats','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices')
        $platformBefore=Snapshot $platformKeys (Join-Path $dir 'platform-before.txt') -Optional
        $ready=Ask-Key 'READY? Keep phone awake; press Y on PC to arm, Q to cancel. Do not press phone Power yet.' @('Y','Q')
        if($ready -eq 'Q'){throw 'Operator cancelled before arm'}
        Assert-Boot $boot (Read-Field 'p1273_boot_identity')
        Assert-Fields (Parse-Fields (Read-Field 'p12714_thermal_stats')) @{stop=0;stop_reason=0} 'thermal'
        Assert-ScreenOn (Read-Field 'p9_panel_stats')
        $script:tail='';$script:monitor=$true
        $armClock=[Diagnostics.Stopwatch]::StartNew()
        Set-Once 'p1271467_arm' 1
        # Do not query the arm sysctl itself: its getter returns zero.
        $a=Parse-Fields (Read-Field 'p1271467_recovery_stats' 1 1500)
        Assert-Fields $a @{armed=1;attempted=0;direct=1} 'arm readback'
        if($armClock.Elapsed.TotalSeconds -gt 10){throw 'Arm readback too late; do not press Power; reboot'}
        Note 'ARMED: press phone Power ONCE NOW to turn screen OFF (within 20 seconds).'
        Wait-Flag 'offSeen' ([Math]::Max(1, [int](29-$armClock.Elapsed.TotalSeconds)))
        Note "OFF verified by kernel. Leave phone untouched for $seconds seconds."
        $offClock=[Diagnostics.Stopwatch]::StartNew()
        if($auto){Assert-Fields (Parse-Fields (Read-Field 'p127147_stats')) @{off_verified=1;guard=1;phase=2} 'OFF witness';Set-Once 'p127148_auto' 1;Assert-Fields (Parse-Fields (Read-Field 'p127148_auto_stats')) @{owner=1;enabled=1;timeout=0;fault=0} 'OFF auto owner'}
        $last=-1;$sampleAt=20
        while($offClock.Elapsed.TotalSeconds -lt $seconds){
            Pump 100
            if($script:wakeSeen){throw 'Unexpected early wake; no further cycle'}
            if($SampleDuringOff -and $Power -and $offClock.Elapsed.TotalSeconds -ge $sampleAt -and $sampleAt -lt ($seconds-10)){
                Note "Passive platform sample at $sampleAt seconds"
                [void](Snapshot @('p127148_auto_stats','p1277_auto_stats','p127148_pd_stats','p127545_cmu','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices','p12713_idle_stats') (Join-Path $dir "platform-off-$sampleAt.txt") -Optional)
                $sampleAt+=30
            }
            $remaining=[int][Math]::Ceiling($seconds-$offClock.Elapsed.TotalSeconds)
            if($remaining -ne $last -and ($remaining -le 5 -or $remaining%10 -eq 0)){
                Write-Host "  OFF: $remaining s remaining";$last=$remaining
            }
        }
        Note 'WAKE NOW: press phone Power ONCE. As soon as screen lights up, inspect it, unlock to Home Screen and keep it awake. Do not press Power again.'
        Wait-Flag 'wakeSeen' 25
        Note 'Keep screen ON (unlock if needed). Collecting post29 evidence now.'
        Wait-Post29
        $afterNames=@('p127148_panel_stats','p127148_auto_stats','p127147_stats','p1271462_guard_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p1271467_recovery_stats','p12711_pilot_owner','p12714_thermal_stats','p1273_boot_identity')
        $after=Snapshot $afterNames (Join-Path $dir 'snapshot-after.txt')
        $hostError=''
        try{Assert-Completed $before $after $Selector $seconds $Prior
            $a0=Parse-Fields $before.p127148_auto_stats;$a1=Parse-Fields $after.p127148_auto_stats
            foreach($k in @('starts','restores')){Assert-Value (Get-FieldNumber $a1 $k) ((Get-FieldNumber $a0 $k)+[int]$auto) "auto delta $k"}
            $hostPass=$true}catch{$hostError=$_.Exception.Message;Note "HOST FAIL: $hostError"}
        if($hostPass){Note 'HOST PASS: command and frame evidence only, not visual result.'}
        $key=Ask-Key 'Keep phone unlocked and ON. Y=clean, N=black bands/flicker/blank, U=unsure. Answer promptly on PC.' @('Y','N','U')
        $visual=switch($key){'Y'{'clean'} 'N'{'fail'} 'U'{'unsure'}}
        if($hostPass -and $key -ne 'U'){
            Assert-Boot $boot (Read-Field 'p1273_boot_identity')
            # A second iOS auto-blank made review EPERM in the first device test.
            # Never try to force admission or repeat an OFF/ON cycle.
            $display=Snapshot @('p9_panel_stats') (Join-Path $dir 'snapshot-review-precheck.txt')
            try{Assert-ScreenOn $display.p9_panel_stats}catch{
                $kernelReview='screen_not_awake'
                throw 'Host and optical evidence retained; iOS display is no longer ON. Review not sent. Reboot before next trial.'
            }
            $kernelReview='sent_unconfirmed'
            try{Set-Once 'p1278_panel_review' $(if($key -eq 'Y'){1}else{2})}catch{
                $kernelReview='refused_or_uncertain'
                $failure=$_.Exception.Message
                try{[void](Snapshot @('p9_panel_stats','p127147_stats','p127144_panel_stats','p12711_pilot_owner') (Join-Path $dir 'snapshot-review-refused.txt') -Optional)}catch{Note "Review diagnostic unavailable: $($_.Exception.Message)"}
                throw $failure
            }
            $review=Snapshot @('p127147_stats','p127144_panel_stats','p12711_pilot_owner') (Join-Path $dir 'snapshot-reviewed.txt')
            $v=Parse-Fields $review.p127147_stats
            Assert-Fields $v @{review_pending=0;visual_pass=($Prior+[int]($key -eq 'Y'));visual_fail=[int]($key -eq 'N')} 'review'
            Assert-Value $review.p12711_pilot_owner 0 'released owner'
            $kernelReview='confirmed'
        }else{Note 'No review command: host evidence failed or optical result uncertain.'}
        if($hostPass -and $key -eq 'Y'){
            $status='pass';$detail='Host and operator visual PASS'
            # Passive post-wake geometry is supplemental; failure does not change optical evidence.
            try{Set-Once 'p127147_scanout_probe' 1}catch{Note "Supplemental scanout probe unavailable: $($_.Exception.Message)"}
        }else{$status='fail';$detail="Host: $hostError; visual: $visual"}
        Assert-Thermal
        $platform=Snapshot ($platformKeys+@('p127149_owner_names','p127148_panel_stats','p127148_auto_stats','p1277_auto_stats')) (Join-Path $dir 'platform-after.txt') -Optional
        $evidence['stageBefore']=Get-FieldNumber (Parse-Fields $before.p127148_auto_stats) 'stage'
        $evidence['stageAfter']=Get-FieldNumber (Parse-Fields $after.p127148_auto_stats) 'stage'
        $metrics=[ordered]@{floor598_ms=@('p12713_idle_stats','floor598_ms');suspend_ms=@('p12713_idle_stats','suspended_ms');quiet_ms=@('p12712_idle_stats','quiet_candidate_ms');active_ms=@('p12712_idle_stats','active_ms');present_waits=@('p127149_present_stats','waits');present_wait_ms=@('p127149_present_stats','wait_ms');retry_count=@('p127149_idle_stats','retry_count');abox_release_ms=@('p127148_abox_stats','released_ms');wifi_slow_polls=@('p127148_wifi_stats','slow_polls');touch_slow_polls=@('p127148_touch_stats','slow_polls');touch_sense_ms=@('p127148_touch_stats','sense_off_ms')}
        foreach($key in $metrics.Keys){$pair=$metrics[$key];$evidence[$key]=Get-DeltaField $platformBefore $platform $pair[0] $pair[1]}
        if($platformBefore.ContainsKey('p127148_gov_choices') -and $platform.ContainsKey('p127148_gov_choices')){
            $gov0=[uint64]$platformBefore.p127148_gov_choices;$gov1=[uint64]$platform.p127148_gov_choices
            if($gov1 -lt $gov0){throw 'Governor counter regressed'}
            $evidence['gov_choices']=$gov1-$gov0
        }
        if($Profile -in @('WifiPMOn','WifiPMOff')){
            $evidence['pmWitnessUnchanged']=$false
            if($platformBefore.ContainsKey('p127149_wifi_stats') -and $platform.ContainsKey('p127149_wifi_stats')){
                $pm0=Parse-Fields $platformBefore.p127149_wifi_stats;$pm1=Parse-Fields $platform.p127149_wifi_stats
                $mode=if($Profile -eq 'WifiPMOn'){1}else{2}
                $actual=if($mode -eq 1){2}else{0}
                try{
                    foreach($m in @($pm0,$pm1)){Assert-Fields $m @{request=$mode;applied_mode=$mode;pm_actual=$actual;readback_valid=1;link_up=1;set_error=0;get_error=0} 'PM witness'}
                    foreach($key in @('request_gen','join_gen','applied_gen','applied_join')){Assert-Value (Get-FieldNumber $pm1 $key) (Get-FieldNumber $pm0 $key) "PM unchanged $key"}
                    Assert-Value $pm1.applied_gen $pm1.request_gen 'PM applied generation'
                    Assert-Value $pm1.applied_join $pm1.join_gen 'PM applied join'
                    $evidence['pmWitnessUnchanged']=$true
                }catch{Note "PM measurement not qualified: $($_.Exception.Message)"}
            }
        }
        $guard0=Parse-Fields $before.p1271462_guard_stats
        $guard1=Parse-Fields $after.p1271462_guard_stats
        $evidence['deferred_delta']=(Get-FieldNumber $guard1 'deferred')-(Get-FieldNumber $guard0 'deferred')
        $evidence['off_ms']=Get-FieldNumber (Parse-Fields $after.p127147_stats) 'off_ms'
        $evidence['offSerialSamples']=[bool]$SampleDuringOff
        $evidence['autoQualifiedAtStart']=(!$auto -or $evidence.stageBefore -ge 5)
        $evidence['moduleExercised']=switch($Profile){
            'Presenter' {$null -ne $evidence.present_waits -and $evidence.present_waits -gt 0}
            'AutoPresenter' {$evidence.present_waits -gt 0 -and $evidence.floor598_ms -gt 0}
            'Auto' {$evidence.floor598_ms -gt 0}
            'Retry' {$evidence.retry_count -gt 0}
            'Governor' {$evidence.gov_choices -gt 0}
            'WifiPMOn' {$evidence.pmWitnessUnchanged}
            'WifiPMOff' {$evidence.pmWitnessUnchanged}
            'Audio' {$evidence.abox_release_ms -gt 0}
            'WifiBackoff' {$evidence.wifi_slow_polls -gt 0}
            'TouchPoll' {$evidence.touch_slow_polls -gt 0}
            'TouchSense' {$evidence.touch_sense_ms -gt 0}
            'Composite149' {$evidence.present_waits -gt 0 -and $evidence.floor598_ms -gt 0 -and $evidence.abox_release_ms -gt 0 -and $evidence.wifi_slow_polls -gt 0}
            'Composite' {$evidence.floor598_ms -gt 0 -and $evidence.abox_release_ms -gt 0 -and $evidence.wifi_slow_polls -gt 0}
            default {$null}
        }
        if($evidence.moduleExercised -eq $false){Note 'Panel result independent; requested module was not witnessed'}
        $evidence|ConvertTo-Json -Depth 4|Set-Content -LiteralPath (Join-Path $dir 'module.json') -Encoding UTF8
        if($status -eq 'pass' -and $Profile -in @('TouchSense','Audio','Composite','Composite149')){
            if($Profile -eq 'TouchSense'){Assert-Fields (Parse-Fields $platform.p127148_touch_stats) @{dark=0;fault=0} 'touch restored'}
            if($Profile -in @('Audio','Composite','Composite149')){Assert-Fields (Parse-Fields $platform.p127148_abox_stats) @{fault=0} 'audio clocks'}
            if((Ask-Key 'Verify touch response and/or audio playback as applicable. Y=works, N=fault, U=unsure.' @('Y','N','U')) -ne 'Y'){throw 'Peripheral function not confirmed'}
        }
        [void](Snapshot @('p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats') (Join-Path $dir 'snapshot-after-extra.txt') -Optional)
    }catch{
        $status='incomplete';$detail=$_.Exception.Message
        Note "STOP: $detail"
    }finally{
        $script:monitor=$false
        if($script:sp){
            if($script:sp.IsOpen){try{[void](Read-Chunk)}catch{};$script:sp.Close()}
            $script:sp.Dispose()
        }
        if($script:log){$script:log.Dispose()}
        if($script:events){$script:events.Dispose();$script:events=$null}
        $summary=[ordered]@{mode=$name;profile=$Profile;cycle=($Prior+1);selector=$Selector;boot=$boot;requestedOffSeconds=$seconds;powerTrial=[bool]$Power;status=$status;hostPass=$hostPass;visual=$visual;kernelReview=$kernelReview;detail=$detail;thermalStop=$script:stopSeen;offSeen=$script:offSeen;wakeSeen=$script:wakeSeen;module=$evidence}
        if($Power -and (Test-Path -LiteralPath (Join-Path $dir 'serial.log'))){
            try{
                $energy=Get-PowerReport (Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw) $Selector
                $energy['trialPass']=($status -eq 'pass')
                $energy | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'power.json') -Encoding UTF8
            }catch{Write-Warning "Battery report failed: $($_.Exception.Message)"}
        }
        $summary | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'result.json') -Encoding UTF8
        Write-Host "RAW LOG: $(Join-Path $dir 'serial.log')"
        Write-Host "RESULT: $status ($detail)"
    }
    return [pscustomobject]$summary
}
# Entry point. No automatic reboot, no blind serial writes, no repeat on failure.
if(!$Port){
    $ports=@([IO.Ports.SerialPort]::GetPortNames()|Sort-Object)
    if($ports.Count -ne 1){throw "Specify -Port COMx. Available: $($ports -join ', ')"}
    $Port=$ports[0]
}
if([Console]::IsInputRedirected){throw 'Run in interactive Windows PowerShell console, not redirected input/ISE'}
if(Test-Path -LiteralPath $OutDir){if(@(Get-ChildItem -LiteralPath $OutDir -Force).Count){throw "Output directory not empty: $OutDir"}}
$profileList=@($Profiles.Split(',')|ForEach-Object {$_.Trim()})
$allowed=@('Baseline','Auto','Audio','WifiBackoff','WifiPMOn','WifiPMOff','TouchPoll','TouchSense','Governor','Composite','Presenter','AutoPresenter','Retry','Composite149')
foreach($profile in $profileList){if($profile -notin $allowed){throw "Unknown profile $profile"}}
if(($profileList -contains 'WifiPMOn' -or $profileList -contains 'WifiPMOff') -and @($profileList | Where-Object {$_ -notin @('WifiPMOn','WifiPMOff')}).Count){throw 'PM profiles require explicit reconnect and may only be compared with each other; reboot before other profiles'}
if($WarmupAuto -and ($profileList -contains 'WifiPMOn' -or $profileList -contains 'WifiPMOff')){throw 'WarmupAuto cannot be mixed with PM profiles'}
$total=($ShortCycles+$LongCycles)*$profileList.Count+$WarmupAuto
if($total -lt 1 -or $total -gt 64){throw 'Total trials must be 1-64'}
if($profileList -contains 'TouchSense'){
    if((Read-Host 'Touch sensing OFF disables touch wake; use physical Power button. Type YES to opt in') -cne 'YES'){throw 'TouchSense not confirmed'}
}
if($LongCycles -or $WarmupAuto){
    if((Read-Host 'Long OFF trial: keep thermal conditions safe, USB setup unchanged. Type YES to continue') -cne 'YES'){throw 'Long trial not confirmed'}
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$results=@();$previous='';$schedule=@()
for($i=0;$i -lt $WarmupAuto;$i++){$schedule+=@{Profile='Auto';Seconds=$PowerSeconds;Warmup=$true}}
foreach($profile in $profileList){
    for($i=0;$i -lt $ShortCycles;$i++){$schedule+=@{Profile=$profile;Seconds=5}}
    for($i=0;$i -lt $LongCycles;$i++){$schedule+=@{Profile=$profile;Seconds=$PowerSeconds}}
}
foreach($item in $schedule){
    $r=Run-Trial 2 $previous $results.Count $item.Seconds $item.Profile
    $r|Add-Member NoteProperty warmup ([bool]$item.Warmup)
    if($UsbMeter -and $item.Seconds -ge 90 -and $r.status -eq 'pass'){
        $reading=Read-Host 'Enter mean USB INPUT watts from an external meter during stable OFF (blank if unavailable)'
        $w=0.0
        if($reading -and [double]::TryParse($reading,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$w) -and $w -gt 0 -and $w -le 30){
            $r|Add-Member NoteProperty usbInputW $w
            $r|Add-Member NoteProperty usbMeasurement 'operator_external_meter'
        }
    }
    $results+= $r
    ConvertTo-Json -InputObject @($results) -Depth 4 | Set-Content -LiteralPath (Join-Path $OutDir 'results.json') -Encoding UTF8
    $previous=$r.boot
    if($r.status -ne 'pass'){Write-Warning 'Stopping suite; no further arm after failure. Recover safely, retain logs.';break}
    if($WarmupAuto -and $results.Count -eq $WarmupAuto -and ($r.module.stageAfter -lt 5 -or !($r.module.floor598_ms -gt 0))){
        Write-Warning 'Warmup did not qualify stage5 active floor; stop before A/B/A. Do not compare qualification cycles.';break
    }
    Write-Host 'Cycle accepted; keep phone ON. Next cycle uses the SAME boot.'
}
Write-Host "REPORT DIRECTORY: $OutDir"
if($results.Count -ne $schedule.Count -or @($results|Where-Object {$_.status -ne 'pass'}).Count){exit 1}
