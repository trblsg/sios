#requires -Version 5.1
# Rev14.6 passive by default; optional explicit one-shot panel arm after capture opens.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][ValidatePattern('^COM[0-9]+$')][string]$Port,
 [ValidateRange(1,86400)][int]$Seconds=180,
 [string]$OutDir=(Join-Path $PWD ('rev146-'+(Get-Date -Format yyyyMMdd-HHmmss))),
 [switch]$Snapshot,
 [ValidateSet(0,1,2)][int]$PanelMode=0,
 [ValidateRange(0,15)][int]$PanelProfile=0,
 [ValidateSet(0,1,2,3,5)][int]$PanelProbe=0,
 [switch]$ProbeOnly
)
$ErrorActionPreference='Stop'
if($PanelMode -ne 0 -and (!$Snapshot -or $Seconds -lt 90)){throw 'PanelMode requires Snapshot and at least 90 seconds'}
if(($PanelProfile -ne 0 -or $PanelProbe -ne 0 -or $ProbeOnly) -and $PanelMode -ne 2){throw 'PanelProfile/PanelProbe/ProbeOnly require PanelMode 2'}
if($ProbeOnly -and ($PanelProbe -eq 0 -or $PanelProfile -ne 0)){throw 'ProbeOnly requires nonzero PanelProbe and no PanelProfile'}
if(Test-Path -LiteralPath $OutDir){
 if(@(Get-ChildItem -LiteralPath $OutDir -Force).Count){throw "Output directory is not empty: $OutDir (use a new directory)"}
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$raw=Join-Path $OutDir 'serial.log'
$report=Join-Path $OutDir 'snapshot.txt'
$sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
$sp.Encoding=[Text.Encoding]::UTF8
$sp.WriteTimeout=1000
$log=[IO.StreamWriter]::new($raw,$false,[Text.UTF8Encoding]::new($false))
$log.AutoFlush=$true
$script:stopSeen=$false
$script:tail=''
$script:trackStop=$false
$status='incomplete'
$detail=''
function Test-ThermalStop([string]$Text){
 return $Text -match 'p12714-thermal: critical stop reason=[1-9][0-9]*\s'
}
function Read-Chunk {
 try {
  if(!$sp.IsOpen){throw 'port is closed'}
  $t=$sp.ReadExisting()
 }catch{throw "SERIAL_DISCONNECTED: $($_.Exception.Message)"}
 if($script:trackStop -and $t.Length){
  $script:tail+=$t
  if(Test-ThermalStop $script:tail){$script:stopSeen=$true}
  if($script:tail.Length -gt 4096){$script:tail=$script:tail.Substring($script:tail.Length-4096)}
 }
 if($t.Length){$log.Write($t)}
 return $t
}
function Get-FieldPattern([string]$Name){
 return 'usb:[ \t]+(?:sysctl[ \t]+)?kern\.hakios\.'+[regex]::Escape($Name)
}
function Read-Field([string]$Name,[int]$Limit=5,[int]$TimeoutMs=2000){
 if($Name -notmatch '^(p127146_(revision|panel_stats|profile|probe)|p127145_(revision|dpu_stats)|p127144_(revision|panel_stats)|p1278_panel_mode|p1277_panel|p127143_(revision|cpu_only|panel_stats|shub_mag|shub_rates|bus_plan|charger_plan)|p1278_panel_stats|p127545_disp_stats|p127142_(revision|charger|charger_stats|burst|cpu_idle|shub_owners)|p127545_cmu|p127_bus|p127141_(revision|policy_stats|metal_pacing)|p12714_(revision|thermal_stats|fps|pacing_stats|gpu_stats|mfc_stats|wifi_ack)|p12713_(revision|big_off|ufs_hold|ufs_stats|idle_stats|wifi_stats|shub_stats|gpu_anim|gpu_stats)|p12712_(revision|gpu_stats|gpu_floor|dvs_floor|tail_stats|idle_stats|big_touch|big_frame|var_sync|wifi|wifi_stats|shub|shub_stats|mfc|mfc_stats|backing[0-3])|p12711_(revision|hash_policy|ro_import|ro_stats|pilot_owner)|p12710_(revision|auto_stats|wake([0-9]|[1-6][0-9]|7[0-4]))|p1279_(irq_state|hash_mode)|p1273_boot_identity|p1278_(irq_stats|active_stats)|p1277_(auto_stats|gpu_dvs_stats|panel_stats|layer2_stats)|p127545_mfc_stats|p127_shub|p1231_ufs_stats)$'){throw 'Not a read-only snapshot key'}
 $prefix=Get-FieldPattern $Name
 $re=$prefix+'\s*=\s*([^\r\n]+)[\r\n]'
 $err=$prefix+':\s*([^\r\n]+)[\r\n]'
 for($attempt=0;$attempt -lt $Limit;$attempt++){
  [void](Read-Chunk)
  try{$sp.Write("sysctl kern.hakios.$Name"+[char]10)}catch{throw "SERIAL_DISCONNECTED: $($_.Exception.Message)"}
  $buf='';$until=[DateTime]::UtcNow.AddMilliseconds($TimeoutMs);$busy=$false
  do{
   $buf+=Read-Chunk
   $m=[regex]::Match($buf,$re)
   if($m.Success){return [pscustomobject]@{Ok=$true;Value=$m.Groups[1].Value.Trim();Error='';Attempts=$attempt+1}}
   $m=[regex]::Match($buf,$err)
   if($m.Success){
    if($m.Groups[1].Value -match '\(16\)$'){$busy=$true;break}
    return [pscustomobject]@{Ok=$false;Value='';Error=$m.Groups[1].Value;Attempts=$attempt+1}
   }
   if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
   Start-Sleep -Milliseconds 30
  }while([DateTime]::UtcNow -lt $until)
  # Timeout can be an interleaved response; retry the exact read-only key.
  $lastError=if($busy){'EBUSY'}else{'timeout'}
  Start-Sleep -Milliseconds (100*($attempt+1))
 }
 return [pscustomobject]@{Ok=$false;Value='';Error=($lastError+' exhausted');Attempts=$Limit}
}
function Add-Field($Rows,[string]$Name,[int]$Limit=5,[int]$TimeoutMs=2000){
 $r=Read-Field $Name $Limit $TimeoutMs
 if($r.Ok){$Rows.Add("$Name = $($r.Value)")}
 else{$Rows.Add("$Name ERROR = $($r.Error) attempts=$($r.Attempts)")}
 return $r
}
# The write is never retried: a missing ACK is an uncertain arm, not
# permission to resend. Read-only status queries can be retried separately.
function Set-PanelOnce([string]$Name,[int]$Value){
 if(!(($Name -eq 'p1278_panel_mode' -and $Value -in @(1,2)) -or ($Name -eq 'p1277_panel' -and $Value -eq 1) -or ($Name -eq 'p127146_profile' -and $Value -ge 0 -and $Value -le 15) -or ($Name -eq 'p127146_probe' -and $Value -in @(1,2,3,5)))){throw 'Panel write not allowed'}
 if($script:stopSeen){throw 'Thermal stop before arm'}
 [void](Read-Chunk)
 try{$sp.Write("sysctl kern.hakios.$Name=$Value"+[char]10)}catch{throw "SERIAL_DISCONNECTED: $($_.Exception.Message)"}
 $buf='';$until=[DateTime]::UtcNow.AddSeconds($(if($Name -eq 'p127146_probe'){8}else{3}))
 $prefix=Get-FieldPattern $Name
 do{
  $buf+=Read-Chunk
  if([regex]::IsMatch($buf,$prefix+'\s*=\s*'+$Value+'\s*[\r\n]')){return}
  $m=[regex]::Match($buf,$prefix+':\s*([^\r\n]+)[\r\n]')
  if($m.Success){throw "PANEL_ARM_REFUSED $Name : $($m.Groups[1].Value)"}
  if($script:stopSeen){throw "PANEL_ARM_UNCERTAIN $Name thermal stop; inspect readback"}
  if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
  Start-Sleep -Milliseconds 30
 }while([DateTime]::UtcNow -lt $until)
 throw "PANEL_ARM_UNCERTAIN $Name : missing ACK; do not resend or cycle"
}
function Get-PanelField($Rows,[string]$Name){
 $prefix=$Name+' = '
 $v=@($Rows | Where-Object {$_.StartsWith($prefix)})
 if($Name -eq 'p1273_boot_identity' -and $v.Count -eq 2 -and $v[0] -ceq $v[1]){return $v[0].Substring($prefix.Length)}
 if($v.Count -ne 1){throw "PANEL_PREFLIGHT missing or duplicate $Name"}
 return $v[0].Substring($prefix.Length)
}
function Panel-Has([string]$Value,[string]$Field,[string]$Expected){
 return [regex]::IsMatch($Value,'(?:^| )'+[regex]::Escape($Field)+'='+[regex]::Escape($Expected)+'(?: |$)')
}
function Assert-PanelPreflight($Rows,[int]$Mode){
 $a=Get-PanelField $Rows 'p1277_auto_stats'
 foreach($k in @('enabled','own_lease','live_mode','fault')){if(!(Panel-Has $a $k '0')){throw "PANEL_PREFLIGHT Auto Idle $k"}}
 if(!(Panel-Has $a 'ufs_safe' '1')){throw 'PANEL_PREFLIGHT UFS not safe'}
 if((Get-PanelField $Rows 'p12711_pilot_owner') -ne '0'){throw 'PANEL_PREFLIGHT owner not zero'}
 $p=Get-PanelField $Rows 'p1277_panel_stats'
 foreach($k in @('request','persistent','asleep','pending','failed','fault','wake_uncertain')){if(!(Panel-Has $p $k '0')){throw "PANEL_PREFLIGHT panel $k"}}
 $d=Get-PanelField $Rows 'p1278_panel_stats'
 if(!(Panel-Has $d 'permission' '1') -or !(Panel-Has $d 'failed' '0') -or !(Panel-Has $d 'pending' '0')){throw 'PANEL_PREFLIGHT panel witness'}
 if($Mode -eq 1 -and (!(Panel-Has $d 'reviewed' '0') -or !(Panel-Has $d 'off_count' '0') -or !(Panel-Has $d 'clean' '0'))){throw 'PANEL_PREFLIGHT shallow already attempted; no repeat'}
 if($Mode -eq 2 -and (!(Panel-Has $d 'reviewed' '1') -or !(Panel-Has $d 'off_count' '1') -or !(Panel-Has $d 'clean' '1') -or !(Panel-Has $d 'replays' '0'))){throw 'PANEL_PREFLIGHT single shallow approval required in this boot; no repeat'}
 $v=Get-PanelField $Rows 'p127144_panel_stats'
 if(!(Panel-Has $v 'pending' '0') -or !(Panel-Has $v 'fenced' '0') -or !(Panel-Has $v 'post_active' '0')){throw 'PANEL_PREFLIGHT pending/fenced/post-active'}
 foreach($k in @('p127143_cpu_only','p127143_shub_mag','p12713_ufs_hold','p12712_var_sync')){if((Get-PanelField $Rows $k) -ne '0'){throw "PANEL_PREFLIGHT $k active"}}
 $disp=Get-PanelField $Rows 'p127545_disp_stats'
 foreach($k in @('active','closed','pending','fault')){if(!(Panel-Has $disp $k '0')){throw "PANEL_PREFLIGHT DISP $k"}}
 $gpu=Get-PanelField $Rows 'p1277_gpu_dvs_stats'
 foreach($k in @('active','failed','fault')){if(!(Panel-Has $gpu $k '0')){throw "PANEL_PREFLIGHT GPU $k"}}
 $mfc=Get-PanelField $Rows 'p127545_mfc_stats'
 # MFC and Layer2 use their actual request/state/restoration fields.
 foreach($k in @('active','fault')){if(!(Panel-Has $mfc $k '0')){throw "PANEL_PREFLIGHT MFC $k"}}
 $layer=Get-PanelField $Rows 'p1277_layer2_stats'
 foreach($k in @('request','state')){if(!(Panel-Has $layer $k '0')){throw "PANEL_PREFLIGHT layer2 $k"}}
 if(!(Panel-Has $layer 'restored' '1')){throw 'PANEL_PREFLIGHT layer2 not restored'}
 $t=Get-PanelField $Rows 'p12714_thermal_stats'
 if(!(Panel-Has $t 'stop' '0') -or !(Panel-Has $t 'stop_reason' '0') -or $script:stopSeen){throw 'PANEL_PREFLIGHT thermal stop'}
}
function Assert-ProfileReady([string]$Stats,[int]$Profile){
 $r=[regex]::Match($Stats,'(?:^| )ready=(\d+)(?: |$)')
 if(!$r.Success){throw 'PANEL_PREFLIGHT missing Rev146 ready mask'}
 $need=$Profile -band 3
 if(($need -band [int]$r.Groups[1].Value) -ne $need){throw 'PANEL_PREFLIGHT requested FFC/CA not qualified; no automatic fallback'}
 if($need -ne 0 -and !(Panel-Has $Stats 'rx_fenced' '0')){throw 'PANEL_PREFLIGHT RX fenced'}
}
function Assert-PanelArmed($Rows,$Before,[int]$Mode,[int]$Profile=0){
 if((Get-PanelField $Rows 'p1278_panel_mode') -ne [string]$Mode -or (Get-PanelField $Rows 'p12711_pilot_owner') -ne '2'){throw 'PANEL_ARM_UNCERTAIN mode/owner'}
 if($Mode -eq 2){$v=Get-PanelField $Rows 'p127146_panel_stats';if(!(Panel-Has $v 'profile' ([string]$Profile))){throw 'PANEL_ARM_UNCERTAIN profile changed'}}
 $p=Get-PanelField $Rows 'p1277_panel_stats'
 if(!(Panel-Has $p 'request' '1')){throw 'PANEL_ARM_UNCERTAIN request not active; possible early OFF'}
 foreach($k in @('asleep','pending','failed','fault','wake_uncertain')){if(!(Panel-Has $p $k '0')){throw "PANEL_ARM_UNCERTAIN $k"}}
 $d=Get-PanelField $Rows 'p1278_panel_stats';$b=Get-PanelField $Before 'p1278_panel_stats'
 foreach($k in @('off_count','clean','replays')){
  $m=[regex]::Match($b,'(?:^| )'+$k+'=(\d+)(?: |$)')
  if(!$m.Success -or !(Panel-Has $d $k $m.Groups[1].Value)){throw "PANEL_ARM_UNCERTAIN $k changed before action"}
 }
 if((Get-PanelField $Rows 'p1273_boot_identity') -ne (Get-PanelField $Before 'p1273_boot_identity')){throw 'PANEL_ARM_UNCERTAIN boot changed'}
 if($script:stopSeen){throw 'PANEL_ARM_UNCERTAIN thermal stop'}
}
function Read-Wake($Rows){
 $event='';$total=0;$prev=$null
 for($i=0;$i -lt 75;$i++){
  $r=Add-Field $Rows "p12710_wake$i"
  if(!$r.Ok){return 'read_error'}
  $m=[regex]::Match($r.Value,'^version=2 event=(\d+) page=(\d+) rows=(\d+) total=(\d+)(?: row=(-?\d+(?:,-?\d+){27}))?$')
  if(!$m.Success){return 'malformed'}
  $ev=$m.Groups[1].Value;$page=[int]$m.Groups[2].Value;$n=[int]$m.Groups[3].Value;$tot=[int]$m.Groups[4].Value
  if($i -eq 0){
   if($tot -eq 0 -and $n -eq 0){if($ev -eq '0'){return 'absent'}else{return 'in_progress'}}
   $event=$ev;$total=$tot
  }
  if($ev -ne $event -or $tot -ne $total){return 'replaced'}
  if($event -eq '0' -or $total -lt 1 -or $total -gt 75 -or $page -ne $i -or $n -ne 1 -or !$m.Groups[5].Success){return 'malformed'}
  $seq=[uint64]($m.Groups[5].Value.Split(',')[0])
  if($seq -gt 4294967295 -or ($null -ne $prev -and $seq -ne (($prev+1)%4294967296))){return 'sequence_error'}
  $prev=$seq
  if($i+1 -eq $total){
   $end=Read-Field 'p12710_wake0'
   if(!$end.Ok){return 'read_error_end'}
   if($end.Value -notmatch ('^version=2 event='+$event+' page=0 rows=1 total='+$total+' row=')){return 'replaced'}
   return "complete rows=$total event=$event"
  }
 }
 return 'malformed'
}
function Compare-IRQ($A,$B){
 if(!$A.Ok -or !$B.Ok){return 'unavailable'}
 foreach($key in @('waits','late','spins','naps','fallback','arm_fail')){
  $re='(?:^| )'+$key+'=(\d+)(?: |$)'
  $x=[regex]::Match($A.Value,$re);$y=[regex]::Match($B.Value,$re)
  if(!$x.Success -or !$y.Success){return 'malformed'}
  if([uint64]$y.Groups[1].Value -lt [uint64]$x.Groups[1].Value){return "decreased:$key"}
 }
 return 'monotonic'
}
try{
 try{$sp.Open()}catch{throw "SERIAL_OPEN_FAILED: $($_.Exception.Message)"}
 $preBoot=$null
 if($Snapshot){
  $before=[Collections.Generic.List[string]]::new()
  $preBoot=Add-Field $before 'p1273_boot_identity'
  $preRev=Add-Field $before 'p127146_revision'
  if($preBoot.Ok -and $preBoot.Value -match '^version=1 nonce=[0-9a-f]{16}$' -and $preRev.Ok -and $preRev.Value -eq '146'){
   $script:trackStop=$true
   foreach($name in @('p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_cpu_only','p127143_panel_stats','p127143_shub_mag','p127143_shub_rates','p127143_bus_plan','p127143_charger_plan','p1278_panel_stats','p127545_disp_stats','p127142_charger','p127142_charger_stats','p127142_burst','p127142_cpu_idle','p127142_shub_owners','p127545_cmu','p127_bus','p127141_policy_stats','p127141_metal_pacing','p12714_thermal_stats','p12714_pacing_stats','p12714_gpu_stats','p12713_idle_stats','p12712_idle_stats','p1277_auto_stats','p12713_ufs_hold','p12713_ufs_stats','p1231_ufs_stats','p1277_gpu_dvs_stats','p12712_gpu_stats','p12714_wifi_ack','p12714_mfc_stats','p127545_mfc_stats','p1277_layer2_stats','p127_shub','p12713_shub_stats','p12712_var_sync','p1277_panel_stats','p12711_pilot_owner')){[void](Add-Field $before $name)}
  }else{$before.Add('Revision/boot identity not verified.')}
  $preEnd=Add-Field $before 'p1273_boot_identity'
  $preOK=$preBoot.Ok -and $preRev.Ok -and $preRev.Value -eq '146' -and $preEnd.Ok -and $preEnd.Value -eq $preBoot.Value -and $preBoot.Value -match '^version=1 nonce=[0-9a-f]{16}$'
  $before.Add("boot_consistent=$preOK")
  $before | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-before.txt') -Encoding UTF8
  if(!$preOK){throw 'REVISION_OR_BOOT_MISMATCH: expected Rev14.6 (146), same boot nonce'}
  if($PanelMode -ne 0){
   Assert-PanelPreflight $before $PanelMode
   $now=Read-Field 'p1273_boot_identity'
   if(!$now.Ok -or $now.Value -cne $preBoot.Value){throw 'PANEL_PREFLIGHT boot changed before mode'}
   if($PanelMode -eq 2){
    if($PanelProbe -ne 0){
     $b=Get-PanelField $before 'p127146_panel_stats'
     if(!(Panel-Has $b 'baseline' '0') -or !(Panel-Has $b 'rx_fenced' '0')){throw 'PANEL_PREFLIGHT baseline already attempted or RX fenced; no repeat'}
     Set-PanelOnce 'p127146_probe' $PanelProbe
     $probe=[Collections.Generic.List[string]]::new()
     foreach($name in @('p127146_panel_stats','p127144_panel_stats','p1277_panel_stats','p12711_pilot_owner','p1273_boot_identity')){[void](Add-Field $probe $name)}
     $probe | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-probe.txt') -Encoding UTF8
     if((Get-PanelField $probe 'p1273_boot_identity') -ne $preBoot.Value -or (Get-PanelField $probe 'p12711_pilot_owner') -ne '0'){throw 'PANEL_PREFLIGHT probe boot/owner mismatch'}
     $v=Get-PanelField $probe 'p127146_panel_stats'
     if(!(Panel-Has $v 'baseline' '1') -or !(Panel-Has $v 'probe_reason' '0')){throw 'PANEL_PREFLIGHT probe failed'}
    }
    if(!$ProbeOnly){
     $v=Read-Field 'p127146_panel_stats'
     if(!$v.Ok){throw 'PANEL_PREFLIGHT Rev146 stats unavailable'}
     Assert-ProfileReady $v.Value $PanelProfile
     Set-PanelOnce 'p127146_profile' $PanelProfile
    }
   }
   if($ProbeOnly){Write-Host 'BASELINE PROBE COMPLETE: no panel arm; keep screen ON.'}
   else{
   Set-PanelOnce 'p1278_panel_mode' $PanelMode
   $now=Read-Field 'p1273_boot_identity'
   if(!$now.Ok -or $now.Value -cne $preBoot.Value){throw 'PANEL_ARM_UNCERTAIN boot changed before arm'}
   Set-PanelOnce 'p1277_panel' 1
   $armed=[Collections.Generic.List[string]]::new()
   foreach($name in @('p1278_panel_mode','p1277_panel_stats','p1278_panel_stats','p12711_pilot_owner','p127146_panel_stats','p127145_dpu_stats','p1273_boot_identity')){[void](Add-Field $armed $name)}
   $armed | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-armed.txt') -Encoding UTF8
   Assert-PanelArmed $armed $before $PanelMode $PanelProfile
   Write-Host "PANEL ARMED: mode=$PanelMode profile=$PanelProfile. Begin ONE physical OFF/ON cycle now; OFF 60s."
   }
  }else{Write-Host "SNAPSHOT BEFORE COMPLETE: $OutDir\snapshot-before.txt. Begin the planned screen action now."}

 }
 Write-Host "Recording $Port for $Seconds seconds. No further policy writes; retain the planned screen state."
 $end=[DateTime]::UtcNow.AddSeconds($Seconds)
 $checkpoint=0
 $next=[DateTime]::UtcNow.AddSeconds(30)
 while([DateTime]::UtcNow -lt $end){
  [void](Read-Chunk)
  if($Snapshot -and [DateTime]::UtcNow -ge $next -and ($end-[DateTime]::UtcNow).TotalSeconds -gt 10){
   $part=[Collections.Generic.List[string]]::new()
   $part.Add("utc=$([DateTime]::UtcNow.ToString('o'))")
   $a=Add-Field $part 'p1273_boot_identity' 1 750
   foreach($name in @('p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_panel_stats','p127143_shub_rates','p127142_charger_stats','p127142_cpu_idle','p127142_shub_owners','p127141_policy_stats','p12714_thermal_stats','p12714_pacing_stats','p12714_gpu_stats','p12713_idle_stats')){
    [void](Add-Field $part $name 1 750)
   }
   $b=Add-Field $part 'p1273_boot_identity' 1 750
   $consistent=$a.Ok -and $b.Ok -and $a.Value -eq $preBoot.Value -and $b.Value -eq $preBoot.Value
   $part.Add("boot_consistent=$consistent")
   $checkpoint++
   $part | Set-Content -LiteralPath (Join-Path $OutDir ('snapshot-checkpoint-{0:D3}.txt' -f $checkpoint)) -Encoding UTF8
   if(($a.Ok -and $a.Value -ne $preBoot.Value) -or ($b.Ok -and $b.Value -ne $preBoot.Value)){throw 'REVISION_OR_BOOT_MISMATCH: boot changed during capture'}
   $next=[DateTime]::UtcNow.AddSeconds(30)
  }
  Start-Sleep -Milliseconds 100
 }
 if($Snapshot){
  $rows=[Collections.Generic.List[string]]::new()
  $boot=Add-Field $rows 'p1273_boot_identity'
  $rev=Add-Field $rows 'p127146_revision'
  if($rev.Ok -and $rev.Value -eq '146' -and $boot.Ok -and $boot.Value -eq $preBoot.Value){
   foreach($name in @('p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_cpu_only','p127143_panel_stats','p127143_shub_mag','p127143_shub_rates','p127143_bus_plan','p127143_charger_plan','p1278_panel_stats','p127545_disp_stats','p127142_charger','p127142_charger_stats','p127142_burst','p127142_cpu_idle','p127142_shub_owners','p127545_cmu','p127_bus','p127141_policy_stats','p127141_metal_pacing','p12714_thermal_stats','p12714_fps','p12714_pacing_stats','p12714_gpu_stats','p12714_mfc_stats','p12714_wifi_ack','p1279_irq_state','p1279_hash_mode','p1278_active_stats','p1277_auto_stats','p12710_auto_stats','p12711_hash_policy','p12711_ro_import','p12711_ro_stats','p12711_pilot_owner','p1277_gpu_dvs_stats','p1277_panel_stats','p12713_big_off','p12713_ufs_hold','p12713_ufs_stats','p12713_idle_stats','p12713_wifi_stats','p12713_shub_stats','p12713_gpu_anim','p12713_gpu_stats','p12712_gpu_stats','p12712_tail_stats','p12712_idle_stats','p12712_var_sync','p12712_wifi_stats','p12712_shub_stats','p12712_mfc_stats','p1277_layer2_stats','p127545_mfc_stats','p127_shub','p1231_ufs_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3')){[void](Add-Field $rows $name)}
   $irqA=Add-Field $rows 'p1278_irq_stats'
   $wakeStatus=Read-Wake $rows
   if($wakeStatus -eq 'replaced'){$rows.Add('wake_retry=1');$wakeStatus=Read-Wake $rows}
   $irqB=Add-Field $rows 'p1278_irq_stats'
   $bootEnd=Read-Field 'p1273_boot_identity'
   $rows.Add("boot_end=$($bootEnd.Value)")
   $sameBoot=$bootEnd.Ok -and $bootEnd.Value -eq $boot.Value -and $null -ne $preBoot -and $preBoot.Ok -and $preBoot.Value -eq $boot.Value
   $rows.Add("boot_consistent=$sameBoot")
   if($sameBoot){$rows.Add("wake_status=$wakeStatus");$rows.Add("irq_status=$(Compare-IRQ $irqA $irqB)")}
   else{$rows.Add('wake_status=invalid_boot');$rows.Add('irq_status=invalid_boot');$status='invalid_boot'}
  }else{$rows.Add('Revision/boot identity not verified; no page queries.');$status='invalid_boot'}
  $rows | Set-Content -LiteralPath $report -Encoding UTF8
 }
}catch{
 $detail=$_.Exception.Message
 if($detail -match '^SERIAL_DISCONNECTED:'){
  $status=if($script:stopSeen){'thermal_stop_observed'}else{'serial_disconnected'}
  Write-Warning "$status : $detail"
 }else{
  $status='capture_error'
 }
}finally{
 if($sp.IsOpen){try{[void](Read-Chunk)}catch{};try{$sp.Close()}catch{}}
 $sp.Dispose();$log.Dispose()
 if($status -eq 'incomplete'){$status='completed'}
 if($status -eq 'serial_disconnected' -and $script:stopSeen){$status='thermal_stop_observed'}
 @("status=$status","thermal_stop_seen=$script:stopSeen","final_snapshot_present=$(Test-Path -LiteralPath $report)","detail=$detail") |
    Set-Content -LiteralPath (Join-Path $OutDir 'capture-status.txt') -Encoding UTF8
}
Write-Host "Saved $raw ($status)"
if($status -eq 'capture_error'){throw $detail}
if($status -eq 'serial_disconnected' -or $status -eq 'invalid_boot'){exit 2}
