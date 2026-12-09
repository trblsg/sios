#requires -Version 5.1
# Rev15.2.25: terminal sysctl refusals, fixed normal-userland workloads, thermal witnesses.
[CmdletBinding()]
param(
    [ValidatePattern('^COM[0-9]+$')][string]$Port,
    [ValidateRange(1,12)][int]$MaxCycles=12,
    [ValidateRange(30,120)][int]$OffSeconds=120,
    [ValidateSet('Rev152','Rev152Control','Rev152Composite')][string]$Profile='Rev152',
    [switch]$ManualPower,
    [switch]$VisualReview,
    [switch]$DispLadder,
    [switch]$WakeGraphics,
    [switch]$WakeGraphicsSuite,
    [switch]$HomeIdleWitness,
    [switch]$RequireCoolOff,
    [ValidateRange(3,5)][int]$WakeOffSeconds=5,
    [ValidateSet('Baseline','StaticHome','WakeOnly','WakeHome','HashExact','Poster','WallpaperFrozen','DirectProbe','G2Control','G2Verified','ShaderBO')][string]$WakeProfile='Baseline',
    [ValidateSet(0,20,60)][int]$StockHoldSeconds=0,
    [ValidateSet(0,1,2)][int]$Cooldown=0,
    [switch]$WorkerOnly,
    [switch]$FreshBootOnly,
    [switch]$NoDispPilot,
    [switch]$NoDispHold,
    [ValidateSet(0,50,100,250)][int]$UfsIrqSpin=0,
    [ValidateSet(1,16,256)][int]$GlTimingStride=1,
    [switch]$GlExact,
    [ValidateSet(750,1000,1500)][int]$UfsQuietMs=1500,
    [switch]$ApfsCursor,
    [switch]$ApfsQualified,
    [switch]$VarCoord,
    [switch]$Integrated,
    [switch]$AwakeOnly,
    [switch]$CoolFirst,
    [ValidateRange(0,180)][int]$CoolWaitSeconds=60,
    [switch]$IncludeVarCoord,
    [switch]$IncludeAwakeFloor,
    [switch]$CoolQualification,
    [switch]$UfsLowRead,
    [switch]$UfsLowWrite,
    [ValidateSet(0,60,120,180)][int]$AdaptiveSeconds=0,
    [switch]$AutoFloor,
    [switch]$FloorExtended,
    [switch]$FloorQuiet,
    [switch]$FloorFresh,
    [switch]$GpuOperational,
    [switch]$GpuAdaptive,
    [switch]$CpuRetryExtra,
    [ValidateSet(0,60,120)][int]$GpuAwakeSeconds=0,
    [ValidateSet(0,300,600)][int]$GpuLeaseSeconds=0,
    [ValidateRange(1,3)][int]$GpuRounds=3,
    [switch]$BootIrqEvidence,
    [switch]$ExpandedApfs,
    [ValidateSet(0,120,300)][int]$PosterCacheSeconds=0,
    [ValidateSet(0,120)][int]$WifiReuseSeconds=0,
    [ValidateSet(0,90,120)][int]$StockPowerSeconds=0,
    [ValidateSet(0,120,300)][int]$ApfsUseSeconds=0,
    [switch]$FloorOnly,
    [ValidateSet(-1,0,1)][int]$ExpectedWifiLink=-1,
    [switch]$SkipAwakeApfs,
    [string]$ResumeStock='',
    [switch]$IncludeIrq,
    [switch]$IncludeScratch,
    [switch]$IncludeWorkerControls,
    [string]$ExpectedBoot='',
    [ValidateRange(-1,63)][int]$ExpectedPrior=-1,
    [ValidateRange(0,30)][int]$PostWakeSeconds=16,
    [switch]$UsbMeter,
    [switch]$SampleDuringOff,
    [string]$OutDir=(Join-Path $PWD ('rev1545-'+(Get-Date -Format yyyyMMdd-HHmmss)))
)
$ErrorActionPreference='Stop'
$script:ReadKeys=@('p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_mode','p127147_stats','p127147_board_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats','p127148_revision','p127148_panel_stats','p127148_auto_stats','p127148_fvp_plan','p127148_pd_stats','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices','p127545_cmu','p127545_int_bounds','p127545_ect_mif','p127545_ect_int','p127143_bus_plan','p127148_wifi_pm','p127148_wifi_backoff','p127148_touch_sense','p127148_abox_clocks','p127148_gov_window','p9_touch_off_ms','p127149_revision','p127149_present_wait','p127149_present_stats','p127149_retry','p127149_idle_stats','p127149_bus_plan','p127149_transport_stats','p127149_wifi_stats','p127149_poll_stats','p127149_owner_names','p127142_burst','p12712_idle_stats','p12710_auto_stats','p12713_ufs_stats','p150_revision','p150_ufs_retry','p150_idle_stats','p150_ufs_stats','p150_transport_stats','p152_revision','p152_thermal_stats','p152_startup_stats','p152_cpu_retry','p152_cpu_retry_stats','p152_ufs_latency_stats','p152_disp_probe','p152_disp_stats','p1277_psci_stats','p12_wfi_stats','p152_vsync_stats','p1521_revision','p1521_startup_trace','p1521_boot_heat','p1521_wake_heat','p1521_ufs_cpu_stats','p1522_revision','p1522_disp_hold','p1522_disp_hold_stats','p1522_retry_stats','p1522_ufs_irq','p1522_ufs_irq_stats','p1522_ufs_dma_stats','p1522_gpu_wake_stats','p1522_gl_timing_stride','p12711_hash_policy','p1524_revision','p1524_apfs_dir_probe','p1523_revision','p1523_ufs_quiet_ms','p1523_ufs_map_stats','p1523_ufs_read0','p1523_ufs_read1','p1523_ufs_read2','p1523_apfs_cursor','p1523_apfs_cursor_stats','p1523_cpu_wake0','p1523_cpu_wake1','p1523_cpu_wake2','p1523_cpu_wake3','p1523_cpu_wake4','p1523_cpu_wake5','p1523_cpu_wake6','p1523_cpu_wake7','p1527_revision','p1527_cooldown_stats','p1527_apfs_dir_private','p1527_apfs_dir_lib','p1526_revision','p1526_control_stats','p1525_revision','p1525_cooldown','p1525_cooldown_stats','p1525_cpu_task0','p1525_cpu_task1','p1525_cpu_task2','p1525_cpu_task3','p1525_cpu_task4','p1525_cpu_task5','p1525_cpu_task6','p1525_cpu_task7')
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
$script:ReadKeys+=@('p1545_revision','p1544_revision','p1543_revision','p1542_revision','p1542_gpu_stats','p1541_floor_abort','p1541_floor_auto_stats','p1541_disp_diag','p1541_disp_journal','p1541_worker_stats','p1541_revision','p1540_disp_trace','p1540_acpm_stats','p1540_floor_timing','p1540_revision','p1539_revision','p1539_gpu_stats','p1539_irq_stats','p1538_revision','p15371_revision','p15371_poster','p15371_wifi_stats','p15371_apfs_stats','p15371_apfs_qual2','p15371_apfs_qual3','p15371_irq_boot_window','p1537_revision','p1537_adaptive_stats','p1537_gpu_stats','p1537_irq_boot_stats','p1537_acpm_stats','p1536_revision','p1536_write_stats','p1535_revision','p1535_ufs_read0','p1534_revision','p1534_floor_detail','p1534_floor_io','p1534_apfs_lease_stats','p1533_revision','p1533_floor_stats','p1533_wifi_link','p1533_boot_info','p1532_revision','p1532_wifi_history','p1532_wifi_backend','p1532_ufs_display_stats','p1231_ufs_stats','p1531_revision','p1531_wifi_scan_shape','p1530_revision','p1530_var_ready','p1530_work_stats','p1530_temperature','p1530_wifi_scan_stats','p12712_var_sync','p1529_revision','p1529_var_coord','p1529_var_stats','p1529_apfs_stats','p1529_apfs_qual0','p1529_apfs_qual1')+@(0..7|ForEach-Object {'p1529_wake_name'+$_})+@('p1528_revision')+@(0..2|ForEach-Object {'p1528_ufs_read'+$_})+@(0..3|ForEach-Object {'p1528_ufs_wait'+$_})+@(0..7|ForEach-Object {'p1527_owner_page'+$_})+@('p12711_ro_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3')
$script:ReadKeys+=@(0..7|ForEach-Object {'p1532_wifi_row'+$_;'p1532_wifi_timing'+$_;'p1533_wifi_effective'+$_})
foreach($bin in 0..5){$script:ReadKeys+=@(0..7|ForEach-Object {'p1533_boot_task'+$bin+'_'+$_;'p1533_boot_name'+$bin+'_'+$_})}
$script:ReadKeys+=@(0..15|ForEach-Object {'p1545_provenance'+$_})
$script:ReadKeys+=@('p1544_hash_lease','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3','p1543_wake_window','p1543_wake_config','p1543_gpu_exec_stats','p1543_surface_stats','p127542_g2','p1277_g2','p1278_active_stats')+@(0..3|ForEach-Object {'p1543_gpu_owner'+$_})
function Test-WriteAllowed([string]$Name,[int]$Value){
    return ((($WakeGraphics -or $WakeGraphicsSuite) -and (($Name -eq 'p1543_wake_arm' -and ($Value -eq 1 -or ($Value -eq 2 -and ($WakeGraphicsSuite -or $WakeProfile -eq 'StaticHome')))) -or ($Name -eq 'p1544_hash_lease' -and $Value -in @(0,1)) -or ($Name -in @('p1277_g2','p127542_g2') -and $Value -in @(0,1)))) -or
        ($Name -eq 'p127147_mode' -and $Value -eq 2) -or
        ($Name -in @('p127148_rearm','p127148_auto') -and $Value -eq 1) -or
        ($Name -in @('p127148_wifi_backoff','p127148_touch_sense','p127148_abox_clocks','p127148_gov_window','p127149_present_wait','p127149_retry','p150_ufs_retry') -and $Value -in @(0,1)) -or
        ($Name -eq 'p152_cpu_retry' -and ($Value -in @(0,1) -or ($CpuRetryExtra -and $Value -eq 2))) -or
        ($Name -eq 'p1522_disp_hold' -and $Value -in @(400020,400060,410020,410060,420020,430005,440005)) -or
        ($Name -eq 'p1522_ufs_irq' -and $Value -in @(0,50,100,250)) -or
        ($Name -eq 'p1522_gl_timing_stride' -and $Value -in @(1,16,256)) -or
        ($Name -eq 'p12711_hash_policy' -and $Value -in @(0,1)) -or
        ($Name -eq 'p1523_ufs_quiet_ms' -and $Value -in @(750,1000,1500)) -or
        ($Name -eq 'p1523_apfs_cursor' -and $Value -in @(0,1,2,3)) -or
        ($Name -eq 'p1529_var_coord' -and $Value -in @(0,1)) -or
        ($Name -eq 'p1530_work_ctl' -and $Value -in @(0,1,2,3,4)) -or
        ($Name -eq 'p1530_work_ctl' -and $Value -eq 5 -and $UfsLowWrite) -or
        ($Name -eq 'p1533_floor_ctl' -and $Value -in @(0,1,2)) -or
        ($Name -eq 'p1537_adaptive' -and $AdaptiveSeconds -and !$AutoFloor -and $Value -in @(0,60,120,180)) -or
        ($Name -eq 'p1541_floor_auto' -and $AutoFloor -and ($Value -in @(0,180) -or ($FloorExtended -and $Value -eq 181) -or ($FloorQuiet -and $Value -eq 182) -or ($FloorFresh -and $Value -eq 183))) -or
        ($Name -eq 'p1537_gpu' -and $GpuAwakeSeconds -and $Value -in @(0,60,120)) -or
        ($Name -eq 'p1539_gpu_lease' -and $GpuLeaseSeconds -and ($Value -in @(0,300,600) -or ($GpuAdaptive -and $GpuLeaseSeconds -eq 600 -and $Value -eq 601))) -or
        ($Name -eq 'p1534_apfs_lease' -and $Value -in @(120,300)) -or
        ($Name -eq 'p15371_apfs_lease' -and $ExpandedApfs -and $Value -in @(120,300)) -or
        ($Name -eq 'p15371_poster' -and $PosterCacheSeconds -and $Value -in @(0,120,300)) -or
        ($Name -eq 'p15371_wifi_reuse' -and $WifiReuseSeconds -and $Value -in @(0,120)) -or
        ($Name -eq 'p1525_cooldown' -and $Value -in @(0,1,2)) -or
        ($Name -eq 'p9_touch_off_ms' -and $Value -in @(0,32)) -or
        ($Name -in @('p127147_board_probe','p127147_scanout_probe','p1271467_arm') -and $Value -eq 1) -or
        ($Name -eq 'p1278_panel_review' -and ($Value -in @(1,2,3) -or ($Value -eq 4 -and !$VisualReview))))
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
    $queued=$false;$progress=0;$lastProgressMs=$null;$maxGapMs=0;$progressTail=''
    do{
        $chunk=Read-Chunk;$buf+=$chunk;Assert-Thermal
        if($Name -eq 'p1522_disp_hold'){
            if(!$queued -and $buf -match ('usb: p1522 hold worker queued value='+$Value+';')){$queued=$true;Note 'Hold worker accepted; completion still required'}
            # Count complete heartbeat lines independently of the sliding ACK buffer.
            $progressTail+=$chunk
            $lastLf=$progressTail.LastIndexOf([char]10)
            if($lastLf -ge 0){
                $complete=$progressTail.Substring(0,$lastLf+1);$progressTail=$progressTail.Substring($lastLf+1)
                $n=[regex]::Matches($complete,('usb: p1523 hold worker running value='+$Value+';')).Count
                if($n){
                    $now=$clock.ElapsedMilliseconds
                    if($null -ne $lastProgressMs){$maxGapMs=[Math]::Max($maxGapMs,$now-$lastProgressMs)}
                    $lastProgressMs=$now;$progress+=$n
                    Note "Hold worker transport heartbeat (not clock proof) count=$progress elapsed_ms=$now max_gap_ms=$maxGapMs"
                }
            }
            if($progressTail.Length -gt 4096){$progressTail=$progressTail.Substring($progressTail.Length-4096)}
        }
        $r=Get-Reply $buf $Name ([string]$Value)
        if($r){
            if($r.Kind -eq 'ack'){Note "ACK $Name=$Value";return}
            throw "$Name refused: $($r.Value)"
        }
        if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
        Start-Sleep -Milliseconds 30
    }while($clock.ElapsedMilliseconds -lt $TimeoutMs)
    if($Name -eq 'p1522_disp_hold'){
        $gap=if($null -eq $lastProgressMs){$clock.ElapsedMilliseconds}else{$clock.ElapsedMilliseconds-$lastProgressMs}
        Note "Hold worker timeout evidence queued=$queued last_heartbeat_ms=$lastProgressMs silence_ms=$gap elapsed_ms=$($clock.ElapsedMilliseconds); rollback UNKNOWN; no further commands"
    }
    if($Name -in @('p15371_poster','p15371_wifi_reuse','p15371_apfs_lease','p1539_gpu_lease')){throw "UNCERTAIN $Name=${Value}: ACK missing; do not resend. Bounded lease expires automatically if accepted; restoration not confirmed. Reboot before another test."}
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
function Assert-Preflight($Rows,[int]$Prior=0,[switch]$AllowReviewedBlank){
    Assert-Value $Rows.p1527_revision 1527 'retained Rev15.2.7 revision'
    Assert-Value $Rows.p1528_revision 1528 'retained Rev15.2.8 revision'
    Assert-Value $Rows.p1529_revision 1529 'retained Rev15.2.9 revision'
    Assert-Value $Rows.p1545_revision 1545 'Rev15.2.25 revision'
    Assert-Value $Rows.p1544_revision 1544 'retained P1544 ABI'
    Assert-Value $Rows.p1543_revision 1543 'retained P1543 ABI'
    Assert-Value $Rows.p1542_revision 1542 'retained P1542 ABI'
    Assert-Value $Rows.p1541_revision 1541 'retained P1541 ABI'
    Assert-Value $Rows.p1540_revision 1540 'retained P1540 ABI'
    Assert-Value $Rows.p1539_revision 1539 'Rev15.2.19 revision'
    Assert-Value $Rows.p1538_revision 1538 'retained Rev15.2.18 revision'
    Assert-Value $Rows.p15371_revision 15371 'retained Rev15.2.17.1 revision'
    Assert-Value $Rows.p1537_revision 1537 'retained Rev15.2.17 revision'
    Assert-Value $Rows.p1536_revision 1536 'retained Rev15.2.16 revision'
    Assert-Value $Rows.p1535_revision 1535 'retained Rev15.2.15 revision'
    Assert-Value $Rows.p1534_revision 1534 'retained Rev15.2.14 revision'
    Assert-Value $Rows.p1533_revision 1533 'retained Rev15.2.13 revision'
    Assert-Value $Rows.p1532_revision 1532 'retained Rev15.2.12 revision'
    Assert-Value $Rows.p1531_revision 1531 'retained Rev15.2.11 revision'
    Assert-Value $Rows.p1530_revision 1530 'retained Rev15.2.10 revision'
    Assert-Value $Rows.p1526_revision 1526 'Rev15.2.6 revision'
    Assert-Value $Rows.p1525_revision 1525 'Rev15.2.5 revision'
    Assert-Value $Rows.p1524_revision 1524 'Rev15.2.4 revision'
    Assert-Value $Rows.p1523_revision 1523 'Rev15.2.3 revision'
    Assert-Value $Rows.p1522_revision 1522 'Rev15.2.2 baseline'
    Assert-Value $Rows.p1521_revision 1521 'Rev15.2.1 baseline'
    Assert-Value $Rows.p152_revision 152 'Rev15.2 baseline'
    Assert-Value $Rows.p150_revision 150 'baseline revision'
    Assert-Value $Rows.p127149_revision 149 'Rev149 baseline'
    Assert-Value $Rows.p127148_revision 148 'panel baseline revision'
    Assert-Value $Rows.p127147_revision 147 'baseline revision'
    $screen=Parse-Fields $Rows.p9_panel_stats
    if($AllowReviewedBlank -and $Prior -gt 0 -and $screen.display_requested -eq '0'){
        Assert-Fields $screen @{mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'reviewed ordinary blank'
    }else{Assert-ScreenOn $Rows.p9_panel_stats}
    Assert-Boot $Rows.p1273_boot_identity $Rows.p1273_boot_identity
    $id=[uint32]0
    if(![uint32]::TryParse($Rows.panel_id,[ref]$id) -or $id -notin @(0x910443,0x910453,0x910444)){throw 'Unsupported panel ID'}
    $rx=Parse-Fields $Rows.p1271462_rx_stats
    Assert-Fields $rx @{source=1;id=('{0:x6}' -f $id);id_reason=0;boot_vendor_skipped=1} 'ID'
    if($rx.attempts -notin @('1','2','3')){throw 'Invalid panel ID attempts'}
    $s=Parse-Fields $Rows.p127147_stats
    $attempted=[int]($Prior -gt 0)
    $hostReviews=Get-FieldNumber (Parse-Fields $Rows.p127148_panel_stats) 'host_reviews'
    if($hostReviews -gt $Prior){throw 'invalid host review count'}
    $optical=$Prior-$hostReviews
    Assert-Fields $s @{attempted=$attempted;armed=0;dcs28=$Prior;dcs29=$Prior;phase=0;clean=$Prior;visual_pass=$optical;visual_fail=0;fenced=0;review_pending=0;hardware_modes=0} 'Rev148 preflight'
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
# Infer the next cycle only from coherent live kernel witnesses, never from
# a local results.json or a guessed count. The kernel rearm remains authoritative.
function Get-ResumePrior($Rows,[switch]$FreshOnly,[switch]$AllowReviewedBlank){
    $p=Parse-Fields $Rows.p127148_panel_stats
    $n=Get-FieldNumber $p 'cycles'
    if($n -gt 63){throw 'Guarded cycle limit reached (64 per boot); no rearm'}
    if($FreshOnly -and $n -ne 0){throw 'FreshBootOnly: existing reviewed cycles; no rearm'}
    Assert-Preflight $Rows ([int]$n) -AllowReviewedBlank:$AllowReviewedBlank
    Assert-Fields (Parse-Fields $Rows.p152_disp_stats) @{fault=0;active=0;pending=0;persistent=0} 'park pulse idle'
    Assert-Fields (Parse-Fields $Rows.p1522_disp_hold_stats) @{fault=0;active=0;pending_ms=0;composite=0} 'park hold idle'
    $s=Parse-Fields $Rows.p127147_stats
    $g=Parse-Fields $Rows.p1271462_guard_stats
    $w=Parse-Fields $Rows.p1278_panel_stats
    $a=Parse-Fields $Rows.p127148_auto_stats
    $a2=Parse-Fields $Rows.p1277_auto_stats
    $review=Parse-Fields $Rows.p127144_panel_stats
    $panel=Parse-Fields $Rows.p1277_panel_stats
    Assert-Fields $g @{epoch=$n;parks=$n;adopts=$n;releases=$n;awake_abort_faults=0} 'cumulative guard'
    $hostReviews=Get-FieldNumber $p 'host_reviews'
    if($hostReviews -gt $n){throw 'Invalid host review count'}
    Assert-Fields $review @{host_clean=$n;visual_pass=($n-$hostReviews);visual_fail=0;post_active=0} 'cumulative review'
    # p1278_panel_stats.reviewed is a mode bitmask, not a count.
    # p127148_panel_stats.reviewed is the actual cumulative review count.
    Assert-Fields $w @{reviewed=$(if($n){4}else{0});reason=0;refusal=0;replays=0} 'cumulative panel witness'
    Assert-Fields $panel @{latch29=$n;fallback=0;sleep=0} 'cumulative latch'
    Assert-Fields $s @{sleep_in_attempts=0;sleep_out_attempts=0;decoder_attempts=0;replay_attempts=0;sleep_verified=0;brightness_updates=0;brightness_blocked=0} 'cumulative DCS'
    Assert-Fields (Parse-Fields $Rows.p1271462_rx_stats) @{rx_fenced=0;rx_reason=0} 'RX fence'
    Assert-Fields (Parse-Fields $Rows.p1271467_recovery_stats) @{reason=0;resync_fail=0;expired=0;rejected=0;consumed=$n} 'cumulative direct arm'
    $starts=Get-FieldNumber $a 'starts';$restores=Get-FieldNumber $a 'restores'
    if($starts -ne $restores -or $starts -gt $n){throw 'Auto Idle cumulative ownership not restored'}
    $stage=Get-FieldNumber $a 'stage'
    if($stage -gt 5){throw 'Invalid qualification stage'}
    Assert-Fields $a2 @{stage=$stage;permission=0} 'qualification identity'
    if((Get-FieldNumber $a2 'abox_driver_ok') -gt 1){throw 'Invalid ABOX witness'}
    if($n){
        Assert-Fields $s @{selector=2;mode=3;guard=1;post_result=1} 'reviewed guarded mode'
        Assert-Fields $w @{off_mode=3;off_verified=0} 'reviewed guarded witness'
        Assert-Fields $review @{post_result=1} 'reviewed post29'
        Assert-Fields $g @{end_frame=$g.start_frame;start_shadow=0;end_shadow=0;end_trig=$g.start_trig} 'reviewed retained frame'
        if((Get-FieldNumber $g 'samples') -lt 3 -or ([Convert]::ToUInt32($g.start_trig,16) -band 16) -eq 0){throw 'Missing guarded park proof'}
    }
    return [int]$n
}
function Get-TransportObservation($Before,$After,$Off){
    if(!$Before.ContainsKey('p150_transport_stats') -or !$After.ContainsKey('p150_transport_stats') -or
       !$Before.ContainsKey('p127149_transport_stats') -or !$After.ContainsKey('p127149_transport_stats')){return 'UNKNOWN'}
    foreach($set in @($Before,$After,$Off)){
        if($set.ContainsKey('p150_transport_stats')){
            $t=Parse-Fields $set.p150_transport_stats
            if((Get-FieldNumber $t 'uncertain') -ne 0){return 'UNCERTAIN'}
            Assert-Fields $t @{channel=0;write_allowed=0} 'transport authority'
        }
        if($set.ContainsKey('p127149_transport_stats')){
            $t=Parse-Fields $set.p127149_transport_stats
            if((Get-FieldNumber $t 'uncertain') -ne 0 -or (Get-FieldNumber $t 'timeouts') -ne 0){return 'UNCERTAIN'}
        }
    }
    if((Get-DeltaField $Before $After 'p150_transport_stats' 'answers') -gt 0){return 'CLEAN_OBSERVED'}
    return 'NOT_EXERCISED'
}
function Select-DispPulse($Stats,[int]$Stage,[bool]$Skip){
    if($Skip -or $Stage -lt 5){return 0}
    $d=Parse-Fields $Stats
    Assert-Fields $d @{fault=0;active=0;pending=0;persistent=0} 'park pilot preflight'
    if((Get-FieldNumber $d 'transport_uncertain') -ne 0){return 0}
    $q=Get-FieldNumber $d 'qual'
    if($q -notin @(0,1,3)){throw 'Unexpected DISP qualification bitmask'}
    # P1541 lost low/5s restore. Stock-only diagnosis: no pulse.
    return 0
}
# Pure sample check: repeated cached generation is never a second witness.
function Update-DispReady($Previous,[string]$Value,[switch]$Worker){
    $t=Parse-Fields $Value
    $ms=Get-FieldNumber $t 'sample_ms'
    $valid=Get-FieldNumber $t 'valid'
    $state=Get-FieldNumber $t 'state'
    $stop=Get-FieldNumber $t 'stop_reason'
    if($stop){throw 'Thermal stop in DISP wait'}
    if(!$valid -or ($state -ne 0 -and !($Worker -and $state -eq 2)) -or !$ms){return @{ms=0;count=0}}
    if($Previous.ms -and $ms -lt $Previous.ms){throw 'Thermal generation regressed'}
    if($ms -eq $Previous.ms){return $Previous}
    $n=if($Previous.ms -and ($ms-$Previous.ms) -le 3000){[Math]::Min(2,$Previous.count+1)}else{1}
    return @{ms=$ms;count=$n}
}
function Select-DispHold($Pulse,$Hold,[int]$Stage,[bool]$Skip,[int]$Seconds){
    if($Skip -or $Stage -lt 5){return 0}
    $p=Parse-Fields $Pulse;$h=Parse-Fields $Hold
    Assert-Fields $h @{fault=0;active=0;pending_ms=0;composite=0} 'park hold preflight'
    $q=Get-FieldNumber $h 'qual'
    if($q -notin @(0,1,3,7,15,31,63)){throw 'Noncontiguous DISP hold ladder'}
    return 0 # P1542: no low hold authority, including 200/5.
}
function Select-DispControl($Hold,[int]$Seconds,$Diag='version=1 qual=0 gate_closed=0 fault=0 scope=stock_only'){
    $h=Parse-Fields $Hold
    Assert-Fields $h @{fault=0;active=0;pending_ms=0;composite=0} 'control selection idle'
    $q=Get-FieldNumber $h 'qual';$stock=Get-FieldNumber $h 'stock_control';$worker=Get-FieldNumber $h 'worker_control'
    if($q -notin @(0,1,3,7,15,31,63)){throw 'Noncontiguous DISP hold ladder'}
    if($Seconds -lt 40){return 0} # Stock controls are independent of all low qualification.
    $d=Parse-Fields $Diag
    Assert-Fields $d @{version=1;gate_closed=0;fault=0;scope='stock_only'} 'stock diagnostic admission'
    $dq=Get-FieldNumber $d 'qual'
    if($dq -notin @(0,1,3,7)){throw 'Noncontiguous stock diagnostic qualification'}
    if(!($worker -band 1)){return 410020}
    if(!($stock -band 1)){return 400020}
    if($dq -eq 0){return 420020}
    if($dq -eq 1){return 430005}
    if($dq -eq 3){return 440005}
    return 0
}
function Wait-DispReady($Clock,[int]$Seconds,[string]$Dir,[int]$HoldSeconds=0,[switch]$Worker){
    $reserve=15+$HoldSeconds+$(if($HoldSeconds){3}else{0})
    $limit=[Math]::Min(35000, [Math]::Max(0,($Seconds-$reserve)*1000))
    $ready=@{ms=0;count=0}
    $n=0
    while($Clock.ElapsedMilliseconds -lt $limit){
        Assert-Thermal
        if(!$script:offSeen -or $script:wakeSeen){throw 'OFF witness lost during DISP wait'}
        $v=Read-Field 'p152_thermal_stats' 1 1500
        Add-Content -LiteralPath (Join-Path $Dir 'disp-admission.txt') -Encoding UTF8 -Value ("elapsed_ms="+$Clock.ElapsedMilliseconds+" "+$v)
        $n++
        $ready=Update-DispReady $ready $v -Worker:$Worker
        if($script:wakeSeen){throw 'Unexpected wake during DISP thermal read'}
        if($ready.count -ge 2 -and $Clock.ElapsedMilliseconds -lt $limit){
            Assert-Fields (Parse-Fields (Read-Field 'p127147_stats' 1 1500)) @{off_verified=1;guard=1;phase=2;fenced=0} 'deferred OFF witness'
            $owner=Parse-Fields (Read-Field 'p127148_auto_stats' 1 1500)
            Assert-Fields $owner @{owner=0;enabled=0;lease=0;fault=0} 'deferred owner'
            if(!$Worker){Assert-Value $owner.stage 5 'deferred stage'}
            if($script:wakeSeen){throw 'Unexpected wake before deferred pulse'}
            if($Clock.ElapsedMilliseconds -lt $limit){return @{ready=$true;reads=$n;elapsed_ms=$Clock.ElapsedMilliseconds}}
        }
        if($Clock.ElapsedMilliseconds -lt $limit){Pump ([int][Math]::Min(2000,($limit-$Clock.ElapsedMilliseconds)))}
    }
    return @{ready=$false;reads=$n;elapsed_ms=$Clock.ElapsedMilliseconds}
}
function Join-OwnerPages($Pages){
    $rows=@();$gen=$null
    foreach($i in 0..7){
        $k='p1527_owner_page'+$i
        if(!$Pages.ContainsKey($k)){continue}
        $p=Parse-Fields $Pages[$k]
        if($p.scope -ne 'live_identity_match' -or $p.page -ne [string]$i -or $p.gen -notmatch '^\d+$'){continue}
        if($null -eq $gen){$gen=$p.gen}elseif($gen -ne $p.gen){return 'version=1 scope=unavailable rows=-'}
        if($p.rows -ne '-'){$rows+=@($p.rows -split ',')}
    }
    if($null -eq $gen){return 'version=1 scope=unavailable rows=-'}
    return ('version=1 scope=live_identity_match rows='+$(if($rows.Count){$rows -join ','}else{'-'}))
}
function Get-CpuAbortEvidence([string]$Raw,[string]$OwnerNames){
    $names=@{};$n=Parse-Fields $OwnerNames
    foreach($row in ($n.rows -split ',')){if($row -match '^(\d+):(\d+):(.+)$'){$names[$Matches[1]+':'+$Matches[2]]=$Matches[3]}}
    $guards=@{};$seen=@{};$out=@()
    foreach($m in [regex]::Matches($Raw,'(?m)p12714-cpu-guard: ([^\r\n]+)|p127142-owner: ([^\r\n]+)')){
        if($m.Groups[1].Success){$v=Parse-Fields $m.Groups[1].Value;if(!$guards.ContainsKey($v.lease)){$guards[$v.lease]=$v};continue}
        $v=Parse-Fields $m.Groups[2].Value
        if(!$guards.ContainsKey($v.lease)){continue}
        $key=$v.lease+':'+$v.cpu+':'+$v.rank
        if($seen.ContainsKey($key)){continue};$seen[$key]=$true
        $identity=$v.pid+':'+$v.task
        $out+=[ordered]@{lease=$v.lease;at=$guards[$v.lease].at_ticks;cpu=$v.cpu;pid=$v.pid;tid=$v.tid;task=$v.task;name=$(if($names.ContainsKey($identity)){$names[$identity]}else{'?'});ticks=$v.ticks;scope='completed_recount_only'}
    }
    return $out
}
function Get-UfsOverlapEvidence([string]$Raw,[string]$OwnerNames){
    $names=@{}
    if($OwnerNames){
        $n=Parse-Fields $OwnerNames
        foreach($row in ($n.rows -split ',')){
            if($row -match '^(\d+):(\d+):(.+)$'){$names[($Matches[1]+':'+$Matches[2])]=$Matches[3]}
        }
    }
    $hits=@()
    foreach($m in [regex]::Matches($Raw,'(?m)p150-ufs-owner: ([^\r\n]+)')){
        $v=Parse-Fields $m.Groups[1].Value
        if($v.scope -ne 'native_submit_overlap'){continue}
        $at=Get-FieldNumber $v 'at';$begin=Get-FieldNumber $v 'begin';$end=Get-FieldNumber $v 'end'
        if($begin -gt $at -or $at -gt $end){continue}
        $identity=$v.pid+':'+$v.task
        $hits+= [ordered]@{lease=$v.lease;generation=$v.gen;pid=$v.pid;tid=$v.tid;task=$v.task;name=$(if($names.ContainsKey($identity)){$names[$identity]}else{'?'});op=$v.op;partition=$v.part;bytes=$v.bytes;begin_ticks=$begin;guard_ticks=$at;end_ticks=$end;error=$v.error;scope='completed_native_overlap_not_application_origin'}
    }
    return $hits
}
function Get-SuiteEvidence($Results,[string]$Profile,[bool]$SkipDisp=$false,[bool]$SkipHold=$false){
    $passed=@($Results | Where-Object {$_.status -eq 'pass' -and $_.kernelReview -eq 'confirmed'})
    $stage=@($passed | Where-Object {$_.module.stageQualified}).Count -gt 0
    $active=@($passed | Where-Object {$_.module.stageQualified -and $_.module.floor598_ms -gt 0 -and $_.module.presenterExercised}).Count -gt 0
    $fast=@($passed | Where-Object {$_.module.ufsFastStatus -eq 'EXERCISED'}).Count -gt 0
    $clean=@($passed | Where-Object {$_.module.transportStatus -eq 'CLEAN_OBSERVED'}).Count
    $uncertain=@($passed | Where-Object {$_.module.transportStatus -eq 'UNCERTAIN'}).Count -gt 0
    $unknown=@($passed | Where-Object {$_.module.transportStatus -eq 'UNKNOWN'}).Count -gt 0
    $all=$Results.Count -gt 0 -and $passed.Count -eq $Results.Count
    $answers=0
    foreach($r in $passed){if($null -ne $r.module.dvfs_answers){$answers+=$r.module.dvfs_answers}}
    # At least two newly observed clean cycles; not a claim of resolved root cause.
    $transport=if($uncertain){'UNCERTAIN'}elseif($unknown){'UNKNOWN'}elseif($clean -ge 2){'CLEAN_OBSERVED'}elseif($clean -eq 1){'LIMITED_CLEAN_OBSERVATION'}else{'NOT_EXERCISED'}
    $ufs=if($Profile -eq 'Rev152Control'){'SKIPPED'}elseif($fast){'EXERCISED'}elseif(@($passed|Where-Object {$_.module.ufsFastStatus -eq 'NOT_EXERCISED_THERMAL'}).Count){'NOT_EXERCISED_THERMAL'}else{'NOT_EXERCISED'}
    $cpu=@($passed | Where-Object {$_.module.cpuFastStatus -eq 'EXERCISED'}).Count -gt 0
    $disp=0;$hold=0
    foreach($r in $passed){if($null -ne $r.module.dispQual){$disp=[int]$r.module.dispQual};if($null -ne $r.module.dispHoldQual){$hold=[int]$r.module.dispHoldQual}}
    $skip=$SkipDisp -or $Profile -eq 'Rev152Control'
    $dispStatus=if($skip){'SKIPPED'}elseif($disp -eq 3){'PULSES_REVIEWED'}elseif($disp -eq 1){'200_REVIEWED'}else{'NOT_EXERCISED'}
    # Natural CPU/UFS bursts are optional evidence, not a reason to loop indefinitely.
    $holdStatus=if($skip -or $SkipHold){'SKIPPED'}elseif($hold -eq 63){'HOLDS_REVIEWED'}elseif($hold){'PARTIAL_REVIEWED'}else{'NOT_EXERCISED'}
    $done=$all -and $stage -and $active -and ($skip -or ($disp -eq 3 -and ($SkipHold -or $hold -eq 63))) -and $transport -eq 'CLEAN_OBSERVED'
    return [ordered]@{panelPass=($all -and @($passed|Where-Object {$_.visual -eq 'clean'}).Count -eq $passed.Count);hostPass=$all;visualObservedCycles=@($passed|Where-Object {$_.visual -eq 'clean'}).Count;observedReviewedCycles=$passed.Count;stageQualified=$stage;activeFloorObserved=$active;ufsFastStatus=$ufs;cpuFastStatus=$(if($Profile -eq 'Rev152Control'){'SKIPPED'}elseif($cpu){'EXERCISED'}else{'NOT_EXERCISED'});dispQual=$disp;dispStatus=$dispStatus;dispHoldQual=$hold;dispHoldStatus=$holdStatus;persistentDisp=0;transportStatus=$transport;transportCleanCycles=$clean;dvfsAnswersObserved=$answers;requestedEvidenceComplete=$done;rootCauseProven=$false}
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
    Assert-Fields (Parse-Fields $After.p127144_panel_stats) @{pending=1;fenced=0;post_active=0;post_result=1;host_clean=$count;visual_pass=(Get-FieldNumber (Parse-Fields $Before.p127147_stats) 'visual_pass');visual_fail=0} 'post29'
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
function Test-PowerPrecondition([string]$Phase,$Screen,$Panel,[bool]$OffSeen,[bool]$WakeSeen){
    if($Phase -eq 'off'){
        if($OffSeen -or $WakeSeen){throw 'Unexpected earlier display transition; do not toggle'}
        Assert-Fields $Screen @{display_requested=1;panel_asleep=0;panel_ready=1} 'power OFF'
        Assert-Fields $Panel @{selector=2;armed=1;attempted=0;fenced=0} 'armed guarded OFF'
    }elseif($Phase -eq 'wake'){
        if(!$OffSeen -or $WakeSeen){throw 'OFF witness absent or already awake; do not toggle'}
        Assert-Fields $Screen @{display_requested=0} 'power wake'
        Assert-Fields $Panel @{selector=2;guard=1;off_verified=1;phase=2;fenced=0} 'guarded wake'
    }else{throw 'Unknown power phase'}
}
function Get-ButtonReply([string]$Text){
    # USB console and userland logs share one serial stream. A complete
    # reply can begin mid-line (observed backboardd "pockeusb: button:").
    # Require the exact reply and terminating newline, not line-start.
    # Refusal wins if both markers are present; phase checks remain mandatory.
    if($Text -cmatch 'usb: button: (?:a touch or a press is under way|no thread for it)[\r\n]'){return 'error'}
    if($Text -cmatch 'usb: button: pressed and let go[\r\n]'){return 'ack'}
    return ''
}
# Ordinary navigation only. No credential entry, no retry on missing ACK.
function Send-NavigationOnce([string]$Button,[string]$Purpose){
    if($Button -notin @('lock','home')){throw 'Invalid navigation button'}
    if($script:navSent.ContainsKey($Purpose)){throw "Navigation already attempted: $Purpose"}
    [void](Read-Chunk);Assert-Thermal
    $script:navSent[$Purpose]=$true
    Note "AUTO NAV $Purpose : one button $Button"
    $script:sp.Write("button $Button"+[char]10)
    $clock=[Diagnostics.Stopwatch]::StartNew();$buf=''
    do{
        $buf+=Read-Chunk;Assert-Thermal
        $reply=Get-ButtonReply $buf
        if($reply -eq 'ack'){Note "AUTO NAV $Purpose release ACK";return}
        if($reply -eq 'error'){throw "Navigation $Purpose refused; no retry"}
        if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
        Start-Sleep -Milliseconds 30
    }while($clock.ElapsedMilliseconds -lt 3000)
    throw "Navigation $Purpose outcome uncertain; no retry"
}
function Invoke-ReviewedHome([string]$Purpose){
    $p=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
    if($p.display_requested -eq '0'){
        Assert-Fields $p @{mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary blank before Home'
        return 'SKIPPED_IOS_BLANK'
    }
    Assert-Fields $p @{display_requested=1;panel_asleep=0;panel_ready=1} 'Home navigation'
    Send-NavigationOnce 'home' $Purpose
    return 'ONE_NORMAL_HOME_ACK'
}
function Restore-ReviewedAwake($Rows,[string]$Purpose){
    # Only a fully closed, restored, unarmed cycle may use ordinary wake.
    # This is NOT a retry of the guarded wake. All original guards remain.
    $prior=Get-ResumePrior $Rows -AllowReviewedBlank
    $p=Parse-Fields $Rows.p9_panel_stats
    if($p.display_requested -eq '1'){return $prior}
    if(!$prior){throw 'Cannot wake an unqualified boot automatically'}
    Assert-Fields (Parse-Fields $Rows.p152_disp_stats) @{pending=0;active=0;fault=0;persistent=0;transport_uncertain=0} 'ordinary wake clock pilot fully restored'
    Assert-Fields (Parse-Fields $Rows.p1522_disp_hold_stats) @{pending_ms=0;active=0;fault=0;composite=0} 'ordinary wake hold fully restored'
    Assert-Boot $Rows.p1273_boot_identity (Read-Field 'p1273_boot_identity' 1 1500)
    Assert-Fields (Parse-Fields (Read-Field 'p127148_panel_stats' 1 1500)) @{cycles=$prior;reviewed=$prior;attempted=1;armed=0;pending=0;fenced=0} 'ordinary wake closed'
    Assert-Fields (Parse-Fields (Read-Field 'p127148_auto_stats' 1 1500)) @{owner=0;enabled=0;lease=0;timeout=0;fault=0} 'ordinary wake owner'
    Assert-Fields (Parse-Fields (Read-Field 'p152_disp_stats' 1 1500)) @{pending=0;active=0;fault=0;persistent=0;transport_uncertain=0} 'ordinary wake live clock restore'
    Assert-Fields (Parse-Fields (Read-Field 'p1522_disp_hold_stats' 1 1500)) @{pending_ms=0;active=0;fault=0;composite=0} 'ordinary wake live hold restore'
    $live=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
    if($live.display_requested -eq '1'){Assert-Fields $live @{mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary wake already on';return $prior}
    Assert-Fields $live @{mode=0;display_requested=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary wake live'
    Send-NavigationOnce 'lock' "$Purpose-wake"
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        $p=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
        if($p.display_requested -eq '1'){
            Assert-Fields $p @{mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary wake ready'
            if((Invoke-ReviewedHome "$Purpose-home") -ne 'ONE_NORMAL_HOME_ACK'){throw 'Ordinary wake blanked before Home; no second toggle'}
            return $prior
        }
        Pump 100
    }while($clock.ElapsedMilliseconds -lt 4000)
    throw 'Ordinary wake not observed; no second toggle'
}
function Test-PosterWindowComplete($Evidence){
    return $Evidence.homeNavigation -eq 'ONE_NORMAL_HOME_ACK' -and $Evidence.wakeWindow.status -eq 'OBSERVED_ON' -and $Evidence.posterRollback -eq 'READBACK_CONFIRMED'
}
function Observe-WakeWindow([int]$Seconds){
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        $p=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
        if($p.display_requested -eq '0'){
            Assert-Fields $p @{mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'postreview ordinary blank'
            return @{status='TRUNCATED_IOS_BLANK';observed_ms=$clock.ElapsedMilliseconds;requested_ms=$Seconds*1000}
        }
        Assert-Fields $p @{mode=0;panel_sleep=0;display_requested=1;panel_asleep=0;panel_ready=1} 'wake workload'
        if($clock.ElapsedMilliseconds -ge $Seconds*1000){
            return @{status='OBSERVED_ON';observed_ms=$clock.ElapsedMilliseconds;requested_ms=$Seconds*1000}
        }
        Pump ([int][Math]::Max(0,[Math]::Min(1000,($Seconds*1000-$clock.ElapsedMilliseconds))))
    }while($true)
}
function Send-PowerOnce([string]$Phase){
    if($script:powerSent.ContainsKey($Phase)){throw "Power $Phase already attempted; do not repeat"}
    $screen=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
    $panel=Parse-Fields (Read-Field 'p127147_stats' 1 1500)
    Test-PowerPrecondition $Phase $screen $panel $script:offSeen $script:wakeSeen
    [void](Read-Chunk);Assert-Thermal
    if(($Phase -eq 'off' -and $script:offSeen) -or $script:wakeSeen){throw 'Display changed before command; stop without toggle'}
    $script:powerSent[$Phase]=$true
    Note "AUTO POWER ${Phase}: one USB button lock event"
    $script:sp.Write("button lock"+[char]10)
    $clock=[Diagnostics.Stopwatch]::StartNew();$buf=''
    do{
        $buf+=Read-Chunk;Assert-Thermal
        $reply=Get-ButtonReply $buf
        if($reply -eq 'ack'){Note "AUTO POWER $Phase release ACK";return}
        if($reply -eq 'error'){throw "USB button $Phase refused; do not repeat"}
        if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
        Start-Sleep -Milliseconds 30
    }while($clock.ElapsedMilliseconds -lt 3000)
    throw "USB button $Phase outcome uncertain; no retry or automatic recovery"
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
function Get-DeltaField($Before,$After,[string]$Name,[string]$Key){
    if(!$Before.ContainsKey($Name) -or !$After.ContainsKey($Name)){return $null}
    $a=Get-FieldNumber (Parse-Fields $Before[$Name]) $Key
    $b=Get-FieldNumber (Parse-Fields $After[$Name]) $Key
    if($b -lt $a){throw "counter regressed: $Name.$Key"}
    return $b-$a
}
function Configure-Profile([string]$Profile,[string]$Dir,[int]$Stage){
    $composite=$Profile -eq 'Rev152Composite' -or ($Profile -eq 'Rev152' -and $Stage -ge 5)
    $values=[ordered]@{p127149_present_wait=1;p127149_retry=0;p152_cpu_retry=$(if($Profile -eq 'Rev152Control'){0}elseif($CpuRetryExtra -and $Stage -ge 5){2}else{1});p150_ufs_retry=[int]($Profile -ne 'Rev152Control');p127148_abox_clocks=[int]$composite;p127148_wifi_backoff=[int]$composite;p127148_touch_sense=0;p127148_gov_window=0;p9_touch_off_ms=$(if($composite){32}else{0})}
    foreach($k in $values.Keys){
        if((Read-Field $k) -ne [string]$values[$k]){Set-Once $k $values[$k]}
        Assert-Value (Read-Field $k) $values[$k] $k
    }
    $values|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $Dir 'profile.json') -Encoding UTF8
}
function Get-ExperimentProfile([int]$IrqSpin,[int]$TimingStride,[switch]$Exact,[int]$QuietMs=1500,[switch]$Cursor,[int]$CooldownMode=0,[switch]$Qualified,[switch]$Coord){
    $cursorMode=if($Qualified){3}elseif($Cursor){2}else{0}
    return [ordered]@{p1522_ufs_irq=$IrqSpin;p1522_gl_timing_stride=$TimingStride;p12711_hash_policy=[int]([bool]$Exact);p1523_ufs_quiet_ms=$QuietMs;p1523_apfs_cursor=$cursorMode;p1525_cooldown=$CooldownMode;p1529_var_coord=[int]([bool]$Coord)}
}
function Get-ReadFingerprints([string]$File){
    $out=@()
    for($i=0;$i -lt 3;$i++){
        Assert-Thermal
        $v=Read-Field ('p1523_ufs_read'+$i) 1 5000
        $p=Parse-Fields $v
        Assert-Fields $p @{version=1;slot=$i;bytes=16384} 'SYSTEM read sentinel'
        [void](Get-FieldNumber $p 'part');[void](Get-FieldNumber $p 'offset')
        if($p.hash -cnotmatch '^[0-9a-f]{16}$'){throw 'Invalid fingerprint'}
        $out+=$v
    }
    $out|Set-Content -LiteralPath $File -Encoding UTF8
    return $out
}
function Assert-ReadFingerprints($A,$B){
    Assert-Value @($A).Count 3 'reference fingerprints'
    Assert-Value @($B).Count 3 'candidate fingerprints'
    for($i=0;$i -lt 3;$i++){Assert-Value $B[$i] $A[$i] "SYSTEM sample $i"}
}
# Equal, bounded SYSTEM reads; compare content identity, not elapsed time.
# Each leg uses the same 20 rounds of three 16KiB reads, all screen ON.
function Get-TimedReadWindow([string]$File,$Fingerprints,[int]$Spin,[switch]$AwakeGuard){
    Assert-Value (Read-Field 'p1522_ufs_irq') $Spin 'read window mode'
    $index=@{0=0;50=1;100=2;250=3}[$Spin]
    $node='p1528_ufs_wait'+$index
    $before=Parse-Fields (Read-Field $node)
    $rows=@()
    for($round=1;$round -le 20;$round++){
        if($AwakeGuard -and (($round-1)%5 -eq 0)){
            Assert-ScreenOn (Read-Field 'p9_panel_stats')
            $temp=Parse-Fields (Read-Field 'p1530_temperature')
            if(!(Test-WorkHeadroom $temp)){
                $partial=[ordered]@{status='NOT_EXERCISED_HEADROOM';mode=$Spin;rows=$rows;temperature=$temp;scope='partial_no_ABA_claim'}
                $partial|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $File -Encoding UTF8
                return $partial
            }
        }
        for($slot=0;$slot -lt 3;$slot++){
            Assert-Thermal
            $v=Parse-Fields (Read-Field ('p1528_ufs_read'+$slot) 1 5000)
            Assert-Fields $v @{version=2;slot=$slot;bytes=16384} 'timed SYSTEM sentinel'
            $ref=Parse-Fields $Fingerprints[$slot]
            foreach($k in @('part','slot','offset','bytes','hash')){Assert-Value $v[$k] $ref[$k] "timed SYSTEM $slot $k"}
            [void](Get-FieldNumber $v 'read_us')
            $v['round']=$round;$rows+=$v
        }
    }
    $after=Parse-Fields (Read-Field $node)
    Assert-Value (Read-Field 'p1522_ufs_irq') $Spin 'read window mode retained'
    $delta=Get-WaitHistogramDelta $before $after $Spin
    if($delta.errors -gt 0 -or $delta.transition -gt 0){throw 'UFS read window observed completion error or mode transition'}
    $report=[ordered]@{status='PASS';mode=$Spin;rows=$rows;waitHistogram=$delta;scope='same_fixed_read_requests; histogram_includes_concurrent_io'}
    $report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $File -Encoding UTF8
    return $report
}
function Get-WaitHistogramDelta($A,$B,[int]$Spin){
    Assert-Fields $A @{version=1;mode=$Spin;scope='hc_wait_observation'} 'wait histogram before'
    Assert-Fields $B @{version=1;mode=$Spin;scope='hc_wait_observation'} 'wait histogram after'
    $x=@($A.bins -split ',');$y=@($B.bins -split ',')
    if($x.Count -ne 8 -or $y.Count -ne 8){throw 'Invalid wait histogram'}
    $d=@();$sum=0L
    for($i=0;$i -lt 8;$i++){
        if($x[$i] -notmatch '^\d+$' -or $y[$i] -notmatch '^\d+$' -or [uint64]$y[$i] -lt [uint64]$x[$i]){throw 'Invalid or regressed wait bin'}
        $v=[uint64]$y[$i]-[uint64]$x[$i];$d+=$v;$sum+=$v
    }
    $errors=Get-FieldNumber $A 'errors';$afterErrors=Get-FieldNumber $B 'errors'
    $trans=Get-FieldNumber $A 'transition';$afterTrans=Get-FieldNumber $B 'transition'
    if($afterErrors -lt $errors -or $afterTrans -lt $trans){throw 'Wait error counter regressed'}
    $bounds=@(50,100,250,500,1000,2000,10000,'>10000')
    $p95=$null;$p99=$null;$seen=0L
    if($sum -gt 0){
        for($i=0;$i -lt 8;$i++){$seen+=$d[$i];if($null -eq $p95 -and $seen -ge [Math]::Ceiling($sum*.95)){$p95=$bounds[$i]};if($null -eq $p99 -and $seen -ge [Math]::Ceiling($sum*.99)){$p99=$bounds[$i]}}
    }
    return [ordered]@{mode=$Spin;bins=$d;boundsUs=$bounds;count=$sum;p95UpperUs=$p95;p99UpperUs=$p99;errors=($afterErrors-$errors);transition=($afterTrans-$trans)}
}
function Get-ReadWindowSummary($BeforeWindow,$CandidateWindow,$AfterWindow){
    $windows=@($BeforeWindow,$CandidateWindow,$AfterWindow)
    foreach($window in $windows){
        if(@($window.rows).Count -ne 60 -or !$window.waitHistogram){throw 'Incomplete fixed read window or histogram'}
        Assert-Value $window.waitHistogram.errors 0 'wait error'
        Assert-Value $window.waitHistogram.transition 0 'wait transition'
        if(@($window.waitHistogram.bins).Count -ne 8 -or $window.waitHistogram.count -lt 60){throw 'Incomplete wait histogram'}
    }
    Assert-Value $BeforeWindow.mode 0 'stock before mode';Assert-Value $AfterWindow.mode 0 'stock after mode'
    if($CandidateWindow.mode -notin @(50,100,250)){throw 'Invalid candidate mode'}
    foreach($window in $windows){Assert-Value $window.waitHistogram.mode $window.mode 'histogram mode'}
    $beforeTimes=@($BeforeWindow.rows|ForEach-Object {[double]$_.read_us}|Sort-Object)
    $candidateTimes=@($CandidateWindow.rows|ForEach-Object {[double]$_.read_us}|Sort-Object)
    $afterTimes=@($AfterWindow.rows|ForEach-Object {[double]$_.read_us}|Sort-Object)
    $rank=[int][Math]::Ceiling(60*.95)-1
    return [ordered]@{samplesPerLeg=60;bytesPerLeg=(60*16384);stockBeforeMedianUs=(Get-Median $beforeTimes);candidateMedianUs=(Get-Median $candidateTimes);stockAfterMedianUs=(Get-Median $afterTimes);stockBeforeP95Us=$beforeTimes[$rank];candidateP95Us=$candidateTimes[$rank];stockAfterP95Us=$afterTimes[$rank];histograms=@($BeforeWindow.waitHistogram,$CandidateWindow.waitHistogram,$AfterWindow.waitHistogram);scope='sampled_same_read_requests_not_matched_background_or_write_integrity'}
}
function Get-IntegratedPlan([bool]$Irq,[bool]$Worker=$false,[bool]$Scratch=$false,[bool]$WithVarCoord=$false){
    # Avoid repeating already closed stock-DISP, GL exact and 750ms retry
    # experiments by default. Two independently restored planned-flush trials.
    $out=@([pscustomobject]@{name='A0-stock';kind='stock';args=@()})
    if($WithVarCoord){foreach($p in @(
        @{name='B0-varcoord';kind='varcoord';args=@('-VarCoord')},
        @{name='B0-varcoord-repeat';kind='varcoord';args=@('-VarCoord')}
    )){
        $out+=[pscustomobject]$p
        $out+=[pscustomobject]@{name=('A'+$out.Count+'-stock');kind='stock';args=@()}
    }
    }else{$out+=[pscustomobject]@{name='A1-stock';kind='stock';args=@()}}
    # APFS/IRQ A/B/A are independent awake workloads before OFF trials.
    if($Worker){
        $out+=[pscustomobject]@{name='C1-worker20';kind='worker';args=@('-WorkerOnly','-StockHoldSeconds','20')}
        $out+=[pscustomobject]@{name='C2-worker60';kind='worker';args=@('-WorkerOnly','-StockHoldSeconds','60')}
    }
    return $out
}
# Fixed workloads run in a separate child claimed by var_sync after flush.
# A ticket/exit alone is not evidence: require all per-operation rows.
function Get-FixedWorkRows([string]$Raw,[int]$Ticket,[int]$Command){
    $rows=@();$seen=@{}
    $prefix=if($Command -le 2){'p1530-apfs-user:'}else{'p1529-ufs-verify:'}
    $mode=switch($Command){1{0}2{3}3{0}4{100}default{throw 'bad fixed workload command'}}
    foreach($m in [regex]::Matches($Raw,([regex]::Escape($prefix)+' ticket='+$Ticket+' mode='+$mode+' [^\r\n]+'))){
        $x=Parse-Fields $m.Value
        if(!$x.ContainsKey('round')){continue}
        $round=Get-FieldNumber $x 'round'
        if($Command -le 2){
            $slot=Get-FieldNumber $x 'slot'
            if($slot -gt 1 -or $round -lt 1 -or $round -gt 3 -or (Get-FieldNumber $x 'entries') -lt 128 -or $x.hash -notmatch '^[0-9a-f]{16}$'){throw 'invalid APFS userland row'}
            foreach($k in @('ino','dev','us')){[void](Get-FieldNumber $x $k)}
            $key="$slot/$round"
        }else{
            if($round -lt 1 -or $round -gt 32){throw 'scratch round out of range'}
            Assert-Fields $x @{bytes=16384;match=1} 'scratch content'
            foreach($k in @('write_us','flush_us','read_us')){[void](Get-FieldNumber $x $k)}
            $key=[string]$round
        }
        if($seen.ContainsKey($key)){throw 'duplicate fixed workload row'}
        $seen[$key]=1;$rows+=$x
    }
    $expected=if($Command -le 2){6}else{32}
    Assert-Value $rows.Count $expected 'fixed workload row count'
    $final=if($Command -le 2){' complete=6 result=PASS scope=normal_userland_readdir'}else{' completed=32 expected=32 result=PASS scope=scratch_file_fullfsync_reopen_not_power_loss'}
    if($Raw -notmatch ([regex]::Escape("$prefix ticket=$Ticket mode=$mode$final")+'[\r\n]')){throw 'fixed workload child result missing'}
    if($Raw -notmatch ('p1530-work: ticket='+$Ticket+' exit=PASS[\r\n]')){throw 'fixed workload exit witness missing'}
    return $rows
}
function Test-WorkHeadroom($T){
    return $T.valid -eq '1' -and $T.state -in @('0','1','2') -and
        $T.sample -match '^[1-9]\d*$' -and [int]$T.big -ge 0 -and [int]$T.big -lt 65000 -and
        [int]$T.little -ge 0 -and [int]$T.little -lt 64000 -and [int]$T.gpu -ge 0 -and [int]$T.gpu -lt 66000 -and
        [int]$T.battery -gt 0 -and [int]$T.battery -lt 43
}
function Get-CoolAdmission {
    # Read-only polling, fixed total wait budget per awake session.
    # A cool sample is never an excuse to bypass the kernel claim guard.
    $budget=if($null -eq $script:coolRemainingMs){1000*$CoolWaitSeconds}else{$script:coolRemainingMs}
    $clock=[Diagnostics.Stopwatch]::StartNew();$rows=@();$previous=$null;$ok=$false;$nextNote=0
    do{
        Assert-ScreenOn (Read-Field 'p9_panel_stats')
        $sample=Parse-Fields (Read-Field 'p1530_temperature')
        $rows+=@($sample)
        if(($CoolQualification -or $ApfsUseSeconds) -and $clock.ElapsedMilliseconds -ge $nextNote){Note "Cool admission: BIG=$($sample.big) LITTLE=$($sample.little) GPU=$($sample.gpu) remaining_ms=$([Math]::Max(0,$budget-$clock.ElapsedMilliseconds))";$nextNote=$clock.ElapsedMilliseconds+10000}
        if((Test-WorkHeadroom $sample) -and $previous -and (Test-WorkHeadroom $previous) -and [uint64]$sample.sample -gt [uint64]$previous.sample){$ok=$true;break}
        $previous=$sample
        if($clock.ElapsedMilliseconds -ge $budget -and ($rows.Count -ge 2 -or !(Test-WorkHeadroom $sample))){break}
        Pump 2200;Assert-Thermal
    }while($rows.Count -lt 84)
    $script:coolRemainingMs=[Math]::Max(0,$budget-$clock.ElapsedMilliseconds)
    return [ordered]@{ready=$ok;reason=$(if($ok){'TWO_FRESH_SAMPLES'}else{'HEADROOM_OR_SAMPLE_NOT_NEW'});first=$rows[0];second=$rows[-1];samples=$rows;elapsedMs=$clock.ElapsedMilliseconds;remainingMs=$script:coolRemainingMs}
}
function Test-PreclaimCancelled($State,[int]$Ticket,[int]$Command){
    if($State.state -ne '5'){return $false}
    Assert-Fields $State @{ticket=$Ticket;cmd=$Command;claimed=0} 'preclaim cancellation'
    if($State.reason -notin @('1','2','3','4','6','7') -or (Get-FieldNumber $State 'queued') -eq 0 -or
        (Get-FieldNumber $State 'terminal') -lt (Get-FieldNumber $State 'queued')){throw 'Unproven preclaim cancellation'}
    return $true
}
function Run-FixedWork([int]$Command,[string]$Dir,[string]$Leg){
    Assert-ScreenOn (Read-Field 'p9_panel_stats')
    $prior=Parse-Fields (Read-Field 'p1530_work_stats')
    if($prior.state -in @('1','2')){throw 'Previous fixed workload unresolved'}
    $admission=Get-CoolAdmission
    $prior=Parse-Fields (Read-Field 'p1530_work_stats')
    if($prior.state -in @('1','2')){throw 'Previous fixed workload unresolved after wait'}
    if($prior.ready -ne '1' -or !$admission.ready){
        $report=[ordered]@{status='NOT_EXERCISED_THERMAL_OR_OWNERSHIP';command=$Command;leg=$Leg;gate=$prior;admission=$admission}
        $report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $Dir ('work-'+$Leg+'.json')) -Encoding UTF8
        return $report
    }
    $ticket=([int][Math]::Floor(([int]$prior.ticket)/8)+1)*8+$Command
    $startTemp=Parse-Fields (Read-Field 'p1530_temperature')
    $apfsBefore=Parse-Fields (Read-Field 'p1529_apfs_stats')
    Set-Once 'p1530_work_ctl' $Command
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        Pump 700;Assert-Thermal
        $state=Parse-Fields (Read-Field 'p1530_work_stats')
        Assert-Fields $state @{ticket=$ticket;cmd=$Command} 'fixed workload identity'
        if(Test-PreclaimCancelled $state $ticket $Command){
            $report=[ordered]@{status='NOT_EXERCISED_PRECLAIM_CANCELLED';ticket=$ticket;command=$Command;leg=$Leg;state=$state;admission=$admission}
            $report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $Dir ('work-'+$Leg+'.json')) -Encoding UTF8
            return $report
        }
        if($state.state -eq '4'){throw "Fixed workload $ticket claimed child failed; no repeat"}
        if($state.state -eq '3'){break}
        if($state.state -notin @('1','2')){throw 'Fixed workload lost state'}
    }while($clock.ElapsedMilliseconds -lt 45000)
    Assert-Value $state.state 3 'fixed workload completion; stop on unresolved child'
    if((Get-FieldNumber $state 'claimed') -eq 0 -or (Get-FieldNumber $state 'terminal') -lt (Get-FieldNumber $state 'claimed')){throw 'Missing claimed completion witness'}
    Pump 300
    $raw=Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw
    $rows=@(Get-FixedWorkRows $raw $ticket $Command)
    $apfsAfter=Parse-Fields (Read-Field 'p1529_apfs_stats')
    $normalDelta=(Get-FieldNumber $apfsAfter 'normal_hits')-(Get-FieldNumber $apfsBefore 'normal_hits')
    if($normalDelta -lt 0){throw 'APFS normal hit counter regressed'}
    $report=[ordered]@{status='PASS';ticket=$ticket;command=$Command;leg=$Leg;rows=$rows;normalHits=$normalDelta;temperatureStart=$startTemp;temperatureEnd=(Parse-Fields (Read-Field 'p1530_temperature'))}
    $report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $Dir ('work-'+$Leg+'.json')) -Encoding UTF8
    return $report
}
function Assert-UserDirMatch($Stock,$Other){
    if($Stock.status -ne 'PASS' -or $Other.status -ne 'PASS'){return}
    foreach($r in $Stock.rows){
        $hits=@($Other.rows|Where-Object {$_.slot -eq $r.slot -and $_.round -eq $r.round})
        Assert-Value $hits.Count 1 'userland dir row identity'
        foreach($k in @('entries','hash','ino','dev')){Assert-Value $hits[0][$k] $r[$k] "userland dir $k"}
    }
}
function Get-FixedWorkSummary($BeforeWork,$CandidateWork,$AfterWork,[bool]$Apfs){
    if(!$BeforeWork -or !$CandidateWork -or !$AfterWork -or $BeforeWork.status -ne 'PASS' -or $CandidateWork.status -ne 'PASS' -or $AfterWork.status -ne 'PASS'){return [ordered]@{status='NOT_EXERCISED_ALL_LEGS'}}
    if($Apfs){
        Assert-UserDirMatch $BeforeWork $CandidateWork;Assert-UserDirMatch $BeforeWork $AfterWork
        $timings=@()
        foreach($slot in 0..1){
            $timings+=[ordered]@{slot=$slot;beforeMedianUs=(Get-Median @($BeforeWork.rows|Where-Object {$_.slot -eq [string]$slot}|ForEach-Object {[double]$_.us}));candidateMedianUs=(Get-Median @($CandidateWork.rows|Where-Object {$_.slot -eq [string]$slot}|ForEach-Object {[double]$_.us}));afterMedianUs=(Get-Median @($AfterWork.rows|Where-Object {$_.slot -eq [string]$slot}|ForEach-Object {[double]$_.us}))}
        }
        $verdict=if($CandidateWork.normalHits -gt 0 -and $BeforeWork.normalHits -eq 0 -and $AfterWork.normalHits -eq 0){'OBSERVED_NORMAL_USERLAND_HITS'}else{'MATCHED_NO_NORMAL_HIT'}
        return [ordered]@{status=$verdict;normalHits=$CandidateWork.normalHits;timings=$timings;scope='normal_userland_readdir_window_not_general_workload';tickets=@($BeforeWork.ticket,$CandidateWork.ticket,$AfterWork.ticket)}
    }
    $timings=@()
    foreach($k in @('write_us','flush_us','read_us')){
        $timings+=[ordered]@{metric=$k;beforeMedianUs=(Get-Median @($BeforeWork.rows|ForEach-Object {[double]$_[$k]}));candidateMedianUs=(Get-Median @($CandidateWork.rows|ForEach-Object {[double]$_[$k]}));afterMedianUs=(Get-Median @($AfterWork.rows|ForEach-Object {[double]$_[$k]}))}
    }
    return [ordered]@{status='OBSERVED_SCRATCH_ABA_MATCH';timings=$timings;roundsPerLeg=32;bytesPerRound=16384;tickets=@($BeforeWork.ticket,$CandidateWork.ticket,$AfterWork.ticket);scope='scratch_file_not_power_loss_or_matched_background'}
}
function Get-VarHintEvidence([string]$Raw,$Module){
    $rows=@()
    foreach($m in [regex]::Matches($Raw,'p127142-var:[^\r\n]*\bcoord=([12]) coord_errno=(\d+) hint_ticks=(\d+)[\r\n]')){
        $rows+=[ordered]@{accepted=($m.Groups[1].Value -eq '1');errno=[int]$m.Groups[2].Value;ticks=[uint64]$m.Groups[3].Value}
    }
    if($Module.varCoordHints -gt 24 -or $Module.varCoordStops -gt 2 -or $Module.varCoordEntries -gt ($rows.Count+1)){throw 'P1530 unbounded hint entries'}
    Assert-Value $Module.varCoordHints ($Module.varCoordStops+$Module.varCoordRefused) 'bounded hint result accounting'
    Assert-Value $Module.varCoordEntries ($Module.varCoordHints+$Module.varCoordBusy+$Module.varCoordRate+$Module.varCoordExhausted) 'hint entry accounting'
    $accepted=@($rows|Where-Object {$_.accepted}).Count
    if($accepted -ne $Module.varCoordStops -or $rows.Count -ne $Module.varCoordEntries){return [ordered]@{status='INCOMPLETE_USERLAND_JOIN';calls=$rows.Count;kernelEntries=$Module.varCoordEntries;accepted=$accepted;rows=$rows}}
    return [ordered]@{status='BOUNDED_EXACT';calls=$rows.Count;kernelEntries=$Module.varCoordEntries;accepted=$accepted;rows=$rows}
}
function Get-WakeNameSummary($Tasks,$Names){
    $ticks=@{};$total=0L;$dropped=0L;$omitted=0L;$banks=0;$unmatched=0
    foreach($bank in $Tasks){
        if($bank.valid -ne '1' -or $bank.deadline_reached -ne '1'){continue}
        $match=@($Names|Where-Object {$_.valid -eq '1' -and $_.cpu -eq $bank.cpu -and $_.gen -eq $bank.gen -and $_.scope -eq 'live_identity_match'})
        $map=@{}
        if($match.Count -eq 1){foreach($s in ($match[0].rows -split ',')){if($s -match '^(\d+:\d+):([^,]+)$'){$map[$Matches[1]]=$Matches[2]}}}else{$unmatched++}
        $banks++;$total+=Get-FieldNumber $bank 'total_ticks';$dropped+=Get-FieldNumber $bank 'dropped_ticks';$omitted+=Get-FieldNumber $bank 'omitted_ticks'
        foreach($s in ($bank.rows -split ',')){
            if($s -match '^(\d+:\d+):(\d+)$'){
                $id=$Matches[1];$v=[uint64]$Matches[2]
                $key=if($map.ContainsKey($id) -and $map[$id] -ne '?'){$map[$id]}else{'unknown:'+ $id}
                $ticks[$key]+=$v
            }
        }
    }
    return [ordered]@{scope='live_identity_match_retained_top_tasks_not_render_cause';banks=$banks;unmatchedBanks=$unmatched;totalTicks=$total;droppedTicks=$dropped;omittedTicks=$omitted;tasks=@($ticks.GetEnumerator()|Sort-Object Value -Descending|ForEach-Object {[ordered]@{name=$_.Key;ticks=$_.Value}})}
}
function Get-BackingWitnessComparison($Before,$After){
    $sets=@()
    foreach($snapshot in @($Before,$After)){
        $rows=@{}
        foreach($i in 0..3){
            $k='p12712_backing'+$i
            if(!$snapshot -or !$snapshot.ContainsKey($k)){continue}
            foreach($m in [regex]::Matches($snapshot[$k],'\br\d+=(\d+),([0-9a-f]+),(\d+),(\d+),(\d+),(\d+),(\d+)')){
                $key=$m.Groups[1].Value;$value=$m.Value -replace '^r\d+=',''
                if(!$rows.ContainsKey($key)){$rows[$key]=@()}
                if($value -notin $rows[$key]){$rows[$key]+=$value}
            }
        }
        $sets+=,$rows
    }
    $same=0;$changed=0;$onlyBefore=0;$onlyAfter=0
    foreach($k in $sets[0].Keys){
        if(!$sets[1].ContainsKey($k)){$onlyBefore++;continue}
        if((@($sets[0][$k]|Sort-Object)-join ';') -ceq (@($sets[1][$k]|Sort-Object)-join ';')){$same++}else{$changed++}
    }
    foreach($k in $sets[1].Keys){if(!$sets[0].ContainsKey($k)){$onlyAfter++}}
    return [ordered]@{beforeIds=$sets[0].Count;afterIds=$sets[1].Count;sameDescriptorIds=$same;changedDescriptorIds=$changed;onlyBefore=$onlyBefore;onlyAfter=$onlyAfter;freshnessAuthority='NOT_QUALIFIED';scope='bounded_diagnostic_samples_no_content_generation_or_fence'}
}
function Get-ThermalComparison($BeforeModule,$CandidateModule,$AfterModule){
    $mods=@($BeforeModule,$CandidateModule,$AfterModule)
    foreach($m in $mods){if(!$m.temperatureStart -or $m.temperatureStart.valid -ne '1' -or $m.off_ms -le 0){return 'MISSING_THERMAL_WITNESS'}}
    $s=@($mods|ForEach-Object {$_.temperatureStart})
    if(@($s|ForEach-Object {$_.state}|Sort-Object -Unique).Count -ne 1){return 'UNMATCHED_START_STATE'}
    foreach($k in @('big','little','gpu','battery')){
        $values=@($s|ForEach-Object {[double]$_.$k}|Sort-Object)
        $limit=if($k -eq 'battery'){1}else{1000}
        if($values[-1]-$values[0] -gt $limit){return 'UNMATCHED_START_TEMPERATURE'}
    }
    $hot=@($mods|ForEach-Object {100.0*$_.hot_ms/$_.off_ms}|Sort-Object)
    if($hot[-1]-$hot[0] -gt 5){return 'UNMATCHED_HOT_EXPOSURE'}
    return 'SIMILAR_OBSERVED_THERMAL_NOT_CAUSAL_OR_POWER'
}
# Repeat fixed probe with independent traversals. Preserve all fingerprints,
# kernel VNOP elapsed sums and host round-trip timings, not cold-cache claims.
function Get-DirBenchmark([string]$File,[string]$Node='p1524_apfs_dir_probe',[switch]$OptionalBaseline){
    $rows=@()
    foreach($i in 1..3){
        $clock=[Diagnostics.Stopwatch]::StartNew()
        $p=Get-DirFingerprint ($File+'.'+$i+'.txt') $Node
        if(!$p){if($OptionalBaseline -and $i -eq 1){return $null};throw 'Directory benchmark incomplete'}
        if($rows.Count){Assert-DirFingerprint $rows[0] $p}
        [void](Get-FieldNumber $p 'readdir_us')
        $p['host_ms']=$clock.ElapsedMilliseconds
        $rows+=$p
    }
    ConvertTo-Json -InputObject $rows -Depth 4|Set-Content -LiteralPath ($File+'.json') -Encoding UTF8
    $rows[0]
}
function Get-DirFingerprint([string]$File,[string]$Node='p1524_apfs_dir_probe'){
    $v=Read-Field $Node 1 15000
    $v|Set-Content -LiteralPath $File -Encoding UTF8
    $p=Parse-Fields $v
    Assert-Fields $p @{version=1} 'directory probe'
    if((Get-FieldNumber $p 'error') -ne 0 -or (Get-FieldNumber $p 'eof') -ne 1){return $null}
    if((Get-FieldNumber $p 'entries') -lt 3 -or (Get-FieldNumber $p 'calls') -lt 1 -or
       (Get-FieldNumber $p 'bytes') -lt 1 -or $p.hash -cnotmatch '^[0-9a-f]{16}$'){throw 'Invalid directory fingerprint'}
    return $p
}
function Assert-DirFingerprint($A,$B){
    if(!$A -or !$B){throw 'Missing completed directory fingerprint'}
    foreach($k in @('hash','entries','bytes','offset','calls','eof')){Assert-Value $B[$k] $A[$k] "directory A/B/A $k"}
}
function Get-GlEpochEvidence([string]$Raw,[int]$Mode,[int]$Stride){
    $applied=@{};$out=@()
    foreach($m in [regex]::Matches($Raw,'p1524-gl-(applied|epoch):[^\r\n]+')){
        $p=Parse-Fields $m.Value
        if(!$p.ContainsKey('ctx') -or !$p.ContainsKey('epoch')){continue}
        $key=$p.ctx+':'+$p.epoch
        if($m.Groups[1].Value -eq 'applied'){
            if($p.mode -eq [string]$Mode -and $p.stride -eq [string]$Stride){$applied[$key]=$true}
        }elseif($applied.ContainsKey($key) -and $p.mode -eq [string]$Mode -and $p.stride -eq [string]$Stride){
            $out+=$p
        }
    }
    return $out
}
function Get-PhaseExercise([string]$Kind,$Module){
    switch($Kind){
        'stock' {return 'BASELINE'}
        'stockhold' {return $Module.stockHoldStatus}
        'worker' {return $Module.stockHoldStatus}
        'cooldown' {return $Module.cooldownStatus}
        'varcoord' {if($Module.varCoordStops -gt 0 -and $Module.varCoordStops -eq $Module.varCoordRestores -and $Module.varCoordEvidence.status -eq 'BOUNDED_EXACT'){return 'OBSERVED_BOUNDED_EXACT_PLANNED_RESTORE'}else{return 'NOT_EXERCISED_OR_UNMATCHED'}}
        'warm' {if($Module.cooldownStatus -eq 'OBSERVED_ISOLATED' -and $Module.cooldown_warm_starts -gt 0){return 'OBSERVED_WARM'}else{return 'NOT_EXERCISED_WARM'}}
        'retry' {if($Module.ufsFastStatus -eq 'EXERCISED'){return 'OBSERVED'}elseif($Module.stageAfter -lt 5 -and $Module.hot_ms -gt 0){return 'NOT_EXERCISED_THERMAL'}else{return 'NOT_EXERCISED'}}
        'timing' {if($Module.glTimingObserved){return 'OBSERVED'}else{return 'NOT_EXERCISED'}}
        'exact' {if($Module.glExactObserved){return 'OBSERVED'}else{return 'NOT_EXERCISED'}}
        'apfs' {if($Module.apfsQualifiedRequested -and @($Module.apfsQualified|Where-Object {$_.approved -eq '1'}).Count -eq 0){return 'NOT_EXERCISED_ROOT_AUTHORITY'};if($Module.apfsHitDelta -gt 0 -and $Module.apfsDirIntegrity -eq 'SAMPLED_DIRECTORY_MATCH'){return 'OBSERVED_SAMPLED_DIR_MATCH'}else{return 'NOT_EXERCISED'}}
        'irq' {if($Module.ufsReadIntegrity -eq 'SAMPLED_READ_MATCH' -and $Module.ufsIrqDelta -gt 0 -and $Module.ufsIrqWaitDelta -gt 0){return 'OBSERVED_SAMPLED_READ_MATCH'}else{return 'NOT_EXERCISED'}}
        default {throw "Unknown phase $Kind"}
    }
}
# PS5.1 ConvertFrom-Json emits a top-level JSON array as one pipeline
# object. Assign first, then normalize; never index @(... | ConvertFrom-Json).
function Read-CycleResults([string]$Path){
    $decoded=ConvertFrom-Json -InputObject (Get-Content -LiteralPath $Path -Raw)
    $rows=@($decoded)
    if(!$rows.Count){throw 'Empty cycle results'}
    foreach($r in $rows){
        if($null -eq $r -or $r -is [array] -or $r -isnot [pscustomobject]){throw 'Invalid cycle result shape'}
        if(!$r.PSObject.Properties['status'] -or !$r.PSObject.Properties['bootCycle']){throw 'Incomplete cycle result shape'}
    }
    return $rows
}
function Get-StockReport([string]$Dir,[int]$Seconds){
    $summary=ConvertFrom-Json -InputObject (Get-Content -LiteralPath (Join-Path $Dir 'suite.json') -Raw)
    Assert-Value $summary.hostPass $true 'baseline host witness'
    $rows=@(Read-CycleResults (Join-Path $Dir 'results.json'))
    if($summary.transportStatus -ne 'CLEAN_OBSERVED' -and !($rows.Count -eq 1 -and $summary.transportStatus -eq 'LIMITED_CLEAN_OBSERVATION')){throw 'Baseline transport not clean'}
    Assert-Value $summary.observedReviewedCycles $rows.Count 'baseline result count'
    $boot=$rows[0].boot
    $prior=[int]$rows[0].bootPrior
    foreach($r in $rows){
        Assert-Boot $boot $r.boot
        Assert-Value $r.bootPrior $prior 'baseline prior'
        Assert-Value $r.bootCycle ($prior+1) 'baseline cycle'
        Assert-Value $r.status 'pass' 'baseline panel'
        Assert-Value $r.hostPass $true 'baseline host'
        Assert-Value $r.kernelReview 'confirmed' 'baseline review'
        Assert-Value $r.thermalStop $false 'baseline thermal stop'
        Assert-Value $r.profile 'Rev152' 'baseline profile'
        Assert-Value $r.requestedOffSeconds $Seconds 'baseline duration'
        Assert-Value $r.module.transportStatus 'CLEAN_OBSERVED' 'baseline cycle transport'
        Assert-Value $r.module.experimentRollback 'READBACK_CONFIRMED' 'baseline rollback'
        Assert-Value $r.module.dispAttempted $false 'baseline clock attempt'
        Assert-Value $r.module.stockHoldStatus 'SKIPPED' 'baseline stock hold'
        if($r.mode -cnotmatch '^cycle-[0-9]+-Rev152-[0-9]+s$'){throw 'Invalid baseline cycle directory'}
        $p=ConvertFrom-Json -InputObject (Get-Content -LiteralPath (Join-Path (Join-Path $Dir $r.mode) 'rev1545-profile.json') -Raw)
        foreach($k in @('p1522_ufs_irq','p1522_gl_timing_stride','p12711_hash_policy','p1523_ufs_quiet_ms','p1523_apfs_cursor','p1525_cooldown','p1529_var_coord')){
            $v=if($k -eq 'p1522_gl_timing_stride'){1}elseif($k -eq 'p1523_ufs_quiet_ms'){1500}else{0}
            Assert-Value $p.$k $v "baseline stock $k"
        }
        $prior=[int]$r.bootCycle
    }
    $last=$rows[-1]
    if($prior -ge 64){throw 'Reviewed cycle limit reached'}
    return [pscustomobject]@{summary=$summary;last=$last;count=$rows.Count}
}
# Preserve candidate epochs even if userland emits the final flush during a
# later stock cycle. The boot and reviewed count are verified before each merge.
function Merge-GlPhaseEvidence($Ledger,$Phase,[string]$Raw){
    foreach($m in [regex]::Matches($Raw,'p1524-gl-(applied|epoch):[^\r\n]+')){
        $p=Parse-Fields $m.Value
        if(!$p.ContainsKey('ctx') -or !$p.ContainsKey('epoch')){continue}
        $key=$p.ctx+':'+$p.epoch
        if($m.Groups[1].Value -eq 'applied'){
            if($Ledger.ContainsKey($key)){ $Ledger[$key].ambiguous=$true;continue }
            if(($Phase.kind -eq 'timing' -and $p.mode -eq '0' -and $p.stride -eq '256') -or ($Phase.kind -eq 'exact' -and $p.mode -eq '1')){
                $Ledger[$key]=[ordered]@{candidate=$Phase.name;ctx=$p.ctx;epoch=$p.epoch;mode=$p.mode;stride=$p.stride;closed=$false;ambiguous=$false;rows=@()}
            }
        }elseif($Ledger.ContainsKey($key)){
            $x=$Ledger[$key]
            if($x.closed -or $x.mode -ne $p.mode -or $x.stride -ne $p.stride){$x.ambiguous=$true;continue}
            $x.rows+= [ordered]@{source=$Phase.name;values=$p}
            if($p.why -eq 'transition'){$x.closed=$true}
        }
    }
}
function Update-GlVerdicts($Results,$Ledger){
    foreach($r in $Results){
        if($r.kind -notin @('timing','exact') -or !$r.module){continue}
        $rows=@($Ledger.Values|Where-Object {$_.candidate -eq $r.phase -and $_.closed -and !$_.ambiguous})
        $n=0L
        foreach($x in $rows){foreach($line in $x.rows){$n+=Get-FieldNumber $line.values $(if($r.kind -eq 'timing'){'timed'}else{'compares'})}}
        $r.exercise=if($n -gt 0){'OBSERVED_CLOSED_EPOCH'}else{'NOT_EXERCISED_CLOSED_EPOCH'}
        $r.module|Add-Member -NotePropertyName glClosedEpochOperations -NotePropertyValue $n -Force
    }
}
function Assert-ControlEndpoint($Before,$After,[int]$Cmd,[int]$Seconds,[bool]$Worker){
    Assert-Fields $After @{version=1;cmd=$Cmd;ok=1;no_set=1;no_gate=[int]($Cmd -notin @(430005,440005));no_mmio=[int]$Worker} 'retained control endpoint'
    Assert-Value (Get-FieldNumber $After 'seq') ((Get-FieldNumber $Before 'seq')+2) 'fresh completed endpoint sequence'
    if((Get-FieldNumber $After 'elapsed_ms') -lt $Seconds*1000 -or (Get-FieldNumber $After 'samples') -lt 1){throw 'Short or empty retained control endpoint'}
}
function Get-Median($Values){
    $a=@($Values|ForEach-Object {[double]$_}|Sort-Object)
    if(!$a.Count){throw 'Empty median'}
    $i=[int][Math]::Floor($a.Count/2)
    if($a.Count%2){return $a[$i]}
    return ($a[$i-1]+$a[$i])/2
}
# Strict line-order windows: FPS reports may straddle boundaries.
# Keep raw counters separate from the kernel wake CPU task bank.
function Get-PosterWakeWitness([string]$Raw){
    $rows=@()
    foreach($m in [regex]::Matches($Raw,'(?m)p15371-metal: pid=(\d+) proc=(PosterBoard|CollectionsPoster) ticks=(\d+) hits=(\d+) misses=(\d+) bypass=(\d+) stored=(\d+) scope=exact_live_function_pipeline')){
        $rows+=@{pid=$m.Groups[1].Value;proc=$m.Groups[2].Value;ticks=[uint64]$m.Groups[3].Value;hits=[uint64]$m.Groups[4].Value;misses=[uint64]$m.Groups[5].Value;bypass=[uint64]$m.Groups[6].Value;stored=[uint64]$m.Groups[7].Value}
    }
    $firstHits=@()
    foreach($m in [regex]::Matches($Raw,'(?m)p15371-metal-hit: pid=(\d+) proc=(PosterBoard|CollectionsPoster) ticks=(\d+) hits=(\d+) avoided_compile=1 scope=exact_live_function_pipeline')){
        $firstHits+=@{pid=$m.Groups[1].Value;proc=$m.Groups[2].Value;ticks=[uint64]$m.Groups[3].Value;hits=[uint64]$m.Groups[4].Value}
    }
    $groups=@();$observed=0
    foreach($g in @($rows|Group-Object {$_.pid+'/'+$_.proc})){
        $a=$g.Group[0];$z=$g.Group[-1]
        if($z.ticks -gt $a.ticks -and $z.hits -ge $a.hits -and $z.misses -ge $a.misses){
            $d=$z.hits-$a.hits;$observed+=$d
            $groups+=@{pid=$a.pid;proc=$a.proc;first=$a;last=$z;hitDelta=$d;missDelta=$z.misses-$a.misses}
        }
    }
    return @{observed=($observed -gt 0 -or $firstHits.Count -gt 0);hitDelta=$observed;firstHits=$firstHits;groups=$groups;rows=$rows;scope='same_pid_cumulative_deltas_or_explicit_hit_not_total_cpu'}
}
function Get-WifiReuseWitness($A,$Z){
    Assert-Fields $A @{version=1;linked=1;on=1;active=0} 'WiFi baseline'
    Assert-Fields $Z @{version=1;linked=1;on=1;active=0} 'WiFi stock restore'
    $d=[ordered]@{stable=$A.epoch -eq $Z.epoch;epoch=$A.epoch}
    foreach($k in @('strict','real','replay','cancelled','pending_same','pending_saved')){
        if([uint64]$Z[$k] -lt [uint64]$A[$k]){throw "WiFi counter regression: $k"}
        $d[$k]=[uint64]$Z[$k]-[uint64]$A[$k]
    }
    $d.status=if(!$d.stable){'NOT_COMPARABLE_LINK_EPOCH'}elseif($d.replay -gt 0){'OBSERVED_RF_SCAN_AVOIDED'}elseif($d.pending_saved -gt 0){'OBSERVED_PENDING_ONLY'}else{'NOT_EXERCISED_STRICT_MATCH'}
    return $d
}
function Get-WakeRenderWitness([string]$Raw){
    $w=[regex]::Matches($Raw,'(?m)^p127147-wake: selector=2 guard=1 [^\r\n]+')
    if($w.Count -ne 1){return @{status='NOT_QUALIFIED_WAKE_MARKER';scope='line_order_not_task_render_causality'}}
    $chunk=$Raw.Substring($w[0].Index)
    $post=[regex]::Match($chunk,'(?m)^p127144-post29: [^\r\n]+')
    $homeMarker=[regex]::Match($chunk,'(?m)^usb> button home[\r\n]')
    $segments=@()
    $start=0;$end=$chunk.Length
    if($post.Success){
        $segments+=@{name='wake_to_post29';raw=$chunk.Substring(0,$post.Index)}
        $start=$post.Index
    }
    if($homeMarker.Success -and $homeMarker.Index -gt $start){
        $segments+=@{name='post29_or_wake_to_home';raw=$chunk.Substring($start,$homeMarker.Index-$start)}
        $start=$homeMarker.Index
        $scene=[regex]::Match($chunk.Substring($start),'(?m)^hi: scene home=1\b[^\r\n]*')
        if($scene.Success){$end=$start+$scene.Index+$scene.Length}
    }
    if($end -gt $start){$segments+=@{name=$(if($homeMarker.Success){'home_to_first_scene_or_end'}else{'post29_or_wake_to_end'});raw=$chunk.Substring($start,$end-$start)}}
    $rows=@()
    foreach($seg in $segments){
        $fps=[regex]::Matches($seg.raw,'(?m)^fps: (\d+) presented, (\d+) drawn, (\d+) flips, (\d+) lost, (\d+) held;')
        $gpu=[regex]::Matches($seg.raw,'(?m)^fps: (\d+) refreshes missed while moving, the longest gap ([\d.]+) ms;[^\r\n]*gpu: (\d+)% busy, [^\r\n]*?, (\d+) jobs')
        $rows+=@{segment=$seg.name;frameReports=$fps.Count;gpuReports=$gpu.Count;presented=($fps|ForEach-Object{[long]$_.Groups[1].Value}|Measure-Object -Sum).Sum;drawn=($fps|ForEach-Object{[long]$_.Groups[2].Value}|Measure-Object -Sum).Sum;gpuJobs=($gpu|ForEach-Object{[long]$_.Groups[4].Value}|Measure-Object -Sum).Sum;missed=($gpu|ForEach-Object{[long]$_.Groups[1].Value}|Measure-Object -Sum).Sum;maxGapMs=($gpu|ForEach-Object{[double]$_.Groups[2].Value}|Measure-Object -Maximum).Maximum}
    }
    return [ordered]@{status='OBSERVED';post29=$post.Success;home=$homeMarker.Success;segments=$rows;scope='line_order_fps_windows_may_straddle_markers_not_task_causality'}
}
function Get-IntegratedPerformance($Results,[string]$Root){
    $irq=@();$apfs=@();$varCoord=@();$userApfs=@()
    for($i=0;$i -lt $Results.Count;$i++){
        $r=$Results[$i]
        if(!$r.module){continue}
        if($r.kind -eq 'irq' -and $r.exercise -eq 'OBSERVED_SAMPLED_READ_MATCH' -and $i -gt 0 -and $i+1 -lt $Results.Count){
            $a=$Results[$i-1];$z=$Results[$i+1]
            if($a.kind -ne 'stock' -or $z.kind -ne 'stock' -or !$a.module -or !$z.module){continue}
            $b=$r.module.ufsLatencyDelta;$x=$a.module.ufsLatencyDelta;$y=$z.module.ufsLatencyDelta
            $na=[double]$x.waits+[double]$y.waits;$nb=[double]$b.waits
            if($na -le 0 -or $nb -le 0){continue}
            $pa=([double]$x.polls+[double]$y.polls)/$na;$pb=[double]$b.polls/$nb
            $sa=([double]$x.spin_us+[double]$y.spin_us)/$na;$sb=[double]$b.spin_us/$nb
            $wa=([double]$x.spin_us+[double]$y.spin_us+[double]$x.sleep_us+[double]$y.sleep_us)/$na
            $wb=([double]$b.spin_us+[double]$b.sleep_us)/$nb
            $irq+=[ordered]@{phase=$r.phase;stockWaits=$na;candidateWaits=$nb;stockPollsPerWait=$pa;candidatePollsPerWait=$pb;stockSpinUsPerWait=$sa;candidateSpinUsPerWait=$sb;stockSpinSleepUsPerWait=$wa;candidateSpinSleepUsPerWait=$wb;stockReadN=([long]$x.read_n+[long]$y.read_n);candidateReadN=$b.read_n;stockWriteN=([long]$x.write_n+[long]$y.write_n);candidateWriteN=$b.write_n;scope='observed_workload_not_matched_cpu_or_power';matchedReadSamples=$r.module.ufsTimedReadSummary;scratch=$r.module.scratchSummary}
        }
        if($r.kind -eq 'varcoord' -and $i -gt 0 -and $i+1 -lt $Results.Count){
            $beforePhase=$Results[$i-1];$afterPhase=$Results[$i+1]
            if($beforePhase.kind -eq 'stock' -and $afterPhase.kind -eq 'stock' -and $beforePhase.module.off_ms -gt 0 -and $afterPhase.module.off_ms -gt 0 -and $r.module.off_ms -gt 0){
                $a=$beforePhase.module;$b=$r.module;$z=$afterPhase.module
                $varCoord+=[ordered]@{phase=$r.phase;exercise=$r.exercise;stockBeforeFloorPct=(100.0*$a.floor598_ms/$a.off_ms);candidateFloorPct=(100.0*$b.floor598_ms/$b.off_ms);stockAfterFloorPct=(100.0*$z.floor598_ms/$z.off_ms);stockBeforeHotMs=$a.hot_ms;candidateHotMs=$b.hot_ms;stockAfterHotMs=$z.hot_ms;stockBeforeBackoffMs=$a.backoff_ms;candidateBackoffMs=$b.backoff_ms;stockAfterBackoffMs=$z.backoff_ms;hints=$b.varCoordHints;stops=$b.varCoordStops;restores=$b.varCoordRestores;hintEvidence=$b.varCoordEvidence;thermalComparison=(Get-ThermalComparison $a $b $z);scope='observed_workload_not_matched_power'}
            }
        }
        if($r.kind -eq 'apfs' -and $r.module.apfsUserlandSummary){$userApfs+=$r.module.apfsUserlandSummary}
        if($r.kind -eq 'apfs' -and $r.exercise -eq 'OBSERVED_SAMPLED_DIR_MATCH'){
            $dir=Join-Path (Join-Path $Root $r.phase) $r.mode
            foreach($prefix in @('apfs-dir')+@($r.module.apfsExtraMatched)){
                $files=@('A','B','A-after'|ForEach-Object {Join-Path $dir ($prefix+'-'+$_+'.json')})
                if(@($files|Where-Object {!(Test-Path -LiteralPath $_)}).Count){continue}
                $legs=@()
                foreach($f in $files){$v=ConvertFrom-Json -InputObject (Get-Content -LiteralPath $f -Raw);$legs+=,@($v)}
                if($legs[0].Count -ne 3 -or $legs[1].Count -ne 3 -or $legs[2].Count -ne 3){continue}
                $stock=@($legs[0])+@($legs[2]);$candidate=@($legs[1])
                $ma=($stock|Measure-Object readdir_us -Average).Average;$mb=($candidate|Measure-Object readdir_us -Average).Average
                $am=Get-Median @($legs[0]|ForEach-Object {$_.readdir_us})
                $bm=Get-Median @($candidate|ForEach-Object {$_.readdir_us})
                $zm=Get-Median @($legs[2]|ForEach-Object {$_.readdir_us})
                $sm=Get-Median @($stock|ForEach-Object {$_.readdir_us})
                if($ma -gt 0 -and $mb -gt 0 -and $bm -gt 0 -and $sm -gt 0){
                    $apfs+=[ordered]@{probe=$prefix;stockMeanUs=$ma;candidateMeanUs=$mb;ratio=$ma/$mb;stockMedianUs=$sm;candidateMedianUs=$bm;beforeMedianUs=$am;afterMedianUs=$zm;medianRatio=$sm/$bm;bothLegsFaster=($bm -lt $am -and $bm -lt $zm);scope='fixed_readonly_sample_not_cold_cache'}
                }
            }
        }
    }
    return [ordered]@{version=1;phases=@($Results|ForEach-Object {[ordered]@{phase=$_.phase;cycle=$_.cycle;exercise=$_.exercise}});irq=$irq;apfs=$apfs;apfsUserland=$userApfs;varCoord=$varCoord;powerMeasured=$false}
}
# Awake suite never arms a panel cycle. Each module restores its own mode
# before another module, or fails closed when state/transport is uncertain.
function Restore-AwakeCandidate([string]$Node){
    Assert-Thermal
    Assert-ScreenOn (Read-Field 'p9_panel_stats')
    $ws=Parse-Fields (Read-Field 'p1530_work_stats')
    if($ws.state -in @('1','2')){throw 'Unresolved ticket: do not change candidate mode or arm'}
    if((Read-Field $Node) -ne '0'){Set-Once $Node 0}
    Assert-Value (Read-Field $Node) 0 'awake candidate rollback'
}
function Invoke-EarlyApfs([string]$Dir){
    Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'awake APFS stock'
    $a=Run-FixedWork 1 $Dir 'apfs-A'
    if($a.status -ne 'PASS'){return [ordered]@{status='NOT_EXERCISED_BASELINE';A=$a;rollback='STOCK_UNCHANGED'}}
    $ready=Get-CoolAdmission
    if(!$ready.ready){return [ordered]@{status='NOT_EXERCISED_HEADROOM';A=$a;admission=$ready;rollback='STOCK_UNCHANGED'}}
    $b=$null;$z=$null;$qrows=@();$gen=Get-FieldNumber (Parse-Fields (Read-Field 'p1529_apfs_stats')) 'gen'
    Set-Once 'p1523_apfs_cursor' 3
    try{
        Assert-Value (Read-Field 'p1523_apfs_cursor') 3 'awake APFS mode'
        foreach($i in 0..1){
            if(!(Test-WorkHeadroom (Parse-Fields (Read-Field 'p1530_temperature')))){break}
            $q=Parse-Fields (Read-Field ('p1529_apfs_qual'+$i) 1 30000)
            Assert-Fields $q @{version=1;slot=$i;streams=2;legs=3} 'APFS qualification'
            $qrows+=$q
            if($q.approved -eq '1'){
                Assert-Value $q.error 0 'qualification error'
                if((Get-FieldNumber $q 'entries') -lt 128 -or (Get-FieldNumber $q 'probe_hits') -eq 0){throw 'Incomplete qualified root witness'}
            }elseif($q.error -notin @('2','45','95')){throw "APFS qualification error slot=$i error=$($q.error)"}
        }
        ConvertTo-Json -InputObject @($qrows) -Depth 5|Set-Content -LiteralPath (Join-Path $Dir 'apfs-qualified.json') -Encoding UTF8
        if(@($qrows|Where-Object {$_.approved -eq '1'}).Count -eq 2){$b=Run-FixedWork 2 $Dir 'apfs-B';Assert-UserDirMatch $a $b}
    }finally{Restore-AwakeCandidate 'p1523_apfs_cursor'}
    $genAfter=Get-FieldNumber (Parse-Fields (Read-Field 'p1529_apfs_stats')) 'gen'
    if($genAfter -le $gen){throw 'APFS policy generation not invalidated'}
    if($b -and $b.status -eq 'PASS'){$z=Run-FixedWork 1 $Dir 'apfs-A-after';Assert-UserDirMatch $a $z}
    $summary=Get-FixedWorkSummary $a $b $z $true
    return [ordered]@{status=$summary.status;summary=$summary;A=$a;B=$b;Aafter=$z;qualified=$qrows;rollback='READBACK_CONFIRMED';genBefore=$gen;genAfter=$genAfter}
}
function Invoke-EarlyIrq([string]$Dir,[bool]$Scratch){
    Assert-Value (Read-Field 'p1522_ufs_irq') 0 'awake IRQ stock'
    $admission=Get-CoolAdmission
    if(!$admission.ready){return [ordered]@{status='NOT_EXERCISED_HEADROOM';admission=$admission;rollback='STOCK_UNCHANGED'}}
    $workA=$null;$workB=$null;$workZ=$null
    $finger=@(Get-ReadFingerprints (Join-Path $Dir 'ufs-read-A.txt'))
    $a=Get-TimedReadWindow (Join-Path $Dir 'ufs-timed-A.json') $finger 0 -AwakeGuard
    if($a.status -ne 'PASS'){return [ordered]@{status=$a.status;A=$a;rollback='STOCK_UNCHANGED'}}
    if($Scratch){$workA=Run-FixedWork 3 $Dir 'scratch-A'}
    $ready=Get-CoolAdmission
    if(!$ready.ready){return [ordered]@{status='NOT_EXERCISED_HEADROOM';admission=$ready;A=$a;scratchA=$workA;rollback='STOCK_UNCHANGED'}}
    Set-Once 'p1522_ufs_irq' 100
    try{
        Assert-Value (Read-Field 'p1522_ufs_irq') 100 'awake IRQ candidate'
        Assert-ReadFingerprints $finger @(Get-ReadFingerprints (Join-Path $Dir 'ufs-read-B.txt'))
        $b=Get-TimedReadWindow (Join-Path $Dir 'ufs-timed-B.json') $finger 100 -AwakeGuard
        if($b.status -eq 'PASS' -and $Scratch -and $workA.status -eq 'PASS'){$workB=Run-FixedWork 4 $Dir 'scratch-B'}
    }finally{Restore-AwakeCandidate 'p1522_ufs_irq'}
    if($b.status -ne 'PASS'){return [ordered]@{status=$b.status;A=$a;B=$b;rollback='READBACK_CONFIRMED'}}
    $ready=Get-CoolAdmission
    if(!$ready.ready){return [ordered]@{status='NOT_EXERCISED_HEADROOM';A=$a;B=$b;admission=$ready;rollback='READBACK_CONFIRMED'}}
    Assert-ReadFingerprints $finger @(Get-ReadFingerprints (Join-Path $Dir 'ufs-read-A-after.txt'))
    $z=Get-TimedReadWindow (Join-Path $Dir 'ufs-timed-A-after.json') $finger 0 -AwakeGuard
    if($z.status -ne 'PASS'){return [ordered]@{status=$z.status;A=$a;B=$b;Aafter=$z;rollback='READBACK_CONFIRMED'}}
    if($Scratch -and $workA.status -eq 'PASS' -and $workB.status -eq 'PASS'){$workZ=Run-FixedWork 3 $Dir 'scratch-A-after'}
    return [ordered]@{status='OBSERVED_SAMPLED_READ_MATCH';summary=(Get-ReadWindowSummary $a $b $z);scratch=$(if($Scratch){Get-FixedWorkSummary $workA $workB $workZ $false}else{@{status='NOT_REQUESTED'}});scratchA=$workA;scratchB=$workB;scratchAfter=$workZ;rollback='READBACK_CONFIRMED';scope='awake_fixed_reads_not_OFF_power'}
}
function Assert-FloorIdle($F){
    if($F.version -ne '1' -or $F.state -notin @('0','4','5') -or $F.transition -ne '0' -or $F.dvfs_error -ne '0'){throw 'Awake floor unresolved or invalid; no panel arm or workload'}
}
function Test-PhysicalRate([int]$Mhz,[int]$Khz){
    return $Mhz -gt 0 -and $Khz -gt 0 -and (100L*$Mhz*1000L -ge 97L*$Khz) -and (100L*$Mhz*1000L -le 103L*$Khz)
}
function Get-FloorTerminal($F,[int]$Mode,[int]$Seq){
    Assert-Fields $F @{seq=$Seq;mode=$Mode;transition=0;dvfs_error=0} 'awake floor terminal identity'
    if($F.state -notin @('4','5')){throw 'Unresolved awake floor terminal'}
    if($F.state -eq '5' -and $F.stock_mhz -eq '0'){
        Assert-Fields $F @{samples=0;low_mhz=0;restore_mhz=0;restore_khz=0;overlap=0;io_abort=0} 'never active'
        if((Get-FieldNumber $F 'reason') -eq 0){throw 'Missing pre-admission reason'}
        return 'NOT_EXERCISED_PRESTART'
    }
    if(!(Test-PhysicalRate ([int]$F.stock_mhz) 1053000) -or [int]$F.restore_khz -lt 1053000 -or !(Test-PhysicalRate ([int]$F.restore_mhz) ([int]$F.restore_khz))){throw 'Missing physical stock restoration'}
    if($F.state -eq '5'){
        if((Get-FieldNumber $F 'reason') -eq 0){throw 'Missing abort reason'}
        return 'NOT_QUALIFIED_RESTORED'
    }
    Assert-Fields $F @{reason=0;io_abort=0;overlap=0;pass949=1} 'clean floor qualification'
    $target=if($Mode -eq 1){949000}else{832000}
    if((Get-FieldNumber $F 'samples') -lt 3 -or (Get-FieldNumber $F 'sample_span_ms') -lt 1200 -or !(Test-PhysicalRate ([int]$F.low_mhz) $target)){throw 'Insufficient physical low-rate witness'}
    return 'OBSERVED_QUIET_PULSE'
}
function Get-FloorSnapshot {
    Assert-ScreenOn (Read-Field 'p9_panel_stats')
    $t=Parse-Fields (Read-Field 'p1530_temperature')
    $f=Parse-Fields (Read-Field 'p1533_floor_stats')
    $u=Parse-Fields (Read-Field 'p1231_ufs_stats')
    Assert-Fields $u @{nufs=1;switched=1;step=5;selftest=1;fences=1;dead=0;loader_core_taken=1;loader_gone=1;floor_safe=1;loader_reads=0;read_errors=0;write_errors=0;refused=0;write_refused=0} 'awake floor native storage ownership'
    $transport=Parse-Fields (Read-Field 'p150_transport_stats')
    $timeout=Parse-Fields (Read-Field 'p127149_transport_stats')
    Assert-Fields $transport @{version=1;uncertain=0} 'floor DVFS transport'
    Assert-Fields $timeout @{version=1;uncertain=0} 'floor DVFS timeout latch'
    return [ordered]@{temp=$t;floor=$f;ufs=$u;transport=$transport;timeout=$timeout}
}
function Get-RadioOff {
    $r=Parse-Fields (Read-Field 'p1533_wifi_link')
    Assert-Fields $r @{version=1;on=0;linked=0} 'CoolQualification requires Wi-Fi OFF in Settings'
    return $r
}
function Assert-RadioOffStable($Before,$After){
    Assert-Fields $After @{version=1;on=0;linked=0;epoch=$Before.epoch;req0=$Before.req0;req1=$Before.req1;start0=$Before.start0;start1=$Before.start1} 'Wi-Fi OFF unchanged'
}
function Test-FloorRetry($F,$D,$I,[int]$Mode){
    return $F.state -eq '5' -and $F.mode -eq [string]$Mode -and ($F.reason -in @('128','144') -or ($AdaptiveSeconds -and $Mode -eq 1 -and $F.reason -eq '160')) -and $F.io_abort -eq '1' -and $F.dvfs_error -eq '0' -and $F.transition -eq '0' -and
        $D.version -eq '1' -and $D.seq -eq $F.seq -and $D.retry -eq '1' -and $D.io_ready -eq '2' -and $D.io_errors -eq '0' -and
        $I.version -eq '1' -and $I.seq -eq $F.seq -and $I.ready -eq '2' -and $I.error -eq '0' -and [uint64]$I.at -gt 0 -and [uint64]$I.end -ge [uint64]$I.at -and [uint64]$D.restore -ge [uint64]$I.at -and
        (Test-PhysicalRate ([int]$F.stock_mhz) 1053000) -and [int]$F.restore_khz -ge 1053000 -and (Test-PhysicalRate ([int]$F.restore_mhz) ([int]$F.restore_khz))
}
# Distinct floor-only admission; original workload margin unchanged.
function Test-FloorHeadroom($T){
    foreach($k in @('big','little','gpu','battery','age_ms')){if([string]$T[$k] -notmatch '^\d+$'){return $false}}
    return $T.valid -eq '1' -and $T.state -in @('0','1','2') -and
        $T.sample -match '^[1-9]\d*$' -and $T.age_ms -match '^\d+$' -and [int]$T.age_ms -le 2000 -and
        [int]$T.big -ge 0 -and [int]$T.big -lt 67000 -and [int]$T.little -ge 0 -and [int]$T.little -lt 66000 -and
        [int]$T.gpu -ge 0 -and [int]$T.gpu -lt 68000 -and [int]$T.battery -gt 0 -and [int]$T.battery -lt 45
}
function Test-FloorPair($A,$Z){
    if($FloorFresh -and ($A.state -ne '0' -or $Z.state -ne '0')){return $false}
    if(!(Test-FloorHeadroom $A) -or !(Test-FloorHeadroom $Z) -or [uint64]$Z.sample -le [uint64]$A.sample){return $false}
    foreach($k in @('big','little','gpu')){if(([int]$Z[$k]-[int]$A[$k]) -gt 1000){return $false}}
    return $true
}
function Get-FloorAdmission {
    $budget=if($null -eq $script:coolRemainingMs){1000*$CoolWaitSeconds}else{$script:coolRemainingMs}
    $clock=[Diagnostics.Stopwatch]::StartNew();$rows=@();$previous=$null;$ready=$false;$nextNote=0
    do{
        Assert-ScreenOn (Read-Field 'p9_panel_stats')
        $t=Parse-Fields (Read-Field 'p1530_temperature')
        $f=Parse-Fields (Read-Field 'p1533_floor_stats');Assert-FloorIdle $f
        $row=[ordered]@{temp=$t;gate=$f.gate;refs=$f.refs;seq=$f.seq}
        $rows+=@($row)
        if($clock.ElapsedMilliseconds -ge $nextNote){
            Note "Floor admission: BIG=$($t.big) LITTLE=$($t.little) GPU=$($t.gpu) gate=$($f.gate) refs=$($f.refs) remaining_ms=$([Math]::Max(0,$budget-$clock.ElapsedMilliseconds))"
            $nextNote=$clock.ElapsedMilliseconds+10000
        }
        if($previous -and $previous.gate -eq '0' -and $previous.refs -eq '0' -and $f.gate -eq '0' -and $f.refs -eq '0' -and $previous.seq -eq $f.seq -and (Test-FloorPair $previous.temp $t)){$ready=$true;break}
        $previous=$row
        if($clock.ElapsedMilliseconds -ge $budget -and ($rows.Count -ge 2 -or !(Test-FloorHeadroom $t) -or $f.gate -ne '0' -or $f.refs -ne '0')){break}
        Pump 2200
    }while($rows.Count -lt 84)
    $script:coolRemainingMs=[Math]::Max(0,$budget-$clock.ElapsedMilliseconds)
    return [ordered]@{ready=$ready;reason=$(if($ready){'TWO_FRESH_FLOOR_GUARDS'}else{'FLOOR_GUARD_OR_SAMPLE_NOT_READY'});samples=$rows;elapsedMs=$clock.ElapsedMilliseconds;remainingMs=$script:coolRemainingMs}
}
function Get-StockSentinel {
    $f=Parse-Fields (Read-Field 'p1533_floor_stats');Assert-FloorIdle $f
    Assert-Fields $f @{cur=1053000} 'stock sentinel admission'
    if(!(Test-FloorHeadroom (Parse-Fields (Read-Field 'p1530_temperature')))){throw 'Stock sentinel: thermal hard guard'}
    $s=Parse-Fields (Read-Field 'p1528_ufs_read0' 1 3000)
    Assert-Fields $s @{version=2;slot=0;offset=0;bytes=16384} 'stock fixed SYSTEM sentinel'
    if($s.hash -notmatch '^[0-9a-fA-F]{16}$'){throw 'Missing stock hash'}
    return $s
}
function Assert-SentinelMatch($A,$B){
    foreach($k in @('part','slot','offset','bytes','hash')){
        if(!$A.ContainsKey($k) -or !$B.ContainsKey($k)){throw "Missing sentinel $k"}
        Assert-Value $B[$k] $A[$k] "SYSTEM sentinel $k"
    }
}
function Test-LowReadEvidence($P,$F,$D,$I){
    return $P.version -eq '3' -and $P.exercised -eq '1' -and $P.exposed -eq '1' -and $P.scope -eq 'ack_rate_no_transition' -and
        $P.seq -eq $F.seq -and $D.seq -eq $F.seq -and $I.seq -eq $F.seq -and
        $F.mode -eq '1' -and $F.state -eq '5' -and $F.reason -in @('128','144') -and $F.overlap -eq '1' -and
        $F.io_abort -eq '1' -and $F.dvfs_error -eq '0' -and $F.transition -eq '0' -and $F.pass949 -eq '0' -and [int]$F.samples -ge 1 -and
        (Test-PhysicalRate ([int]$F.low_mhz) 949000) -and [uint64]$D.ack_low_us -gt 0 -and
        $D.io_ready -eq '2' -and $D.io_errors -eq '0' -and $I.ready -eq '2' -and $I.op -eq '0' -and $I.error -eq '0' -and
        $I.part -eq $P.part -and $I.bytes -eq $P.bytes -and [uint64]$I.at -gt 0 -and [uint64]$I.end -ge [uint64]$I.at -and
        [uint64]$D.restore -ge [uint64]$I.end
}
function Invoke-LowReadWindow([int]$Seq){
    # Read-only poll, at most one fixed probe; no repeat on unknown response.
    $clock=[Diagnostics.Stopwatch]::StartNew();$probe=$null;$checks=0
    do{
        $f=Parse-Fields (Read-Field 'p1533_floor_stats' 3 1000)
        Assert-Fields $f @{seq=$Seq;mode=1} 'controlled read ticket'
        $checks++
        if($f.state -in @('3','4','5','6')){break}
        if($f.state -eq '2' -and [int]$f.samples -ge 1 -and $f.cur -eq '949000' -and $f.transition -eq '0'){
            Note "Fixed SYSTEM read on measured 949 candidate seq=$Seq (ordinary abort remains enabled)"
            $probe=Parse-Fields (Read-Field 'p1535_ufs_read0' 1 3000)
            Assert-Value $probe.version 3 'low read ABI'
            if($probe.exercised -notin @('0','1')){throw 'Malformed low read result'}
            if($probe.exercised -eq '1'){Assert-Fields $probe @{seq=$Seq;slot=0;offset=0;bytes=16384} 'fixed low read identity'}
            break
        }
        Pump 200
    }while($clock.ElapsedMilliseconds -lt 11000 -and $checks -lt 56)
    Pump ([int][Math]::Max(0,14000-$clock.ElapsedMilliseconds))
    return @{probe=$probe;checks=$checks}
}
function Invoke-FloorPulse([int]$Mode,[string]$Dir,[bool]$AllowRetry=$false){
    $pre=Get-FloorSnapshot;Assert-FloorIdle $pre.floor
    # Only a transient native I/O gate may receive a short read-only grace.
    # Never wait through other guards, and never retry a setter.
    $grace=[Diagnostics.Stopwatch]::StartNew();$initialSeq=$pre.floor.seq
    while((([int]$pre.floor.gate -band (-bnot 16)) -eq 0) -and ($pre.floor.refs -ne '0' -or ([int]$pre.floor.gate -band 16)) -and $grace.ElapsedMilliseconds -lt 2000){
        Pump 200;$pre=Get-FloorSnapshot;Assert-FloorIdle $pre.floor
        Assert-Value $pre.floor.seq $initialSeq 'admission grace same ticket'
    }
    $detail=Parse-Fields (Read-Field 'p1534_floor_detail')
    Assert-Fields $detail @{version=1;seq=$pre.floor.seq} 'floor budget identity'
    $radio=if($CoolQualification){Get-RadioOff}else{$null}
    $report=[ordered]@{mode=$Mode;status='NOT_EXERCISED_ADMISSION';scope='bounded_post_flush_physical_pulse_not_power_ABA';A=$pre;budgetBefore=$detail;retry=$false;issued=$false;acked=$false;skipReason='';failure=''}
    $seq=[int]$pre.floor.seq+1
    $file=Join-Path $Dir ('floor-'+$Mode+'-seq'+$seq+'.json')
    try{
        if($Mode -eq 2 -and $pre.floor.pass949 -ne '1'){$report.skipReason='949_PREREQUISITE';return $report}
        $attempts=if($Mode -eq 1){[int]$detail.attempts949}else{[int]$detail.attempts832}
        $limit=if($AdaptiveSeconds -eq 180){8}elseif($AdaptiveSeconds){6}else{3}
        if($attempts -ge $limit){$report.skipReason='KERNEL_ATTEMPT_BUDGET_EXHAUSTED';return $report}
        if(([int]$pre.floor.gate -band (-bnot 16)) -ne 0 -or $pre.floor.refs -ne '0' -or ([int]$pre.floor.gate -band 16)){$report.skipReason="LIVE_GATE=$($pre.floor.gate) REFS=$($pre.floor.refs)";return $report}
        if([int]$pre.floor.used -band (1 -shl $Mode)){
            if(!$AllowRetry){$report.skipReason='USED_IN_PRIOR_INVOCATION';return $report}
            if(!($AdaptiveSeconds -and $Mode -eq 1 -and $pre.floor.state -eq '4' -and $pre.floor.mode -eq '1' -and $pre.floor.reason -eq '0' -and $pre.floor.pass949 -eq '1')){
                $io=Parse-Fields (Read-Field 'p1534_floor_io')
                if(!(Test-FloorRetry $pre.floor $detail $io $Mode)){$report.skipReason='RETRY_WITNESS_NO_LONGER_VALID';return $report}
            }
        }
        # Quiet mode drains only. Explicit read mode uses bounded read-only polling.
        # Kernel owns all abort and restore deadlines.
        if(!(Test-FloorHeadroom $pre.temp)){$report.skipReason='FLOOR_HARD_SAMPLE';return $report}
        $report.issued=$true
        $report.status='REQUEST_UNRESOLVED'
        $report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
        Set-Once 'p1533_floor_ctl' $Mode
        $report.acked=$true
        $report.status='ACK_AWAITING_TERMINAL'
        $report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
        if($UfsLowRead){
            Note "Floor mode=$Mode seq=$seq accepted; bounded controlled read observation"
            $report.readWindow=Invoke-LowReadWindow $seq
        }else{
            Note "Floor mode=$Mode seq=$seq accepted; quiet serial drain (no device commands)"
            Pump $(if($AdaptiveSeconds -eq 180){16000}elseif($UfsLowWrite -and $Mode -eq 1){16000}else{14000})
        }
        $f=Parse-Fields (Read-Field 'p1533_floor_stats')
        $report.terminal=$f
        $terminalStatus=Get-FloorTerminal $f $Mode $seq
        $report.Aafter=Get-FloorSnapshot
        Assert-FloorIdle $report.Aafter.floor
        Assert-Fields $report.Aafter.floor @{seq=$seq;mode=$Mode;state=$f.state} 'floor terminal unchanged'
        foreach($k in @('read_errors','write_errors','refused','write_refused','loader_reads')){Assert-Value $report.Aafter.ufs[$k] $pre.ufs[$k] "floor UFS $k"}
        $report.detail=Parse-Fields (Read-Field 'p1534_floor_detail')
        $report.io=Parse-Fields (Read-Field 'p1534_floor_io')
        $report.acpm=Parse-Fields (Read-Field 'p1537_acpm_stats')
        $report.restoreTiming=Parse-Fields (Read-Field 'p1540_floor_timing')
        Assert-Fields $report.restoreTiming @{version=1;seq=$seq;state=$f.state;io_ready=$report.io.ready;io_at=$report.io.at;io_end=$report.io.end;physical=$report.detail.restore;scope='ordered_ticks_not_forced_restore'} 'floor restore timing'
        foreach($k in @('restore_enter','stock_ack')){if((Get-FieldNumber $report.restoreTiming $k) -gt (Get-FieldNumber $report.restoreTiming 'physical') -and (Get-FieldNumber $report.restoreTiming 'physical') -ne 0){throw 'Floor restore timing order mismatch'}}
        foreach($k in @('mismatch','arrivals_after_snapshot','retry_fail','stale_drained','queue_full')){Assert-Value $report.Aafter.transport[$k] $pre.transport[$k] "floor transport $k"}
        Assert-Value $report.Aafter.timeout.timeouts $pre.timeout.timeouts 'floor transport timeout delta'
        Assert-Fields $report.detail @{version=1;seq=$seq;io_errors=0} 'floor detail'
        Assert-Fields $report.io @{version=1;seq=$seq;error=0} 'floor first native I/O'
        $attemptKey=if($Mode -eq 1){'attempts949'}else{'attempts832'}
        Assert-Value $report.detail[$attemptKey] ($attempts+1) 'bounded attempt count'
        if($f.stock_mhz -ne '0'){
            if([uint64]$report.detail.flush -eq 0 -or [uint64]$report.detail.begin -lt [uint64]$report.detail.flush -or [uint64]$report.detail.restore -lt [uint64]$report.detail.begin){throw 'Missing post-flush/restore timestamps'}
        }
        if($UfsLowWrite -and $Mode -eq 1){
            $report.long=Parse-Fields (Read-Field 'p1536_write_stats')
            Assert-Fields $report.long @{version=1;stage=4;qualified=1;long=1} 'scratch-gated extended pulse'
            if($terminalStatus -eq 'OBSERVED_QUIET_PULSE' -and ([int]$f.samples -lt 5 -or [uint64]$f.sample_span_ms -lt 2000 -or [uint64]$report.detail.ack_low_us -lt 2000000)){throw 'Extended pulse missing 2s physical-sample/ACK witness'}
        }
        if($terminalStatus -eq 'OBSERVED_QUIET_PULSE'){
            Assert-Fields $report.detail @{io_ready=0;retry=0} 'quiet pulse no I/O'
            if([uint64]$report.detail.ack_low_us -eq 0){throw 'Missing acknowledged low residency'}
        }
        if($CoolQualification){$report.radioBefore=$radio;$report.radioAfter=Get-RadioOff;Assert-RadioOffStable $radio $report.radioAfter}
        $report.retry=Test-FloorRetry $f $report.detail $report.io $Mode
        if($UfsLowRead){
            $p=$report.readWindow.probe
            if($p -and $p.exercised -eq '1'){
                $report.stockBefore=$script:lowReadStock
                Assert-SentinelMatch $script:lowReadStock $p
                $report.stockAfter=Get-StockSentinel
                Assert-SentinelMatch $script:lowReadStock $report.stockAfter
                if(Test-LowReadEvidence $p $f $report.detail $report.io){
                    $terminalStatus='OBSERVED_949_READ_MATCH';$report.retry=$false
                }
            }
            if($terminalStatus -eq 'OBSERVED_QUIET_PULSE'){$terminalStatus='NOT_EXERCISED_LOW_READ';$report.retry=$false}
        }
        $report.status=$terminalStatus
        Note "Floor mode=$Mode seq=$seq status=$terminalStatus reason=$($f.reason) samples=$($f.samples) restore=$($f.restore_mhz)MHz io_pid=$($report.io.pid) io_op=$($report.io.op) ack_low_us=$($report.detail.ack_low_us) abort_restore_us=$($report.detail.abort_restore_us)"
        return $report
    }catch{
        $report.status='INCOMPLETE_UNCERTAIN';$report.retry=$false;$report.failure=$_.Exception.Message
        throw
    }finally{
        if($report.skipReason){Note "Floor mode=$Mode NOT ISSUED: $($report.skipReason)"}
        $report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
    }
}
function Invoke-FloorSeries([int]$Mode,[string]$Dir,[bool]$ContinueScratch=$false){
    $rows=@();$issued=0;$lastIssued=$null;$r=$null
    $file=Join-Path $Dir ('floor-'+$Mode+'.json')
    try{
        for($i=0;$i -lt 3;$i++){
            Note "Floor mode=$Mode admission check $($i+1)/3"
            $r=Invoke-FloorPulse $Mode $Dir ($i -gt 0 -or $ContinueScratch);$rows+=@($r)
            if($r.issued){$issued++;$lastIssued=$r}
            if(!$r.retry -or $r.status -ne 'NOT_QUALIFIED_RESTORED' -or $i -eq 2){break}
            Note "Clean I/O abort restored; checking eligibility for retry $($i+2)/3 (not yet issued)"
        }
        $summary=[ordered]@{mode=$Mode;status=$r.status;attempts=$issued;admissionChecks=$rows.Count;last=$r;lastIssued=$lastIssued;history=$rows}
        if(!$r.issued -and $lastIssued){$summary.status=$lastIssued.status}
        Note "Floor mode=$Mode finished: $($summary.status), issued=$issued, checks=$($rows.Count), last=$($r.skipReason)"
        $summary|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8
        return $summary
    }catch{
        [ordered]@{mode=$Mode;status='INCOMPLETE_UNCERTAIN';completedIssued=$issued;history=$rows;failure=$_.Exception.Message}|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8
        throw
    }
}
function Get-ScratchWriteRow([string]$Raw,[int]$Ticket){
    $rows=@([regex]::Matches($Raw,'(?m)^p1536-write: (ticket='+$Ticket+' [^\r\n]+)')|ForEach-Object {Parse-Fields $_.Groups[1].Value})
    if($rows.Count -ne 1){throw "Expected exactly one scratch result row for ticket $Ticket"}
    $r=$rows[0]
    Assert-Fields $r @{ticket=$Ticket;baseline=1;after=1;bytes=16384;result='PASS';scope='scratch_fullfsync_reopen_not_power_loss'} 'scratch worker'
    foreach($k in @('hashA','hashB','hashZ')){if($r[$k] -notmatch '^[0-9a-fA-F]{16}$'){throw "Missing scratch $k"}}
    if($r.hashA -eq $r.hashB -or $r.hashA -eq $r.hashZ -or $r.hashB -eq $r.hashZ){throw 'Scratch test patterns not distinct'}
    if($r.armed -notin @('0','1') -or $r.claimed -notin @('0','1') -or $r.wrote -ne $r.claimed -or $r.durable -ne $r.wrote){throw 'Scratch worker incomplete write/fullfsync chain'}
    if($r.armed -eq '0' -and ($r.seq -ne '0' -or $r.claimed -ne '0')){throw 'Unarmed scratch wrote candidate'}
    return $r
}
function Test-ScratchExposure($R,$S,$F,$D,$I){
    return $R.armed -eq '1' -and $R.claimed -eq '1' -and $R.wrote -eq '1' -and $R.durable -eq '1' -and
        $R.baseline -eq '1' -and $R.after -eq '1' -and $R.result -eq 'PASS' -and
        $S.version -eq '1' -and $S.stage -eq '4' -and $S.qualified -eq '1' -and $S.payload_seen -eq '1' -and
        $S.ticket -eq $R.ticket -and $S.seq -eq $R.seq -and $S.payload -eq $R.hashB -and
        $F.seq -eq $S.seq -and $D.seq -eq $F.seq -and $I.seq -eq $F.seq -and
        $F.state -eq '5' -and $F.mode -eq '1' -and $F.reason -in @('128','144') -and $F.pass949 -eq '0' -and
        $F.overlap -eq '1' -and $F.io_abort -eq '1' -and $F.transition -eq '0' -and $F.dvfs_error -eq '0' -and
        [int]$F.samples -ge 1 -and (Test-PhysicalRate ([int]$F.low_mhz) 949000) -and [uint64]$D.ack_low_us -gt 0 -and
        $D.io_ready -eq '2' -and $D.io_errors -eq '0' -and $I.ready -eq '2' -and $I.op -eq '1' -and
        $I.bytes -eq '16384' -and [uint64]$I.at -gt 0 -and [uint64]$I.end -ge [uint64]$I.at -and
        [uint64]$D.restore -ge [uint64]$I.end -and $I.error -eq '0' -and [uint64]$I.pid -gt 0
}
function Invoke-Scratch949([string]$Dir){
    $report=[ordered]@{status='INCOMPLETE_UNCERTAIN';scope='one_private_scratch_file_native_payload_and_epoch_not_power_loss';issued=$false;acked=$false}
    $file=Join-Path $Dir 'scratch949.json'
    try{
        $pre=Get-FloorSnapshot;Assert-FloorIdle $pre.floor
        Assert-Fields $pre.floor @{state=0;seq=0;used=0;cur=1053000} 'scratch unused boot'
        $report.A=$pre
        $s=Parse-Fields (Read-Field 'p1536_write_stats')
        Assert-Fields $s @{version=1;used=0;stage=0;qualified=0} 'scratch unused ticket'
        $prior=Parse-Fields (Read-Field 'p1530_work_stats')
        if($prior.state -in @('1','2','4')){throw 'Prior worker unresolved or failed'}
        if(!(Test-FloorHeadroom $pre.temp) -or $pre.floor.gate -ne '0' -or $pre.floor.refs -ne '0'){
            $report.status='NOT_EXERCISED_LIVE_GATE';return $report
        }
        $radio=Get-RadioOff
        Assert-Value (Read-Field 'p1522_ufs_irq') 0 'scratch stock IRQ mode'
        $ticket=([int][Math]::Floor(([int]$prior.ticket)/8)+1)*8+5
        $report.ticket=$ticket;$report.issued=$true
        $report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
        Note "Scratch949: queue fixed worker ticket=$ticket (one-shot, no raw write)"
        Set-Once 'p1530_work_ctl' 5
        $report.acked=$true
        $clock=[Diagnostics.Stopwatch]::StartNew();$nextNote=0
        do{
            Pump 600
            $w=Parse-Fields (Read-Field 'p1530_work_stats')
            Assert-Fields $w @{ticket=$ticket;cmd=5} 'scratch ticket'
            if($clock.ElapsedMilliseconds -ge $nextNote){Note "Scratch949: worker state=$($w.state) elapsed_ms=$($clock.ElapsedMilliseconds)";$nextNote=$clock.ElapsedMilliseconds+5000}
            if(Test-PreclaimCancelled $w $ticket 5){$report.worker=$w;$report.status='NOT_EXERCISED_PRECLAIM';return $report}
            if($w.state -eq '4'){throw 'Scratch worker failed, no more floor requests'}
            if($w.state -eq '3'){break}
            if($w.state -notin @('1','2')){throw 'Scratch worker lost ticket'}
        }while($clock.ElapsedMilliseconds -lt 45000)
        Assert-Value $w.state 3 'scratch exact child exit'
        if([uint64]$w.claimed -eq 0 -or [uint64]$w.terminal -lt [uint64]$w.claimed){throw 'Missing worker lifecycle witness'}
        $report.worker=$w
        Pump 400
        $row=Get-ScratchWriteRow (Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw) $ticket
        $report.row=$row
        $report.Aafter=Get-FloorSnapshot;Assert-FloorIdle $report.Aafter.floor
        $f=$report.Aafter.floor
        foreach($k in @('read_errors','write_errors','refused','write_refused','loader_reads')){Assert-Value $report.Aafter.ufs[$k] $pre.ufs[$k] "scratch UFS $k"}
        foreach($k in @('mismatch','arrivals_after_snapshot','retry_fail')){Assert-Value $report.Aafter.transport[$k] $pre.transport[$k] "scratch transport $k"}
        Assert-Value $report.Aafter.timeout.timeouts $pre.timeout.timeouts 'scratch timeout delta'
        $s=Parse-Fields (Read-Field 'p1536_write_stats');$report.proof=$s
        Assert-Fields $s @{version=1;used=1;ticket=$ticket;seq=$row.seq;long=0} 'scratch proof identity'
        if($row.armed -eq '1'){
            $report.floorTerminal=Get-FloorTerminal $f 1 ([int]$row.seq)
            $report.detail=Parse-Fields (Read-Field 'p1534_floor_detail')
            $report.io=Parse-Fields (Read-Field 'p1534_floor_io')
            Assert-Fields $report.detail @{version=1;seq=$row.seq;io_errors=0} 'scratch detail'
            Assert-Fields $report.io @{version=1;seq=$row.seq;error=0} 'scratch first I/O'
        }else{Assert-Fields $f @{state=0;seq=0;used=0;cur=1053000} 'scratch no floor arm'}
        Assert-RadioOffStable $radio (Get-RadioOff)
        if($s.stage -eq '4'){
            if(!(Test-ScratchExposure $row $s $f $report.detail $report.io)){throw 'Kernel/worker low write evidence disagrees'}
            $report.status='OBSERVED_949_SCRATCH_WRITE_MATCH'
        }elseif($s.stage -eq '5' -and $s.qualified -eq '0'){$report.status='NOT_EXERCISED_NATIVE_WRITE_EXPOSURE'}
        else{throw 'Scratch missing terminal proof'}
        Note "Scratch949: $($report.status) payload_seen=$($s.payload_seen)"
        return $report
    }catch{$report.failure=$_.Exception.Message;$report.status='INCOMPLETE_UNCERTAIN';throw}
    finally{$report|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8}
}
function Test-AutoFloorTerminal($Auto,$Adaptive,$Floor){
    Assert-Fields $Auto @{version=1;active=0;scope='auto_bounded_949';attempts=$Adaptive.attempts;seq=$Floor.seq} 'auto floor terminal'
    Assert-Fields $Adaptive @{version=1;used=1;active=0;progressive=1} 'adaptive closed'
    Assert-FloorIdle $Floor
    Assert-Fields $Floor @{cur=1053000;refs=0;transition=0;dvfs_error=0} 'auto stock floor'
    $n=Get-FieldNumber $Auto 'attempts';$q=Get-FieldNumber $Auto 'quiet'
    if($n -gt $(if($FloorExtended){10}else{8}) -or $q -gt $n -or (Get-FieldNumber $Adaptive 'ack_low_us') -gt $(if($FloorExtended){32000000}else{26000000})){throw 'Auto floor budget invalid'}
    if($n -gt 0 -and $Floor.stock_mhz -ne '0' -and !(Test-PhysicalRate ([int]$Floor.restore_mhz) 1053000)){throw 'Auto floor final physical restore missing'}
    if($FloorFresh -and $Floor.state -eq '5' -and ((Get-FieldNumber $Floor 'reason') -band 256)){
        Assert-Fields $Floor @{samples=0;stock_mhz=0;low_mhz=0;restore_mhz=0;io_abort=0} 'no-entry terminal'
        if(!(Test-PhysicalRate ([int]$Auto.noentry_mhz) 1053000)){throw 'No-entry terminal lacks physical stock'}
    }
    return $q -ge 2
}
function Invoke-AutoFloor949([string]$Dir){
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';scope='governor_paced_bounded_949_not_sustained';rollback='NOT_CONFIRMED';issued=$false}
    $file=Join-Path $Dir 'auto-floor949.json'
    try{
        if($FloorFresh){$r.thermalAdmission=Get-P1545CoolAdmission $null;if(!$r.thermalAdmission.ready){$r.status='NOT_EXERCISED_THERMAL';$r.rollback='STOCK_UNCHANGED';return $r}}
        $r.admission=Get-FloorAdmission
        if(!$r.admission.ready){$r.status='NOT_EXERCISED_FLOOR_GUARD';$r.rollback='STOCK_UNCHANGED';return $r}
        Assert-Fields (Parse-Fields (Read-Field 'p1537_adaptive_stats')) @{version=1;used=0;active=0;attempts=0} 'fresh autonomous window'
        $r.before=Get-FloorSnapshot;Assert-FloorIdle $r.before.floor
        Assert-Value $r.before.floor.cur 1053000 'stock LITTLE'
        $r.acpmBefore=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $r.issued=$true
        Set-Once 'p1541_floor_auto' $(if($FloorFresh){183}elseif($FloorQuiet){182}elseif($FloorExtended){181}else{180})
        $r.acked=$true
        $r|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8
        # No sysctl polling or host-issued floor tickets while auto is active.
        Pump 185000
        $raw=Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw
        $r.abortRows=@([regex]::Matches($raw,'p1542-floor-abort: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1542-floor-abort: '.Length))})
        $r.ufsUplRows=@([regex]::Matches($raw,'p1544-ufs-upl: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1544-ufs-upl: '.Length))})
        $r.ufsBufferRows=@([regex]::Matches($raw,'p1543-ufs-buffer: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1543-ufs-buffer: '.Length))})
        $r.ufsOriginRows=@([regex]::Matches($raw,'p1542-ufs-origin: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1542-ufs-origin: '.Length))})
        $r.auto=Parse-Fields (Read-Field 'p1541_floor_auto_stats')
        Assert-Value $r.auto.extended ([int][bool]$FloorExtended) 'extended floor profile'
        Assert-Value $r.auto.quiet_profile ([int][bool]$FloorQuiet) 'quiet floor profile'
        Assert-Value $r.auto.fresh_profile ([int][bool]$FloorFresh) 'fresh floor profile'
        $r.admissionRows=@([regex]::Matches($raw,'p1545-admission: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1545-admission: '.Length))})
        $r.noEntryRetryRows=@([regex]::Matches($raw,'p1545-noentry-retry: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1545-noentry-retry: '.Length))})
        if((Get-FieldNumber $r.auto 'close_reason') -notin @(1,2,3,4,5,6)){throw 'Auto close reason missing'}
        $r.adaptive=Parse-Fields (Read-Field 'p1537_adaptive_stats')
        $r.retainedAbort=Parse-Fields (Read-Field 'p1541_floor_abort')
        Assert-Fields $r.retainedAbort @{version=1;scope='native_abort_not_app_origin'} 'retained abort'
        $r.after=Get-FloorSnapshot
        $qualified=Test-AutoFloorTerminal $r.auto $r.adaptive $r.after.floor
        $r.acpmAfter=Parse-Fields (Read-Field 'p1540_acpm_stats')
        Pump 200
        $r.acpmVerify=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $r.verify=Get-FloorSnapshot
        [void](Test-AutoFloorTerminal $r.auto $r.adaptive $r.verify.floor)
        $r.transportEvidence=Get-GpuLeaseRetiredEvidence $r.before $r.after $r.acpmBefore $r.acpmAfter $r.verify $r.acpmVerify
        if((Get-FieldNumber $r.auto 'attempts') -gt 0){
            $r.lastIo=Parse-Fields (Read-Field 'p1534_floor_io')
            $r.lastTiming=Parse-Fields (Read-Field 'p1540_floor_timing')
            $r.lastDetail=Parse-Fields (Read-Field 'p1534_floor_detail')
            Assert-Fields $r.lastTiming @{version=1;seq=$r.after.floor.seq;state=$r.after.floor.state;scope='ordered_ticks_not_forced_restore'} 'last auto timing'
        }
        $r.rollback='READBACK_CONFIRMED'
        $r.status=if($r.transportEvidence.status -eq 'UNPROVEN_RESTORED'){'TRANSPORT_EVIDENCE_INCOMPLETE_RESTORED'}elseif($qualified){'OBSERVED_REPEATED_949_PULSES'}else{'NOT_EXERCISED_REPEATED_949'}
        Note "Autonomous LITTLE: $($r.status) attempts=$($r.auto.attempts) quiet=$($r.auto.quiet) ack_low_us=$($r.adaptive.ack_low_us)"
        return $r
    }catch{$r.failure=$_.Exception.Message;throw}
    finally{$r|ConvertTo-Json -Depth 12|Set-Content -LiteralPath $file -Encoding UTF8}
}
function Invoke-Adaptive949([string]$Dir){
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';scope='host_paced_short_pulses_not_sustained';seconds=$AdaptiveSeconds;history=@();rollback='NOT_CONFIRMED';issued=$false}
    $file=Join-Path $Dir 'adaptive949.json'
    try{
        $admission=Get-FloorAdmission;$r.admission=$admission
        if(!$admission.ready){$r.status='NOT_EXERCISED_FLOOR_GUARD';$r.rollback='STOCK_UNCHANGED';return $r}
        $a=Parse-Fields (Read-Field 'p1537_adaptive_stats')
        Assert-Fields $a @{version=1;used=0;active=0;attempts=0} 'fresh adaptive window'
        $r.issued=$true
        $r|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8
        Set-Once 'p1537_adaptive' $AdaptiveSeconds
        $r.acked=$true
        $limit=if($AdaptiveSeconds -eq 180){8}else{6};$ackLimit=if($AdaptiveSeconds -eq 180){22000000}else{12500000}
        for($i=0;$i -lt $limit;$i++){
            $s=Parse-Fields (Read-Field 'p1537_adaptive_stats')
            Assert-Fields $s @{version=1;used=1;active=1;attempts=$i} 'adaptive ticket budget'
            if([uint64]$s.remaining_ms -lt 18000 -or [uint64]$s.ack_low_us -ge $ackLimit){break}
            $p=Invoke-FloorPulse 1 $Dir ($i -gt 0)
            $r.history+=@($p)
            $r|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8
            if(!$p.issued -or ($p.status -ne 'OBSERVED_QUIET_PULSE' -and !$p.retry)){break}
        }
        $z=Parse-Fields (Read-Field 'p1537_adaptive_stats')
        $r.beforeClose=$z
        Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
        Set-Once 'p1537_adaptive' 0
        $r.after=Parse-Fields (Read-Field 'p1537_adaptive_stats')
        Assert-Fields $r.after @{version=1;active=0;used=1;attempts=$z.attempts;ack_low_us=$z.ack_low_us} 'adaptive close'
        $r.rollback='READBACK_CONFIRMED'
        $r.quiet=@($r.history|Where-Object status -eq 'OBSERVED_QUIET_PULSE').Count
        $r.status=if($r.quiet -ge 2){'OBSERVED_REPEATED_949_PULSES'}elseif($r.quiet -eq 1){'OBSERVED_SINGLE_949_PULSE'}else{'NOT_EXERCISED_REPEATED_949'}
        Note "Adaptive949: $($r.status) attempts=$($r.after.attempts) ack_low_us=$($r.after.ack_low_us)"
        return $r
    }catch{$r.failure=$_.Exception.Message;throw}
    finally{$r|ConvertTo-Json -Depth 12|Set-Content -LiteralPath $file -Encoding UTF8}
}
function Test-GpuAwakeTerminal($S){
    return $S.version -eq '1' -and $S.active -eq '0' -and $S.result -eq '2' -and $S.off_delta -eq '1' -and
        $S.job_ok -eq '1' -and $S.wake_failed -eq '0' -and $S.mode -eq '2' -and $S.auto -eq '1' -and
        $S.domain -eq '1' -and $S.safe -eq '1' -and $S.fault -eq '0'
}
function Send-GpuSwipeOnce([string]$Purpose){
    if($script:navSent.ContainsKey($Purpose)){throw 'GPU navigation already attempted'}
    [void](Read-Chunk);Assert-Thermal
    $script:navSent[$Purpose]=$true
    Note 'AUTO GPU: one normal Home left swipe (250ms); no retry'
    $script:sp.Write("swipe l 1 250 0"+[char]10)
    $clock=[Diagnostics.Stopwatch]::StartNew();$buf=''
    do{
        $buf+=Read-Chunk;Assert-Thermal
        if($buf -match 'usb: swipe: (one is going on|no thread)'){throw 'GPU swipe refused; no retry'}
        if($buf -match 'usb: swipe l: 1 strokes of 250 ms, 0 ms apart' -and $buf -match 'usb: swipe 1 of 1: l at ' -and $buf -match 'usb: swipe: done'){return}
        if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
        Start-Sleep -Milliseconds 30
    }while($clock.ElapsedMilliseconds -lt 5000)
    throw 'GPU swipe outcome uncertain; no retry'
}
function Invoke-GpuAwakeRound([string]$Dir,[int]$Round){
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';scope='one_physical_gate_actual_job_wake_not_optical';seconds=$GpuAwakeSeconds;observations=@()}
    $file=Join-Path $Dir ('gpu-awake-round'+$Round+'.json')
    try{
        $pre=Get-FloorSnapshot;Assert-FloorIdle $pre.floor
        $g=Parse-Fields (Read-Field 'p1537_gpu_stats');$r.before=$g
        Assert-Fields $g @{version=1;round=($Round-1);active=0;mode=2;auto=1;domain=1;safe=1;fault=0} 'GPU stock P9'
        if($Round -gt 1 -and !(Test-GpuAwakeTerminal $g)){throw 'Prior GPU round did not complete a real job'}
        $wait=[Diagnostics.Stopwatch]::StartNew()
        while($g.eligible -ne '1' -and $wait.ElapsedMilliseconds -lt (1000*$CoolWaitSeconds)){
            Pump 2000
            $g=Parse-Fields (Read-Field 'p1537_gpu_stats')
            Assert-Fields $g @{version=1;round=($Round-1);active=0;mode=2;auto=1;domain=1;safe=1;fault=0} 'GPU readiness'
        }
        if($g.eligible -ne '1'){$r.status='NOT_EXERCISED_QUIET_GUARD';$r.last=$g;return $r}
        $r.issued=$true
        $r|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
        Set-Once 'p1537_gpu' $GpuAwakeSeconds
        $r.acked=$true;$clock=[Diagnostics.Stopwatch]::StartNew();$prompted=$false;$offAt=-1;$sceneOffset=0
        do{
            Pump 1000
            $g=Parse-Fields (Read-Field 'p1537_gpu_stats')
            Assert-Fields $g @{version=1;used=1;round=$Round;fault=0;wake_failed=0} 'GPU trial witness'
            $r.observations+=@($g)
            if($g.active -eq '0'){break}
            if($g.domain -eq '0' -and $g.off_delta -eq '1' -and $offAt -lt 0){$offAt=$clock.ElapsedMilliseconds;$sceneOffset=(Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw).Length;Note 'GPU physical OFF observed; wait 10s, then one normal USB Home gesture if still OFF.'}
            if($g.domain -eq '0' -and $g.off_delta -eq '1' -and !$prompted -and $offAt -ge 0 -and $clock.ElapsedMilliseconds-$offAt -ge 10000){
                Assert-ScreenOn (Read-Field 'p9_panel_stats')
                $raw=Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw
                $scenes=[regex]::Matches($raw.Substring([Math]::Min($sceneOffset,$raw.Length)),'hi: scene home=([01])[^\r\n]*')
                if($scenes.Count -and $scenes[$scenes.Count-1].Groups[1].Value -eq '1'){
                    Send-GpuSwipeOnce ('gpu-awake-round'+$Round);$r.homeEvent='ONE_NORMAL_HOME_SWIPE_DONE'
                }else{Send-NavigationOnce 'home' ('gpu-awake-round'+$Round);$r.homeEvent='ONE_NORMAL_HOME_ACK'}
                $prompted=$true
            }
        }while($clock.ElapsedMilliseconds -lt ($GpuAwakeSeconds+12)*1000)
        if($g.active -ne '0'){throw 'GPU deadline rollback not confirmed; no further writes'}
        $r.terminal=$g
        $r.after=Get-FloorSnapshot;Assert-FloorIdle $r.after.floor
        foreach($k in @('mismatch','arrivals_after_snapshot','retry_fail','stale_drained','queue_full')){Assert-Value $r.after.transport[$k] $pre.transport[$k] "GPU transport $k"}
        Assert-Value $r.after.timeout.timeouts $pre.timeout.timeouts 'GPU timeout delta'
        Assert-Fields $g @{mode=2;auto=1;domain=1;safe=1;fault=0;wake_failed=0} 'GPU restored stock'
        $r.status=if(Test-GpuAwakeTerminal $g){'OBSERVED_AWAKE_OFF_JOB_WAKE'}elseif($g.result -in @('1','3')){'NOT_EXERCISED_JOB_WAKE'}else{throw 'Unexpected GPU terminal'}
        $r.optical='not_observed_user_assumes_clean'
        Note "GPU awake: $($r.status)"
        return $r
    }catch{$r.failure=$_.Exception.Message;throw}
    finally{$r|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $file -Encoding UTF8}
}
function Invoke-GpuAwake([string]$Dir){
    $r=[ordered]@{status='NOT_EXERCISED_JOB_WAKE';rounds=@();requested=$GpuRounds;optical='not_observed_user_assumes_clean'}
    try{
        for($round=1;$round -le $GpuRounds;$round++){
            $g=Invoke-GpuAwakeRound $Dir $round;$r.rounds+=@($g)
            if($g.status -ne 'OBSERVED_AWAKE_OFF_JOB_WAKE'){break}
        }
        $r.successful=@($r.rounds|Where-Object status -eq 'OBSERVED_AWAKE_OFF_JOB_WAKE').Count
        if($r.successful -eq $GpuRounds){$r.status='OBSERVED_AWAKE_OFF_JOB_WAKE'}
        elseif($r.successful -gt 0){$r.status='OBSERVED_PARTIAL_AWAKE_ROUNDS'}
        return $r
    }finally{$r|ConvertTo-Json -Depth 12|Set-Content -LiteralPath (Join-Path $Dir 'gpu-awake.json') -Encoding UTF8}
}
function Invoke-AwakeFloor([string]$Dir){
    if($AdaptiveSeconds){if($AutoFloor){return (Invoke-AutoFloor949 $Dir)};return (Invoke-Adaptive949 $Dir)}
    if($GpuAwakeSeconds -or $GpuLeaseSeconds -or $BootIrqEvidence -or $ExpandedApfs){return @{status='NOT_REQUESTED_INDEPENDENT_STAGE'}}

    if($CoolQualification){
        $r=Get-RadioOff
        $admission=Get-FloorAdmission
        if(!$admission.ready){return @{status='NOT_EXERCISED_FLOOR_GUARD';admission=$admission;radio=$r}}
    }
    if($UfsLowWrite){
        $w=Invoke-Scratch949 $Dir
        if($w.status -ne 'OBSERVED_949_SCRATCH_WRITE_MATCH'){return @{status='INCOMPLETE_949_SCRATCH';scratch=$w;floor949=@{status='NOT_REQUESTED_SCRATCH_PREREQUISITE'};floor832=@{status='NOT_REQUESTED_SCRATCH_PREREQUISITE'}}}
        $admission=Get-FloorAdmission
        if(!$admission.ready){return @{status='OBSERVED_949_WRITE_ONLY';scratch=$w;admission=$admission;floor949=@{status='NOT_EXERCISED_FLOOR_GUARD'};floor832=@{status='NOT_EXERCISED_949_PREREQUISITE'}}}
        $a=Invoke-FloorSeries 1 $Dir $true
        $b=if($a.status -eq 'OBSERVED_QUIET_PULSE'){Invoke-FloorSeries 2 $Dir}else{@{status='NOT_EXERCISED_949_PREREQUISITE'}}
        return @{status=$(if($a.status -eq 'OBSERVED_QUIET_PULSE' -and $b.status -eq 'OBSERVED_QUIET_PULSE'){'OBSERVED_WRITE_AND_BOTH_PULSES'}else{'OBSERVED_949_WRITE_ONLY'});scratch=$w;floor949=$a;floor832=$b}
    }
    if($UfsLowRead){
        $script:lowReadStock=Get-StockSentinel
        $script:lowReadStock|ConvertTo-Json -Depth 3|Set-Content -LiteralPath (Join-Path $Dir 'ufs-low-stock.json') -Encoding UTF8
    }
    $a=Invoke-FloorSeries 1 $Dir
    if($UfsLowRead){return [ordered]@{status=$(if($a.status -eq 'OBSERVED_949_READ_MATCH'){'OBSERVED_949_READ_ONLY'}else{'INCOMPLETE_949_READ_ONLY'});stock=$script:lowReadStock;floor949=$a;floor832=@{status='NOT_REQUESTED_READ_ONLY_SCOPE'}}}
    $b=if($a.status -eq 'OBSERVED_QUIET_PULSE'){Invoke-FloorSeries 2 $Dir}else{Note 'LITTLE832 skipped: 949 not qualified';@{status='NOT_EXERCISED_949_PREREQUISITE'}}
    return [ordered]@{status=$(if($a.status -eq 'OBSERVED_QUIET_PULSE' -and $b.status -eq 'OBSERVED_QUIET_PULSE'){'OBSERVED_BOTH_QUIET_PULSES'}else{'INCOMPLETE_QUIET_PULSE'});floor949=$a;floor832=$b}
}
function Invoke-ApfsUse([string]$Dir,[int]$Seconds){
    Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
    Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'APFS lease starts stock'
    $work=Parse-Fields (Read-Field 'p1530_work_stats')
    if($work.state -in @('1','2','4')){throw 'Unresolved or failed worker; no APFS lease'}
    Note 'APFS: checking thermal headroom (read-only)'
    $admission=Get-CoolAdmission
    if(!$admission.ready){Note 'APFS: skipped, insufficient fresh thermal headroom';return @{status='NOT_EXERCISED_HEADROOM';admission=$admission;rollback='STOCK_UNCHANGED'}}
    $r=[ordered]@{status='incomplete';scope='bounded_normal_use_fixed_current_vnode_roots_not_repeat_userland_ABA';seconds=$Seconds;qualified=@();admission=$admission;rollback='NOT_CONFIRMED'}
    $before=Parse-Fields (Read-Field 'p1529_apfs_stats');$r.before=$before
    $file=Join-Path $Dir 'apfs-use.json'
    $r|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
    $r.expanded=[bool]$ExpandedApfs
    Set-Once $(if($ExpandedApfs){'p15371_apfs_lease'}else{'p1534_apfs_lease'}) $Seconds
    try{
        $lease=Parse-Fields (Read-Field 'p1534_apfs_lease_stats')
        Assert-Fields $lease @{version=1;mode=3;slots=0;active=0} 'lease before qualification'
        if([uint64]$lease.deadline -eq 0 -or [uint64]$lease.gen -le [uint64]$before.gen){throw 'Missing new lease identity'}
        $r.lease=$lease
        $slotsToTry=if($ExpandedApfs){@(2,3,0,1)}else{@(0,1)}
        $mask=0
        foreach($i in $slotsToTry){
            if(!(Test-WorkHeadroom (Parse-Fields (Read-Field 'p1530_temperature')))){break}
            $liveBefore=Parse-Fields (Read-Field 'p1534_apfs_lease_stats')
            Assert-Fields $liveBefore @{mode=3;gen=$lease.gen;deadline=$lease.deadline} 'lease identity before probe'
            if([uint64]$liveBefore.remaining_ms -lt 32000){break}
            Note "APFS: qualify fixed root slot=$i (single read, 30s bound)"
            $node=if($i -lt 2){'p1529_apfs_qual'+$i}else{'p15371_apfs_qual'+$i}
            $q=Parse-Fields (Read-Field $node 1 30000)
            Assert-Fields $q @{version=1;slot=$i;streams=2;legs=3;gen=$lease.gen} 'same-boot fixed root qualification'
            $r.qualified+=@($q)
            if($q.approved -eq '1'){
                Assert-Value $q.error 0 'APFS lease qualification'
                if([int]$q.entries -lt 128 -or [uint64]$q.probe_hits -eq 0){throw 'Incomplete fixed-root qualification'}
                $mask=$mask -bor (1 -shl $i)
            }elseif($q.error -notin @('2','35','45','95')){throw "APFS lease qualification failed slot=$i error=$($q.error)"}
        }
        if(!$mask -or (!$ExpandedApfs -and $mask -ne 3)){$r.status='NOT_EXERCISED_ROOTS';return $r}
        $live=Parse-Fields (Read-Field 'p1534_apfs_lease_stats')
        Assert-Fields $live @{mode=3;slots=$mask;active=1;gen=$lease.gen;deadline=$lease.deadline} 'bounded current-generation authority'
        if($ExpandedApfs){$r.rootBefore=Parse-Fields (Read-Field 'p15371_apfs_stats');Assert-Fields $r.rootBefore @{version=1;independent=1;slots=$mask;gen=$lease.gen} 'independent root authority'}
        $r.active=$live
        $r|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8
        $hits=Parse-Fields (Read-Field 'p1529_apfs_stats')
        $clock=[Diagnostics.Stopwatch]::StartNew();$rows=@();$nextNote=0
        Note "APFS fixed-root lease active; normal Home use permitted, no storage benchmark"
        # Deadline is kernel-owned; host stops early on heat and never renews.
        do{
            Pump 2000
            $t=Parse-Fields (Read-Field 'p1530_temperature')
            $l=Parse-Fields (Read-Field 'p1534_apfs_lease_stats')
            Assert-Fields $l @{mode=3;gen=$lease.gen;deadline=$lease.deadline} 'lease unchanged'
            $rows+=@{temp=$t;lease=$l}
            if($clock.ElapsedMilliseconds -ge $nextNote){Note "APFS: remaining_ms=$($l.remaining_ms) BIG=$($t.big) LITTLE=$($t.little) GPU=$($t.gpu)";$nextNote=$clock.ElapsedMilliseconds+10000}
            if(!(Test-WorkHeadroom $t) -or $l.active -ne '1'){break}
        }while($clock.ElapsedMilliseconds -lt (1000*$Seconds) -and $rows.Count -lt 151)
        $r.observations=$rows;$r.elapsedMs=$clock.ElapsedMilliseconds
        $r.after=Parse-Fields (Read-Field 'p1529_apfs_stats')
        Assert-Value $r.after.gen $lease.gen 'lease generation unchanged'
        $r.normalHits=[long]$r.after.normal_hits-[long]$hits.normal_hits
        if($r.normalHits -lt 0){throw 'APFS hit counter regressed'}
        if($ExpandedApfs){
            $r.rootAfter=Parse-Fields (Read-Field 'p15371_apfs_stats')
            Assert-Fields $r.rootAfter @{independent=1;slots=$mask;gen=$lease.gen} 'root generation unchanged'
            $r.rootHits=[ordered]@{};foreach($i in 0..3){$n=[long]$r.rootAfter['hits'+$i]-[long]$r.rootBefore['hits'+$i];if($n -lt 0 -or ($n -gt 0 -and !($mask -band (1 -shl $i)))){throw 'APFS root authority mismatch'};$r.rootHits['slot'+$i]=$n}
            $r.expandedQualified=[bool]($mask -band 12);$r.expandedHits=$r.rootHits.slot2+$r.rootHits.slot3
            $r.status=if($r.expandedHits -gt 0){'OBSERVED_EXPANDED_ROOT_HITS'}elseif($r.expandedQualified){'EXPANDED_ROOT_QUALIFIED_NO_NORMAL_HITS'}else{'NOT_EXERCISED_NEW_ROOTS'}
        }else{$r.status=if($r.normalHits -gt 0){'OBSERVED_LEASE_NORMAL_HITS'}else{'LEASE_QUALIFIED_NO_NORMAL_HITS'}}
        return $r
    }finally{
        # If transport or probe is uncertain the kernel deadline still denies
        # subsequent reuse; do not claim immediate physical cleanup.
        try{
            Note 'APFS: restoring stock mode'
            Restore-AwakeCandidate 'p1523_apfs_cursor'
            $end=Parse-Fields (Read-Field 'p1534_apfs_lease_stats')
            Assert-Fields $end @{mode=0;slots=0;active=0;deadline=0} 'lease rollback'
            if($ExpandedApfs){Assert-Fields (Parse-Fields (Read-Field 'p15371_apfs_stats')) @{independent=0;slots=0} 'independent root rollback'}
            if([uint64]$end.gen -le [uint64]$before.gen){throw 'APFS lease generation did not invalidate'}
            $r.rollback='READBACK_CONFIRMED'
            Note "APFS: $($r.status), stock restore confirmed"
        }catch{$r.rollback='NOT_CONFIRMED';$r.rollbackError=$_.Exception.Message;throw}
        finally{$r|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $file -Encoding UTF8}
    }
}
function Get-P1532Witness([string]$Dir,[string]$Tag){
    if($CoolQualification -or $ApfsUseSeconds){return (Snapshot @('p1533_floor_stats','p1534_floor_detail','p1536_write_stats','p1533_wifi_link','p1530_temperature','p1231_ufs_stats','p1534_apfs_lease_stats','p1529_apfs_stats') (Join-Path $Dir ('p1536-'+$Tag+'.txt')))}
    $keys=@('p1533_floor_stats','p1533_wifi_link','p1533_boot_info','p1532_wifi_history','p1532_wifi_backend','p1532_ufs_display_stats','p1231_ufs_stats','p1521_ufs_cpu_stats','p1521_boot_heat','p1521_startup_trace','p1530_temperature')
    # Avoid a long inventory before the temperature-sensitive workload.
    if($Tag -eq 'after'){$keys+=@(0..7|ForEach-Object {'p1532_wifi_row'+$_;'p1532_wifi_timing'+$_;'p1533_wifi_effective'+$_})}
    return (Snapshot $keys (Join-Path $Dir ('p1532-'+$Tag+'.txt')) -Optional)
}
# Optional stock-only fuel gauge window. Not a comparison with a short pulse.
function Get-AwakeBatteryWitness([string]$Raw,[int]$Seconds){
    $samples=@()
    foreach($m in [regex]::Matches($Raw,'max77705: fg: t (\d+) s, .*?current (-?\d+) mA, avg (-?\d+) mA, .*?voltage_uv (\d+), external (\d+), charger_state (\d+)')){
        $samples+=@{t=[uint64]$m.Groups[1].Value;current=[double]$m.Groups[2].Value;uv=[double]$m.Groups[4].Value;external=$m.Groups[5].Value;charger=$m.Groups[6].Value}
    }
    $steady=@();if($samples.Count -gt 4){$steady=@($samples|Select-Object -Skip 2 -First ($samples.Count-4))}
    $consistent=$false;$span=0;$mono=$true
    if($steady.Count){
        $consistent=@($steady|Where-Object {$_.external -ne $steady[0].external -or $_.charger -ne $steady[0].charger}).Count -eq 0
        for($i=1;$i -lt $steady.Count;$i++){if($steady[$i].t -le $steady[$i-1].t){$mono=$false}}
        $span=[double]$steady[-1].t-[double]$steady[0].t
    }
    $ok=$Seconds -ge 90 -and $steady.Count -ge 5 -and $span -ge 40 -and $consistent -and $mono
    return [ordered]@{qualifiedBatterySamples=$ok;rawSamples=$samples.Count;steadySamples=$steady.Count;spanSeconds=$span;external=$(if($consistent){$steady[0].external}else{$null});chargerState=$(if($consistent){$steady[0].charger}else{$null});batteryMeanSignedW=$(if($ok){($steady|ForEach-Object {$_.current*$_.uv/1e9}|Measure-Object -Average).Average}else{$null});usbInputW=$null;scope='stock_awake_battery_only_not_total_input_or_ABA'}
}
function Invoke-StockPower([string]$Dir){
    $report=[ordered]@{status='incomplete';scope='stock_awake_reference_only';seconds=$StockPowerSeconds}
    try{
        $a=Get-FloorSnapshot;Assert-FloorIdle $a.floor
        Assert-Value $a.floor.cur 1053000 'stock reference floor'
        $report.before=$a
        $radio=Get-RadioOff
        $path=Join-Path $Dir 'serial.log'
        $offset=(Get-Content -LiteralPath $path -Raw).Length
        $clock=[Diagnostics.Stopwatch]::StartNew();$next=0
        while($clock.ElapsedMilliseconds -lt 1000*$StockPowerSeconds){
            Pump 2000
            if($clock.ElapsedMilliseconds -ge $next){
                Assert-ScreenOn (Read-Field 'p9_panel_stats')
                Assert-Thermal
                Note "Stock power reference: elapsed_ms=$($clock.ElapsedMilliseconds)"
                $next=$clock.ElapsedMilliseconds+15000
            }
        }
        $z=Get-FloorSnapshot;Assert-FloorIdle $z.floor
        Assert-Value $z.floor.cur 1053000 'stock reference restored'
        Assert-Value $z.floor.seq $a.floor.seq 'no new floor ticket'
        Assert-RadioOffStable $radio (Get-RadioOff)
        $report.after=$z
        $raw=Get-Content -LiteralPath $path -Raw
        $report.battery=Get-AwakeBatteryWitness $raw.Substring($offset) $StockPowerSeconds
        $report.status=if($report.battery.qualifiedBatterySamples){'OBSERVED_STOCK_BATTERY_REFERENCE'}else{'NOT_EXERCISED_STABLE_BATTERY_SAMPLES'}
        return $report
    }finally{$report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $Dir 'stock-power.json') -Encoding UTF8}
}
function Assert-GpuLeaseStock($S){
    Assert-Fields $S @{version=1;active=0;mode=2;auto=1;domain=1;safe=1;fault=0;wake_failed=0} 'GPU lease stock'
}
function Test-GpuLeaseTerminal($S,[int]$Seconds){
    if($S.version -ne '1' -or $S.used -ne '1' -or $S.active -ne '0' -or $S.stop -ne '1' -or $S.mode -ne '2' -or $S.auto -ne '1' -or $S.domain -ne '1' -or $S.safe -ne '1' -or $S.fault -ne '0' -or $S.wake_failed -ne '0'){return $false}
    $limit=if($Seconds -eq 300){12}elseif($Seconds -eq 600){24}else{return $false}
    if([int]$S.limit -ne $limit -or $S.forced -notin @('0','1') -or [int]$S.jobs -lt 2 -or [int]$S.gates -gt $limit -or [int]$S.gates -ne ([int]$S.jobs+[int]$S.forced)){return $false}
    return [uint64]$S.elapsed_ms -ge 1000*$Seconds -and [uint64]$S.elapsed_ms -le 1000*$Seconds+15000 -and [uint64]$S.off_ms -gt 0 -and [uint64]$S.off_ms -le [uint64]$S.elapsed_ms
}
# P1540 host hotfix: the retained P1537 ABI reports only the latest publication
# race. Certify at most ONE observed empty-snapshot race, never waive errors.
function Get-GpuLeaseTransportEvidence($Before,$After,$AcpmA,$AcpmZ,$Verify,$AcpmVerify){
    foreach($s in @($Before,$After,$Verify)){
        Assert-Fields $s.transport @{version=1;uncertain=0} 'GPU lease transport'
        Assert-Fields $s.timeout @{version=1;uncertain=0} 'GPU lease timeout'
        foreach($k in @('mismatch','retry_fail','retry_ok','stale_drained','queue_full')){
            Assert-Value (Get-FieldNumber $s.transport $k) (Get-FieldNumber $Before.transport $k) "GPU lease hard transport $k"
        }
        Assert-Value (Get-FieldNumber $s.timeout 'timeouts') (Get-FieldNumber $Before.timeout 'timeouts') 'GPU lease timeouts'
    }
    $a=Get-FieldNumber $Before.transport 'arrivals_after_snapshot'
    $z=Get-FieldNumber $After.transport 'arrivals_after_snapshot'
    $v=Get-FieldNumber $Verify.transport 'arrivals_after_snapshot'
    $answersA=Get-FieldNumber $Before.transport 'answers';$answersZ=Get-FieldNumber $After.transport 'answers';$answersV=Get-FieldNumber $Verify.transport 'answers'
    if($z -lt $a -or $v -lt $z -or $answersZ -lt $answersA -or $answersV -lt $answersZ){throw 'ACPM counter regression'}
    $out=[ordered]@{status='UNPROVEN_RESTORED';delta=($v-$a);answersDelta=($answersV-$answersA);scope='latest_publication_race_not_retirement_trace'}
    if($v -ne $z){return $out}
    foreach($row in @($AcpmA,$AcpmZ,$AcpmVerify)){
        Assert-Fields $row @{version=1;valid=1;scope='observed_not_retired'} 'ACPM queue witness'
        $len=Get-FieldNumber $row 'len'
        if($len -lt 2 -or (Get-FieldNumber $row 'live_front') -ge $len -or (Get-FieldNumber $row 'live_rear') -ge $len){throw 'Invalid live ACPM queue index'}
        if($row.live_front -ne $row.live_rear){return $out}
    }
    if((Get-FieldNumber $AcpmA 'arrivals') -ne $a -or (Get-FieldNumber $AcpmZ 'arrivals') -ne $z -or (Get-FieldNumber $AcpmVerify 'arrivals') -ne $v){return $out}
    if($v -eq $a){$out.status='CLEAN_OBSERVED';return $out}
    if($v-$a -ne 1 -or $answersZ -le $answersA){return $out}
    foreach($k in @('seq','rear','front','next','found','head_seq','len')){
        if((Get-FieldNumber $AcpmZ $k) -ne (Get-FieldNumber $AcpmVerify $k)){return $out}
    }
    $seq=Get-FieldNumber $AcpmZ 'seq';$front=Get-FieldNumber $AcpmZ 'front';$len=Get-FieldNumber $AcpmZ 'len'
    if($seq -lt 1 -or $seq -gt 63 -or $front -ge $len){return $out}
    if($AcpmZ.found -ne '0' -or (Get-FieldNumber $AcpmZ 'rear') -ne $front -or (Get-FieldNumber $AcpmZ 'next') -ne (($front+1)%$len) -or (Get-FieldNumber $AcpmZ 'head_seq') -ne $seq){return $out}
    $out.status='SINGLE_MATCHED_PUBLICATION_OBSERVED'
    return $out
}
function Get-GpuLeaseRetiredEvidence($Before,$After,$AcpmA,$AcpmZ,$Verify,$AcpmVerify){
    foreach($s in @($Before,$After,$Verify)){
        Assert-Fields $s.transport @{version=1;uncertain=0} 'GPU lease transport'
        Assert-Fields $s.timeout @{version=1;uncertain=0} 'GPU lease timeout'
        foreach($k in @('mismatch','retry_fail','retry_ok','stale_drained','queue_full')){
            Assert-Value (Get-FieldNumber $s.transport $k) (Get-FieldNumber $Before.transport $k) "GPU lease hard transport $k"
        }
        Assert-Value (Get-FieldNumber $s.timeout 'timeouts') (Get-FieldNumber $Before.timeout 'timeouts') 'GPU lease timeouts'
    }
    $snaps=@($Before,$After,$Verify);$rows=@($AcpmA,$AcpmZ,$AcpmVerify)
    $a=Get-FieldNumber $Before.transport 'arrivals_after_snapshot'
    $v=Get-FieldNumber $Verify.transport 'arrivals_after_snapshot'
    $ans=Get-FieldNumber $Before.transport 'answers'
    $ansV=Get-FieldNumber $Verify.transport 'answers'
    if($v -lt $a -or $ansV -lt $ans){throw 'ACPM counter regression'}
    $out=[ordered]@{status='UNPROVEN_RESTORED';delta=($v-$a);answersDelta=($ansV-$ans);scope='exact_retired_publication'}
    $prior=$null
    for($i=0;$i -lt 3;$i++){
        $row=$rows[$i];$s=$snaps[$i]
        Assert-Fields $row @{version=1;valid=1;scope='exact_retired_publication'} 'ACPM retirement witness'
        $len=Get-FieldNumber $row 'len'
        if($len -lt 2 -or (Get-FieldNumber $row 'live_front') -ge $len -or (Get-FieldNumber $row 'live_rear') -ge $len){throw 'Invalid live ACPM queue index'}
        $x=Get-FieldNumber $row 'arrivals';$m=Get-FieldNumber $row 'matched';$u=Get-FieldNumber $row 'unclassified';$p=Get-FieldNumber $row 'pending'
        $answer=Get-FieldNumber $s.transport 'answers'
        if($null -ne $prior -and ($x -lt $prior.x -or $m -lt $prior.m -or $u -lt $prior.u -or $answer -lt $prior.answer)){throw 'ACPM counter regression'}
        if($p -ne 0 -or $row.live_front -ne $row.live_rear -or $x -ne ($m+$u) -or $x -ne (Get-FieldNumber $s.transport 'arrivals_after_snapshot')){return $out}
        $prior=@{x=$x;m=$m;u=$u;answer=$answer}
    }
    if($AcpmZ.arrivals -ne $AcpmVerify.arrivals -or $AcpmZ.matched -ne $AcpmVerify.matched -or $AcpmZ.unclassified -ne $AcpmVerify.unclassified){return $out}
    if($AcpmA.unclassified -ne $AcpmVerify.unclassified -or ((Get-FieldNumber $AcpmVerify 'matched')-(Get-FieldNumber $AcpmA 'matched')) -ne $out.delta -or ((Get-FieldNumber $After.transport 'answers')-$ans) -lt $out.delta){return $out}
    $out.status=if($out.delta -eq 0){'CLEAN_OBSERVED'}else{'MATCHED_RETIREMENTS_OBSERVED'}
    return $out
}
function Assert-DispTraceTerminal($Before,$Trace,$Disp,$Hold,[int]$Command){
    Assert-Fields $Trace @{version=1;scope='hold_phase_not_ack';ticket=((Get-FieldNumber $Before 'ticket')+1);cmd=$Command;phase=12} 'DISP trace terminal'
    $result=Get-FieldNumber $Trace 'result'
    if($result -notin @(1,2)){throw 'DISP terminal trace uncertain'}
    if((Get-FieldNumber $Disp 'pending') -eq 0){
        Assert-Value $result 2 'DISP trace refusal'
    }else{
        Assert-Fields $Trace @{result=1;seen=$Disp.seen;restored=$Disp.restored;samples=$Hold.samples;elapsed_ms=$Hold.elapsed_ms;reason=0} 'DISP trace corroboration'
        if((Get-FieldNumber $Trace 'ticks') -gt (Get-FieldNumber $Trace 'deadline')){throw 'DISP hold terminal exceeded command budget'}
    }
}
function Invoke-GpuLeaseLeg([string]$Dir,[string]$Leg,[bool]$Candidate){
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';leg=$Leg;candidate=$Candidate;seconds=$GpuLeaseSeconds;gestures=0;observations=@();optical='not_observed_user_assumes_clean'}
    $file=Join-Path $Dir ('gpu-lease-'+$Leg+'.json')
    try{
        $r.before=Get-FloorSnapshot;Assert-FloorIdle $r.before.floor
        Assert-Value $r.before.floor.cur 1053000 'GPU lease stock LITTLE floor'
        $radio=Get-RadioOff
        $g=Parse-Fields (Read-Field 'p1539_gpu_stats');Assert-GpuLeaseStock $g;$r.gpuBefore=$g
        $wait=[Diagnostics.Stopwatch]::StartNew()
        $quietSince=$null;$lastSample='';$quietSamples=0
        $quietLogOffset=(Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw).Length
        do{
            Assert-ScreenOn (Read-Field 'p9_panel_stats')
            $t=Parse-Fields (Read-Field 'p1530_temperature')
            $ready=Parse-Fields (Read-Field 'p1537_gpu_stats')
            $raw=Get-Content -LiteralPath (Join-Path $Dir 'serial.log') -Raw
            $segment=$raw.Substring([Math]::Min($quietLogOffset,$raw.Length))
            $quietLogOffset=$raw.Length
            $busy=@([regex]::Matches($segment,'cputop: \d+ s: (\d+)% in all:')|Where-Object {[int]$_.Groups[1].Value -gt 100}).Count -gt 0
            $ok=(Test-FloorHeadroom $t) -and (!$Candidate -or $ready.eligible -eq '1') -and !$busy
            if(!$ok){$quietSince=$null;$quietSamples=0;$lastSample=''}
            elseif($t.sample -ne $lastSample){if($null -eq $quietSince){$quietSince=$wait.ElapsedMilliseconds};$quietSamples++;$lastSample=$t.sample}
            if($ok -and $quietSamples -ge 3 -and ($wait.ElapsedMilliseconds-$quietSince) -ge 10000){break}
            if($wait.ElapsedMilliseconds -ge 1000*$CoolWaitSeconds){$r.status='NOT_EXERCISED_QUIET_GUARD';return $r}
            Pump 2000
        }while($true)
        $r.readiness=@{samples=$quietSamples;quiet_ms=$wait.ElapsedMilliseconds-$quietSince;scope='fresh_thermal_and_sampled_cputop_not_continuous_cpu_guard'}
        # Re-bracket after readiness wait; do not charge pre-window activity to a leg.
        $r.before=Get-FloorSnapshot;Assert-FloorIdle $r.before.floor
        Assert-Value $r.before.floor.cur 1053000 'GPU lease stock LITTLE floor at window start'
        $r.acpmBefore=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $r.startTemperature=$r.before.temp
        $r.presentBefore=Parse-Fields (Read-Field 'p127149_present_stats')
        $path=Join-Path $Dir 'serial.log';$offset=(Get-Content -LiteralPath $path -Raw).Length
        if($Candidate){
            Assert-Fields $g @{used=0;active=0} 'one GPU lease per boot'
            Set-Once 'p1539_gpu_lease' $(if($GpuAdaptive){601}else{$GpuLeaseSeconds})
            $r.acked=$true
            Assert-Fields (Parse-Fields (Read-Field 'p1539_gpu_stats')) @{used=1;active=1;mode=3;auto=0} 'GPU lease admitted'
            if($GpuAdaptive){Assert-Fields (Parse-Fields (Read-Field 'p1542_gpu_stats')) @{version=1;adaptive=1;active=1;scope='bounded_grace_not_scanout'} 'adaptive grace admitted'}
        }
        $clock=[Diagnostics.Stopwatch]::StartNew();$next=60000;$nextSample=0;$sceneOffset=$offset
        while($clock.ElapsedMilliseconds -lt 1000*$GpuLeaseSeconds){
            Pump 1000
            Assert-ScreenOn (Read-Field 'p9_panel_stats')
            $g=Parse-Fields (Read-Field 'p1539_gpu_stats')
            Assert-Fields $g @{version=1;fault=0;wake_failed=0} 'GPU lease fault guard'
            if($Candidate -and $g.active -eq '0'){Assert-GpuLeaseStock $g;$r.earlyTerminal=$g;break}
            if(!$Candidate){Assert-GpuLeaseStock $g}
            if($clock.ElapsedMilliseconds -ge $nextSample){
                $r.observations+=@(@{at_ms=$clock.ElapsedMilliseconds;gpu=$g;temp=Parse-Fields (Read-Field 'p1530_temperature')})
                $nextSample=$clock.ElapsedMilliseconds+10000
                $r|ConvertTo-Json -Depth 9|Set-Content -LiteralPath $file -Encoding UTF8
            }
            if($clock.ElapsedMilliseconds -ge $next -and $next -lt 1000*$GpuLeaseSeconds){
                $raw=Get-Content -LiteralPath $path -Raw
                $scenes=[regex]::Matches($raw.Substring([Math]::Min($sceneOffset,$raw.Length)),'hi: scene home=([01])[^\r\n]*')
                if(!$scenes.Count -or $scenes[$scenes.Count-1].Groups[1].Value -ne '1'){
                    if($Candidate -and $g.active -eq '1'){
                        Set-Once 'p1539_gpu_lease' 0
                        $r.terminal=Parse-Fields (Read-Field 'p1539_gpu_stats');Assert-GpuLeaseStock $r.terminal;$r.rollback='READBACK_CONFIRMED'
                    }
                    throw 'No fresh Home scene for matched automatic gesture; no further arm'
                }
                Send-GpuSwipeOnce ('lease-'+$Leg+'-'+$next);$r.gestures++;$next+=60000
                $sceneOffset=$raw.Length
            }
        }
        $r.observed_ms=$clock.ElapsedMilliseconds
        $raw=Get-Content -LiteralPath $path -Raw
        $r.battery=Get-AwakeBatteryWitness $raw.Substring($offset) $GpuLeaseSeconds
        $r.battery.scope='matched_awake_window_battery_only_not_total_usb_input'
        if($Candidate){
            $deadline=[Diagnostics.Stopwatch]::StartNew()
            do{
                $g=Parse-Fields (Read-Field 'p1539_gpu_stats')
                if($g.active -eq '0'){break}
                Pump 500
            }while($deadline.ElapsedMilliseconds -lt 15000)
            if($g.active -ne '0'){throw 'Lease deadline restoration not confirmed; no further writes'}
        }else{$g=Parse-Fields (Read-Field 'p1539_gpu_stats')}
        Assert-GpuLeaseStock $g;$r.terminal=$g;$r.rollback='READBACK_CONFIRMED'
        $r.after=Get-FloorSnapshot;Assert-FloorIdle $r.after.floor
        Assert-Value $r.after.floor.seq $r.before.floor.seq 'no new floor ticket'
        Assert-Value $r.after.floor.cur 1053000 'stock floor restored'
        $r.acpmAfter=Parse-Fields (Read-Field 'p1540_acpm_stats')
        Pump 200
        $r.acpmVerify=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $r.transportVerify=Get-FloorSnapshot;Assert-FloorIdle $r.transportVerify.floor
        Assert-Fields $r.transportVerify.floor @{seq=$r.before.floor.seq;cur=1053000} 'GPU lease verified floor'
        Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        $r.transportEvidence=Get-GpuLeaseRetiredEvidence $r.before $r.after $r.acpmBefore $r.acpmAfter $r.transportVerify $r.acpmVerify
        Note "GPU lease transport $($r.transportEvidence.status) arrivals_delta=$($r.transportEvidence.delta)"
        Assert-RadioOffStable $radio (Get-RadioOff)
        $r.presentAfter=Parse-Fields (Read-Field 'p127149_present_stats')
        Assert-Value $r.presentAfter.timeouts $r.presentBefore.timeouts 'present timeout delta'
        if([uint64]$r.presentAfter.gen -lt [uint64]$r.presentBefore.gen){throw 'present generation regression'}
        $r.presentGenDelta=[uint64]$r.presentAfter.gen-[uint64]$r.presentBefore.gen
        $r.presentScope='aggregate_not_exact_first_frame'
        if($Candidate -and $GpuAdaptive){
            $r.runtime=Parse-Fields (Read-Field 'p1542_gpu_stats')
            Assert-Fields $r.runtime @{version=1;adaptive=1;active=0;jobs=$g.jobs;present_closed=$g.jobs;scope='bounded_grace_not_scanout'} 'adaptive grace terminal'
            if((Get-FieldNumber $r.runtime 'grace_ms') -notin @(8000,10000,15000)){throw 'Adaptive grace outside bounded policy'}
            $raw=Get-Content -LiteralPath $path -Raw
            $r.runtimeWitness=Get-GpuRuntimeWitness ($raw.Substring([Math]::Min($offset,$raw.Length))) ([int]$g.jobs)
        }
        if($r.transportEvidence.status -eq 'UNPROVEN_RESTORED'){$r.status='TRANSPORT_EVIDENCE_INCOMPLETE_RESTORED';return $r}
        if($Candidate -and $GpuAdaptive -and !$r.runtimeWitness.complete){$r.status='TELEMETRY_INCOMPLETE_RESTORED';return $r}
        $r.status=if($r.observed_ms -lt (1000*$GpuLeaseSeconds-1000) -or $r.gestures -ne ($GpuLeaseSeconds/60-1)){'TRUNCATED_LEG_RESTORED'}elseif($Candidate){if(Test-GpuLeaseTerminal $g $GpuLeaseSeconds){'OBSERVED_REPEATED_GATES'}else{'NOT_EXERCISED_REPEATED_GATES'}}else{'OBSERVED_STOCK_WINDOW'}
        return $r
    }catch{$r.failure=$_.Exception.Message;throw}
    finally{$r|ConvertTo-Json -Depth 12|Set-Content -LiteralPath $file -Encoding UTF8}
}
function Get-GpuRuntimeWitness([string]$Raw,[int]$Jobs){
    $jobsByTicket=@{};$signals=@{};$rows=@();$valid=$true
    foreach($m in [regex]::Matches($Raw,'p1542-gpu-job: ([^\r\n]+)')){
        $j=Parse-Fields $m.Groups[1].Value;$k=[int](Get-FieldNumber $j 'ticket')
        if($k -lt 1 -or $k -gt $Jobs -or $jobsByTicket.ContainsKey($k)){$valid=$false;continue}
        Assert-Fields $j @{scope='first_completed_job_not_producer'} 'runtime job scope'
        $a=[uint64]$j.off_at;$b=[uint64]$j.wake_begin;$c=[uint64]$j.wake_end;$d=[uint64]$j.job_end
        $q=[uint64](Get-FieldNumber $j 'queued');[void](Get-FieldNumber $j 'owner')
        if(!$a -or $a -gt $b -or $b -gt $c -or $c -gt $d -or ($q -and $q -gt $b) -or [int]$j.next_grace -notin @(8000,10000,15000)){$valid=$false}
        $jobsByTicket[$k]=$j
    }
    foreach($m in [regex]::Matches($Raw,'p1542-gpu-present: ([^\r\n]+)')){
        $j=Parse-Fields $m.Groups[1].Value;$k=[int](Get-FieldNumber $j 'ticket')
        if($k -lt 1 -or $k -gt $Jobs -or $signals.ContainsKey($k)){$valid=$false;continue}
        Assert-Fields $j @{scope='first_notification_after_job_not_scanout'} 'runtime present scope'
        $signals[$k]=$j
    }
    $observed=0
    for($k=1;$k -le $Jobs;$k++){
        if(!$jobsByTicket.ContainsKey($k) -or !$signals.ContainsKey($k)){$valid=$false;continue}
        $j=$jobsByTicket[$k];$s=$signals[$k]
        $at=[uint64]$s.signal_at
        if($at -and $at -lt [uint64]$j.job_end){$valid=$false}
        if($at){$observed++}
        $rows+=@(@{ticket=$k;job=$j;notification=$s})
    }
    return @{complete=($valid -and $rows.Count -eq $Jobs);jobs=$Jobs;observedSignals=$observed;rows=$rows;scope='ordered_ticks_not_exact_frame_or_app_origin'}
}
function Invoke-GpuLeaseABA([string]$Dir){
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';seconds=$GpuLeaseSeconds;legs=@();scope='matched_gesture_aba_battery_only_no_usb_watts'}
    try{
        foreach($leg in @('A','B','Aafter')){
            try{$x=Invoke-GpuLeaseLeg $Dir $leg ($leg -eq 'B')}catch{
                $failed=Join-Path $Dir ('gpu-lease-'+$leg+'.json')
                if(Test-Path -LiteralPath $failed){$r.legs+=@(Get-Content -LiteralPath $failed -Raw|ConvertFrom-Json)}
                throw
            }
            $r.legs+=@($x)
            if($x.status -notin @('OBSERVED_STOCK_WINDOW','OBSERVED_REPEATED_GATES')){$r.status=$x.status;return $r}
        }
        $r.status='OBSERVED_REPEATED_GATES_ABA'
        $a=$r.legs[0];$b=$r.legs[1];$z=$r.legs[2]
        $same=$true
        foreach($x in $r.legs){
            if(!$x.battery.qualifiedBatterySamples -or $x.battery.external -ne $a.battery.external -or $x.battery.chargerState -ne $a.battery.chargerState){$same=$false}
            foreach($k in @('big','little','gpu')){if([Math]::Abs([int]$x.startTemperature[$k]-[int]$a.startTemperature[$k]) -gt 2000){$same=$false}}
        }
        $r.batteryComparable=$same
        $r.batteryDeltaW=if($same){[double]$b.battery.batteryMeanSignedW-([double]$a.battery.batteryMeanSignedW+[double]$z.battery.batteryMeanSignedW)/2}else{$null}
        $r.batteryDischargeComparable=$same -and $a.battery.external -eq '0'
        $r.usbInputW=$null
        return $r
    }finally{$r|ConvertTo-Json -Depth 14|Set-Content -LiteralPath (Join-Path $Dir 'gpu-lease-aba.json') -Encoding UTF8}
}
function Invoke-EarlyAwake([string]$Root,[bool]$Irq,[bool]$Scratch){
    $dir=Join-Path $Root '00-awake'
    New-Item -ItemType Directory -Path $dir -Force|Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null;$script:tail='';$script:stopSeen=$false;$script:monitor=$false;$script:navSent=@{}
    $report=[ordered]@{status='incomplete';scope='awake_no_panel_arm';boot='';prior=$null}
    $script:coolRemainingMs=1000*$CoolWaitSeconds
    try{
        if($CoolFirst){
            $coolDir=Join-Path $Root '00-cool-stock'
            $cmd=@('-NoProfile','-ExecutionPolicy','Bypass','-File',$PSCommandPath,'-Port',$Port,'-NoDispPilot','-MaxCycles','1','-OffSeconds','120','-PostWakeSeconds',"$PostWakeSeconds",'-OutDir',$coolDir)
            if($ExpectedBoot){$cmd+=@('-ExpectedBoot',$ExpectedBoot)}
            if($ExpectedPrior -ge 0){$cmd+=@('-ExpectedPrior',"$ExpectedPrior")}
            & (Join-Path $PSHOME 'powershell.exe') @cmd|Out-Host
            if($LASTEXITCODE -notin @(0,2)){throw 'CoolFirst stock cycle uncertain; no awake work'}
            $stock=Get-StockReport $coolDir 120
            Assert-Value $stock.count 1 'single cooldown stock cycle'
            $ExpectedBoot=$stock.last.boot;$ExpectedPrior=[int]$stock.last.bootCycle
            $report.coolFirst=@{boot=$ExpectedBoot;prior=$ExpectedPrior;path=$coolDir;scope='existing_guarded_stock_cycle_not_new_panel_path'}
        }
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false));$script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false));$script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000;$script:sp.Open()
        Pump 500
        $keys=@('p1545_revision','p1544_revision','p1543_revision','p1542_revision','p1541_revision','p1540_revision','p1539_revision','p1538_revision','p15371_revision','p1537_revision','p1536_revision','p1535_revision','p1534_revision','p1533_revision','p1532_revision','p1531_revision','p1530_revision','p1529_revision','p1528_revision','p1527_revision','p1526_revision','p1525_revision','p1524_revision','p1523_revision','p1522_revision','p1522_disp_hold_stats','p1521_revision','p152_revision','p152_disp_stats','p150_revision','p127149_revision','p127148_revision','p127148_panel_stats','p127148_auto_stats','p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats')
        $before=Snapshot $keys (Join-Path $dir 'snapshot-before.txt')
        $report.boot=$before.p1273_boot_identity;$report.prior=Get-ResumePrior $before -FreshOnly:$FreshBootOnly
        if($ExpectedBoot){Assert-Boot $ExpectedBoot $report.boot}
        if($ExpectedPrior -ge 0){Assert-Value $report.prior $ExpectedPrior 'awake expected prior'}
        foreach($node in @('p1523_apfs_cursor','p1529_var_coord','p1525_cooldown')){Assert-Value (Read-Field $node) 0 'awake stock'}
        if($BootIrqEvidence){
            # Capture actual mode even when the boot metadata is not USB-readable.
            $report.bootIrqCurrent=Read-Field 'p1522_ufs_irq'
            try{$report.bootIrq=Parse-Fields (Read-Field 'p1537_irq_boot_stats')}
            catch{
                if($_.Exception.Message -match '^p1537_irq_boot_stats refused: EPERM'){
                    $report.bootIrqStatus='USB_ABI_REFUSED'
                    throw "Boot IRQ metadata lacks USB access (EPERM); current IRQ spin=$($report.bootIrqCurrent). No candidate writes. Use corrected kernel; verify polling restore before further trials."
                }
                throw
            }
            Assert-Value $report.bootIrq.version 1 'boot IRQ ABI'
            if($report.bootIrq.requested -notin @('0','1')){throw 'Invalid boot IRQ opt-in'}
            $report.bootIrqEvidence=Snapshot @('p15371_irq_boot_window','p1537_irq_boot_stats','p1522_ufs_irq_stats','p1521_ufs_cpu_stats','p1521_startup_trace','p1231_ufs_stats','p1528_ufs_wait0','p1528_ufs_wait2','p1528_ufs_wait3','p1539_irq_stats') (Join-Path $dir 'boot-irq.txt')
            if($report.bootIrq.state -eq '2'){
                if($report.bootIrq.boot_spin -notin @('100','250')){throw 'Unexpected boot IRQ spin'}
                Assert-Value $report.bootIrqCurrent $report.bootIrq.boot_spin 'boot IRQ readback';Set-Once 'p1522_ufs_irq' 0
            }
            elseif($report.bootIrq.state -eq '0' -and $report.bootIrq.requested -eq '0'){Assert-Value $report.bootIrqCurrent 0 'polling boot reference'}
            elseif($report.bootIrq.state -ne '3'){throw 'Boot IRQ attempt not terminal; no candidate writes'}
            Assert-Value (Read-Field 'p1522_ufs_irq') 0 'boot evidence stock restored'
            Assert-Fields (Parse-Fields (Read-Field 'p1522_ufs_irq_stats')) @{spin_us=0;attached=0} 'IRQ disconnected'
            Assert-Fields (Parse-Fields (Read-Field 'p1539_irq_stats')) @{active=0;sleepers=0} 'hybrid IRQ quiesced'
            $br=Parse-Fields $report.bootIrqEvidence.p15371_irq_boot_window
            Assert-Fields $br @{version=1;state=$report.bootIrq.state;scope='cumulative_bracket_not_cpu'} 'boot IRQ bracket'
            if($report.bootIrq.requested -eq '1'){
                if([uint64]$br.begin_us -eq 0 -or [uint64]$br.end_us -lt [uint64]$br.begin_us){throw 'Invalid boot IRQ activation times'}
            }else{Assert-Fields $br @{state=0;begin_us=0;end_us=0} 'no IRQ activation on polling boot'}
            foreach($k in @('waits','spin','sleep','timeouts')){$suffix=if($k -in @('spin','sleep')){'_us'}else{''};if([uint64]$br[$k+'_z'+$suffix] -lt [uint64]$br[$k+'_a'+$suffix]){throw "Boot IRQ bracket regressed: $k"}}
            if($br.timeouts_a -ne $br.timeouts_z){throw 'Boot IRQ activation crossed timeout'}
        }else{Assert-Value (Read-Field 'p1522_ufs_irq') 0 'awake stock IRQ'}
        Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
        if($CoolQualification){$report.radioBefore=Get-RadioOff}
        $report.witnessBefore=Get-P1532Witness $dir 'before'
        if($ExpandedApfs){$report.apfs=Invoke-ApfsUse $dir $ApfsUseSeconds; $report|ConvertTo-Json -Depth 12|Set-Content -LiteralPath (Join-Path $dir 'awake-summary.json') -Encoding UTF8}
        if($IncludeAwakeFloor){Note 'Awake: floor qualification';$report.floor=Invoke-AwakeFloor $dir;Note "Awake: floor result $($report.floor.status)"}
        $report|ConvertTo-Json -Depth 12|Set-Content -LiteralPath (Join-Path $dir 'awake-summary.json') -Encoding UTF8
        Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
        if($GpuAwakeSeconds){
            if($AdaptiveSeconds -and $report.floor.rollback -ne 'READBACK_CONFIRMED' -and $report.floor.rollback -ne 'STOCK_UNCHANGED'){throw 'Adaptive closure not confirmed'}
            $report.gpu=Invoke-GpuAwake $dir
        }
        if($GpuLeaseSeconds){if($GpuOperational){$report.gpuLease=Invoke-GpuLeaseLeg $dir 'B' $true;$report.gpuLease['scope']='single_guarded_600s_home_not_aba';$report.gpuLease['batteryComparable']=$false;$report.gpuLease['usbInputW']=$null}else{$report.gpuLease=Invoke-GpuLeaseABA $dir}}
        if(!$ExpandedApfs){$report.apfs=if($ApfsUseSeconds){Invoke-ApfsUse $dir $ApfsUseSeconds}elseif($SkipAwakeApfs -or $FloorOnly){[ordered]@{status='NOT_REQUESTED';rollback='STOCK_UNCHANGED'}}else{Invoke-EarlyApfs $dir}}
        $report|ConvertTo-Json -Depth 10|Set-Content -LiteralPath (Join-Path $dir 'awake-summary.json') -Encoding UTF8
        if($Irq){$report.irq=Invoke-EarlyIrq $dir $Scratch}
        $report.witnessAfter=Get-P1532Witness $dir 'after'
        $report.p1537=Snapshot @('p1539_gpu_stats','p1539_irq_stats','p15371_apfs_stats','p15371_irq_boot_window','p15371_wifi_stats','p1537_acpm_stats','p1537_irq_boot_stats','p1537_adaptive_stats','p1537_gpu_stats') (Join-Path $dir 'p1537-final.txt')
        if($StockPowerSeconds){$report.stockPower=Invoke-StockPower $dir}
        if($CoolQualification){$report.idleWitness=Snapshot @('p127149_present_stats','p127148_gpu_stats','g3d_lab_stats') (Join-Path $dir 'idle-witness.txt') -Optional}
        if(!$CoolQualification -and !$ApfsUseSeconds){
            $bootKeys=@();foreach($bin in 0..5){$bootKeys+=@(0..7|ForEach-Object {'p1533_boot_task'+$bin+'_'+$_;'p1533_boot_name'+$bin+'_'+$_})}
            $report.bootTrace=Snapshot $bootKeys (Join-Path $dir 'p1533-boot-bins.txt') -Optional
        }
        if($CoolQualification){$report.radioAfter=Get-RadioOff;Assert-RadioOffStable $report.radioBefore $report.radioAfter}
        $after=Snapshot $keys (Join-Path $dir 'snapshot-after.txt')
        Assert-Boot $report.boot $after.p1273_boot_identity
        Assert-Value (Get-ResumePrior $after) $report.prior 'awake suite no panel cycle'
        $report.status='safe_complete'
    }catch{$report.detail=$_.Exception.Message;Note "STOP awake: $($report.detail)"}
    finally{
        if($script:sp){if($script:sp.IsOpen){try{[void](Read-Chunk)}catch{};$script:sp.Close()};$script:sp.Dispose()}
        if($script:log){$script:log.Dispose()}
        if($script:events){$script:events.Dispose();$script:events=$null}
        $report|ConvertTo-Json -Depth 10|Set-Content -LiteralPath (Join-Path $dir 'awake-summary.json') -Encoding UTF8
    }
    return $report
}
function Save-IntegratedCheckpoint($Results,[string]$Root,$Awake){
    ConvertTo-Json -InputObject @($Results) -Depth 10|Set-Content -LiteralPath (Join-Path $Root 'integrated.json') -Encoding UTF8
    $summary=Get-IntegratedPerformance $Results $Root
    $summary['awake']=$Awake
    $base=Join-Path $Root 'baseline-reference.json'
    if(Test-Path -LiteralPath $base){$summary['baseline']=Get-Content -LiteralPath $base -Raw|ConvertFrom-Json}
    $summary|ConvertTo-Json -Depth 12|Set-Content -LiteralPath (Join-Path $Root 'performance-summary.json') -Encoding UTF8
}
function Invoke-Integrated {
    $root=$OutDir
    New-Item -ItemType Directory -Path $root -Force|Out-Null
    $exe=Join-Path $PSHOME 'powershell.exe'
    $common=@('-NoProfile','-ExecutionPolicy','Bypass','-File',$PSCommandPath,'-Port',$Port,'-OffSeconds',"$OffSeconds",'-PostWakeSeconds',"$PostWakeSeconds")
    if($ManualPower){$common+='-ManualPower'}
    $awake=if($ResumeStock){[ordered]@{status='NOT_EXERCISED_RESUME_STOCK'}}else{Invoke-EarlyAwake $root ([bool]$IncludeIrq) ([bool]$IncludeScratch)}
    Save-IntegratedCheckpoint @() $root $awake
    if(!$ResumeStock -and $awake.status -ne 'safe_complete'){Write-Warning 'Awake suite unsafe or uncertain; no panel arm.';return 1}
    $ladder=Join-Path $root '00-stock'
    $cmd=$common+@('-NoDispPilot','-OutDir',$ladder,'-MaxCycles',"$MaxCycles")
    if($VisualReview){$common+='-VisualReview';$cmd+='-VisualReview'}
    if($FreshBootOnly){$cmd+='-FreshBootOnly'}
    if(!$ResumeStock){$cmd+=@('-ExpectedBoot',$awake.boot,'-ExpectedPrior',"$($awake.prior)")}
    if($ResumeStock){
        $ladder=(Resolve-Path -LiteralPath $ResumeStock).Path
        Write-Host "Reuse completed stock report: $ladder (next child must verify live boot and reviewed count)"
    }else{
        & $exe @cmd|Out-Host
        $code=$LASTEXITCODE
        if($code -notin @(0,2)){Write-Warning 'Baseline uncertain; no candidates started.';return $code}
    }
    $stock=Get-StockReport $ladder $OffSeconds
    $summary=$stock.summary;$last=$stock.last
    [ordered]@{source=$ladder;count=$stock.count;boot=$last.boot;bootCycle=$last.bootCycle;summary=$summary}|ConvertTo-Json -Depth 6|Set-Content (Join-Path $root 'baseline-reference.json') -Encoding UTF8
    Save-IntegratedCheckpoint @() $root $awake
    $boot=$last.boot;$prior=[int]$last.bootCycle
    $results=@();$all=(!$ResumeStock -and (!$IncludeAwakeFloor -or $awake.floor.status -eq 'OBSERVED_BOTH_QUIET_PULSES') -and $awake.apfs.status -eq 'OBSERVED_NORMAL_USERLAND_HITS' -and (!$IncludeIrq -or ($awake.irq.status -eq 'OBSERVED_SAMPLED_READ_MATCH' -and (!$IncludeScratch -or $awake.irq.scratch.status -eq 'OBSERVED_SCRATCH_ABA_MATCH'))));$stageReady=[bool]$last.module.stageQualified;$aboxReady=[bool]$last.module.aboxQualifiedAfter;$activeReady=($last.module.active_ms -gt 0 -and $last.module.floor598_ms -gt 0);$stock20=$false;$worker20=$false;$epochs=@{};$warmNeeded=$false
    foreach($phase in @(Get-IntegratedPlan ([bool]$IncludeIrq) ([bool]$IncludeWorkerControls) ([bool]$IncludeScratch) ([bool]$IncludeVarCoord))){
        if($prior -ge 64){throw 'Kernel reviewed cycle limit reached'}
        if((($phase.kind -in @('retry','stockhold','cooldown','warm','varcoord')) -and !$stageReady) -or ($phase.name -in @('B0b-abox','W3-abox') -and !$aboxReady) -or ($phase.kind -eq 'warm' -and !$warmNeeded) -or ($phase.kind -eq 'retry' -and !$activeReady) -or ($phase.kind -eq 'varcoord' -and (!$activeReady -or !$aboxReady)) -or ($phase.name -eq 'C4-stock400-60' -and !$stock20) -or ($phase.name -eq 'C2-worker60' -and !$worker20)){
            $all=$false;$results+= [ordered]@{phase=$phase.name;kind=$phase.kind;boot=$boot;cycle=$prior;exercise='NOT_EXERCISED_PREREQUISITE'}
            Save-IntegratedCheckpoint $results $root $awake
            continue
        }
        $dir=Join-Path $root $phase.name
        Write-Host "INTEGRATED $($phase.name), verified prior=$prior"
        $cmd=$common+@('-NoDispPilot','-MaxCycles','1','-ExpectedBoot',$boot,'-ExpectedPrior',"$prior",'-OutDir',$dir)+@($phase.args)
        & $exe @cmd|Out-Host
        $code=$LASTEXITCODE
        if($code -notin @(0,2)){$results+=[ordered]@{phase=$phase.name;kind=$phase.kind;cycle=$prior;exercise='STOPPED_UNCERTAIN';path=$dir};Save-IntegratedCheckpoint $results $root $awake;Write-Warning 'Candidate stopped; no later phase started.';return $code}
        $childRows=@(Read-CycleResults (Join-Path $dir 'results.json'))
        Assert-Value $childRows.Count 1 'single candidate result count'
        $r=$childRows[0]
        Assert-Boot $boot $r.boot
        Assert-Value $r.bootPrior $prior 'integrated prior'
        Assert-Value $r.bootCycle ($prior+1) 'integrated cycle'
        Assert-Value $r.status 'pass' 'integrated panel'
        Assert-Value $r.kernelReview 'confirmed' 'integrated kernel review'
        Assert-Value $r.module.transportStatus 'CLEAN_OBSERVED' 'integrated transport'
        Assert-Value $r.module.experimentRollback 'READBACK_CONFIRMED' 'integrated rollback'
        $prior=[int]$r.bootCycle
        $stageReady=[bool]$r.module.stageQualified;$aboxReady=[bool]$r.module.aboxQualifiedAfter
        if($phase.kind -eq 'stock'){$activeReady=($r.module.active_ms -gt 0 -and $r.module.floor598_ms -gt 0);$warmNeeded=($r.module.off_ms -gt 0 -and $r.module.hot_ms -ge 0.5*$r.module.off_ms)}
        $exercise=Get-PhaseExercise $phase.kind $r.module
        if($phase.name -eq 'C3-stock400-20'){$stock20=$exercise -eq 'OBSERVED_NO_DVFS'}
        if($phase.name -eq 'C1-worker20'){$worker20=$exercise -eq 'OBSERVED_WORKER_ONLY'}
        if($phase.kind -eq 'apfs' -and $r.module.apfsUserlandSummary.status -ne 'OBSERVED_NORMAL_USERLAND_HITS'){$all=$false}
        if($phase.kind -eq 'irq' -and $IncludeScratch -and $r.module.scratchSummary.status -ne 'OBSERVED_SCRATCH_ABA_MATCH'){$all=$false}
        if($exercise -like 'NOT_EXERCISED*'){$all=$false}
        $results+= [ordered]@{phase=$phase.name;kind=$phase.kind;boot=$boot;cycle=$prior;mode=$r.mode;exercise=$exercise;module=$r.module}
        Merge-GlPhaseEvidence $epochs $phase (Get-Content -LiteralPath (Join-Path (Join-Path $dir $r.mode) 'serial.log') -Raw)
        Update-GlVerdicts $results $epochs
        ConvertTo-Json -InputObject @($epochs.Values) -Depth 8|Set-Content (Join-Path $root 'gl-epochs.json') -Encoding UTF8
        Save-IntegratedCheckpoint $results $root $awake
    }
    Save-IntegratedCheckpoint $results $root $awake
    Write-Host "INTEGRATED REPORT: $root; observed work is not a performance or integrity qualification."
    $all=$all -and @($results|Where-Object {$_.exercise -like 'NOT_EXERCISED*'}).Count -eq 0
    if(!$all){return 2};return 0
}
function Run-Trial([int]$Selector,[string]$PreviousBoot,[int]$Prior,[int]$Seconds,[string]$Profile,[int]$Attempt=1){
    # Directory ordinal is local; bootCycle below is the cumulative kernel count.
    $name=('cycle-{0:D2}-{1}-{2}s' -f $Attempt,$Profile,$Seconds)
    $dir=Join-Path $OutDir $name
    New-Item -ItemType Directory -Path $dir | Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null
    $script:stopSeen=$false;$script:tail='';$script:monitor=$false
    $script:selector=$Selector;$script:guard=[int]($Selector -eq 2);$script:offSeen=$false;$script:wakeSeen=$false;$script:powerSent=@{};$script:navSent=@{}
    $status='incomplete';$detail='';$boot='';$visual='unreviewed';$hostPass=$false;$kernelReview='not_attempted'
    $Power=$Seconds -ge 90
    $auto=$true
    $evidence=[ordered]@{};$admittedPrior=$null
    try{
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false))
        $script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false))
        $script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000
        $script:sp.Open()
        Note "REV15.2.25 HOST $name; prepare Home Screen, fixed brightness. Do not use PuTTY simultaneously."
        Pump 500
        $preNames=@('p1545_revision','p1544_revision','p1543_revision','p1542_revision','p1541_revision','p1540_revision','p1539_revision','p1538_revision','p15371_revision','p1537_revision','p1536_revision','p1535_revision','p1534_revision','p1533_revision','p1532_revision','p1531_revision','p1530_revision','p1529_revision','p1528_revision','p1527_revision','p1526_revision','p1525_revision','p1524_revision','p1523_revision','p1522_revision','p1522_disp_hold_stats','p1521_revision','p152_revision','p152_disp_stats','p150_revision','p127149_revision','p127148_revision','p127148_panel_stats','p127148_auto_stats','p127147_revision','p9_panel_stats','p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271467_recovery_stats','p127147_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats')
        $before=Snapshot $preNames (Join-Path $dir 'snapshot-before.txt')
        $boot=$before.p1273_boot_identity
        if($PreviousBoot){Assert-Boot $PreviousBoot $boot}
        $livePrior=Get-ResumePrior $before -FreshOnly:($FreshBootOnly -and $Attempt -eq 1) -AllowReviewedBlank:(!$VisualReview)
        if(!$VisualReview -and (Parse-Fields $before.p9_panel_stats).display_requested -eq '0'){
            if($Prior -ge 0){Assert-Value $livePrior $Prior 'expected reviewed cycle count before navigation'}
            [void](Restore-ReviewedAwake $before 'preflight')
            $before=Snapshot $preNames (Join-Path $dir 'snapshot-resumed-awake.txt')
            Assert-Boot $boot $before.p1273_boot_identity
            Assert-Value (Get-ResumePrior $before) $livePrior 'ordinary wake preserved reviewed count'
        }
        if($Prior -ge 0){Assert-Value $livePrior $Prior 'expected reviewed cycle count'}
        $Prior=$livePrior;$admittedPrior=$Prior
        # Prior isolated clock attempts may be closed without optical claims only after exact restoration.
        Assert-Fields (Parse-Fields $before.p152_disp_stats) @{pending=0;active=0;fault=0;persistent=0;transport_uncertain=0} 'unattended clock state'
        Note "Verified boot $boot; reviewed cycles=$Prior; stage=$((Parse-Fields $before.p127148_auto_stats).stage)"
        Assert-Boot $boot (Read-Field 'p1273_boot_identity')
        Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
        Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        if($PosterCacheSeconds -or $WifiReuseSeconds -or $DispLadder){
            Assert-Value (Read-Field 'p1522_ufs_irq') 0 'independent cycle requires polling stock; run BootIrqEvidence first after i37=1 reboot'
        }
        if($PosterCacheSeconds -or $WifiReuseSeconds){
            Assert-Value (Read-Field 'p15371_poster') 0 'poster stock before cycle'
            Assert-Value (Parse-Fields (Read-Field 'p15371_wifi_stats')).active 0 'WiFi reuse off before cycle'
        }
        if($RequireCoolOff -or $WifiReuseSeconds){
            $evidence['coolOffPreflight']=Get-P1545CoolAdmission $script:p1545OffReference
            if(!$evidence.coolOffPreflight.ready){throw 'NOT_EXERCISED_THERMAL before OFF configuration'}
            if(!$script:p1545OffReference){$script:p1545OffReference=$evidence.coolOffPreflight.last}
        }
        if($Prior -eq 0){Set-Once 'p127147_mode' $Selector}
        $stageBefore=Get-FieldNumber (Parse-Fields $before.p127148_auto_stats) 'stage'
        Configure-Profile $Profile $dir $stageBefore
        $apfsA=$null;$apfsBefore=$null;$apfsExtra=[ordered]@{};$apfsUnavailable=@()
        $workA=$null;$workB=$null;$workZ=$null
        $evidence['scratchRequested']=[bool]$IncludeScratch
        if($ApfsQualified){$workA=Run-FixedWork 1 $dir 'apfs-A'}
        if($IncludeScratch){$workA=Run-FixedWork 3 $dir 'scratch-A'}
        if($ApfsCursor){
            Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'APFS stock baseline'
            $apfsA=Get-DirBenchmark (Join-Path $dir 'apfs-dir-A')
            foreach($node in @('p1527_apfs_dir_private','p1527_apfs_dir_lib')){
                $a=Get-DirBenchmark (Join-Path $dir ($node+'-A')) $node -OptionalBaseline
                if($a){$apfsExtra[$node]=$a}else{$apfsUnavailable+=$node}
            }
            $evidence['apfsUnavailable']=$apfsUnavailable
            $apfsBefore=Parse-Fields (Read-Field 'p1523_apfs_cursor_stats')
            $evidence['apfsDirIntegrity']='NOT_EXERCISED'
        }
        $quietEffective=if($stageBefore -ge 5){$UfsQuietMs}else{1500}
        $coolEffective=if($stageBefore -ge 5 -and ($Cooldown -ne 2 -or (Get-FieldNumber (Parse-Fields $before.p1277_auto_stats) 'abox_driver_ok') -eq 1)){$Cooldown}else{0}
        $varEffective=[bool]($VarCoord -and $stageBefore -ge 5 -and (Get-FieldNumber (Parse-Fields $before.p1277_auto_stats) 'abox_driver_ok') -eq 1)
        $extra=Get-ExperimentProfile $UfsIrqSpin $GlTimingStride -Exact:$GlExact -QuietMs:$quietEffective -Cursor:$ApfsCursor -CooldownMode:$coolEffective -Qualified:$ApfsQualified -Coord:$varEffective
        if($VarCoord){Assert-Value (Read-Field 'p12712_var_sync') 0 'stock flush policy'}
        $evidence['varCoordRequested']=[bool]$VarCoord
        $evidence['varCoordEffective']=$varEffective
        $evidence['cooldownRequested']=$Cooldown
        $evidence['cooldownMode']=$coolEffective
        $evidence['ufsQuietRequested']=$UfsQuietMs
        $evidence['ufsQuietMs']=$quietEffective
        $evidence['apfsCursorRequested']=[bool]$ApfsCursor
        $evidence['apfsQualifiedRequested']=[bool]$ApfsQualified
        if($UfsIrqSpin){
            Assert-Value (Read-Field 'p1522_ufs_irq') 0 'IRQ fingerprint baseline polling'
            $fingerA=@(Get-ReadFingerprints (Join-Path $dir 'ufs-read-A.txt'))
            $readA=Get-TimedReadWindow (Join-Path $dir 'ufs-timed-A.json') $fingerA 0
        }
        foreach($k in $extra.Keys){
            if((Read-Field $k) -ne [string]$extra[$k]){Set-Once $k $extra[$k]}
            Assert-Value (Read-Field $k) $extra[$k] $k
        }
        $extra|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $dir 'rev1545-profile.json') -Encoding UTF8
        if($ApfsQualified){
            $qualified=@()
            try{
                foreach($i in 0..1){
                    $q=Parse-Fields (Read-Field ('p1529_apfs_qual'+$i) 1 30000)
                    Assert-Fields $q @{version=1;slot=$i;streams=2;legs=3} 'APFS qualification'
                    $qualified+=$q
                    if($q.approved -eq '1'){
                        Assert-Fields $q @{error=0} 'qualified root directory'
                        if((Get-FieldNumber $q 'entries') -lt 128 -or (Get-FieldNumber $q 'probe_hits') -eq 0){throw 'APFS qualification witness incomplete'}
                    }elseif($q.error -notin @('2','45','95')){throw "APFS qualification failed slot=$i error=$($q.error)"}
                }
                $qualified|ConvertTo-Json -Depth 4|Set-Content -LiteralPath (Join-Path $dir 'apfs-qualified.json') -Encoding UTF8
                $evidence['apfsQualified']=$qualified
            }catch{
                if(!$script:stopSeen){Set-Once 'p1523_apfs_cursor' 0;Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'failed qualification rollback'}
                throw
            }
        }
        if($ApfsCursor -and $apfsA){
            try{
                $apfsB=Get-DirBenchmark (Join-Path $dir 'apfs-dir-B');Assert-DirFingerprint $apfsA $apfsB
                foreach($node in $apfsExtra.Keys){Assert-DirFingerprint $apfsExtra[$node] (Get-DirBenchmark (Join-Path $dir ($node+'-B')) $node)}
                $evidence['apfsDirIntegrity']='INITIAL_SAMPLED_MATCH'
            }catch{
                if(!$script:stopSeen){Set-Once 'p1523_apfs_cursor' 0;Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'candidate mismatch rollback'}
                throw
            }
        }
        if($ApfsQualified -and $workA.status -eq 'PASS'){
            try{
                $workB=Run-FixedWork 2 $dir 'apfs-B'
                Assert-UserDirMatch $workA $workB
            }catch{
                if(!$script:stopSeen){
                    $ws=Parse-Fields (Read-Field 'p1530_work_stats')
                    if($ws.state -notin @('1','2') -and (Parse-Fields (Read-Field 'p9_panel_stats')).display_requested -eq '1'){
                        Set-Once 'p1523_apfs_cursor' 0;Assert-Value (Read-Field 'p1523_apfs_cursor') 0 'failed userland APFS rollback'
                    }
                }
                throw
            }
        }
        if($IncludeScratch -and $workA.status -eq 'PASS'){
            try{$workB=Run-FixedWork 4 $dir 'scratch-B'}catch{
                if(!$script:stopSeen){
                    $ws=Parse-Fields (Read-Field 'p1530_work_stats')
                    if($ws.state -notin @('1','2') -and (Parse-Fields (Read-Field 'p9_panel_stats')).display_requested -eq '1'){
                        Set-Once 'p1522_ufs_irq' 0;Assert-Value (Read-Field 'p1522_ufs_irq') 0 'failed scratch rollback'
                    }
                }
                throw
            }
        }
        if($UfsIrqSpin){
            $fingerB=@(Get-ReadFingerprints (Join-Path $dir 'ufs-read-B.txt'))
            Assert-ReadFingerprints $fingerA $fingerB
            $readB=Get-TimedReadWindow (Join-Path $dir 'ufs-timed-B.json') $fingerA $UfsIrqSpin
            $evidence['ufsReadIntegrity']='INITIAL_SAMPLED_MATCH'
        }
        Assert-Value (Read-Field 'p127147_mode') $Selector 'selector'
        Set-Once 'p127147_board_probe' 1
        $board=Snapshot @('p127147_board_stats') (Join-Path $dir 'snapshot-board.txt')
        Assert-Fields (Parse-Fields $board.p127147_board_stats) @{valid='f';ownership=0;pmic_read=0;reset_write=0;rail_write=0} 'board'
        Set-Once 'p127147_scanout_probe' 1
        [void](Snapshot @('p127147_stats','p12714_gpu_stats','p12713_idle_stats','p127545_disp_stats','p127142_charger_stats') (Join-Path $dir 'snapshot-before-extra.txt') -Optional)
        $platformKeys=@('p1533_wifi_link','p1533_floor_stats','p1532_wifi_history','p1532_wifi_backend','p1532_ufs_display_stats','p1231_ufs_stats','p1531_wifi_scan_shape','p1530_wifi_scan_stats','p1529_var_stats','p1529_apfs_stats','p1525_cooldown_stats','p1523_ufs_map_stats','p1523_apfs_cursor_stats','p1522_retry_stats','p1522_disp_hold_stats','p1522_ufs_irq_stats','p1522_ufs_dma_stats','p1522_gpu_wake_stats','p1521_startup_trace','p1521_boot_heat','p1521_wake_heat','p1521_ufs_cpu_stats','p152_vsync_stats','p152_thermal_stats','p152_startup_stats','p152_cpu_retry_stats','p152_ufs_latency_stats','p152_disp_stats','p1277_psci_stats','p12_wfi_stats','p150_idle_stats','p150_ufs_stats','p150_transport_stats','p127149_bus_plan','p127149_transport_stats','p127149_present_stats','p127149_wifi_stats','p127149_poll_stats','p127149_idle_stats','p12712_idle_stats','p12713_idle_stats','p12710_auto_stats','p12713_ufs_stats','p127148_fvp_plan','p127545_ect_mif','p127545_ect_int','p127545_int_bounds','p127143_bus_plan','p127545_cmu','p127148_pd_stats','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices')
        $platformBefore=Snapshot $platformKeys (Join-Path $dir 'platform-before.txt') -Optional
        Assert-FloorIdle (Parse-Fields (Read-Field 'p1533_floor_stats'))
        $platformBefore['p1533_wifi_link']=Read-Field 'p1533_wifi_link'
        if($ExpectedWifiLink -ge 0){Assert-Fields (Parse-Fields $platformBefore.p1533_wifi_link) @{on=1;linked=$ExpectedWifiLink} 'requested Wi-Fi link control'}
        if($VarCoord){$platformBefore['p1529_var_stats']=Read-Field 'p1529_var_stats'}
        if($ApfsQualified){$platformBefore['p1529_apfs_stats']=Read-Field 'p1529_apfs_stats'}
        if($Cooldown){$platformBefore['p1525_cooldown_stats']=Read-Field 'p1525_cooldown_stats';$platformBefore['p1527_cooldown_stats']=Read-Field 'p1527_cooldown_stats'}
        $newBefore=Snapshot @('p152_thermal_stats','p152_startup_stats','p152_cpu_retry_stats','p152_ufs_latency_stats','p152_disp_stats') (Join-Path $dir 'rev152-before.txt')
        foreach($k in $newBefore.Keys){$platformBefore[$k]=$newBefore[$k]}
        $skipPilot=[bool](!$DispLadder -or $NoDispPilot -or $UsbMeter -or $Profile -eq 'Rev152Control' -or $UfsIrqSpin -or $GlExact -or $GlTimingStride -ne 1 -or $UfsQuietMs -ne 1500 -or $ApfsCursor -or $VarCoord)
        $want=Select-DispPulse $newBefore.p152_disp_stats $stageBefore $skipPilot
        $holdBefore=Read-Field 'p1522_disp_hold_stats'
        $holdCommand=Select-DispHold $newBefore.p152_disp_stats $holdBefore $stageBefore ([bool]($skipPilot -or $NoDispHold -or $want)) $Seconds
        $holdSeconds=0
        if($holdCommand){$holdSeconds=$holdCommand%100;$want=$holdCommand-$holdSeconds}
        $controlSeconds=$StockHoldSeconds;$controlWorker=[bool]$WorkerOnly;$controlCommand=0;$controlDiag=$false
        if(!$controlSeconds -and $DispLadder -and !$skipPilot -and !$NoDispHold -and $stageBefore -ge 5){
            Assert-Fields (Parse-Fields $newBefore.p152_disp_stats) @{fault=0;active=0;pending=0;persistent=0;transport_uncertain=0} 'stock diagnostic DISP admission'
            $controlCommand=Select-DispControl $holdBefore $Seconds (Read-Field 'p1541_disp_diag')
            if($controlCommand){$controlSeconds=$controlCommand%100;$controlWorker=$controlCommand -in @(410020,410060);$controlDiag=$controlCommand -in @(420020,430005,440005)}
        }
        # Recheck all live admission witnesses immediately before consuming
        # rearm. Do not leave a consumed rearm if supplemental reads fail.
        $admission=Snapshot $preNames (Join-Path $dir 'snapshot-admission.txt')
        Assert-Boot $boot $admission.p1273_boot_identity
        Assert-Value (Get-ResumePrior $admission -AllowReviewedBlank:(!$VisualReview)) $Prior 'unchanged reviewed cycle count'
        if(!$VisualReview -and (Parse-Fields $admission.p9_panel_stats).display_requested -eq '0'){
            [void](Restore-ReviewedAwake $admission 'admission')
            Assert-ScreenOn (Read-Field 'p9_panel_stats' 1 1500)
            Assert-Fields (Parse-Fields (Read-Field 'p127148_panel_stats' 1 1500)) @{cycles=$Prior;reviewed=$Prior;attempted=1;armed=0;pending=0;fenced=0} 'admission ordinary wake preserved count'
        }
        Assert-Value (Get-FieldNumber (Parse-Fields $admission.p127148_auto_stats) 'stage') (Get-FieldNumber (Parse-Fields $before.p127148_auto_stats) 'stage') 'unchanged idle stage'
        if($RequireCoolOff -or $WifiReuseSeconds){
            $evidence['coolOffAdmission']=Parse-Fields (Read-Field 'p1530_temperature')
            if($evidence.coolOffAdmission.state -ne '0' -or !(Test-FloorHeadroom $evidence.coolOffAdmission)){throw 'NOT_EXERCISED_THERMAL before OFF rearm'}
        }
        if($Prior -gt 0){
            Set-Once 'p127148_rearm' 1
            Assert-Fields (Parse-Fields (Read-Field 'p127148_panel_stats')) @{cycles=$Prior;reviewed=$Prior;rearms=$Prior;attempted=0;armed=0;fenced=0;pending=0} 'rearm readback'
        }
        Note 'Automatic arm after preflight; do not touch phone during automatic cycle.'
        Assert-Boot $boot (Read-Field 'p1273_boot_identity')
        Assert-Fields (Parse-Fields (Read-Field 'p12714_thermal_stats')) @{stop=0;stop_reason=0} 'thermal'
        Assert-ScreenOn (Read-Field 'p9_panel_stats')
        $evidence['iosurfaceBackingBefore']=Snapshot @('p12711_ro_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3') (Join-Path $dir 'iosurface-backing-before.txt') -Optional
        $evidence['temperatureStart']=Parse-Fields (Read-Field 'p1530_temperature')
        if(($RequireCoolOff -or $WifiReuseSeconds) -and ($evidence.temperatureStart.state -ne '0' -or !(Test-FloorHeadroom $evidence.temperatureStart))){throw 'NOT_EXERCISED_THERMAL at OFF arm'}
        if($PosterCacheSeconds){$evidence['posterRadioBefore']=Get-RadioOff}
        if($WifiReuseSeconds){
            $w=Parse-Fields (Read-Field 'p15371_wifi_stats')
            Assert-Fields $w @{active=0;on=1;linked=1} 'WiFi linked stock'
            $evidence['wifiReuseBefore']=$w
            $evidence['wifiReuseCandidate']=$Attempt -eq 2
            if($Attempt -eq 2){
                $c=[Diagnostics.Stopwatch]::StartNew()
                while($w.eligible -ne '1' -and $c.ElapsedMilliseconds -lt 10000){Pump 300;$w=Parse-Fields (Read-Field 'p15371_wifi_stats')}
                Assert-Fields $w @{active=0;on=1;linked=1;epoch=$evidence.wifiReuseBefore.epoch;eligible=1} 'WiFi reuse pre-arm'
                Set-Once 'p15371_wifi_reuse' $WifiReuseSeconds
                Assert-Fields (Parse-Fields (Read-Field 'p15371_wifi_stats')) @{active=1;on=1;linked=1;epoch=$w.epoch} 'WiFi lease readback'
            }
        }
        $script:tail='';$script:monitor=$true
        $armClock=[Diagnostics.Stopwatch]::StartNew()
        Set-Once 'p1271467_arm' 1
        # Do not query the arm sysctl itself: its getter returns zero.
        $a=Parse-Fields (Read-Field 'p1271467_recovery_stats' 1 1500)
        Assert-Fields $a @{armed=1;attempted=0;direct=1} 'arm readback'
        if($armClock.Elapsed.TotalSeconds -gt 10){throw 'Arm readback too late; do not press Power; reboot'}
        if($ManualPower){Note 'ARMED: press physical Power ONCE now.'}else{Send-PowerOnce 'off'}
        Wait-Flag 'offSeen' ([Math]::Max(1, [int](29-$armClock.Elapsed.TotalSeconds)))
        Note "OFF verified by kernel. Leave phone untouched for $seconds seconds."
        $offClock=[Diagnostics.Stopwatch]::StartNew()
        Assert-Fields (Parse-Fields (Read-Field 'p127147_stats')) @{off_verified=1;guard=1;phase=2} 'OFF witness'
        $evidence['dispRequested']=$want
        $evidence['dispHoldSeconds']=$holdSeconds
        $evidence['dispHoldCommand']=$holdCommand
        $evidence['dispAttempted']=$false
        $evidence['dispWaitStatus']='SKIPPED'
        $evidence['dispWaitMs']=0
        $evidence['dispWaitReads']=0
        if($want){
            Note 'Waiting for two distinct fresh NORMAL thermal samples (max 35s, no Auto owner)'
            $wait=Wait-DispReady $offClock $Seconds $dir $holdSeconds
            $evidence['dispWaitMs']=$wait.elapsed_ms
            $evidence['dispWaitReads']=$wait.reads
            $evidence['dispWaitStatus']=if($wait.ready){'READY'}else{'THERMAL_WAIT_TIMEOUT'}
        }
        if($want -and $wait.ready){
            $evidence['dispAttempted']=$true
            if($holdCommand){
                Note "DISP isolated parked hold $want kHz / $holdSeconds s, before Auto owner"
                $traceBefore=Parse-Fields (Read-Field 'p1540_disp_trace')
                $evidence['dispTraceBefore']=$traceBefore
                Set-Once 'p1522_disp_hold' $holdCommand ($holdSeconds*1000+6000)
            }else{
                Note "DISP isolated parked pulse $want kHz, before Auto owner"
                Set-Once 'p152_disp_probe' $want 6000
            }
            $dp=Snapshot @('p152_disp_stats','p1522_disp_hold_stats') (Join-Path $dir 'disp-pulse.txt')
            $d=Parse-Fields $dp.p152_disp_stats
            $h=Parse-Fields $dp.p1522_disp_hold_stats
            Assert-Fields $h @{active=0;fault=0;composite=0} 'DISP hold rollback'
            $evidence['dispHoldEvidence']=$h
            if($holdCommand){
                $trace=Parse-Fields (Read-Field 'p1540_disp_trace')
                $evidence['dispTraceTerminal']=$trace
                Assert-DispTraceTerminal $traceBefore $trace $d $h $holdCommand
            }
            Assert-Fields $d @{fault=0;active=0;persistent=0;transport_uncertain=0} 'DISP stock restore'
            $evidence['dispRefusalPhase']=Get-FieldNumber $d 'refusal_phase'
            $evidence['dispRefusalMask']=Get-FieldNumber $d 'refusal_mask'
            Assert-Value (Get-FieldNumber $d 'attempts') ((Get-FieldNumber (Parse-Fields $newBefore.p152_disp_stats) 'attempts')+1) 'one pulse attempt'
            if((Get-FieldNumber $d 'pending') -eq $want){
                Assert-Fields $d @{target=$want;restored=400000} 'DISP pulse evidence'
                $seen=Get-FieldNumber $d 'seen'
                if([Math]::Abs([double]$seen-$want) -gt $want/100){throw 'DISP clock witness mismatch'}
                Assert-Fields $h @{pending_ms=($holdSeconds*1000)} 'pending hold length'
                if($holdCommand -and ((Get-FieldNumber $h 'elapsed_ms') -lt $holdSeconds*1000 -or (Get-FieldNumber $h 'samples') -lt 1)){throw 'Incomplete hold cannot be reviewed'}
                $evidence['dispPulseStatus']='RESTORED_PENDING_REVIEW'
            }else{
                Assert-Fields $d @{pending=0} 'DISP refused without qualification'
                if(!$evidence.dispRefusalMask){throw 'Missing exact DISP refusal evidence'}
                $evidence['dispPulseStatus']='REFUSED'
            }
        }else{$evidence['dispPulseStatus']=if($want){'DEFERRED_TIMEOUT'}else{'SKIPPED'}}
        $evidence['stockHoldStatus']='SKIPPED'
        if($controlSeconds){
            $controlKey=if($controlWorker){'worker_control'}else{'stock_control'}
            if(!$controlWorker -and $stageBefore -lt 5){$evidence['stockHoldStatus']='NOT_EXERCISED_STAGE'}
            elseif($controlSeconds -eq 60 -and !((Get-FieldNumber (Parse-Fields $holdBefore) $controlKey) -band 1)){$evidence['stockHoldStatus']='NOT_EXERCISED_PREREQUISITE'}
            else{
                $controlWait=Wait-DispReady $offClock $Seconds $dir $controlSeconds -Worker:$controlWorker
                if(!$controlWait.ready){$evidence['stockHoldStatus']='NOT_EXERCISED_THERMAL'}
                else{
                    $cmd=if($controlCommand){$controlCommand}else{$(if($controlWorker){410000}else{400000})+$controlSeconds}
                    $workerBefore=Parse-Fields (Read-Field 'p1541_worker_stats')
                    $endpointBefore=Parse-Fields (Read-Field 'p1526_control_stats')
                    if($controlDiag){$diagTraceBefore=Parse-Fields (Read-Field 'p1540_disp_trace')}
                    $hostClock=[Diagnostics.Stopwatch]::StartNew()
                    Set-Once 'p1522_disp_hold' $cmd ($controlSeconds*1000+6000)
                    $hostElapsed=$hostClock.ElapsedMilliseconds
                    $cs=Parse-Fields (Read-Field 'p1526_control_stats')
                    Assert-ControlEndpoint $endpointBefore $cs $cmd $controlSeconds $controlWorker
                    $cs['host_elapsed_ms']=$hostElapsed
                    Assert-Fields (Parse-Fields (Read-Field 'p127148_auto_stats')) @{owner=0;enabled=0;lease=0;fault=0} 'control owner restored'
                    Assert-Fields (Parse-Fields (Read-Field 'p9_panel_stats')) @{display_requested=0} 'control still OFF'
                    $controlHold=Parse-Fields (Read-Field 'p1522_disp_hold_stats')
                    Assert-Fields $controlHold @{active=0;fault=0;pending_ms=0;composite=0} 'control hold idle'
                    $controlDisp=Parse-Fields (Read-Field 'p152_disp_stats')
                    Assert-Fields $controlDisp @{active=0;fault=0;pending=0;persistent=0;transport_uncertain=0} 'control clock idle'
                    $beforeDisp=Parse-Fields $newBefore.p152_disp_stats
                    foreach($key in @('attempts','pulses','qual')){Assert-Value $controlDisp[$key] $beforeDisp[$key] "control unchanged $key"}
                    $workerAfter=Parse-Fields (Read-Field 'p1541_worker_stats')
                    Assert-Fields $workerAfter @{version=1;ticket=((Get-FieldNumber $workerBefore 'ticket')+1);cmd=$cmd;scope='same_boot_worker_ticks'} 'fresh worker witness'
                    if((Get-FieldNumber $workerAfter 'enter') -le 0 -or (Get-FieldNumber $workerAfter 'exit') -lt (Get-FieldNumber $workerAfter 'enter')){throw 'Invalid worker timing'}
                    $evidence['workerTrace']=$workerAfter
                    if($controlDiag){
                        $diag=Parse-Fields (Read-Field 'p1541_disp_diag')
                        Assert-Fields $diag @{version=1;gate_closed=0;fault=0;scope='stock_only';qual=$(if($cmd -eq 420020){1}elseif($cmd -eq 430005){3}else{7})} 'stock diag restored'
                        $diagTrace=Parse-Fields (Read-Field 'p1540_disp_trace')
                        Assert-Fields $diagTrace @{version=1;scope='hold_phase_not_ack';ticket=((Get-FieldNumber $diagTraceBefore 'ticket')+1);cmd=$cmd;phase=12;result=1;seen=400000;restored=400000;samples=$cs.samples;elapsed_ms=$cs.elapsed_ms;reason=0} 'stock diagnostic terminal trace'
                        if((Get-FieldNumber $diagTrace 'ticks') -gt (Get-FieldNumber $diagTrace 'deadline')){throw 'Stock diagnostic exceeded command budget'}
                        $evidence['dispControlTrace']=$diagTrace
                        $evidence['stockHoldStatus']=if($cmd -eq 420020){'OBSERVED_STOCK_SAMPLING'}elseif($cmd -eq 430005){'OBSERVED_STOCK_GATE'}else{'OBSERVED_STOCK_COMBINED'}
                    }else{
                        $mask=Get-FieldNumber $controlHold $controlKey
                        if(!($mask -band $(if($controlSeconds -eq 20){1}else{2}))){throw 'Missing stock control kernel bit'}
                        $evidence['stockHoldStatus']=if($controlWorker){'OBSERVED_WORKER_ONLY'}else{'OBSERVED_NO_DVFS'}
                    }
                    $evidence['stockHoldEvidence']=$cs
                }
            }
        }
        if($script:wakeSeen){throw 'Unexpected wake during DISP pulse; no auto owner'}
        if($auto){Set-Once 'p127148_auto' 1;Assert-Fields (Parse-Fields (Read-Field 'p127148_auto_stats')) @{owner=1;enabled=1;timeout=0;fault=0} 'OFF auto owner'}
        $last=-1;$sampleAt=20
        while($offClock.Elapsed.TotalSeconds -lt $seconds){
            Pump 100
            if($script:wakeSeen){throw 'Unexpected early wake; no further cycle'}
            if($SampleDuringOff -and $offClock.Elapsed.TotalSeconds -ge $sampleAt -and $sampleAt -lt ($seconds-10)){
                Note "Passive platform sample at $sampleAt seconds"
                [void](Snapshot @('p127148_auto_stats','p1277_auto_stats','p127148_pd_stats','p127545_cmu','p127148_gpu_stats','g3d_lab_stats','p127148_wifi_stats','p127148_touch_stats','p127148_abox_stats','p127148_gov_choices','p12713_idle_stats') (Join-Path $dir "platform-off-$sampleAt.txt") -Optional)
                $sampleAt+=30
            }
            $remaining=[int][Math]::Ceiling($seconds-$offClock.Elapsed.TotalSeconds)
            if($remaining -ne $last -and ($remaining -le 5 -or $remaining%10 -eq 0)){
                Write-Host "  OFF: $remaining s remaining";$last=$remaining
            }
        }
        # One read-only OFF qualification snapshot at the end, not periodic polling.
        # External power runs avoid this disturbance.
        $offSnapshot=@{}
        if(!$UsbMeter){
            $offSnapshot=Snapshot @('p127545_cmu','p127148_pd_stats','g3d_lab_stats','p127545_disp_stats','p150_transport_stats','p127148_auto_stats') (Join-Path $dir 'platform-off-final.txt') -Optional
            if($script:wakeSeen){throw 'Unexpected wake during OFF snapshot; no toggle'}
        }
        if($PosterCacheSeconds){
            $evidence['posterCacheCandidate']=$Attempt -eq 2
            $evidence['posterWindowOffset']=(Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw).Length
            if($Attempt -eq 2){Set-Once 'p15371_poster' $PosterCacheSeconds;Assert-Value (Read-Field 'p15371_poster') 1 'poster cache lease active before wake'}
        }
        if($VisualReview){
            # Discard keys queued before wake, never discard an actual early optical response.
            while([Console]::KeyAvailable){[void][Console]::ReadKey($true)}
            Note 'On visible wake, inspect and press Y/N/U on the PC immediately. Do not wait for the HOST PASS message.'
        }
        if($ManualPower){Note 'WAKE NOW: press physical Power ONCE.'}else{Send-PowerOnce 'wake'}
        Wait-Flag 'wakeSeen' 25
        if($VisualReview){
            Note 'Inspect the visible display NOW: press Y/N/U on the PC immediately after inspection; do not wait for HOST PASS. The key is buffered while kernel evidence is collected. Do not press Power or Home on the phone.'
        }else{Note 'Automatic wake; collecting kernel witnesses. No optical claim.'}
        Wait-Post29
        $afterNames=@('p127148_panel_stats','p127148_auto_stats','p127147_stats','p1271462_guard_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p1271467_recovery_stats','p12711_pilot_owner','p12714_thermal_stats','p1273_boot_identity')
        $after=Snapshot $afterNames (Join-Path $dir 'snapshot-after.txt')
        $hostError=''
        try{Assert-Completed $before $after $Selector $seconds $Prior
            $a0=Parse-Fields $before.p127148_auto_stats;$a1=Parse-Fields $after.p127148_auto_stats
            foreach($k in @('starts','restores')){Assert-Value (Get-FieldNumber $a1 $k) ((Get-FieldNumber $a0 $k)+[int]$auto) "auto delta $k"}
            $hostPass=$true}catch{$hostError=$_.Exception.Message;Note "HOST FAIL: $hostError"}
        if($hostPass){Note 'HOST PASS: command and frame evidence only, not visual result.'}
        $key='H'
        if($VisualReview){$key=Ask-Key 'Y=clean, N=black bands/flicker/blank, U=unsure. If already entered, buffered key will be used.' @('Y','N','U') 5}
        elseif($DispLadder -or (Get-FieldNumber (Parse-Fields $before.p152_disp_stats) 'attempts') -gt 0){$key='K'}
        $visual=switch($key){'Y'{'clean'} 'N'{'fail'} 'U'{'unsure'} 'H'{'not_observed'} 'K'{'not_observed'}}
        if($hostPass -and $key -ne 'U'){
            Assert-Boot $boot (Read-Field 'p1273_boot_identity')
            # A second iOS auto-blank made review EPERM in the first device test.
            # Never try to force admission or repeat an OFF/ON cycle.
            $display=Snapshot @('p9_panel_stats') (Join-Path $dir 'snapshot-review-precheck.txt')
            try{Assert-ScreenOn $display.p9_panel_stats}catch{
                $kernelReview='screen_not_awake'
                throw 'Host and optical evidence retained; iOS display is no longer ON. Review not sent. Reboot before next trial.'
            }
            if($key -eq 'K'){
                $ds=Parse-Fields (Read-Field 'p152_disp_stats');$hs=Parse-Fields (Read-Field 'p1522_disp_hold_stats')
                Assert-Fields $ds @{fault=0;active=0;persistent=0;transport_uncertain=0} 'kernel-only closure clock state'
                Assert-Fields $hs @{fault=0;active=0;composite=0} 'kernel-only closure hold state'
                if($evidence.dispPulseStatus -eq 'RESTORED_PENDING_REVIEW'){
                    Assert-Fields $ds @{pending=$want;restored=400000} 'exact intended isolated DISP pending'
                    Assert-Fields $hs @{pending_ms=($holdSeconds*1000)} 'exact hold pending'
                }else{Assert-Fields $ds @{pending=0} 'no unexpected clock pending';Assert-Fields $hs @{pending_ms=0} 'no unexpected hold pending'}
            }
            $kernelReview='sent_unconfirmed'
            try{Set-Once 'p1278_panel_review' $(if($key -eq 'Y'){1}elseif($key -eq 'H'){3}elseif($key -eq 'K'){4}else{2})}catch{
                $kernelReview='refused_or_uncertain'
                $failure=$_.Exception.Message
                try{[void](Snapshot @('p9_panel_stats','p127147_stats','p127144_panel_stats','p12711_pilot_owner') (Join-Path $dir 'snapshot-review-refused.txt') -Optional)}catch{Note "Review diagnostic unavailable: $($_.Exception.Message)"}
                throw $failure
            }
            $review=Snapshot @('p127147_stats','p127144_panel_stats','p12711_pilot_owner','p127148_panel_stats') (Join-Path $dir 'snapshot-reviewed.txt')
            $v=Parse-Fields $review.p127147_stats
            $oldVisual=Get-FieldNumber (Parse-Fields $before.p127147_stats) 'visual_pass'
            $oldHost=Get-FieldNumber (Parse-Fields $before.p127148_panel_stats) 'host_reviews'
            Assert-Fields $v @{review_pending=0;visual_pass=($oldVisual+[int]($key -eq 'Y'));visual_fail=[int]($key -eq 'N')} 'review'
            if($key -ne 'N'){Assert-Fields (Parse-Fields $review.p127148_panel_stats) @{reviewed=($Prior+1);host_reviews=($oldHost+[int]($key -in @('H','K')))} 'closure count'}
            Assert-Value $review.p12711_pilot_owner 0 'released owner'
            $kernelReview='confirmed'
        }else{Note 'No review command: host evidence failed or optical result uncertain.'}
        if($hostPass -and $key -in @('Y','H','K')){
            $status='pass';$detail=if($key -eq 'Y'){'Host and operator visual PASS'}else{'Kernel/frame PASS; optical not observed'}
            if(!$VisualReview -or $PosterCacheSeconds -or $WifiReuseSeconds -or $DispLadder){
                # Normal Home navigation only AFTER the exact review ACK and owner release.
                $sceneRaw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
                $scenes=[regex]::Matches($sceneRaw,'hi: scene home=([01])[^\r\n]*')
                $evidence['homeBeforeNavigation']=if($scenes.Count){$scenes[$scenes.Count-1].Groups[1].Value}else{'unknown'}
                $evidence['homeNavigation']=Invoke-ReviewedHome 'postreview-home'
            }
            # Passive post-wake geometry is supplemental; failure does not change optical evidence.
            try{Set-Once 'p127147_scanout_probe' 1}catch{Note "Supplemental scanout probe unavailable: $($_.Exception.Message)"}
        }else{$status='fail';$detail="Host: $hostError; visual: $visual"}
        Assert-Thermal
        if($status -eq 'pass' -and $PostWakeSeconds){
            Note "Retain wake workload window: $PostWakeSeconds s"
            if($VisualReview -and !$PosterCacheSeconds){Pump ($PostWakeSeconds*1000);Assert-Thermal;Assert-ScreenOn (Read-Field 'p9_panel_stats')}
            else{$evidence['wakeWindow']=Observe-WakeWindow $PostWakeSeconds;Note "Wake workload: $($evidence.wakeWindow.status)"}
        }
        if($PosterCacheSeconds){
            $evidence['posterWindow']=Get-PosterWakeWitness ((Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw).Substring([int]$evidence.posterWindowOffset))
            if($Attempt -eq 2){Set-Once 'p15371_poster' 0}
            Assert-Value (Read-Field 'p15371_poster') 0 'poster cache stock after wake'
            $evidence['posterRollback']='READBACK_CONFIRMED'
            $evidence['posterRadioAfter']=Get-RadioOff
            Assert-RadioOffStable $evidence.posterRadioBefore $evidence.posterRadioAfter
            if($Attempt -ne 2 -and $evidence.posterWindow.observed){throw 'Poster stock leg used candidate'}
            if($status -eq 'pass' -and !(Test-PosterWindowComplete $evidence)){
                $status='incomplete';throw 'Panel review confirmed and poster lease restored, but post-wake observation truncated; no further arm. Keep Auto-Lock Never and Home awake.'
            }
        }
        if($WifiReuseSeconds){
            if($Attempt -eq 2){Set-Once 'p15371_wifi_reuse' 0}
            $evidence['wifiReuseAfter']=Parse-Fields (Read-Field 'p15371_wifi_stats')
            $evidence['wifiReuse']=Get-WifiReuseWitness $evidence.wifiReuseBefore $evidence.wifiReuseAfter
            if($Attempt -ne 2 -and ($evidence.wifiReuse.replay -or $evidence.wifiReuse.pending_saved)){throw 'WiFi stock leg used candidate'}
        }
        $cpuKeys=@(0..7|ForEach-Object {'p1523_cpu_wake'+$_})
        $cpuWake=Snapshot $cpuKeys (Join-Path $dir 'wake-cpu.txt') -Optional
        $evidence['wakeCpu']=@($cpuKeys|ForEach-Object {if($cpuWake.ContainsKey($_)){Parse-Fields $cpuWake[$_]}})
        $taskKeys=@(0..7|ForEach-Object {'p1525_cpu_task'+$_})
        $taskWake=Snapshot $taskKeys (Join-Path $dir 'wake-task.txt') -Optional
        $evidence['wakeTasks']=@($taskKeys|ForEach-Object {if($taskWake.ContainsKey($_)){Parse-Fields $taskWake[$_]}})
        $nameKeys=@(0..7|ForEach-Object {'p1529_wake_name'+$_})
        $wakeNames=Snapshot $nameKeys (Join-Path $dir 'wake-names.txt') -Optional
        $evidence['wakeNames']=@($nameKeys|ForEach-Object {if($wakeNames.ContainsKey($_)){Parse-Fields $wakeNames[$_]}})
        $evidence['wakeNameSummary']=Get-WakeNameSummary $evidence.wakeTasks $evidence.wakeNames
        $platform=Snapshot ($platformKeys+@('p127148_panel_stats','p127148_auto_stats','p1277_auto_stats')) (Join-Path $dir 'platform-after.txt') -Optional
        $ownerKeys=@(0..7|ForEach-Object {'p1527_owner_page'+$_})
        $owners=Snapshot $ownerKeys (Join-Path $dir 'owner-pages.txt') -Optional
        $platform['p127149_owner_names']=Join-OwnerPages $owners
        $evidence['ownerPagesRead']=$owners.Count
        $evidence['ownerPageScope']=(Parse-Fields $platform.p127149_owner_names).scope
        if($status -eq 'pass'){
            $backing=Snapshot @('p12711_ro_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3') (Join-Path $dir 'iosurface-backing.txt') -Optional
            $evidence['iosurfaceBacking']=$backing
            $evidence['iosurfaceBackingComparison']=Get-BackingWitnessComparison $evidence.iosurfaceBackingBefore $backing
        }
        $newAfter=Snapshot @('p152_thermal_stats','p152_startup_stats','p152_cpu_retry_stats','p152_ufs_latency_stats','p152_disp_stats') (Join-Path $dir 'rev152-after.txt')
        foreach($k in $newAfter.Keys){$platform[$k]=$newAfter[$k]}
        if($VarCoord){
            $platform['p1529_var_stats']=Read-Field 'p1529_var_stats'
            foreach($k in @('hints','stops','restores','entries','busy','refused','rate','exhausted')){$evidence['varCoord'+$k.Substring(0,1).ToUpper()+$k.Substring(1)]=Get-DeltaField $platformBefore $platform 'p1529_var_stats' $k}
            $varEnd=Parse-Fields $platform.p1529_var_stats
            Assert-Value $varEnd.pending 0 'planned flush exact restore'
            if($evidence.varCoordStops -ne $evidence.varCoordRestores){throw 'Unmatched planned flush restore'}
            $evidence['varCoordEvidence']=Get-VarHintEvidence (Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw) $evidence
        }
        if($ApfsQualified){
            $platform['p1529_apfs_stats']=Read-Field 'p1529_apfs_stats'
            $evidence['apfsNormalHits']=Get-DeltaField $platformBefore $platform 'p1529_apfs_stats' 'normal_hits'
        }
        if($Cooldown){$platform['p1525_cooldown_stats']=Read-Field 'p1525_cooldown_stats';$platform['p1527_cooldown_stats']=Read-Field 'p1527_cooldown_stats'}
        $evidence['stageBefore']=Get-FieldNumber (Parse-Fields $before.p127148_auto_stats) 'stage'
        $evidence['stageAfter']=Get-FieldNumber (Parse-Fields $after.p127148_auto_stats) 'stage'
        $evidence['aboxQualifiedBefore']=(Get-FieldNumber (Parse-Fields $before.p1277_auto_stats) 'abox_driver_ok') -eq 1
        $evidence['aboxQualifiedAfter']=$null
        if($platform.ContainsKey('p1277_auto_stats')){
            $sauto=Parse-Fields $platform.p1277_auto_stats
            Assert-Fields $sauto @{stage=$evidence.stageAfter;enabled=0;own_lease=0;fault=0} 'postwake qualification'
            $evidence['aboxQualifiedAfter']=(Get-FieldNumber $sauto 'abox_driver_ok') -eq 1
        }
        $evidence['transportStatus']=Get-TransportObservation $platformBefore $platform $offSnapshot
        $evidence['bootPrior']=$Prior
        $evidence['bootCycle']=$Prior+1
        $metrics=[ordered]@{floor598_ms=@('p12713_idle_stats','floor598_ms');suspend_ms=@('p12713_idle_stats','suspended_ms');quiet_ms=@('p12712_idle_stats','quiet_candidate_ms');active_ms=@('p12712_idle_stats','active_ms');present_waits=@('p127149_present_stats','waits');present_wait_ms=@('p127149_present_stats','wait_ms');retry_count=@('p127149_idle_stats','retry_count');fast_count=@('p150_idle_stats','fast_count');hot_ms=@('p150_idle_stats','hot_ms');stale_ms=@('p150_idle_stats','stale_ms');invalid_ms=@('p150_idle_stats','invalid_ms');ufs_reports=@('p150_ufs_stats','reports');ufs_matches=@('p150_ufs_stats','matches');ufs_drops=@('p150_ufs_stats','drops');dvfs_answers=@('p150_transport_stats','answers');dvfs_timeouts=@('p127149_transport_stats','timeouts');dvfs_late_arrivals=@('p150_transport_stats','arrivals_after_snapshot');dvfs_mismatch=@('p150_transport_stats','mismatch');acpm_retries_ok=@('p150_transport_stats','retry_ok');acpm_retries_fail=@('p150_transport_stats','retry_fail');abox_release_ms=@('p127148_abox_stats','released_ms');wifi_slow_polls=@('p127148_wifi_stats','slow_polls');touch_slow_polls=@('p127148_touch_stats','slow_polls');touch_sense_ms=@('p127148_touch_stats','sense_off_ms')}
        foreach($key in $metrics.Keys){$pair=$metrics[$key];$evidence[$key]=Get-DeltaField $platformBefore $platform $pair[0] $pair[1]}
        $evidence['cooldownStatus']='SKIPPED'
        if($Cooldown){
            $c=Parse-Fields $platform.p1525_cooldown_stats
            foreach($k in @('starts','restores','samples','retries','warm_starts')){$evidence['cooldown_'+$k]=Get-DeltaField $platformBefore $platform 'p1525_cooldown_stats' $k}
            Assert-Value $c.opt $coolEffective 'cooldown opt'
            if($evidence.cooldown_starts -ne $evidence.cooldown_restores -or $evidence.cooldown_starts -gt 2 -or $evidence.cooldown_retries -gt 1 -or $evidence.cooldown_retries -ne [Math]::Max(0,$evidence.cooldown_starts-1)){throw 'Cooldown restoration/count mismatch'}
            foreach($key in @('fresh_stops','native_retries','gen_resets')){$evidence['cooldown_'+$key]=Get-DeltaField $platformBefore $platform 'p1527_cooldown_stats' $key}
            Assert-Value $evidence.cooldown_fresh_stops $evidence.cooldown_starts 'fresh cooldown stop count'
            if($evidence.cooldown_native_retries -gt $evidence.cooldown_retries){throw 'Native retry exceeds budget'}
            $fresh=Parse-Fields $platform.p1527_cooldown_stats
            if($evidence.cooldown_starts -gt 0){
                Assert-Value (Get-FieldNumber $fresh 'stop_seq') ((Get-FieldNumber $fresh 'before_seq')+1) 'fresh stop generation'
                if((Get-FieldNumber $fresh 'stop_at') -le (Get-FieldNumber $fresh 'stop_before')){throw 'Stale cooldown stop timestamp'}
            }
            $evidence['cooldownFresh']=$fresh
            $evidence['cooldownReason']=$c.reason
            $evidence['cooldownEndpoint']=$c
            $evidence['cooldownStatus']=if(!$coolEffective){'NOT_EXERCISED_STAGE'}elseif($evidence.cooldown_samples -gt 0 -and $evidence.cooldown_starts -gt 0 -and (($coolEffective -eq 1 -and $c.mode -eq '65' -and $evidence.floor598_ms -gt 0) -or ($coolEffective -eq 2 -and $c.mode -eq '5' -and $evidence.abox_release_ms -gt 0))){'OBSERVED_ISOLATED'}else{'NOT_EXERCISED'}
        }
        if($platformBefore.ContainsKey('p127148_gov_choices') -and $platform.ContainsKey('p127148_gov_choices')){
            $gov0=[uint64]$platformBefore.p127148_gov_choices;$gov1=[uint64]$platform.p127148_gov_choices
            if($gov1 -lt $gov0){throw 'Governor counter regressed'}
            $evidence['gov_choices']=$gov1-$gov0
        }
        $guard0=Parse-Fields $before.p1271462_guard_stats
        $guard1=Parse-Fields $after.p1271462_guard_stats
        $evidence['deferred_delta']=(Get-FieldNumber $guard1 'deferred')-(Get-FieldNumber $guard0 'deferred')
        $evidence['off_ms']=Get-FieldNumber (Parse-Fields $after.p127147_stats) 'off_ms'
        $evidence['backoff_ms']=Get-DeltaField $platformBefore $platform 'p127149_idle_stats' 'backoff_ms'
        $evidence['ufs_block_ms']=Get-DeltaField $platformBefore $platform 'p127149_idle_stats' 'ufs_ms'
        $evidence['cpu_block_ms']=Get-DeltaField $platformBefore $platform 'p127149_idle_stats' 'cpu_ms'
        $evidence['ufs_recorded']=Get-DeltaField $platformBefore $platform 'p150_ufs_stats' 'recorded'
        $evidence['dvfs_queue_full']=Get-DeltaField $platformBefore $platform 'p150_transport_stats' 'queue_full'
        $evidence['dvfs_stale_drained']=Get-DeltaField $platformBefore $platform 'p150_transport_stats' 'stale_drained'
        $evidence['offSerialSamples']=[bool]$SampleDuringOff
        $evidence['offFinalSnapshot']=(!$UsbMeter)
        $evidence['offQualificationFields']=@($offSnapshot.Keys)
        $evidence['autoQualifiedAtStart']=(!$auto -or $evidence.stageBefore -ge 5)
        $evidence['stageQualified']=$evidence.stageAfter -ge 5
        $evidence['presenterExercised']=$evidence.present_waits -gt 0
        $evidence['ufsFastStatus']=if($Profile -eq 'Rev152Control'){'SKIPPED'}elseif($UfsQuietMs -ne $quietEffective){'NOT_EXERCISED_STAGE'}elseif($null -eq $evidence.fast_count){'UNKNOWN'}elseif($evidence.fast_count -gt 0){'EXERCISED'}elseif($evidence.stageAfter -lt 5 -and $evidence.hot_ms -gt 0){'NOT_EXERCISED_THERMAL'}else{'NOT_EXERCISED'}
        $evidence['cpu_retry_count']=Get-DeltaField $platformBefore $platform 'p152_cpu_retry_stats' 'retries'
        $evidence['cpuFastStatus']=if($Profile -eq 'Rev152Control'){'SKIPPED'}elseif($evidence.cpu_retry_count -gt 0){'EXERCISED'}else{'NOT_EXERCISED'}
        $evidence['startup']=Parse-Fields $newAfter.p152_startup_stats
        foreach($key in @('p1521_startup_trace','p1521_boot_heat','p1521_wake_heat','p1521_ufs_cpu_stats')){
            if($platform.ContainsKey($key)){$evidence[$key]=Parse-Fields $platform[$key]}
        }
        $evidence['thermalCoordinator']=Parse-Fields $newAfter.p152_thermal_stats
        $evidence['temperatureEnd']=Parse-Fields (Read-Field 'p1530_temperature')
        $wifiDelta=[ordered]@{}
        foreach($key in @('requests','replaced','refused','started','done','errors','off_started','ticks','dropped')){$wifiDelta[$key]=Get-DeltaField $platformBefore $platform 'p1530_wifi_scan_stats' $key}
        $evidence['wifiScanDelta']=$wifiDelta
        $shape=[ordered]@{}
        foreach($key in @('wifid','other','kernel','passive','wildcard','equal_last','recent_off_candidate')){$shape[$key]=Get-DeltaField $platformBefore $platform 'p1531_wifi_scan_shape' $key}
        $evidence['wifiScanShapeDelta']=$shape
        $history=[ordered]@{}
        foreach($key in @('requests','started','done','off_started','errors','replaced','refused','dropped','match','lag1','lag2','recent5','recent10','off_candidate','no_key')){$history[$key]=Get-DeltaField $platformBefore $platform 'p1532_wifi_history' $key}
        $evidence['wifiHistoryDelta']=$history
        $linkA=Parse-Fields $platformBefore.p1533_wifi_link;$linkZ=Parse-Fields (Read-Field 'p1533_wifi_link')
        $evidence['wifiLinkBefore']=$linkA;$evidence['wifiLinkAfter']=$linkZ
        $evidence['wifiLinkDelta']=[ordered]@{}
        foreach($key in @('req0','req1','off0','off1','start0','start1','off_match','no_match','block_unlinked','block_busy','block_country','block_age','block_active','block_caller','block_key')){$evidence.wifiLinkDelta[$key]=[long](Get-FieldNumber $linkZ $key)-[long](Get-FieldNumber $linkA $key)}
        $stable=$linkA.on -eq '1' -and $linkZ.on -eq '1' -and $linkA.linked -eq $linkZ.linked -and $linkA.epoch -eq $linkZ.epoch
        $evidence['wifiLinkControl']=if($stable){'OBSERVED_STABLE_LINK_'+$linkA.linked}else{'NOT_COMPARABLE_LINK_OR_EPOCH_CHANGED'}
        if($ExpectedWifiLink -ge 0 -and (!$stable -or $linkA.linked -ne [string]$ExpectedWifiLink)){$evidence['wifiLinkControl']='NOT_COMPARABLE_LINK_OR_EPOCH_CHANGED'}
        $backend=[ordered]@{}
        foreach($key in @('backend','submit_ns','wait_ns','backend_fail','filtered','all')){$backend[$key]=Get-DeltaField $platformBefore $platform 'p1532_wifi_backend' $key}
        $evidence['wifiBackendDelta']=$backend
        $evidence['wifiBackendAfter']=Parse-Fields $platform.p1532_wifi_backend
        $evidence['wifiHistoryBefore']=Parse-Fields $platformBefore.p1532_wifi_history
        $evidence['wifiHistoryAfter']=Parse-Fields $platform.p1532_wifi_history
        $evidence['ufsDisplayBefore']=$platformBefore.p1532_ufs_display_stats
        $evidence['ufsDisplayAfter']=$platform.p1532_ufs_display_stats
        $evidence['loaderOwnershipBefore']=$platformBefore.p1231_ufs_stats
        $evidence['loaderOwnershipAfter']=$platform.p1231_ufs_stats
        $histKeys=@(0..7|ForEach-Object {'p1532_wifi_row'+$_;'p1532_wifi_timing'+$_;'p1533_wifi_effective'+$_})
        $evidence['wifiRecentRows']=Snapshot $histKeys (Join-Path $dir 'p1532-wifi-rows.txt') -Optional
        $evidence['ufsLatencyDelta']=[ordered]@{}
        foreach($key in @('waits','timeouts','polls','sleep_n','spin_us','sleep_us','finish_us','read_n','write_n','read_db_us','write_db_us','slot_us','lock_us','copy_bytes','read_copy_us','write_copy_us','flush_us')){
            $evidence.ufsLatencyDelta[$key]=Get-DeltaField $platformBefore $platform 'p152_ufs_latency_stats' $key
        }
        $evidence['ufsLatencyScope']='elapsed_sums_not_cpu_or_nand_time'
        try{
            $raw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
            $evidence['ufsOverlapRows']=@(Get-UfsOverlapEvidence $raw $platform.p127149_owner_names)
            $evidence['cpuAbortRows']=@(Get-CpuAbortEvidence $raw $platform.p127149_owner_names)
            $evidence['ufsOverlapStatus']=if($evidence.ufsOverlapRows.Count -gt 0){'OBSERVED'}elseif($evidence.ufs_matches -gt 0){'RAW_ROWS_MISSING'}else{'NOT_EXERCISED'}
        }catch{$evidence['ufsOverlapStatus']='UNKNOWN';$evidence['ufsOverlapError']=$_.Exception.Message}
        $evidence['offVsyncSent']=Get-DeltaField $platformBefore $platform 'p152_vsync_stats' 'sent'
        $evidence['offVsyncDropped']=Get-DeltaField $platformBefore $platform 'p152_vsync_stats' 'dropped'
        $evidence['moduleExercised']=$evidence.stageQualified -and $evidence.floor598_ms -gt 0 -and $evidence.present_waits -gt 0
        $evidence['busCandidateValid']=$null
        $evidence['transportUncertain']=$null
        if($platform.ContainsKey('p127149_bus_plan')){
            $plan=Parse-Fields $platform.p127149_bus_plan
            $evidence['busCandidateValid']=((Get-FieldNumber $plan 'stock_ref_valid') -eq 1)
            Assert-Fields $plan @{cap_enforced=0;live_verified=0;ownership_verified=0;fvp_writes=0;write_allowed=0} 'bus read-only authority'
        }
        if($platform.ContainsKey('p150_transport_stats')){
            $tr=Parse-Fields $platform.p150_transport_stats
            $evidence['transportUncertain']=((Get-FieldNumber $tr 'uncertain') -ne 0)
        }
        $evidence['fvpWriteStatus']='BLOCKED'
        $evidence['mifIntAuthority']='UNVERIFIED'
        if($offSnapshot.ContainsKey('p127545_cmu')){
            $cm=Parse-Fields $offSnapshot.p127545_cmu
            Assert-Fields $cm @{write_allowed=0;int_opp_verified=0;mif_opp_verified=0} 'CMU read-only authority'
            $evidence['mifIntStockSnapshot']=$cm
        }
        if($offSnapshot.ContainsKey('p127148_pd_stats')){
            $pd=Parse-Fields $offSnapshot.p127148_pd_stats
            Assert-Fields $pd @{writes=0;ownership_verified=0;vts_protected=1} 'PD authority'
            $evidence['pdStockSnapshot']=$pd
        }
        $d=Parse-Fields $newAfter.p152_disp_stats
        $evidence['dispQual']=Get-FieldNumber $d 'qual'
        $holdAfter=Parse-Fields (Read-Field 'p1522_disp_hold_stats')
        Assert-Fields $holdAfter @{active=0;fault=0;composite=0} 'final hold'
        $evidence['dispHoldQual']=Get-FieldNumber $holdAfter 'qual'
        if($DispLadder){$evidence['dispDiag']=Parse-Fields (Read-Field 'p1541_disp_diag');$evidence['dispJournal']=Parse-Fields (Read-Field 'p1541_disp_journal')}
        $evidence['dispAssumed']=Get-FieldNumber $d 'assumed'
        $evidence['dispHoldAssumed']=Get-FieldNumber $holdAfter 'assumed'
        if(($evidence.dispAssumed -band $evidence.dispQual) -ne $evidence.dispAssumed -or ($evidence.dispHoldAssumed -band $evidence.dispHoldQual) -ne $evidence.dispHoldAssumed){throw 'Invalid assumed DISP ordering mask'}
        $evidence['stockControlQual']=Get-FieldNumber $holdAfter 'stock_control'
        Assert-Fields $d @{fault=0;active=0;persistent=0} 'DISP final state'
        if($status -eq 'pass'){
            Assert-Fields $d @{pending=0} 'DISP kernel review'
            Assert-Fields $holdAfter @{pending_ms=0} 'hold kernel review'
            if($evidence.dispPulseStatus -eq 'RESTORED_PENDING_REVIEW'){
                $bit=if($want -eq 200000){1}else{2}
                if(!($evidence.dispQual -band $bit)){throw 'DISP pulse not qualified by kernel review'}
                if($holdCommand){
                    $idx=[array]::IndexOf(@(200005,200020,200060,134005,134020,134060),[int]$holdCommand)
                    if(!($evidence.dispHoldQual -band (1 -shl $idx))){throw 'DISP hold not qualified by kernel review'}
                }
                $evidence.dispPulseStatus=if($key -eq 'K'){'KERNEL_ONLY_REVIEWED'}else{'REVIEWED'}
            }
        }
        $evidence['dispWriteStatus']='NO_LOW_CLOCK_WRITE'
        $evidence['dispBlockReason']='P1542_low_pulse_and_hold_blocked_after_uncertain_restore'
        # Evidence only: these are not an ownership grant or a write permit.
        $evidence['dispParkQualification']='NOT_OBSERVED'
        if($offSnapshot.ContainsKey('p127545_disp_stats') -and $offSnapshot.ContainsKey('p127545_cmu') -and $offSnapshot.ContainsKey('p127148_pd_stats')){
            $ds=Parse-Fields $offSnapshot.p127545_disp_stats
            $cm=Parse-Fields $offSnapshot.p127545_cmu
            $pd=Parse-Fields $offSnapshot.p127148_pd_stats
            $evidence['dispTransportReady']=(Get-FieldNumber $ds 'transport_ok') -eq 1
            $evidence['dispOptedIn']=(Get-FieldNumber $ds 'enabled') -eq 1
            $evidence['dispOffKHz']=Get-FieldNumber $cm 'disp_khz'
            $evidence['dispDomainOffSnapshot']=$pd.DPU
            $evidence['dispParkQualification']=if($evidence.dispTransportReady -and $evidence.dispOptedIn -and
                (Get-FieldNumber $cm 'stable') -eq 1 -and $evidence.dispOffKHz -eq 400000 -and $pd.DPU -eq 'f' -and
                (Get-FieldNumber $ds 'closed') -eq 0 -and (Get-FieldNumber $ds 'active') -eq 0 -and
                (Get-FieldNumber $ds 'fault') -eq 0 -and (Get-FieldNumber $ds 'pending') -eq 0){'STOCK_PATH_OBSERVED'}else{'NOT_READY'}
            # The legacy DISP pilot refuses the current Guarded Shallow hold;
            # never infer park-aware compatibility from a stock-path sample.
        }
        $evidence['pdWriteStatus']='BLOCKED'
        $evidence['ufsHoldStatus']='BLOCKED'
        $evidence['wifiPMStatus']='SKIPPED'
        $evidence['qualificationScope']='guarded_off_cpu_peripheral_and_isolated_disp_pulse'
        $evidence['psciStatus']='WFI_ONLY'
        $evidence['ufsIrqStatus']=if(!$UfsIrqSpin){'SKIPPED'}else{'ENABLED_UNQUALIFIED'}
        $evidence['ufsIrqDelta']=Get-DeltaField $platformBefore $platform 'p1522_ufs_irq_stats' 'irq'
        $evidence['ufsIrqWaitDelta']=Get-DeltaField $platformBefore $platform 'p1522_ufs_irq_stats' 'waits'
        if($UfsIrqSpin -and $evidence.ufsIrqDelta -gt 0){$evidence.ufsIrqStatus='IRQ_OBSERVED_NOT_INTEGRITY_QUALIFIED'}
        foreach($key in @('p1522_retry_stats','p1522_ufs_irq_stats','p1522_ufs_dma_stats','p1522_gpu_wake_stats')){if($platform.ContainsKey($key)){$evidence[$key]=Parse-Fields $platform[$key]}}
        $evidence['ufsZeroCopyStatus']='BLOCKED'
        $evidence['apfsHitDelta']=Get-DeltaField $platformBefore $platform 'p1523_apfs_cursor_stats' 'hits'
        if($ApfsCursor -and $apfsBefore -and $platform.ContainsKey('p1523_apfs_cursor_stats')){
            $evidence['apfsHitDelta']=(Get-FieldNumber (Parse-Fields $platform.p1523_apfs_cursor_stats) 'hits')-(Get-FieldNumber $apfsBefore 'hits')
            if($evidence.apfsHitDelta -lt 0){throw 'APFS hit counter regressed'}
        }
        foreach($k in @('p1523_ufs_map_stats','p1523_apfs_cursor_stats')){if($platform.ContainsKey($k)){$evidence[$k]=Parse-Fields $platform[$k]}}
        $evidence['glTimingObserved']=$false
        $evidence['glExactObserved']=$false
        if($status -eq 'pass'){
            # Read-only collection above is valid even after a normal iOS blank.
            # Before changing controls, require a live fully restored awake state.
            $needsAwakeRollback=$varEffective -or ($coolEffective -ne 0) -or ($quietEffective -ne 1500) -or $UfsIrqSpin -or $GlExact -or ($GlTimingStride -ne 1) -or $ApfsCursor
            if(!$VisualReview -and $needsAwakeRollback -and (Parse-Fields (Read-Field 'p9_panel_stats')).display_requested -eq '0'){
                $resume=Snapshot $preNames (Join-Path $dir 'snapshot-postblank.txt')
                Assert-Boot $boot $resume.p1273_boot_identity
                Assert-Value (Get-ResumePrior $resume -AllowReviewedBlank) ($Prior+1) 'postblank reviewed count'
                [void](Restore-ReviewedAwake $resume 'rollback')
                $evidence['ordinaryWakeForRollback']=$true
            }
            if($UfsIrqSpin){Assert-ReadFingerprints $fingerA @(Get-ReadFingerprints (Join-Path $dir 'ufs-read-B-after.txt'))}
            foreach($k in @('p1522_ufs_irq','p1522_gl_timing_stride','p12711_hash_policy','p1523_ufs_quiet_ms','p1523_apfs_cursor','p1525_cooldown','p1529_var_coord')){
                $stock=if($k -eq 'p1522_gl_timing_stride'){1}elseif($k -eq 'p1523_ufs_quiet_ms'){1500}else{0}
                if((Read-Field $k) -ne [string]$stock){Set-Once $k $stock}
                Assert-Value (Read-Field $k) $stock "rollback $k"
            }
            if($ApfsQualified){
                $apfsDisabled=Parse-Fields (Read-Field 'p1529_apfs_stats')
                if((Get-FieldNumber $apfsDisabled 'gen') -le (Get-FieldNumber (Parse-Fields $platform.p1529_apfs_stats) 'gen')){throw 'APFS policy generation was not invalidated'}
                $evidence['apfsRollbackGen']=$apfsDisabled.gen
            }
            if($ApfsQualified -and $workA.status -eq 'PASS' -and $workB.status -eq 'PASS'){
                $workZ=Run-FixedWork 1 $dir 'apfs-A-after'
                Assert-UserDirMatch $workA $workZ
            }
            if($IncludeScratch -and $workA.status -eq 'PASS' -and $workB.status -eq 'PASS'){$workZ=Run-FixedWork 3 $dir 'scratch-A-after'}
            if($ApfsQualified){$evidence['apfsUserlandSummary']=Get-FixedWorkSummary $workA $workB $workZ $true}
            if($IncludeScratch){$evidence['scratchSummary']=Get-FixedWorkSummary $workA $workB $workZ $false}
            if($UfsIrqSpin){
                Assert-ReadFingerprints $fingerA @(Get-ReadFingerprints (Join-Path $dir 'ufs-read-A-after.txt'))
                $readZ=Get-TimedReadWindow (Join-Path $dir 'ufs-timed-A-after.json') $fingerA 0
                $evidence['ufsTimedReadSummary']=Get-ReadWindowSummary $readA $readB $readZ
                $evidence['ufsReadIntegrity']='SAMPLED_READ_MATCH'
            }
            if($ApfsCursor -and $apfsA){
                Assert-DirFingerprint $apfsA (Get-DirBenchmark (Join-Path $dir 'apfs-dir-A-after'))
                foreach($node in $apfsExtra.Keys){Assert-DirFingerprint $apfsExtra[$node] (Get-DirBenchmark (Join-Path $dir ($node+'-A-after')) $node)}
                $evidence['apfsExtraMatched']=@($apfsExtra.Keys)
                $evidence['apfsDirIntegrity']='SAMPLED_DIRECTORY_MATCH'
            }
            $evidence['experimentRollback']='READBACK_CONFIRMED'
            if($GlExact -or $GlTimingStride -ne 1){
                if($VisualReview){Pump 5000;Assert-ScreenOn (Read-Field 'p9_panel_stats')}
                else{$evidence['glFlushWindow']=Observe-WakeWindow 5}
            }
            $raw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
            $marker=if($GlExact){'usb> sysctl kern.hakios.p12711_hash_policy=1'}elseif($GlTimingStride -ne 1){'usb> sysctl kern.hakios.p1522_gl_timing_stride='+$GlTimingStride}else{''}
            if($marker){$at=$raw.IndexOf($marker);if($at -ge 0){$raw=$raw.Substring($at)}else{$raw=''}}
            $epochs=@(Get-GlEpochEvidence $raw ([int]([bool]$GlExact)) $GlTimingStride)
            $evidence['glEpochs']=$epochs
            $evidence['glTimingObserved']=@($epochs|Where-Object {[uint64]$_.timed -gt 0}).Count -gt 0
            $evidence['glExactObserved']=@($epochs|Where-Object {[uint64]$_.compares -gt 0}).Count -gt 0
        }
        $rawForAttribution=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
        $evidence['wifiShadowRows']=@([regex]::Matches($rawForAttribution,'p1544-wifi-shadow: [^\r\n]+')|ForEach-Object {$_.Value})
        $evidence['wifiShapeRows']=@([regex]::Matches($rawForAttribution,'p1543-wifi-shape: [^\r\n]+')|ForEach-Object {$_.Value})
        $evidence['wifiStrictRows']=@([regex]::Matches($rawForAttribution,'p1542-wifi-strict: [^\r\n]+')|ForEach-Object {$_.Value})
        $evidence['posterBackendRows']=@([regex]::Matches($rawForAttribution,'p1542-poster-backend: [^\r\n]+|p12714-gl-context: [^\r\n]*proc=(?:CollectionsPoster|PosterBoard) [^\r\n]+')|ForEach-Object {$_.Value})
        $evidence['glPolicyRows']=@([regex]::Matches($rawForAttribution,'p1542-gl-policy: [^\r\n]+')|ForEach-Object {$_.Value})
        $evidence['locationdWifiCallbacks']=[regex]::Matches($rawForAttribution,"WiFiSettlementObserver _handleScanResults:error:userInfo:[^\r\n]*client='locationd'").Count
        $evidence['wakeRenderWitness']=Get-WakeRenderWitness $rawForAttribution
        $evidence['wallpaperWakeScope']='live_identity_match_not_render_cause'
        $evidence['iosurfaceFreshnessAuthority']='NOT_QUALIFIED'
        if(!$VisualReview){
            $sceneRaw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
            $navAt=$sceneRaw.LastIndexOf('usb> button home')
            $evidence['homeSceneStatus']='NOT_OBSERVED'
            if($navAt -ge 0){
                $scenes=[regex]::Matches($sceneRaw.Substring($navAt),'hi: scene home=([01])[^\r\n]*')
                if($scenes.Count){$evidence['homeSceneStatus']=if($scenes[$scenes.Count-1].Groups[1].Value -eq '1'){'HOME_OBSERVED'}else{'NON_HOME_OBSERVED'}}
            }
        }
        if($evidence.off_ms -gt 0 -and $null -ne $evidence.floor598_ms){$evidence['floor598_pct']=[Math]::Round(100.0*$evidence.floor598_ms/$evidence.off_ms,2)}
        if(!$evidence.moduleExercised){Note 'Panel PASS independent: stage or event not exercised; no fabricated module PASS.'}
        if($status -eq 'pass' -and ($Profile -eq 'Rev152Composite' -or ($Profile -eq 'Rev152' -and $stageBefore -ge 5))){
            Assert-Fields (Parse-Fields $platform.p127148_abox_stats) @{fault=0} 'audio clocks'
            # Functional audio/Internet validation remains untested; no additional manual prompt.
            $evidence['peripheralFunctionalStatus']='SKIPPED'
        }
        $evidence|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $dir 'module.json') -Encoding UTF8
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
        $summary=[ordered]@{mode=$name;profile=$Profile;cycle=$Attempt;bootPrior=$admittedPrior;bootCycle=$(if($kernelReview -eq 'confirmed' -and $null -ne $admittedPrior){$admittedPrior+1}else{$null});expectedBootCycle=$(if($null -ne $admittedPrior){$admittedPrior+1}else{$null});selector=$Selector;boot=$boot;requestedOffSeconds=$seconds;powerTrial=[bool]$Power;status=$status;hostPass=$hostPass;visual=$visual;kernelReview=$kernelReview;detail=$detail;thermalStop=$script:stopSeen;offSeen=$script:offSeen;wakeSeen=$script:wakeSeen;module=$evidence}
        if($Power -and (Test-Path -LiteralPath (Join-Path $dir 'serial.log'))){
            try{
                $energy=Get-PowerReport (Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw) $Selector
                $energy['trialPass']=($status -eq 'pass')
                $energy | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'power.json') -Encoding UTF8
            }catch{Write-Warning "Battery report failed: $($_.Exception.Message)"}
        }
        $summary | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $dir 'result.json') -Encoding UTF8
        Write-Host "RAW LOG: $(Join-Path $dir 'serial.log')"
        Write-Host "RESULT: $status ($detail)"
    }
    return [pscustomobject]$summary
}
# P1543 independent ordinary short-wake capture. No guarded panel arm,
# no deep-idle owner, no clock/voltage writes, no screenshot approval.
function Assert-ShortWakePanel([int]$Requested){
    Assert-Fields (Parse-Fields (Read-Field 'p9_panel_stats')) @{mode=0;display_requested=$Requested;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary short wake'
    Assert-Fields (Parse-Fields (Read-Field 'p127148_panel_stats')) @{armed=0;pending=0;fenced=0} 'no panel pilot'
    Assert-Fields (Parse-Fields (Read-Field 'p127148_auto_stats')) @{owner=0;enabled=0;lease=0;fault=0} 'no OFF owner'
    Assert-Fields (Parse-Fields (Read-Field 'p152_disp_stats')) @{active=0;fault=0;pending=0;persistent=0;transport_uncertain=0} 'stock DISP'
    Assert-Fields (Parse-Fields (Read-Field 'p1522_disp_hold_stats')) @{active=0;fault=0;pending_ms=0;composite=0} 'stock hold'
    Assert-Value (Read-Field 'p12711_pilot_owner') 0 'no pilot owner'
    Assert-Fields (Parse-Fields (Read-Field 'p12714_thermal_stats')) @{stop=0;stop_reason=0} 'thermal stop'
}
# Read-only lifecycle snapshots; a retained ID may have died/reused.
function Get-ProducerPages {
    $rows=@();$count=$null;$dropped=$null;$consistent=$true
    for($i=0;$i -lt 16;$i++){
        $v=Parse-Fields (Read-Field ('p1545_provenance'+$i))
        Assert-Fields $v @{version=1;page=$i;scope='wrapped_lifecycle_not_write_seal'} 'producer page'
        if($null -eq $count){$count=Get-FieldNumber $v 'count';$dropped=Get-FieldNumber $v 'dropped';if($count -gt 32){throw 'producer capacity'}}
        elseif($count -ne (Get-FieldNumber $v 'count') -or $dropped -ne (Get-FieldNumber $v 'dropped')){$consistent=$false}
        foreach($s in ($v.rows -split ',')){
            if($s -eq '-'){continue}
            $a=$s -split ':'
            if($a.Count -ne 23){throw 'producer row shape'}
            $keys=@('id','gen','pid','task','name','w','h','stride','format','alloc','desc','map','seed','locks','device','refs','ports','consumer_pid','consumer_task','live','path','lookup','port_lookup')
            $row=@{};for($j=0;$j -lt $keys.Count;$j++){$row[$keys[$j]]=$a[$j]}
            foreach($k in ($keys|Where-Object {$_ -notin @('name','format')})){[void](Get-FieldNumber $row $k)}
            $rows+=@($row)
        }
        if(2*($i+1) -ge $count){break}
    }
    return @{rows=$rows;count=$count;dropped=$dropped;consistent=$consistent;scope='live_identity_or_dead_history_not_immutability';status=$(if(!$consistent -or $dropped){'PARTIAL'}elseif(!$rows.Count){'NOT_EXERCISED'}else{'OBSERVED'})}
}
function Get-ProducerMatches($Before,$After,$SurfaceCosts){
    $out=@()
    foreach($s in @($SurfaceCosts.rows)){
        $a=@($Before.rows|Where-Object {$_.id -eq $s.id -and $_.live -eq '1' -and $_.alloc -eq $s.span})
        $z=@($After.rows|Where-Object {$_.id -eq $s.id -and $_.live -eq '1' -and $_.alloc -eq $s.span})
        $matched=$Before.consistent -and $After.consistent -and $a.Count -eq 1 -and $z.Count -eq 1 -and $a[0].gen -eq $z[0].gen -and $a[0].task -ne '0'
        $out+=@(@{id=$s.id;span=$s.span;status=$(if($matched){'MATCHED_LIVE_LIFETIME'}else{'UNPROVEN_IDENTITY'});before=$(if($matched){$a[0]}else{$null});after=$(if($matched){$z[0]}else{$null});scope='same_boot_id_span_generation_not_seal'})
    }
    return $out
}
function Get-P1545HashThroughput($Render){
    $bytes=[uint64]0;$us=[uint64]0
    foreach($c in @($Render.contexts)){$bytes+=Get-FieldNumber $c.render 'hash_bytes';$us+=Get-FieldNumber $c.render 'hash_us'}
    return @{bytes=$bytes;sampledUs=$us;logicalMBps=$(if($us){[math]::Round([double]$bytes/$us,3)}else{$null});scope='observed_logical_bytes_per_sampled_time_not_dram_or_isolated_alu'}
}
function Get-P1545CoolAdmission($Reference){
    $clock=[Diagnostics.Stopwatch]::StartNew();$rows=@();$streak=0;$prior=$null;$last=$null;$offset=(Get-Content -LiteralPath $script:log.BaseStream.Name -Raw).Length
    do{
        Assert-ScreenOn (Read-Field 'p9_panel_stats')
        Assert-Thermal
        $t=Parse-Fields (Read-Field 'p1530_temperature')
        $raw=Get-Content -LiteralPath $script:log.BaseStream.Name -Raw
        $segment=$raw.Substring([Math]::Min($offset,$raw.Length));$offset=$raw.Length
        $loads=@([regex]::Matches($segment,'cputop: \d+ s: (\d+)% in all:')|ForEach-Object {[int]$_.Groups[1].Value})
        $ok=(Test-FloorHeadroom $t) -and $t.state -eq '0'
        if($Reference){foreach($k in @('big','little','gpu')){if([Math]::Abs([int]$t[$k]-[int]$Reference[$k]) -gt 2000){$ok=$false}}}
        if($prior){foreach($k in @('big','little','gpu')){if([int]$t[$k]-[int]$prior[$k] -gt 1000){$ok=$false}}}
        if(@($loads|Where-Object {$_ -gt 100}).Count){$ok=$false}
        if(!$ok){$streak=0}
        elseif((!$prior -or [uint64]$t.sample -gt [uint64]$prior.sample) -and $loads.Count){$streak++}
        $rows+=@(@{at_ms=$clock.ElapsedMilliseconds;temp=$t;cpuLoads=$loads;ok=$ok;streak=$streak});$last=$t;$prior=$t
        if($streak -ge 3){break}
        if($clock.ElapsedMilliseconds -ge 1000*$CoolWaitSeconds){break}
        Pump 3000
    }while($true)
    return @{ready=($streak -ge 3);last=$last;samples=$rows;scope='state0_three_fresh_samples_observed_cputop_not_continuous_load'}
}
function Get-P1545TargetRows([string]$Raw,$Window,$Render){
    $keys=@{};$rows=@{}
    foreach($c in @($Render.contexts)){$g=$c.render;$keys[$g.pid+':'+$g.ctx+':'+$g.instance+':'+$g.last]=$true}
    foreach($m in [regex]::Matches($Raw,'p1545-gl-target: ([^\r\n]+)')){
        $v=Parse-Fields $m.Groups[1].Value
        if($v.gen -ne $Window.gen){continue}
        Assert-Fields $v @{scope='cpu_wall_mirror_not_gpu_execution'} 'target observation'
        $k=$v.pid+':'+$v.ctx+':'+(Get-FieldNumber $v 'instance')+':'+(Get-FieldNumber $v 'last')
        if($keys.ContainsKey($k)){foreach($n in @('mirror_us','mirror_bytes','geom_ok','invert','other','fbo_probe','fbo_bad')){[void](Get-FieldNumber $v $n)};if(!$rows.ContainsKey($k) -or ($v.retained -eq '1' -and $rows[$k].retained -ne '1')){$rows[$k]=$v}}
    }
    return @($rows.Values)
}
function Invoke-HomeIdleWitness {
    $r=[ordered]@{status='INCOMPLETE';scope='read_only_home_idle_not_power_meter';samples=@();rollback='STOCK_UNCHANGED'}
    $dir=Join-Path $OutDir 'home-idle';New-Item -ItemType Directory -Path $dir -Force|Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null;$script:tail='';$script:stopSeen=$false;$script:monitor=$false
    try{
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false));$script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false));$script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000;$script:sp.Open();Pump 500
        Assert-Value (Read-Field 'p1545_revision') 1545 'P1545'
        $r.boot=Read-Field 'p1273_boot_identity';Assert-Boot $r.boot $r.boot
        if($ExpectedBoot){Assert-Boot $ExpectedBoot $r.boot}
        Assert-ShortWakePanel 1;Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        Assert-Value (Read-Field 'p1544_hash_lease') 0 'stock hash lease'
        Assert-Value (Read-Field 'p12711_hash_policy') 0 'stock hash'
        Assert-Value (Read-Field 'p1522_ufs_irq') 0 'polling IRQ'
        $r.radio=Get-RadioOff;$r.before=Get-FloorSnapshot;Assert-FloorIdle $r.before.floor
        Assert-Value $r.before.floor.cur 1053000 'stock floor'
        $r.provenanceBefore=Get-ProducerPages
        $r.acpmBefore=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $keys=@('p127149_present_stats','p12714_gpu_stats','p127148_gpu_stats','g3d_lab_stats','p127142_charger_stats','p12713_idle_stats','p127148_pd_stats','p127545_cmu','p12711_ro_stats')
        $r.countersBefore=Snapshot $keys (Join-Path $dir 'before.txt')
        $rawOffset=(Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw).Length
        $clock=[Diagnostics.Stopwatch]::StartNew()
        while($clock.ElapsedMilliseconds -lt 180000){
            Assert-ShortWakePanel 1;Assert-Thermal
            $r.samples+=@(@{at_ms=$clock.ElapsedMilliseconds;temp=(Parse-Fields (Read-Field 'p1530_temperature'));gpu=(Parse-Fields (Read-Field 'p1539_gpu_stats'));floor=(Parse-Fields (Read-Field 'p1533_floor_stats'))})
            Pump ([int][Math]::Max(0,[Math]::Min(10000,180000-$clock.ElapsedMilliseconds)))
        }
        $r.elapsedMs=$clock.ElapsedMilliseconds
        $r.countersAfter=Snapshot $keys (Join-Path $dir 'after.txt')
        $r.after=Get-FloorSnapshot;Assert-FloorIdle $r.after.floor;Assert-Fields $r.after.floor @{cur=1053000;seq=$r.before.floor.seq} 'stock idle terminal'
        $r.acpmAfter=Parse-Fields (Read-Field 'p1540_acpm_stats');Pump 200
        $r.acpmVerify=Parse-Fields (Read-Field 'p1540_acpm_stats');$r.verify=Get-FloorSnapshot
        $r.transportEvidence=Get-GpuLeaseRetiredEvidence $r.before $r.after $r.acpmBefore $r.acpmAfter $r.verify $r.acpmVerify
        Assert-Boot $r.boot (Read-Field 'p1273_boot_identity');Assert-RadioOffStable $r.radio (Get-RadioOff)
        Assert-ShortWakePanel 1;Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        $r.provenanceAfter=Get-ProducerPages
        $raw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
        $r.battery=Get-AwakeBatteryWitness $raw.Substring([Math]::Min($rawOffset,$raw.Length)) 180
        $r.status=if($r.transportEvidence.status -eq 'CLEAN_OBSERVED'){'OBSERVED_IDLE'}else{'PARTIAL_TRANSPORT'}
    }catch{$r.failure=$_.Exception.Message;Note "STOP idle witness: $($r.failure)"}
    finally{
        if($script:sp){if($script:sp.IsOpen){try{[void](Read-Chunk)}catch{};$script:sp.Close()};$script:sp.Dispose()}
        if($script:log){$script:log.Dispose()};if($script:events){$script:events.Dispose();$script:events=$null}
        $r|ConvertTo-Json -Depth 14|Set-Content -LiteralPath (Join-Path $dir 'idle-result.json') -Encoding UTF8
    }
    Write-Host "Home idle result: $($r.status)"
    return $(if($r.status -eq 'OBSERVED_IDLE'){0}else{2})
}
function Get-ShortWakeRender([string]$Raw,$Window){
    $gl=@{};$cost=@{};$invalid=0
    foreach($m in [regex]::Matches($Raw,'p1543-gl-(wake|cost): ([^\r\n]+)')){
        try{
            $v=Parse-Fields $m.Groups[2].Value
            if($v.gen -ne $Window.gen){continue}
            $key=$v.pid+':'+$v.ctx+':'+(Get-FieldNumber $v 'instance')
            if($m.Groups[1].Value -eq 'wake'){
                Assert-Fields $v @{scope='completed_frames';start=$Window.start;until=$Window.until} 'wake GL'
                $first=Get-FieldNumber $v 'first';$last=Get-FieldNumber $v 'last'
                if($first -lt [uint64]$Window.start -or $last -gt [uint64]$Window.until -or ($last -and $last -lt $first)){throw 'GL interval outside wake'}
                if(!$gl.ContainsKey($key) -or [uint64]$gl[$key].last -lt $last -or ([uint64]$gl[$key].last -eq $last -and (($v.final -eq '1' -and $gl[$key].final -ne '1') -or ($v.final -eq $gl[$key].final -and $v.retained -eq '1' -and $gl[$key].retained -ne '1')))){$gl[$key]=$v}
            }else{
                Assert-Fields $v @{scope='nested_sampled_not_GPU_time'} 'wake GL cost'
                if(!$cost.ContainsKey($key) -or [uint64]$cost[$key].last -lt [uint64]$v.last -or ([uint64]$cost[$key].last -eq [uint64]$v.last -and $v.retained -eq '1' -and $cost[$key].retained -ne '1')){$cost[$key]=$v}
            }
        }catch{$invalid++}
    }
    $rows=@()
    foreach($k in @($gl.Keys)){
        $a=$gl[$k];$z=if($cost.ContainsKey($k) -and $cost[$k].last -eq $a.last){$cost[$k]}else{$null}
        $rows+=@(@{render=$a;cost=$z;final=($a.final -eq '1');scope='completed_frames_only'})
    }
    $closed=@($rows|Where-Object {$_.final -and $_.cost -and $_.render.partial -eq '0'}).Count
    return @{contexts=$rows;closedContexts=$closed;invalid=$invalid;status=$(if(!$rows.Count){'NOT_EXERCISED'}elseif($invalid -or $closed -ne $rows.Count){'PARTIAL_CONTEXT_COVERAGE'}else{'OBSERVED_CLOSED_CONTEXTS'});scope='observed_contexts_not_all_processes'}
}
# Match the immutable completed-frame checkpoint to the same context and last tick.
function Get-WakeFreshness([string]$Raw,$Window,$Render,[int]$Requested){
    $rows=@{};$invalid=0;$audit=0
    foreach($m in [regex]::Matches($Raw,'p1544-gl-freshness: ([^\r\n]+)')){
        try{
            $v=Parse-Fields $m.Groups[1].Value
            if($v.gen -ne $Window.gen){continue}
            Assert-Fields $v @{scope='completed_frame_deltas'} 'freshness scope'
            $k=$v.pid+':'+$v.ctx+':'+(Get-FieldNumber $v 'instance')+':'+(Get-FieldNumber $v 'last')
            if([uint64]$v.last -lt [uint64]$Window.start -or [uint64]$v.last -gt [uint64]$Window.until){throw 'freshness outside wake'}
            if(!$rows.ContainsKey($k) -or ($v.retained -eq '1' -and $rows[$k].retained -ne '1')){$rows[$k]=$v}
            $audit=[Math]::Max($audit,(Get-FieldNumber $v 'audit_dirty'))
        }catch{$invalid++}
    }
    $matched=@();$missing=0;$mixed=0;$compares=[uint64]0;$equal=[uint64]0
    foreach($c in @($Render.contexts)){
        $g=$c.render;$k=$g.pid+':'+$g.ctx+':'+$g.instance+':'+$g.last
        if(!$rows.ContainsKey($k)){$missing++;continue}
        $v=$rows[$k];$matched+=@($v)
        $count=Get-FieldNumber $v ('mode'+$Requested+'_frames')
        if($count -ne (Get-FieldNumber $g 'frames') -or $g.partial -ne '0'){$mixed++}
        $compares+=Get-FieldNumber $v 'compares';$equal+=Get-FieldNumber $v 'equal'
    }
    $status=if($invalid -or $missing -or $mixed -or !$matched.Count){'PARTIAL'}elseif($Requested -eq 1 -and !$compares){'NOT_EXERCISED_EXACT'}else{'OBSERVED'}
    return @{status=$status;requested=$Requested;rows=$matched;invalid=$invalid;missing=$missing;mixed=$mixed;compares=$compares;equal=$equal;auditDirty=$audit;scope='observed_completed_frames_not_full_process'}
}
function Get-WakeSurfaceRows([string]$Raw,$Window,$Render){
    $valid=@{};$invalid=0;$rows=@{}
    foreach($c in @($Render.contexts)){
        $g=$c.render;$valid[$g.pid+':'+$g.ctx+':'+$g.instance+':'+$g.last]=$true
    }
    foreach($m in [regex]::Matches($Raw,'p1544-gl-surface: ([^\r\n]+)')){
        try{
            $v=Parse-Fields $m.Groups[1].Value
            if($v.gen -ne $Window.gen){continue}
            Assert-Fields $v @{scope='large_backend_reject_completed_frames'} 'surface scope'
            $k=$v.pid+':'+$v.ctx+':'+(Get-FieldNumber $v 'instance')+':'+(Get-FieldNumber $v 'last')
            if(!$valid.ContainsKey($k)){continue}
            $key=$k+':'+(Get-FieldNumber $v 'id')+':'+(Get-FieldNumber $v 'tex')+':'+$v.status+':'+(Get-FieldNumber $v 'span')
            foreach($n in @('hash_n','hash_bytes','hash_us','same','dirty','compares','compare_bytes','compare_us','equal','snapshot_bytes','snapshot_us','dropped')){[void](Get-FieldNumber $v $n)}
            $rows[$key]=$v
        }catch{$invalid++}
    }
    return @{rows=@($rows.Values|Sort-Object {[uint64]$_.hash_bytes+[uint64]$_.compare_bytes} -Descending);invalid=$invalid;scope='first_eight_large_backend_reject_identities_per_context_not_total_hash'}
}
function Get-WakeMetalWindow($Rows,$Window){
    $inside=@();$outside=@();$unclassified=@()
    foreach($line in @($Rows)){
        try{
            $v=Parse-Fields ($line.Substring($line.IndexOf(':')+2))
            if($line -match '^p1543-metal-open:'){
                $a=Get-FieldNumber $v 'begin';$z=Get-FieldNumber $v 'end'
                if($a -gt $z){throw 'metal time reversed'}
            }else{$a=Get-FieldNumber $v 'ticks';$z=$a}
            if($a -ge [uint64]$Window.start -and $z -le [uint64]$Window.until){$inside+=@($line)}else{$outside+=@($line)}
        }catch{$unclassified+=@($line)}
    }
    return @{inWindow=$inside;outside=$outside;unclassified=$unclassified;scope='event_timestamp_only_cumulative_cost_not_wake_delta'}
}
function Get-ShortWakeGpu($Window,$Snapshot){
    $rows=@();$dropped=$null;$pages=0;$exec=@()
    foreach($i in 0..3){
        $v=Parse-Fields $Snapshot['p1543_gpu_owner'+$i]
        if($v.gen -ne $Window.gen){continue}
        Assert-Fields $v @{version=1;page=$i;scope='live_identity_checked'} 'GPU owner'
        if($null -eq $dropped){$dropped=Get-FieldNumber $v 'dropped'}else{Assert-Value $v.dropped $dropped 'GPU dropped stable'}
        $pages++
        foreach($s in ($v.rows -split ',')){
            if($s -eq '-'){continue}
            if($s -notmatch '^(\d+):(\d+):(\d+):(\d+):(\d+):([^,:]+)$'){throw 'Malformed GPU owner row'}
            $rows+=@(@{owner=$Matches[1];pid=$Matches[2];task=$Matches[3];fragment=[uint64]$Matches[4];other=[uint64]$Matches[5];name=$Matches[6]})
        }
    }
    $v=Parse-Fields $Snapshot.p1543_gpu_exec_stats
    if($v.gen -eq $Window.gen){
        Assert-Fields $v @{version=1;scope='serialized_submit_service'} 'GPU service'
        foreach($s in ($v.rows -split ',')){
            if(!$s){continue}
            if($s -notmatch '^(\d+):(\d+):(\d+):(\d+)$'){throw 'Malformed GPU service row'}
            $exec+=@(@{owner=$Matches[1];jobs=[uint64]$Matches[2];failed=[uint64]$Matches[3];serviceTicks=[uint64]$Matches[4]})
        }
    }
    return @{owners=$rows;pages=$pages;dropped=$dropped;service=$exec;serviceHeader=$v;status=$(if(!$rows.Count){'NOT_EXERCISED'}elseif($pages -ne 4 -or $dropped -or $v.gen -ne $Window.gen -or $v.dropped -ne '0'){'PARTIAL'}else{'OBSERVED'});scope='enqueue_and_serialized_service_not_GPU_busy'}
}
# PowerShell pipelines can enumerate a null as one item; absence of a
# target record is not a failed FBO probe. Keep safety and coverage distinct.
function Get-P1545WakeStatus($r){
    if($r.transportEvidence.status -ne 'CLEAN_OBSERVED'){return 'TRANSPORT_EVIDENCE_INCOMPLETE_RESTORED'}
    $targets=@($r.targetCosts|Where-Object {$null -ne $_})
    $badTargets=@($targets|Where-Object {$_.fbo_bad -match '^\d+$' -and [uint64]$_.fbo_bad -gt 0})
    if($r.surfaceDelta.timeout -or @($r.gpu.service|Where-Object {$null -ne $_ -and $_.failed -gt 0}).Count -or
        @($r.render.contexts|Where-Object {$null -ne $_ -and $_.cost -and $_.cost.g2_fault -ne '0'}).Count -or
        $r.hashEvidence.auditDirty -or $badTargets.Count){return 'FAULT_EVIDENCE_RESTORED'}
    # StaticHome may legitimately have no completed frames. A missing
    # target witness (or malformed row) remains partial, never a pass.
    if($r.render.status -ne 'OBSERVED_CLOSED_CONTEXTS' -or $r.gpu.status -ne 'OBSERVED' -or
        $r.hashEvidence.status -ne 'OBSERVED' -or $r.g2Evidence -like 'NOT_EXERCISED*' -or
        !$targets.Count -or @($targets|Where-Object {$_.fbo_bad -notmatch '^\d+$'}).Count){
        return 'PARTIAL_SHORT_WAKE_RESTORED'
    }
    return 'OBSERVED_SHORT_WAKE_RESTORED'
}
function Invoke-ShortWakeTrial([string]$Root,[string]$Name,[string]$TrialProfile,[string]$PriorBoot,$MatchTemperature=$null){
    $dir=Join-Path $Root $Name
    New-Item -ItemType Directory -Path $dir -Force|Out-Null
    $script:sp=$null;$script:log=$null;$script:events=$null;$script:tail='';$script:stopSeen=$false;$script:monitor=$false;$script:navSent=@{}
    $r=[ordered]@{status='INCOMPLETE_UNCERTAIN';profile=$TrialProfile;reportDir=$dir;scope='requested_off_on_not_guarded_park';rollback='NOT_CONFIRMED';boot='';offSeconds=$WakeOffSeconds;g2Changed=$false;g2Lease=$false;optical='not_observed_user_assumes_clean'}
    try{
        $script:log=[IO.StreamWriter]::new((Join-Path $dir 'serial.log'),$false,[Text.UTF8Encoding]::new($false));$script:log.AutoFlush=$true
        $script:events=[IO.StreamWriter]::new((Join-Path $dir 'events.txt'),$false,[Text.UTF8Encoding]::new($false));$script:events.AutoFlush=$true
        $script:sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
        $script:sp.Encoding=[Text.Encoding]::UTF8;$script:sp.WriteTimeout=1000;$script:sp.Open();Pump 500
        Assert-Value (Read-Field 'p1545_revision') 1545 'P1545'
        Assert-Value (Read-Field 'p1544_revision') 1544 'retained ABI'
        Assert-Value (Read-Field 'p1543_revision') 1543 'retained ABI'
        $r.boot=Read-Field 'p1273_boot_identity';Assert-Boot $r.boot $r.boot
        if($PriorBoot){Assert-Boot $PriorBoot $r.boot}
        if($ExpectedBoot){Assert-Boot $ExpectedBoot $r.boot}
        $r.config=Parse-Fields (Read-Field 'p1543_wake_config')
        Assert-Fields $r.config @{version=1;gfx=1;scope='boot_request_not_applied'} 'w43=1 required'
        Assert-Value $r.config.freeze $(if($TrialProfile -eq 'WallpaperFrozen'){1}else{0}) 'wallpaper request'
        Assert-Value $r.config.cache 0 'no rasterize confound'
        Assert-ShortWakePanel 1
        Assert-Value (Read-Field 'p1522_ufs_irq') 0 'polling IRQ'
        Assert-GpuLeaseStock (Parse-Fields (Read-Field 'p1539_gpu_stats'))
        $r.before=Get-FloorSnapshot;Assert-FloorIdle $r.before.floor
        $r.radio=Get-RadioOff
        $r.provenanceBefore=Get-ProducerPages
        $r.thermalAdmission=Get-P1545CoolAdmission $MatchTemperature
        if(!$r.thermalAdmission.ready){$r.status='NOT_EXERCISED_THERMAL';$r.rollback='STOCK_UNCHANGED';return [pscustomobject]$r}
        $r.panelBefore=Parse-Fields (Read-Field 'p127148_panel_stats')
        $r.g2Stock=(Parse-Fields (Read-Field 'p1278_active_stats')).g2_request;if($r.g2Stock -notin @('0','1')){throw 'invalid G2 stock request'}
        Assert-Value (Read-Field 'p127542_g2') 0 'G2 trial idle'
        $r.surfaceBefore=Read-Field 'p1543_surface_stats'
        $r.presentBefore=Parse-Fields (Read-Field 'p127149_present_stats')
        $r.boBefore=Read-Field 'p12711_ro_stats'
        Assert-Value (Read-Field 'p1544_hash_lease') 0 'hash lease idle'
        Assert-Value (Read-Field 'p12711_hash_policy') 0 'hash stock'
        $r.hashRequested=[int]($TrialProfile -eq 'HashExact')
        $r.wakeBefore=Parse-Fields (Read-Field 'p1543_wake_window')
        if($r.wakeBefore.state -notin @('0','4','5')){throw 'Previous diagnostic still active'}
        $r.heatBefore=Parse-Fields (Read-Field 'p1521_wake_heat')
        $r.acpmBefore=Parse-Fields (Read-Field 'p1540_acpm_stats')
        $r.before=Get-FloorSnapshot
        if($TrialProfile -in @('G2Control','G2Verified') -and $r.g2Stock -eq '1'){
            Set-Once 'p1277_g2' 0;Assert-Value (Parse-Fields (Read-Field 'p1278_active_stats')).g2_request 0 'G2 comparator disabled';$r.g2Changed=$true
        }
        if($r.hashRequested){
            Set-Once 'p1544_hash_lease' 1
            Assert-Value (Read-Field 'p1544_hash_lease') 1 'exact lease'
            Assert-Value (Read-Field 'p12711_hash_policy') 1 'exact request'
        }
        $static=$TrialProfile -eq 'StaticHome'
        Set-Once 'p1543_wake_arm' $(if($static){2}else{1})
        $clock=[Diagnostics.Stopwatch]::StartNew()
        if(!$static){
        Assert-Fields (Parse-Fields (Read-Field 'p1543_wake_window')) @{state=1;gen=0} 'fresh observer'
        Assert-ShortWakePanel 1
        Send-NavigationOnce 'lock' 'short-off'
        $clock=[Diagnostics.Stopwatch]::StartNew()
        do{
            $screen=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
            if($screen.display_requested -eq '0'){break}
            Pump 100
        }while($clock.ElapsedMilliseconds -lt 4000)
        Assert-Fields $screen @{display_requested=0;mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'observed ordinary OFF'
        $offClock=[Diagnostics.Stopwatch]::StartNew();Pump ($WakeOffSeconds*1000)
        Assert-ShortWakePanel 0
        Assert-Fields (Parse-Fields (Read-Field 'p1543_wake_window')) @{state=2;gen=0} 'TMU observed OFF'
        $r.observedOffMs=$offClock.ElapsedMilliseconds
        Send-NavigationOnce 'lock' 'short-on'
        $clock=[Diagnostics.Stopwatch]::StartNew()
        do{
            $screen=Parse-Fields (Read-Field 'p9_panel_stats' 1 1500)
            if($screen.display_requested -eq '1'){break}
            Pump 100
        }while($clock.ElapsedMilliseconds -lt 4000)
        Assert-Fields $screen @{display_requested=1;mode=0;panel_sleep=0;panel_asleep=0;panel_ready=1} 'ordinary wake'
        # Apply the bounded comparator before the common Home gesture.
        if($TrialProfile -eq 'G2Verified'){
            if(Test-FloorHeadroom (Parse-Fields (Read-Field 'p1530_temperature'))){
                Set-Once 'p127542_g2' 1
                Assert-Value (Read-Field 'p127542_g2') 1 'G2 bounded lease'
                $r.g2Lease=$true
            }else{$r.g2LeaseStatus='NOT_EXERCISED_THERMAL'}
        }
        if($TrialProfile -ne 'WakeOnly'){Send-NavigationOnce 'home' 'short-home'}
        }else{$r.observedOffMs=0}
        # Kernel owns exact 16s window. Capture at least 18s after requested ON
        # to drain completed recount; no bulk sysctl polling during the window.
        Pump ([int][Math]::Max(0,19000-$clock.ElapsedMilliseconds))
        $r.window=Parse-Fields (Read-Field 'p1543_wake_window')
        Assert-Fields $r.window @{version=1;state=4;static=[int]$static;scope='requested_on_sample'} 'completed short wake'
        if((Get-FieldNumber $r.window 'gen') -ne (Get-FieldNumber $r.heatBefore 'gen')+1 -or [uint64]$r.window.start -eq 0 -or [uint64]$r.window.until -le [uint64]$r.window.start){throw 'wake generation or timing mismatch'}
        Assert-ShortWakePanel 1
        Assert-Value (Read-Field 'p127542_g2') 0 'bounded G2 expired'
        if($r.hashRequested -and (Read-Field 'p1544_hash_lease') -eq '1'){Set-Once 'p1544_hash_lease' 0}
        Assert-Value (Read-Field 'p1544_hash_lease') 0 'hash lease restored'
        Assert-Value (Read-Field 'p12711_hash_policy') 0 'hash request restored'
        if($r.g2Changed){Set-Once 'p1277_g2' ([int]$r.g2Stock)}
        Assert-Value (Parse-Fields (Read-Field 'p1278_active_stats')).g2_request $r.g2Stock 'G2 request restored'
        $r.rollback='READBACK_CONFIRMED'
        $keys=@('p1521_wake_heat','p1522_gpu_wake_stats','p1543_gpu_exec_stats','p1543_surface_stats','p12711_ro_stats','p127149_present_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3')+@(0..3|ForEach-Object {'p1543_gpu_owner'+$_})+@(0..7|ForEach-Object {'p1523_cpu_wake'+$_;'p1525_cpu_task'+$_;'p1529_wake_name'+$_})
        $r.snapshot=Snapshot $keys (Join-Path $dir 'wake-snapshot.txt')
        $heat=Parse-Fields $r.snapshot.p1521_wake_heat
        Assert-Fields $heat @{version=1;gen=$r.window.gen} 'wake heat generation'
        $tasks=@(0..7|ForEach-Object {Parse-Fields $r.snapshot['p1525_cpu_task'+$_]}|Where-Object {$_.gen -eq $r.window.gen})
        $names=@(0..7|ForEach-Object {Parse-Fields $r.snapshot['p1529_wake_name'+$_]}|Where-Object {$_.gen -eq $r.window.gen})
        $r.cpu=Get-WakeNameSummary $tasks $names
        $present=Parse-Fields $r.snapshot.p127149_present_stats;$r.presentDelta=@{}
        foreach($k in @('gen','signals','waits','timeouts','wait_ms','deferred','cancelled')){
            $a=Get-FieldNumber $r.presentBefore $k;$z=Get-FieldNumber $present $k
            if($z -lt $a){throw 'present counter regression'};$r.presentDelta[$k]=$z-$a
        }
        $r.gpu=Get-ShortWakeGpu $r.window $r.snapshot
        $surfaceAfter=Parse-Fields $r.snapshot.p1543_surface_stats;$surfaceBefore=Parse-Fields $r.surfaceBefore
        $r.surfaceDelta=@{}
        foreach($k in @('waits','pending','timeout','ok','wait_ticks','publish','written')){
            $a=Get-FieldNumber $surfaceBefore $k;$z=Get-FieldNumber $surfaceAfter $k
            if($z -lt $a){throw 'surface counter regression'};$r.surfaceDelta[$k]=$z-$a
        }
        $r.after=Get-FloorSnapshot;Assert-FloorIdle $r.after.floor
        $r.acpmAfter=Parse-Fields (Read-Field 'p1540_acpm_stats')
        Pump 200
        $r.acpmVerify=Parse-Fields (Read-Field 'p1540_acpm_stats');$r.verify=Get-FloorSnapshot
        $r.transportEvidence=Get-GpuLeaseRetiredEvidence $r.before $r.after $r.acpmBefore $r.acpmAfter $r.verify $r.acpmVerify
        Assert-Boot $r.boot (Read-Field 'p1273_boot_identity')
        Assert-RadioOffStable $r.radio (Get-RadioOff)
        Assert-Fields (Parse-Fields (Read-Field 'p127148_panel_stats')) @{cycles=$r.panelBefore.cycles;reviewed=$r.panelBefore.reviewed;armed=0;pending=0;fenced=0} 'no guarded cycle consumed'
        Assert-ShortWakePanel 1
        Assert-Fields (Parse-Fields (Read-Field 'p1543_wake_window')) @{state=4;gen=$r.window.gen} 'retained wake generation'
        $raw=Get-Content -LiteralPath (Join-Path $dir 'serial.log') -Raw
        $r.render=Get-ShortWakeRender $raw $r.window
        $r.provenanceAfter=Get-ProducerPages
        $r.targetCosts=@(Get-P1545TargetRows $raw $r.window $r.render)
        $r.hashEvidence=Get-WakeFreshness $raw $r.window $r.render $r.hashRequested
        $r.surfaceCosts=Get-WakeSurfaceRows $raw $r.window $r.render
        $r.producerMatches=@(Get-ProducerMatches $r.provenanceBefore $r.provenanceAfter $r.surfaceCosts)
        $r.hashThroughput=Get-P1545HashThroughput $r.render
        $r.importRows=@([regex]::Matches($raw,'p1544-import: [^\r\n]+')|ForEach-Object {Parse-Fields ($_.Value.Substring('p1544-import: '.Length))}|Where-Object {$_.gen -eq $r.window.gen})
        $r.metalRows=@([regex]::Matches($raw,'p1543-metal-(?:open|alignment): [^\r\n]+|p127141-metal-(?:cost|producer): [^\r\n]+|p15371-metal: [^\r\n]+')|ForEach-Object {$_.Value})
        $r.wallpaperRows=@([regex]::Matches($raw,'wallpaper_freeze: [^\r\n]+')|ForEach-Object {$_.Value})
        $r.metalWake=Get-WakeMetalWindow $r.metalRows $r.window
        $r.g2Evidence=if($TrialProfile -eq 'G2Verified'){
            if(!$r.g2Lease){'NOT_EXERCISED_LEASE'}elseif(@($r.render.contexts|Where-Object {$_.cost -and (Get-FieldNumber $_.cost 'g2_skip') -gt 0}).Count){'OBSERVED_SKIPS'}else{'NOT_EXERCISED_SKIP'}
        }else{'OBSERVATION_ONLY'}
        $r.posterStatus=if(@($r.cpu.tasks|Where-Object {$_.name -match 'Poster'}).Count -or $r.metalWake.inWindow.Count){'OBSERVED_ACTIVITY_NOT_CAUSE'}else{'NOT_EXERCISED'}
        $r.status=Get-P1545WakeStatus $r
        if($TrialProfile -eq 'WakeOnly' -and $r.status -in @('OBSERVED_SHORT_WAKE_RESTORED','PARTIAL_SHORT_WAKE_RESTORED')){Send-NavigationOnce 'home' 'restore-home-after-witness';Pump 1000;Assert-ShortWakePanel 1}
    }catch{$r.failure=$_.Exception.Message;$r.status='INCOMPLETE_UNCERTAIN';Note "STOP short wake: $($r.failure); no retry/toggle on uncertainty"}
    finally{
        if($script:sp){if($script:sp.IsOpen){try{[void](Read-Chunk)}catch{};$script:sp.Close()};$script:sp.Dispose()}
        if($script:log){$script:log.Dispose()};if($script:events){$script:events.Dispose();$script:events=$null}
        $r|ConvertTo-Json -Depth 14|Set-Content -LiteralPath (Join-Path $dir 'wake-result.json') -Encoding UTF8
    }
    return [pscustomobject]$r
}
function Invoke-WakeGraphicsSuite {
    $profiles=if($WakeGraphicsSuite){@('StaticHome','WakeOnly','WakeHome')}else{@($WakeProfile)}
    $results=@();$boot=$ExpectedBoot;$match=$null
    for($i=0;$i -lt $profiles.Count;$i++){
        $r=Invoke-ShortWakeTrial $OutDir ('wake-{0:00}-{1}' -f ($i+1),$profiles[$i]) $profiles[$i] $boot $match
        $results+=@($r);$boot=$r.boot
        if(!$match -and $r.thermalAdmission.ready){$match=$r.thermalAdmission.last}
        ConvertTo-Json -InputObject @($results) -Depth 14|Set-Content -LiteralPath (Join-Path $OutDir 'wake-suite.json') -Encoding UTF8
        if($r.status -eq 'NOT_EXERCISED_THERMAL'){Write-Warning 'Thermal matched admission not reached; no further candidate';return 3}
        if($r.status -notin @('OBSERVED_SHORT_WAKE_RESTORED','PARTIAL_SHORT_WAKE_RESTORED') -or $r.rollback -ne 'READBACK_CONFIRMED'){Write-Warning "Short wake stopped: $($r.status)";return 2}
        Write-Host "Wake $($r.profile): $($r.status), GL $($r.render.status), GPU $($r.gpu.status)"
    }
    # Only combine trials whose boot identity was checked; strict gen/start/until
    # filtering keeps boot backlog and late finals separate from the next wake.
    $allRaw=(@($results|ForEach-Object {Get-Content -LiteralPath (Join-Path $_.reportDir 'serial.log') -Raw}) -join "`n")
    $reconciled=@(foreach($r in $results){
        $render=Get-ShortWakeRender $allRaw $r.window
        @{profile=$r.profile;boot=$r.boot;window=$r.window;original=$r.status;render=$render;freshness=(Get-WakeFreshness $allRaw $r.window $render $r.hashRequested);surfaceCosts=(Get-WakeSurfaceRows $allRaw $r.window $render);targetCosts=@(Get-P1545TargetRows $allRaw $r.window $render)}
    })
    ConvertTo-Json -InputObject $reconciled -Depth 14|Set-Content -LiteralPath (Join-Path $OutDir 'wake-reconciled.json') -Encoding UTF8
    if(@($results|Where-Object {$_.status -eq 'PARTIAL_SHORT_WAKE_RESTORED'}).Count){Write-Warning 'Wake suite completed with incomplete evidence; no fault inferred';return 3}
    return 0
}
# Entry point. No automatic reboot, no blind serial writes, no repeat on failure.
if($ApfsQualified){$ApfsCursor=$true}
if($IncludeScratch -and ((($Integrated -or $AwakeOnly) -and !$IncludeIrq) -or (!$Integrated -and !$AwakeOnly -and $UfsIrqSpin -ne 100))){throw 'IncludeScratch requires explicit IRQ100 trial'}
if($IncludeScratch -and ($UsbMeter -or $ManualPower -or $VisualReview)){throw 'Scratch requires isolated automatic awake workload; use separate manual power trial'}
if($VarCoord -and ($Profile -ne 'Rev152' -or $DispLadder)){throw 'VarCoord requires isolated Rev152'}
if(!$Port){
    $ports=@([IO.Ports.SerialPort]::GetPortNames()|Sort-Object)
    if($ports.Count -ne 1){throw "Specify -Port COMx. Available: $($ports -join ', ')"}
    $Port=$ports[0]
}
if(($VisualReview -or $ManualPower -or $UsbMeter) -and [Console]::IsInputRedirected){throw 'Manual mode requires interactive console'}
if($DispLadder -and !$VisualReview){Write-Host 'Unattended stock-only DISP diagnostics: all low pulses and holds blocked; optical not observed, no composite authority.'}
if(!$VisualReview -and $ManualPower){throw 'ManualPower requires VisualReview'}
if(Test-Path -LiteralPath $OutDir){if(@(Get-ChildItem -LiteralPath $OutDir -Force).Count){throw "Output directory not empty: $OutDir"}}
if($UsbMeter -and $OffSeconds -lt 90){throw 'Use -OffSeconds 90 or longer for external power measurements'}
if($ExpandedApfs -and !$ApfsUseSeconds){throw 'ExpandedApfs requires ApfsUseSeconds 120 or 300'}
if($PosterCacheSeconds -or $WifiReuseSeconds){
    if(($PosterCacheSeconds -and $WifiReuseSeconds) -or $CoolQualification -or $AwakeOnly -or $Integrated -or !$NoDispPilot -or $DispLadder -or $MaxCycles -ne 3 -or $Profile -ne 'Rev152' -or $StockHoldSeconds -or $Cooldown -or $ApfsCursor -or $ApfsQualified -or $ApfsUseSeconds -or $UfsIrqSpin -or $GlExact -or $GlTimingStride -ne 1 -or $VarCoord -or $UfsQuietMs -ne 1500 -or $UsbMeter){throw 'Poster/WiFi candidate requires isolated three reviewed stock-clock cycles A/B/A'}
    if($PosterCacheSeconds -and ($PostWakeSeconds -lt 20 -or $ExpectedWifiLink -ge 0)){throw 'Poster candidate requires PostWakeSeconds >=20 and radio-off control'}
    if($WifiReuseSeconds -and ($ExpectedWifiLink -ne 1 -or $OffSeconds -gt 90)){throw 'WiFi replay requires ExpectedWifiLink 1 and OffSeconds <=90'}
}
if($CpuRetryExtra -and ($Profile -ne 'Rev152' -or !$NoDispPilot -or !$NoDispHold -or $DispLadder -or $CoolQualification -or $AwakeOnly -or $Integrated -or $Cooldown -or $StockHoldSeconds -or $PosterCacheSeconds -or $WifiReuseSeconds -or $UfsQuietMs -ne 1500)){throw 'CpuRetryExtra requires isolated Rev152 stock clock OFF cycles, default UFS quiet'}
if(($FloorExtended -or $FloorQuiet -or $FloorFresh) -and !$AutoFloor){throw 'Floor candidate requires AutoFloor'}
if(([int][bool]$FloorExtended+[int][bool]$FloorQuiet+[int][bool]$FloorFresh) -gt 1){throw 'Use one autonomous floor profile'}
if($AutoFloor -and (!$CoolQualification -or $AdaptiveSeconds -ne 180 -or $GpuLeaseSeconds -or $GpuAwakeSeconds)){throw 'AutoFloor requires isolated CoolQualification AdaptiveSeconds 180'}
if($GpuAdaptive -and (!$CoolQualification -or $GpuLeaseSeconds -ne 600)){throw 'GpuAdaptive requires isolated CoolQualification GpuLeaseSeconds 600'}
if($GpuOperational -and (!$CoolQualification -or $GpuLeaseSeconds -ne 600)){throw 'GpuOperational requires isolated CoolQualification GpuLeaseSeconds 600'}
if($GpuLeaseSeconds -and (!$CoolQualification -or $GpuAwakeSeconds -or $AdaptiveSeconds -or $StockPowerSeconds -or $ApfsUseSeconds -or $UfsLowRead -or $UfsLowWrite)){throw 'GPU lease A/B/A must be isolated CoolQualification'}
if($BootIrqEvidence -and ($AdaptiveSeconds -or $GpuAwakeSeconds -or $GpuLeaseSeconds -or $StockPowerSeconds -or $ApfsUseSeconds)){throw 'Boot IRQ evidence must be isolated from awake candidates'}
if(($AdaptiveSeconds -or $GpuAwakeSeconds -or $GpuLeaseSeconds -or $BootIrqEvidence) -and (!$CoolQualification -or $UfsLowRead -or $UfsLowWrite -or ($ApfsUseSeconds -and !$ExpandedApfs))){throw 'New independent stages require CoolQualification without old scratch/read or legacy APFS lease'}
if($StockPowerSeconds -and (!$CoolQualification -or $ApfsUseSeconds)){throw 'StockPowerSeconds requires CoolQualification without APFS lease'}
if(($UfsLowRead -or $UfsLowWrite) -and (!$CoolQualification -or $ApfsUseSeconds -or ($UfsLowRead -and $UfsLowWrite))){throw 'Low read/write modes require separate isolated CoolQualification without APFS lease'}
if($HomeIdleWitness){
    if($WakeGraphics -or $WakeGraphicsSuite -or $RequireCoolOff -or $CoolQualification -or $Integrated -or $AwakeOnly -or $AdaptiveSeconds -or $GpuLeaseSeconds -or $GpuAwakeSeconds -or $DispLadder -or $WifiReuseSeconds -or $PosterCacheSeconds -or $VisualReview -or $ManualPower -or $UsbMeter){throw 'HomeIdleWitness is isolated read-only'}
    New-Item -ItemType Directory -Path $OutDir -Force|Out-Null
    Write-Host "REPORT DIRECTORY: $OutDir"
    exit (Invoke-HomeIdleWitness)
}
if($RequireCoolOff -and (!$NoDispPilot -or !$NoDispHold -or $DispLadder -or $StockHoldSeconds -or $Cooldown -or $ApfsCursor -or $VarCoord -or $GlExact -or $UfsIrqSpin -or $MaxCycles -ne 1 -or $WakeGraphics -or $WakeGraphicsSuite -or $CoolQualification -or $Integrated -or $AwakeOnly -or $WifiReuseSeconds -or $PosterCacheSeconds)){throw 'RequireCoolOff requires one independent stock OFF baseline'}
if($WakeGraphics -or $WakeGraphicsSuite){
    if(($WakeGraphics -and $WakeGraphicsSuite) -or $CoolQualification -or $Integrated -or $AwakeOnly -or $CoolFirst -or $DispLadder -or $VisualReview -or $ManualPower -or $UsbMeter -or $PosterCacheSeconds -or $WifiReuseSeconds -or $AdaptiveSeconds -or $GpuLeaseSeconds -or $GpuAwakeSeconds -or $BootIrqEvidence -or $IncludeIrq -or $IncludeScratch -or $IncludeAwakeFloor -or $ApfsUseSeconds -or $ApfsCursor -or $VarCoord -or $Cooldown -or $UfsIrqSpin -or $StockHoldSeconds -or $GlExact -or $GlTimingStride -ne 1 -or $UfsQuietMs -ne 1500){throw 'WakeGraphics is an independent ordinary short-wake capture'}
    New-Item -ItemType Directory -Path $OutDir -Force|Out-Null
    Write-Host "REPORT DIRECTORY: $OutDir"
    exit (Invoke-WakeGraphicsSuite)
}
if($CoolQualification){
    if($Integrated -or $IncludeIrq -or $IncludeScratch -or $IncludeWorkerControls -or $SkipAwakeApfs){throw 'CoolQualification is compact awake floor only, optional APFS lease; no repeated IRQ/scratch or integrated'}
    $AwakeOnly=$true;$IncludeAwakeFloor=$true;$FloorOnly=$true
}
if($ApfsUseSeconds -and !$AwakeOnly){throw 'ApfsUseSeconds requires AwakeOnly or CoolQualification'}
if($ApfsUseSeconds -and ($IncludeIrq -or $IncludeScratch -or $SkipAwakeApfs)){throw 'APFS lease is independent of IRQ/scratch/skip'}
if($IncludeAwakeFloor -and (!$Integrated -and !$AwakeOnly)){throw 'IncludeAwakeFloor requires Integrated/AwakeOnly'}
if($FloorOnly -and (!$AwakeOnly -or !$IncludeAwakeFloor -or $IncludeIrq -or $IncludeScratch -or $SkipAwakeApfs)){throw 'FloorOnly requires AwakeOnly and IncludeAwakeFloor only'}
if($ExpectedWifiLink -ge 0 -and ($Integrated -or $AwakeOnly -or !$NoDispPilot -or $VarCoord -or $Cooldown -or $UfsIrqSpin -or $ApfsCursor -or $StockHoldSeconds -or $GlExact -or $GlTimingStride -ne 1 -or $UfsQuietMs -ne 1500 -or $Profile -ne 'Rev152' -or ($MaxCycles -ne 1 -and !($WifiReuseSeconds -and $MaxCycles -eq 3)))){throw 'ExpectedWifiLink requires isolated stock NoDispPilot'}
if($CoolFirst -and ((!$Integrated -and !$AwakeOnly) -or $FreshBootOnly -or $ResumeStock -or $ManualPower -or $VisualReview)){throw 'CoolFirst requires automatic Integrated/AwakeOnly, no fresh-only/resume/manual/visual'}
if($IncludeVarCoord -and !$Integrated){throw 'IncludeVarCoord requires Integrated'}
if($SkipAwakeApfs -and (!$AwakeOnly -or !$IncludeIrq)){throw 'SkipAwakeApfs requires AwakeOnly and IncludeIrq'}
if($AwakeOnly){
    if($Integrated -or $ResumeStock -or $DispLadder -or $UsbMeter -or $VisualReview -or $ManualPower -or $VarCoord -or $Cooldown -or $WorkerOnly -or $StockHoldSeconds -or $ApfsCursor -or $UfsIrqSpin -or $GlExact -or $GlTimingStride -ne 1 -or $UfsQuietMs -ne 1500 -or $IncludeWorkerControls -or $Profile -ne 'Rev152'){throw 'AwakeOnly owns its fixed APFS/IRQ profiles'}
    New-Item -ItemType Directory -Path $OutDir -Force|Out-Null
    Write-Host "REPORT DIRECTORY: $OutDir"
    $awake=Invoke-EarlyAwake $OutDir ([bool]$IncludeIrq) ([bool]$IncludeScratch)
    Save-IntegratedCheckpoint @() $OutDir $awake
    Write-Host "AWAKE RESULT: $($awake.status) floor=$($awake.floor.status) apfs=$($awake.apfs.status)"
    Write-Host "REPORT DIRECTORY: $OutDir"
    if($awake.status -ne 'safe_complete'){exit 1}
    $expectedFloor=if($AdaptiveSeconds){'OBSERVED_REPEATED_949_PULSES'}elseif($GpuAwakeSeconds -or $GpuLeaseSeconds -or $BootIrqEvidence -or $ExpandedApfs){'NOT_REQUESTED_INDEPENDENT_STAGE'}elseif($UfsLowWrite){'OBSERVED_WRITE_AND_BOTH_PULSES'}elseif($UfsLowRead){'OBSERVED_949_READ_ONLY'}else{'OBSERVED_BOTH_QUIET_PULSES'}
    if($IncludeAwakeFloor -and $awake.floor.status -ne $expectedFloor){exit 2}
    if($GpuAwakeSeconds -and $awake.gpu.status -ne 'OBSERVED_AWAKE_OFF_JOB_WAKE'){exit 2}
    if($GpuLeaseSeconds -and $awake.gpuLease.status -ne $(if($GpuOperational){'OBSERVED_REPEATED_GATES'}else{'OBSERVED_REPEATED_GATES_ABA'})){exit 2}
    if($BootIrqEvidence -and !($awake.bootIrq.state -eq '2' -or ($awake.bootIrq.state -eq '0' -and $awake.bootIrq.requested -eq '0'))){exit 2}
    if($ExpandedApfs -and $awake.apfs.status -ne 'OBSERVED_EXPANDED_ROOT_HITS'){exit 2}
    if($ApfsUseSeconds -and !$ExpandedApfs -and $awake.apfs.status -notin @('OBSERVED_LEASE_NORMAL_HITS','LEASE_QUALIFIED_NO_NORMAL_HITS')){exit 2}
    if((!$ApfsUseSeconds -and !$FloorOnly -and !$SkipAwakeApfs -and $awake.apfs.status -ne 'OBSERVED_NORMAL_USERLAND_HITS') -or ($IncludeIrq -and ($awake.irq.status -ne 'OBSERVED_SAMPLED_READ_MATCH' -or ($IncludeScratch -and $awake.irq.scratch.status -ne 'OBSERVED_SCRATCH_ABA_MATCH')))){exit 2}
    exit 0
}
if($Integrated){
    if($ResumeStock -and ($FreshBootOnly -or $VisualReview -or $ManualPower)){throw 'ResumeStock requires unattended existing boot'}
    if($Cooldown -or $WorkerOnly -or $StockHoldSeconds -or $DispLadder -or $UsbMeter -or $NoDispPilot -or $NoDispHold -or $UfsIrqSpin -or $GlExact -or $ApfsCursor -or $VarCoord -or $UfsQuietMs -ne 1500 -or $GlTimingStride -ne 1 -or $Profile -ne 'Rev152'){throw 'Integrated manages its own independent candidate profiles'}
    exit (Invoke-Integrated)
}
if($WorkerOnly -and !$StockHoldSeconds){throw 'WorkerOnly requires StockHoldSeconds'}
if($Cooldown -and ($Profile -ne 'Rev152' -or $VisualReview -or $DispLadder -or $UsbMeter)){throw 'Cooldown requires isolated unattended Rev152'}
if($StockHoldSeconds -and ($Cooldown -or $DispLadder -or $UfsIrqSpin -or $GlExact -or $ApfsCursor -or $VarCoord -or $UfsQuietMs -ne 1500 -or $GlTimingStride -ne 1)){throw 'Stock control must be isolated'}
if($ResumeStock){throw 'ResumeStock is only for Integrated'}
if($IncludeIrq -or $IncludeWorkerControls){throw 'IncludeIrq/IncludeWorkerControls are only for Integrated; use standalone flags otherwise'}
if(([int]($Cooldown -ne 0)+[int]($UfsIrqSpin -ne 0)+[int]([bool]$GlExact) +[int]([bool]$ApfsCursor)+[int]([bool]$VarCoord)+[int]($UfsQuietMs -ne 1500)+[int]($GlTimingStride -ne 1)) -gt 1){throw 'Use only one independent candidate per trial'}
Write-Host 'Rev15.2.25: unattended by default, kernel-only panel closure; isolated DISP opt-in, no optical or composite approval. Prepare awake Home Screen, close PuTTY.'
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$results=@();$previous=$ExpectedBoot;$prior=$ExpectedPrior
for($i=0;$i -lt $MaxCycles;$i++){
    $r=Run-Trial 2 $previous $prior $OffSeconds $Profile ($i+1)
    if($UsbMeter -and $r.status -eq 'pass'){
        $reading=Read-Host 'Mean external USB input watts during stable OFF (blank if unavailable)'
        $w=0.0
        if($reading -and [double]::TryParse($reading,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$w) -and $w -gt 0 -and $w -le 30){
            $r|Add-Member NoteProperty usbInputW $w
            $r|Add-Member NoteProperty usbMeasurement 'operator_external_meter'
            $powerPath=Join-Path (Join-Path $OutDir $r.mode) 'power.json'
            if(Test-Path -LiteralPath $powerPath){
                $power=Get-Content -LiteralPath $powerPath -Raw|ConvertFrom-Json
                $power.usbInputW=$w
                $power|Add-Member NoteProperty usbMeasurement 'operator_external_meter'
                $power|Add-Member NoteProperty usbScope 'external input only; battery net power is separate'
                $power|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $powerPath -Encoding UTF8
            }
        }
    }
    $results+= $r
    ConvertTo-Json -InputObject @($results) -Depth 6 | Set-Content -LiteralPath (Join-Path $OutDir 'results.json') -Encoding UTF8
    $suite=Get-SuiteEvidence $results $Profile ([bool](!$DispLadder -or $NoDispPilot -or $UsbMeter -or $UfsIrqSpin -or $GlExact -or $GlTimingStride -ne 1 -or $UfsQuietMs -ne 1500 -or $ApfsCursor -or $VarCoord)) ([bool]$NoDispHold)
    $suite['opticalScope']=if($VisualReview){'operator_observed'}else{'not_observed_user_assumes_clean'}
    $suite['dispAssumed']=$r.module.dispAssumed;$suite['dispHoldAssumed']=$r.module.dispHoldAssumed
    $suite['irqObserved']=@($results|Where-Object {$_.module.ufsIrqDelta -gt 0 -and $_.module.ufsIrqWaitDelta -gt 0}).Count -gt 0
    $suite['glTimingObserved']=@($results|Where-Object {$_.module.glTimingObserved}).Count -gt 0
    $suite['glExactObserved']=@($results|Where-Object {$_.module.glExactObserved}).Count -gt 0
    $suite['apfsCursorObserved']=@($results|Where-Object {$_.module.apfsHitDelta -gt 0}).Count -gt 0
    $suite['stockHoldObserved']=@($results|Where-Object {$_.module.stockHoldStatus -in @('OBSERVED_NO_DVFS','OBSERVED_WORKER_ONLY')}).Count -gt 0
    $suite['cooldownObserved']=@($results|Where-Object {$_.module.cooldownStatus -eq 'OBSERVED_ISOLATED'}).Count -gt 0
    if($VarCoord -and ($r.module.varCoordStops -le 0 -or $r.module.varCoordStops -ne $r.module.varCoordRestores -or $r.module.varCoordEvidence.status -ne 'BOUNDED_EXACT')){$suite.requestedEvidenceComplete=$false}
    if($ApfsQualified -and (@($r.module.apfsQualified|Where-Object {$_.approved -eq '1'}).Count -eq 0 -or $r.module.apfsUserlandSummary.status -ne 'OBSERVED_NORMAL_USERLAND_HITS')){$suite.requestedEvidenceComplete=$false}
    if($IncludeScratch -and $r.module.scratchSummary.status -ne 'OBSERVED_SCRATCH_ABA_MATCH'){$suite.requestedEvidenceComplete=$false}
    if($Cooldown -and !$suite.cooldownObserved){$suite.requestedEvidenceComplete=$false}
    if($StockHoldSeconds -and !$suite.stockHoldObserved){$suite.requestedEvidenceComplete=$false}
    if($ExpectedWifiLink -ge 0){$suite['wifiLinkControl']=$r.module.wifiLinkControl;if($r.module.wifiLinkControl -ne ('OBSERVED_STABLE_LINK_'+$ExpectedWifiLink)){$suite.requestedEvidenceComplete=$false}}
    if($PosterCacheSeconds){
        $suite['posterABA']=@($results|ForEach-Object {@{candidate=$_.module.posterCacheCandidate;witness=$_.module.posterWindow;rollback=$_.module.posterRollback;render=$_.module.wakeRenderWitness;wakeWindow=$_.module.wakeWindow;homeNavigation=$_.module.homeNavigation}})
        $suite.requestedEvidenceComplete=$results.Count -eq 3 -and $suite.hostPass -and $suite.transportStatus -eq 'CLEAN_OBSERVED' -and $results[1].module.posterWindow.observed -and @($results|Where-Object {!(Test-PosterWindowComplete $_.module)}).Count -eq 0
    }
    if($WifiReuseSeconds){
        $suite['wifiReuseABA']=@($results|ForEach-Object {$_.module.wifiReuse})
        $suite.requestedEvidenceComplete=$results.Count -eq 3 -and $suite.hostPass -and $suite.transportStatus -eq 'CLEAN_OBSERVED' -and $results[1].module.wifiReuse.status -eq 'OBSERVED_RF_SCAN_AVOIDED' -and @($results|Where-Object {!$_.module.wifiReuse.stable}).Count -eq 0 -and @($results|ForEach-Object {$_.module.wifiReuse.epoch}|Select-Object -Unique).Count -eq 1
    }
    if($DispLadder){
        $suite.requestedEvidenceComplete=$false
        if(!$NoDispHold -and $suite.hostPass -and $r.module.dispDiag.qual -eq '7' -and $suite.transportStatus -eq 'CLEAN_OBSERVED'){
            $suite['dispLadderClosure']='STOCK_COMBINED_DIAGNOSTICS_ALL_LOW_BLOCKED';$suite.requestedEvidenceComplete=$true
        }
    }
    $suite['sampledReadMatch']=@($results|Where-Object {$_.module.ufsReadIntegrity -eq 'SAMPLED_READ_MATCH'}).Count -gt 0
    if(($UfsIrqSpin -and (!$suite.irqObserved -or !$suite.sampledReadMatch)) -or ($GlTimingStride -ne 1 -and !$suite.glTimingObserved) -or ($GlExact -and !$suite.glExactObserved) -or ($ApfsCursor -and (!$suite.apfsCursorObserved -or $r.module.apfsDirIntegrity -ne 'SAMPLED_DIRECTORY_MATCH')) -or ($UfsQuietMs -ne 1500 -and $suite.ufsFastStatus -ne 'EXERCISED')){$suite.requestedEvidenceComplete=$false}
    $suite|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $OutDir 'suite.json') -Encoding UTF8
    if($r.status -ne 'pass'){Write-Warning 'Stop; no further arm. Retain logs and recover safely.';break}
    $previous=$r.boot;$prior=[int]$r.bootCycle
    if($suite.transportStatus -eq 'UNCERTAIN'){Write-Warning 'Transport uncertainty observed; stop suite, retain logs. No new bus writes.';break}
    if($CpuRetryExtra){
        $suite['extraCpuRetryObserved']=@($results|Where-Object {$_.module.cpu_retry_count -ge 3}).Count -gt 0
        $suite.requestedEvidenceComplete=$suite.hostPass -and $suite.transportStatus -eq 'CLEAN_OBSERVED' -and $suite.extraCpuRetryObserved
        $suite|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $OutDir 'suite.json') -Encoding UTF8
    }
    if($DispLadder -and $r.module.dispPulseStatus -eq 'REFUSED'){Write-Warning 'DISP candidate refused with restored stock; stop ladder, no repeated request.';break}
    if(!$DispLadder -and !$PosterCacheSeconds -and !$WifiReuseSeconds -and !$suite.activeFloorObserved -and !$Cooldown -and $r.module.hot_ms -ge 0.95*$r.module.off_ms -and $r.module.off_ms -gt 0){$suite['thermalAdmission']='NOT_EXERCISED_THERMAL';$suite|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $OutDir 'suite.json') -Encoding UTF8;Write-Warning 'Thermal admission blocked; no repeated hot baseline.';break}
    if($suite.requestedEvidenceComplete){Write-Host 'Requested evidence witnessed in this suite; stop early.';break}
    if($prior -ge 64){Write-Warning 'Kernel cycle limit reached; no further arm.';break}
    if($i+1 -lt $MaxCycles){Write-Host 'More evidence needed; one more bounded cycle on same boot.'}
}
Write-Host "REPORT DIRECTORY: $OutDir"
if(@($results|Where-Object {$_.status -ne 'pass'}).Count){exit 1}
# Exit 2 means panel passed but the requested evidence remains incomplete.
if(!$suite.requestedEvidenceComplete){exit 2}
