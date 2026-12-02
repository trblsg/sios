#requires -Version 5.1
# Rev14.7 serial harness, no external dependencies, Windows PowerShell console.
[CmdletBinding()]
param(
    [ValidatePattern('^COM[0-9]+$')][string]$Port,
    [ValidateSet('Both','Guarded','Shallow')][string]$Mode='Both',
    [switch]$Power,
    [ValidateRange(90,120)][int]$PowerSeconds=110,
    [string]$OutDir=(Join-Path $PWD ('rev147-'+(Get-Date -Format yyyyMMdd-HHmmss)))
)
$ErrorActionPreference='Stop'
$script:ReadKeys=@('p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_mode','p127147_stats','p127147_board_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats')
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
    return (($Name -eq 'p127147_mode' -and $Value -in @(1,2)) -or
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
function Assert-Preflight($Rows){
    Assert-Value $Rows.p127147_revision 147 'revision'
    Assert-ScreenOn $Rows.p9_panel_stats
    Assert-Boot $Rows.p1273_boot_identity $Rows.p1273_boot_identity
    $id=[uint32]0
    if(![uint32]::TryParse($Rows.panel_id,[ref]$id) -or $id -notin @(0x910443,0x910453,0x910444)){throw 'Unsupported panel ID'}
    $rx=Parse-Fields $Rows.p1271462_rx_stats
    Assert-Fields $rx @{source=1;id=('{0:x6}' -f $id);id_reason=0;boot_vendor_skipped=1} 'ID'
    if($rx.attempts -notin @('1','2','3')){throw 'Invalid panel ID attempts'}
    $s=Parse-Fields $Rows.p127147_stats
    Assert-Fields $s @{attempted=0;armed=0;dcs28=0;dcs29=0;phase=0;clean=0;fenced=0;review_pending=0;hardware_modes=0} 'Rev147 preflight'
    $g=Parse-Fields $Rows.p1271462_guard_stats
    Assert-Fields $g @{phase=0;violations=0;reason=0;seen=1} 'guard'
    if($g.gate -notin @('0','1')){throw 'Presenter gate not open'}
    Assert-Fields (Parse-Fields $Rows.p1271467_recovery_stats) @{direct=1;attempted=0;armed=0;disabled=0} 'direct'
    Assert-Fields (Parse-Fields $Rows.p1277_panel_stats) @{request=0;persistent=0;asleep=0;pending=0;failed=0;fault=0;wake_uncertain=0;sleep_verified=0} 'panel'
    Assert-Fields (Parse-Fields $Rows.p1278_panel_stats) @{permission=1;off_count=0;clean=0;failed=0;pending=0} 'witness'
    Assert-Fields (Parse-Fields $Rows.p127144_panel_stats) @{pending=0;fenced=0;post_active=0} 'review'
    Assert-Fields (Parse-Fields $Rows.p12714_thermal_stats) @{stop=0;stop_reason=0} 'thermal'
    Assert-Fields (Parse-Fields $Rows.p1277_auto_stats) @{enabled=0;own_lease=0;live_mode=0;fault=0;ufs_safe=1} 'auto idle'
    Assert-Value $Rows.p12711_pilot_owner 0 'pilot owner'
}
function Assert-Completed($Before,$After,[int]$Selector,[int]$Seconds){
    Assert-Boot $Before.p1273_boot_identity $After.p1273_boot_identity
    $guard=if($Selector -eq 2){1}else{0}
    $internal=if($guard){3}else{1}
    $s=Parse-Fields $After.p127147_stats
    Assert-Fields $s @{selector=$Selector;mode=$internal;guard=$guard;attempted=1;armed=0;dcs28=1;dcs29=1;sleep_in_attempts=0;sleep_out_attempts=0;decoder_attempts=0;replay_attempts=0;sleep_verified=0;phase=0;profile=0;applied=0;brightness_blocked=0;brightness_updates=0;clean=1;post_result=1;review_pending=1;fenced=0;hardware_modes=0} 'Rev147 completion'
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
    Assert-Fields (Parse-Fields $After.p1277_panel_stats) @{request=0;persistent=0;asleep=0;pending=0;failed=0;fault=0;wake_uncertain=0;fallback=0;sleep=0;sleep_verified=0;latch29=1} 'panel completion'
    Assert-Fields (Parse-Fields $After.p1278_panel_stats) @{off_mode=$internal;off_count=1;clean=1;replays=0;reason=0;refusal=0;failed=0;pending=0} 'witness completion'
    Assert-Fields (Parse-Fields $After.p127144_panel_stats) @{pending=1;fenced=0;post_active=0;post_result=1;host_clean=1;visual_pass=0;visual_fail=0} 'post29'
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
function Run-Trial([int]$Selector,[string]$PreviousBoot){
    $name=if($Selector -eq 2){'guarded'}else{'shallow'}
    $dir=Join-Path $OutDir $name
    New-Item -ItemType Directory -Path $dir | Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null
    $script:stopSeen=$false;$script:tail='';$script:monitor=$false
    $script:selector=$Selector;$script:guard=[int]($Selector -eq 2);$script:offSeen=$false;$script:wakeSeen=$false
    $status='incomplete';$detail='';$boot='';$visual='unreviewed';$hostPass=$false;$kernelReview='not_attempted'
    $seconds=if($Power){$PowerSeconds}else{5}
    try{
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false))
        $script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false))
        $script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000
        $script:sp.Open()
        Note "REV14.7 $name; keep screen ON, Home Screen, fixed brightness. Do not use PuTTY simultaneously."
        Pump 500
        $preNames=@('p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats')
        $before=Snapshot $preNames (Join-Path $dir 'snapshot-before.txt')
        Assert-Preflight $before
        $boot=$before.p1273_boot_identity
        if($PreviousBoot -and $boot -ceq $PreviousBoot){throw 'Same boot: reboot required before next mode'}
        Set-Once 'p127147_mode' $Selector
        Assert-Value (Read-Field 'p127147_mode') $Selector 'selector'
        Set-Once 'p127147_board_probe' 1
        $board=Snapshot @('p127147_board_stats') (Join-Path $dir 'snapshot-board.txt')
        Assert-Fields (Parse-Fields $board.p127147_board_stats) @{valid='f';ownership=0;pmic_read=0;reset_write=0;rail_write=0} 'board'
        Set-Once 'p127147_scanout_probe' 1
        [void](Snapshot @('p127147_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats') (Join-Path $dir 'snapshot-before-extra.txt') -Optional)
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
        $last=-1
        while($offClock.Elapsed.TotalSeconds -lt $seconds){
            Pump 100
            if($script:wakeSeen){throw 'Unexpected early wake; no further cycle'}
            $remaining=[int][Math]::Ceiling($seconds-$offClock.Elapsed.TotalSeconds)
            if($remaining -ne $last -and ($remaining -le 5 -or $remaining%10 -eq 0)){
                Write-Host "  OFF: $remaining s remaining";$last=$remaining
            }
        }
        Note 'WAKE NOW: press phone Power ONCE. As soon as screen lights up, inspect it, unlock to Home Screen and keep it awake. Do not press Power again.'
        Wait-Flag 'wakeSeen' 25
        Note 'Keep screen ON (unlock if needed). Collecting post29 evidence now.'
        Wait-Post29
        $afterNames=@('p127147_stats','p1271462_guard_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p1271467_recovery_stats','p12711_pilot_owner','p12714_thermal_stats','p1273_boot_identity')
        $after=Snapshot $afterNames (Join-Path $dir 'snapshot-after.txt')
        $hostError=''
        try{Assert-Completed $before $after $Selector $seconds;$hostPass=$true}catch{$hostError=$_.Exception.Message;Note "HOST FAIL: $hostError"}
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
            Assert-Fields $v @{review_pending=0;visual_pass=[int]($key -eq 'Y');visual_fail=[int]($key -eq 'N')} 'review'
            Assert-Value $review.p12711_pilot_owner 0 'released owner'
            $kernelReview='confirmed'
        }else{Note 'No review command: host evidence failed or optical result uncertain.'}
        if($hostPass -and $key -eq 'Y'){
            $status='pass';$detail='Host and operator visual PASS'
            # Passive post-wake geometry is supplemental; failure does not change optical evidence.
            try{Set-Once 'p127147_scanout_probe' 1}catch{Note "Supplemental scanout probe unavailable: $($_.Exception.Message)"}
        }else{$status='fail';$detail="Host: $hostError; visual: $visual"}
        Assert-Thermal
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
        $summary=[ordered]@{mode=$name;selector=$Selector;boot=$boot;requestedOffSeconds=$seconds;powerTrial=[bool]$Power;status=$status;hostPass=$hostPass;visual=$visual;kernelReview=$kernelReview;detail=$detail;thermalStop=$script:stopSeen;offSeen=$script:offSeen;wakeSeen=$script:wakeSeen}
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
if($Power){
    $q=Read-Host 'Power trial only after BOTH short tests were visually clean. Type YES if qualified, otherwise stop'
    if($q -cne 'YES'){throw 'Power trial not confirmed'}
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$selectors=switch($Mode){'Both'{@(2,1)} 'Guarded'{@(2)} 'Shallow'{@(1)}}
$results=@();$previous=''
foreach($sel in $selectors){
    if($previous){
        Write-Host 'REBOOT REQUIRED: serial port is closed. Reboot phone manually, wait for iOS Home Screen and serial COM port. Keep brightness unchanged.'
        $q=Read-Host 'Press ENTER when ready, or type Q to stop'
        if($q -eq 'Q'){break}
        if($Port -notin [IO.Ports.SerialPort]::GetPortNames()){
            $newPort=Read-Host "Port $Port absent. Enter current COM port"
            if($newPort -notmatch '^COM[0-9]+$'){throw 'Invalid port'}
            $Port=$newPort
        }
    }
    $r=Run-Trial $sel $previous
    $results+= $r
    ConvertTo-Json -InputObject @($results) -Depth 4 | Set-Content -LiteralPath (Join-Path $OutDir 'results.json') -Encoding UTF8
    $previous=$r.boot
    if($r.status -ne 'pass'){Write-Warning 'Stopping suite; no more arm or OFF/ON after incomplete/failed trial.';break}
}
Write-Host "REPORT DIRECTORY: $OutDir"
if($results.Count -ne @($selectors).Count -or @($results|Where-Object {$_.status -ne 'pass'}).Count){exit 1}
