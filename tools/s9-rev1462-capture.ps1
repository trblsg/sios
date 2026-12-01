#requires -Version 5.1
# Rev14.6.2 passive by default; optional explicit one-shot panel arm after capture opens.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][ValidatePattern('^COM[0-9]+$')][string]$Port,
 [ValidateRange(1,86400)][int]$Seconds=180,
 [string]$OutDir=(Join-Path $PWD ('rev1462-'+(Get-Date -Format yyyyMMdd-HHmmss))),
 [switch]$Snapshot,
 [ValidateSet(0,1,2)][int]$PanelMode=0,
 [ValidateRange(0,15)][int]$PanelProfile=0,
 [ValidateSet(0,1,2,3,5)][int]$PanelProbe=0,
 [switch]$ProbeOnly,
 [switch]$FastPanel,
 [switch]$CheckOnly,
 [switch]$FullWake
)
$ErrorActionPreference='Stop'
if($FastPanel){$Snapshot=$true}
if($CheckOnly -and (!$FastPanel -or $PanelMode -ne 0 -or $ProbeOnly -or $PanelProbe -ne 0 -or $PanelProfile -ne 0)){throw 'CheckOnly requires FastPanel and no panel action'}
if($FastPanel -and !$CheckOnly -and $PanelMode -eq 0){throw 'FastPanel requires PanelMode 1/2 or CheckOnly'}
if($FastPanel -and !$PSBoundParameters.ContainsKey('Seconds')){
 $Seconds=if($PanelMode -eq 1){30}elseif($PanelMode -eq 2){85}else{1}
}
if($PanelMode -ne 0 -and (!$Snapshot -or (!$FastPanel -and $Seconds -lt 90) -or ($FastPanel -and !$ProbeOnly -and $Seconds -lt $(if($PanelMode -eq 1){30}else{80})))){throw 'PanelMode requires Snapshot and sufficient action window (fast shallow>=30s, deep>=80s; full>=90s)'}
$script:lastWriteAck='none'
$script:armAttempted=$false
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
 if($Name -notmatch '^(panel_id|p1271462_(revision|rx_stats|guard_stats|id[0-2]|stale[0-2]|rx_last)|p127146_(revision|panel_stats|profile|probe)|p127145_(revision|dpu_stats)|p127144_(revision|panel_stats)|p1278_panel_mode|p1277_panel|p127143_(revision|cpu_only|panel_stats|shub_mag|shub_rates|bus_plan|charger_plan)|p1278_panel_stats|p127545_disp_stats|p127142_(revision|charger|charger_stats|burst|cpu_idle|shub_owners)|p127545_cmu|p127_bus|p127141_(revision|policy_stats|metal_pacing)|p12714_(revision|thermal_stats|fps|pacing_stats|gpu_stats|mfc_stats|wifi_ack)|p12713_(revision|big_off|ufs_hold|ufs_stats|idle_stats|wifi_stats|shub_stats|gpu_anim|gpu_stats)|p12712_(revision|gpu_stats|gpu_floor|dvs_floor|tail_stats|idle_stats|big_touch|big_frame|var_sync|wifi|wifi_stats|shub|shub_stats|mfc|mfc_stats|backing[0-3])|p12711_(revision|hash_policy|ro_import|ro_stats|pilot_owner)|p12710_(revision|auto_stats|wake([0-9]|[1-6][0-9]|7[0-4]))|p1279_(irq_state|hash_mode)|p1273_boot_identity|p1278_(irq_stats|active_stats)|p1277_(auto_stats|gpu_dvs_stats|panel_stats|layer2_stats)|p127545_mfc_stats|p127_shub|p1231_ufs_stats)$'){throw 'Not a read-only snapshot key'}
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
 if($FastPanel -and !$PSBoundParameters.ContainsKey('Limit')){$Limit=3}
 if($FastPanel -and !$PSBoundParameters.ContainsKey('TimeoutMs')){$TimeoutMs=1500}
 $r=Read-Field $Name $Limit $TimeoutMs
 if($r.Ok){$Rows.Add("$Name = $($r.Value)")}
 else{$Rows.Add("$Name ERROR = $($r.Error) attempts=$($r.Attempts)")}
 return $r
}
# The write is never retried: a missing ACK is an uncertain arm, not
# permission to resend. Read-only status queries can be retried separately.
function Set-PanelOnce([string]$Name,[int]$Value,[switch]$AllowMissingAck){
 if($AllowMissingAck -and $Name -ne 'p1277_panel'){throw 'ACK reconciliation is arm-only'}
 $script:lastWriteAck='none'
 if(!(($Name -eq 'p1278_panel_mode' -and $Value -in @(1,2)) -or ($Name -eq 'p1277_panel' -and $Value -eq 1) -or ($Name -eq 'p127146_profile' -and $Value -ge 0 -and $Value -le 15) -or ($Name -eq 'p127146_probe' -and $Value -in @(1,2,3,5)))){throw 'Panel write not allowed'}
 if($script:stopSeen){throw 'Thermal stop before arm'}
 [void](Read-Chunk)
 try{$sp.Write("sysctl kern.hakios.$Name=$Value"+[char]10)}catch{throw "SERIAL_DISCONNECTED: $($_.Exception.Message)"}
 $buf='';$until=[DateTime]::UtcNow.AddSeconds($(if($Name -eq 'p127146_probe'){8}else{3}))
 $prefix=Get-FieldPattern $Name
 do{
  $buf+=Read-Chunk
  # Actual DWC3 setter line: usb: sysctl kern.hakios.NAME=N: set (0)
  # or NAME=N: EPERM ... (1). Do not confuse the two or wait for a
  # readback that is never emitted after an explicit refusal.
  $m=[regex]::Match($buf,$prefix+'\s*=\s*'+$Value+'\s*:\s*([^\r\n]+)[\r\n]')
  if($m.Success){
   if($m.Groups[1].Value.Trim() -ceq 'set (0)'){$script:lastWriteAck='set';return}
   $script:lastWriteAck='refused';throw "PANEL_ARM_REFUSED $Name : $($m.Groups[1].Value)"
  }
  $m=[regex]::Match($buf,$prefix+':\s*([^\r\n]+)[\r\n]')
  if($m.Success){$script:lastWriteAck='refused';throw "PANEL_ARM_REFUSED $Name : $($m.Groups[1].Value)"}
  if([regex]::IsMatch($buf,$prefix+'\s*=\s*'+$Value+'\s*[\r\n]')){$script:lastWriteAck='readback';return}
  if($script:stopSeen){throw "PANEL_ARM_UNCERTAIN $Name thermal stop; inspect readback"}
  if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
  Start-Sleep -Milliseconds 30
 }while([DateTime]::UtcNow -lt $until)
 $script:lastWriteAck='missing'
 if($AllowMissingAck){
  Write-Warning 'Missing arm ACK; checking exact same-boot readback. Do not press Power until PANEL ARMED.'
  return
 }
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
function Assert-PanelIdentity($Rows){
 $v=Get-PanelField $Rows 'panel_id'
 $n=[uint32]0
 if(![uint32]::TryParse($v,[ref]$n) -or $n -notin @(0x910443,0x910453,0x910444)){throw "PANEL_ID_INVALID: actual panel_id=$v; no panel writes"}
 $w=Get-PanelField $Rows 'p1271462_rx_stats'
 $a=[regex]::Match($w,'(?:^| )attempts=([1-3])(?: |$)')
 if(!(Panel-Has $w 'source' '1') -or !$a.Success -or !(Panel-Has $w 'id' ('{0:x6}' -f $n)) -or !(Panel-Has $w 'id_reason' '0') -or !(Panel-Has $w 'boot_vendor_skipped' '1')){
  throw 'PANEL_ID_UNVERIFIED: real Rev145-compatible boot ID witness missing or inconsistent'
 }
}
function Assert-GuardOpen($Rows){
 $g=Get-PanelField $Rows 'p1271462_guard_stats'
 foreach($k in @('phase','violations','reason')){if(!(Panel-Has $g $k '0')){throw "SLEEP_GUARD not clean: $k"}}
 if(!(Panel-Has $g 'seen' '1') -or !((Panel-Has $g 'gate' '0') -or (Panel-Has $g 'gate' '1'))){throw 'SLEEP_GUARD native presenter ABI not seen or admission closed'}
}
function Assert-GuardCompleted($Rows,$Before,[int]$Mode){
 Assert-GuardOpen $Rows
 $g=Get-PanelField $Rows 'p1271462_guard_stats';$b=Get-PanelField $Before 'p1271462_guard_stats'
 $delta=if($Mode -eq 2){1}else{0}
 foreach($k in @('epoch','parks','adopts','releases')){
  $m=[regex]::Match($b,'(?:^| )'+$k+'=(\d+)(?: |$)')
  if(!$m.Success -or !(Panel-Has $g $k ([string]([uint64]$m.Groups[1].Value+$delta)))){throw "SLEEP_GUARD unexpected delta $k"}
 }
 if($Mode -eq 2){
  $f=[regex]::Match($g,'(?:^| )start_frame=(\d+)(?: |$)')
  $tr=[regex]::Match($g,'(?:^| )start_trig=([0-9a-f]+)(?: |$)')
  $n=[regex]::Match($g,'(?:^| )samples=(\d+)(?: |$)')
  $ms=[regex]::Match($g,'(?:^| )sleep_ms=(\d+)(?: |$)')
  if(!$f.Success -or !(Panel-Has $g 'end_frame' $f.Groups[1].Value) -or !(Panel-Has $g 'start_shadow' '0') -or !(Panel-Has $g 'end_shadow' '0')){throw 'SLEEP_GUARD frame/shadow changed'}
  if(!$tr.Success -or ([Convert]::ToUInt32($tr.Groups[1].Value,16) -band 16) -eq 0 -or !(Panel-Has $g 'end_trig' $tr.Groups[1].Value)){throw 'SLEEP_GUARD mask changed'}
  if(!$n.Success -or [uint64]$n.Groups[1].Value -lt 3 -or !$ms.Success -or [uint64]$ms.Groups[1].Value -lt 50000){throw 'SLEEP_GUARD insufficient witness/OFF duration'}
 }
}
function Add-IdEvidence($Rows,$Rx){
 if(!$Rx.Ok){return}
 $m=[regex]::Match($Rx.Value,'(?:^| )attempts=([1-3])(?: |$)')
 if(!$m.Success){return}
 for($i=0;$i -lt [int]$m.Groups[1].Value;$i++){
  $r=Add-Field $Rows "p1271462_id$i" 2 1500
  if($r.Ok -and $r.Value -match '(?:^| )stale=[1-9][0-9]*(?: |$)'){[void](Add-Field $Rows "p1271462_stale$i" 2 1500)}
 }
}
function Assert-PanelPreflight($Rows,[int]$Mode){
 Assert-PanelIdentity $Rows
 Assert-GuardOpen $Rows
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
 foreach($k in @('persistent','asleep','pending','failed','fault','wake_uncertain')){if(!(Panel-Has $p $k '0')){throw "PANEL_ARM_UNCERTAIN $k"}}
 Assert-PanelIdentity $Rows
 Assert-GuardCompleted $Rows $Before 1 # zero delta before either arm
 $h=Get-PanelField $Rows 'p127144_panel_stats'
 foreach($k in @('pending','fenced','post_active')){if(!(Panel-Has $h $k '0')){throw "PANEL_ARM_UNCERTAIN $k"}}
 $t=Get-PanelField $Rows 'p12714_thermal_stats'
 if(!(Panel-Has $t 'stop' '0') -or !(Panel-Has $t 'stop_reason' '0')){throw 'PANEL_ARM_UNCERTAIN thermal stop'}
 $beforeP=Get-PanelField $Before 'p1277_panel_stats'
 foreach($k in @('sleep','latch29')){
  $m=[regex]::Match($beforeP,'(?:^| )'+$k+'=(\d+)(?: |$)')
  if(!$m.Success -or !(Panel-Has $p $k $m.Groups[1].Value)){throw "PANEL_ARM_UNCERTAIN $k changed before action"}
 }
 $d=Get-PanelField $Rows 'p1278_panel_stats';$b=Get-PanelField $Before 'p1278_panel_stats'
 foreach($k in @('failed','pending')){if(!(Panel-Has $d $k '0')){throw "PANEL_ARM_UNCERTAIN $k"}}
 foreach($k in @('off_count','clean','replays','reviewed')){
  $m=[regex]::Match($b,'(?:^| )'+$k+'=(\d+)(?: |$)')
  if(!$m.Success -or !(Panel-Has $d $k $m.Groups[1].Value)){throw "PANEL_ARM_UNCERTAIN $k changed before action"}
 }
 if((Get-PanelField $Rows 'p1273_boot_identity') -ne (Get-PanelField $Before 'p1273_boot_identity')){throw 'PANEL_ARM_UNCERTAIN boot changed'}
 if($script:stopSeen){throw 'PANEL_ARM_UNCERTAIN thermal stop'}
}
# Host-only outcome. Never approve optics or write a review here.
function Assert-PanelCompleted($Rows,$Before,[int]$Mode,[int]$Profile){
 Assert-PanelIdentity $Rows
 Assert-GuardCompleted $Rows $Before $Mode
 if((Get-PanelField $Rows 'p12711_pilot_owner') -ne '2' -or (Get-PanelField $Rows 'p1278_panel_mode') -ne [string]$Mode){throw 'owner/mode mismatch'}
 $p=Get-PanelField $Rows 'p1277_panel_stats'
 foreach($k in @('request','persistent','asleep','pending','failed','fault','wake_uncertain','fallback')){if(!(Panel-Has $p $k '0')){throw "panel $k not zero"}}
 $d=Get-PanelField $Rows 'p1278_panel_stats'
 foreach($k in @('reason','failed','pending','refusal')){if(!(Panel-Has $d $k '0')){throw "witness $k not zero"}}
 if(!(Panel-Has $d 'off_mode' ([string]$Mode)) -or !(Panel-Has $d 'drain' '3')){throw 'off mode/drain mismatch'}
 $h=Get-PanelField $Rows 'p127144_panel_stats'
 if(!(Panel-Has $h 'pending' '1') -or !(Panel-Has $h 'fenced' '0') -or !(Panel-Has $h 'post_active' '0') -or !(Panel-Has $h 'sync_failed' '0')){throw 'review/sync state mismatch'}
 $t=Get-PanelField $Rows 'p12714_thermal_stats'
 if($script:stopSeen -or !(Panel-Has $t 'stop' '0') -or !(Panel-Has $t 'stop_reason' '0')){throw 'thermal stop'}
 $deep=if($Mode -eq 2){1}else{0}
 foreach($rule in @(
  @('p1278_panel_stats','off_count',1),@('p1278_panel_stats','clean',1),@('p1278_panel_stats','replays',$deep),@('p1278_panel_stats','reviewed',0),
  @('p1277_panel_stats','sleep',$deep),@('p1277_panel_stats','latch29',1),@('p127144_panel_stats','host_clean',1),@('p127144_panel_stats','visual_pass',0),@('p127144_panel_stats','visual_fail',0)
 )){
  $a=Get-PanelField $Before $rule[0];$b=Get-PanelField $Rows $rule[0]
  $m=[regex]::Match($a,'(?:^| )'+$rule[1]+'=(\d+)(?: |$)')
  if(!$m.Success -or !(Panel-Has $b $rule[1] ([string]([uint64]$m.Groups[1].Value+[uint64]$rule[2])))){throw "unexpected delta: $($rule[1])"}
 }
 if($Mode -eq 2){
  $v=Get-PanelField $Rows 'p127146_panel_stats'
  if(!(Panel-Has $v 'profile' ([string]$Profile)) -or !(Panel-Has $v 'applied' ([string]$Profile))){throw 'deep profile not fully applied'}
  $m=[regex]::Match($v,'(?:^| )link_seq=(\d+)(?: |$)')
  if(!$m.Success -or [uint64]$m.Groups[1].Value -lt 5){throw 'missing retained link phases'}
  $g=Get-PanelField $Rows 'p127145_dpu_stats'
  if(!(Panel-Has $g 'reason' '0') -or !(Panel-Has $g 'last_valid' '1') -or !(Panel-Has $g 'last_shadow' '0')){throw 'DPU admission witness'}
  $m=[regex]::Match($g,'(?:^| )seq=(\d+)(?: |$)')
  if(!$m.Success -or [uint64]$m.Groups[1].Value -eq 0){throw 'no DPU attempt'}
  if(!(Panel-Has $h 'post_result' '1')){throw 'post29 witness'}
  $m=[regex]::Match($h,'(?:^| )post_gen=(\d+)(?: |$)')
  if(!$m.Success -or [uint64]$m.Groups[1].Value -eq 0){throw 'no post29 generation'}
  $a=[regex]::Match($h,'(?:^| )post_submit=(\d+)(?: |$)');$b=[regex]::Match($h,'(?:^| )post_done=(\d+)(?: |$)')
  if(!$a.Success -or !$b.Success -or $a.Groups[1].Value -eq $b.Groups[1].Value){throw 'no new post29 frame'}
  if(($Profile -band 1) -ne 0){
   if(!(Panel-Has $h 'sync' '1ff') -or !(Panel-Has $h 'ffc_blocked' '0')){throw 'qualified FFC not replayed'}
  }elseif(!((Panel-Has $h 'sync' '1ff') -and (Panel-Has $h 'ffc_blocked' '0')) -and !((Panel-Has $h 'sync' '3f') -and (Panel-Has $h 'ffc_blocked' '1'))){throw 'unexpected sync mask'}
 }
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
  $preRev=Add-Field $before 'p1271462_revision' 3 1500
  $idGate=$preBoot.Ok -and $preBoot.Value -match '^version=1 nonce=[0-9a-f]{16}$' -and $preRev.Ok -and $preRev.Value -eq '1462'
  if(!$idGate){
   $before | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-before.txt') -Encoding UTF8
   throw 'REVISION_OR_BOOT_MISMATCH: expected Rev14.6.2 (1462)'
  }
  $script:trackStop=$true
  [void](Add-Field $before 'panel_id' 3 1500)
  $rx=Add-Field $before 'p1271462_rx_stats' 3 1500
  Add-IdEvidence $before $rx
  [void](Add-Field $before 'p1271462_guard_stats' 3 1500)
  # Persist raw ID words before any longer preflight; no reboot for boot console.
  $before | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-before.txt') -Encoding UTF8
  if($PanelMode -ne 0 -or $CheckOnly){Assert-PanelIdentity $before;Assert-GuardOpen $before}
  $essential=@('p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_cpu_only','p127143_shub_mag','p1278_panel_stats','p127545_disp_stats','p12714_thermal_stats','p1277_auto_stats','p12713_ufs_hold','p1277_gpu_dvs_stats','p127545_mfc_stats','p1277_layer2_stats','p12712_var_sync','p1277_panel_stats','p12711_pilot_owner')
  $preFields=if($CheckOnly){@('p127146_panel_stats','p12714_thermal_stats','p1277_panel_stats','p12711_pilot_owner')}elseif($FastPanel){$essential}else{@('p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_cpu_only','p127143_panel_stats','p127143_shub_mag','p127143_shub_rates','p127143_bus_plan','p127143_charger_plan','p1278_panel_stats','p127545_disp_stats','p127142_charger','p127142_charger_stats','p127142_burst','p127142_cpu_idle','p127142_shub_owners','p127545_cmu','p127_bus','p127141_policy_stats','p127141_metal_pacing','p12714_thermal_stats','p12714_pacing_stats','p12714_gpu_stats','p12713_idle_stats','p12712_idle_stats','p1277_auto_stats','p12713_ufs_hold','p12713_ufs_stats','p1231_ufs_stats','p1277_gpu_dvs_stats','p12712_gpu_stats','p12714_wifi_ack','p12714_mfc_stats','p127545_mfc_stats','p1277_layer2_stats','p127_shub','p12713_shub_stats','p12712_var_sync','p1277_panel_stats','p12711_pilot_owner')}
  foreach($name in $preFields){[void](Add-Field $before $name)}
  $preEnd=Add-Field $before 'p1273_boot_identity'
  $preOK=$preEnd.Ok -and $preEnd.Value -ceq $preBoot.Value
  $before.Add("boot_consistent=$preOK")
  $before | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-before.txt') -Encoding UTF8
  if(!$preOK){throw 'REVISION_OR_BOOT_MISMATCH: boot changed during preflight'}
  if($PanelMode -ne 0){
   Assert-PanelPreflight $before $PanelMode
   $now=Read-Field 'p1273_boot_identity'
   if(!$now.Ok -or $now.Value -cne $preBoot.Value){throw 'PANEL_PREFLIGHT boot changed before mode'}
   if($PanelMode -eq 2){
    if($PanelProbe -ne 0){
     $b=Get-PanelField $before 'p127146_panel_stats'
     if(!(Panel-Has $b 'baseline' '0') -or !(Panel-Has $b 'rx_fenced' '0')){throw 'PANEL_PREFLIGHT baseline already attempted or RX fenced; no repeat'}
     $probeError=$null
     try{Set-PanelOnce 'p127146_probe' $PanelProbe}catch{$probeError=$_.Exception.Message}
     if($script:stopSeen -or ($probeError -match '^SERIAL_DISCONNECTED:')){throw $probeError}
     $probe=[Collections.Generic.List[string]]::new()
     if($probeError){$probe.Add("probe_error=$probeError")}
     foreach($name in @('panel_id','p1271462_rx_stats','p1271462_guard_stats','p1271462_rx_last','p127146_panel_stats','p127144_panel_stats','p1277_panel_stats','p12711_pilot_owner','p1273_boot_identity')){[void](Add-Field $probe $name)}
     $probe | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-probe.txt') -Encoding UTF8
     if($probeError){throw $probeError}
     Assert-PanelIdentity $probe;Assert-GuardOpen $probe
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
   $modeRead=Read-Field 'p1278_panel_mode'
   if(!$modeRead.Ok -or $modeRead.Value -ne [string]$PanelMode){throw 'PANEL_ARM_UNCERTAIN mode readback before arm'}
   if($PanelMode -eq 2){
    $profileRead=Read-Field 'p127146_profile'
    if(!$profileRead.Ok -or $profileRead.Value -ne [string]$PanelProfile){throw 'PANEL_ARM_UNCERTAIN profile readback before arm'}
   }
   $now=Read-Field 'p1273_boot_identity'
   if(!$now.Ok -or $now.Value -cne $preBoot.Value){throw 'PANEL_ARM_UNCERTAIN boot changed before arm'}
   $script:armAttempted=$true
   Set-PanelOnce 'p1277_panel' 1 -AllowMissingAck
   $armed=[Collections.Generic.List[string]]::new()
   foreach($name in @('p1278_panel_mode','p1277_panel_stats','p1278_panel_stats','p12711_pilot_owner','p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p12714_thermal_stats','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1273_boot_identity')){[void](Add-Field $armed $name)}
   $armed.Add("arm_ack=$script:lastWriteAck")
   $armed | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-armed.txt') -Encoding UTF8
   Assert-PanelArmed $armed $before $PanelMode $PanelProfile
   $offSeconds=if($FastPanel -and $PanelMode -eq 1){15}else{60}
   Write-Host "PANEL ARMED: mode=$PanelMode profile=$PanelProfile. Begin ONE physical OFF/ON cycle now; OFF ${offSeconds}s."
   if($script:lastWriteAck -eq 'missing'){Write-Host 'Arm confirmed by same-boot readback; no resend was made.'}
   }
  }elseif($CheckOnly){Write-Host 'BOOT ID VERIFIED (Rev145-compatible actual ID); native presenter seen; no panel arm.'}
  else{Write-Host "SNAPSHOT BEFORE COMPLETE: $OutDir\snapshot-before.txt. Begin the planned screen action now."}

 }
 $runSeconds=if($FastPanel -and ($ProbeOnly -or $CheckOnly)){0}else{$Seconds}
 Write-Host "Recording $Port for $runSeconds seconds. No further policy writes; retain the planned screen state."
 $end=[DateTime]::UtcNow.AddSeconds($runSeconds)
 $checkpoint=0
 $guardSample=$false
 $guardAt=[DateTime]::UtcNow.AddSeconds(25)
 $next=[DateTime]::UtcNow.AddSeconds(30)
 while([DateTime]::UtcNow -lt $end){
  [void](Read-Chunk)
  if($FastPanel -and $PanelMode -eq 2 -and !$ProbeOnly -and !$guardSample -and [DateTime]::UtcNow -ge $guardAt){
   $guardSample=$true
   $mid=[Collections.Generic.List[string]]::new()
   [void](Add-Field $mid 'p1273_boot_identity' 1 750)
   [void](Add-Field $mid 'p1271462_guard_stats' 1 750)
   $mid | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-sleep-guard.txt') -Encoding UTF8
  }
  if($Snapshot -and !$FastPanel -and [DateTime]::UtcNow -ge $next -and ($end-[DateTime]::UtcNow).TotalSeconds -gt 10){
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
  $rev=Add-Field $rows 'p1271462_revision'
  if($rev.Ok -and $rev.Value -eq '1462' -and $boot.Ok -and $boot.Value -eq $preBoot.Value){
   $finalFields=if($FastPanel){@('panel_id','p1271462_rx_stats','p1271462_guard_stats','p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p1278_panel_mode','p1278_panel_stats','p1277_panel_stats','p12711_pilot_owner','p12714_thermal_stats','p1277_auto_stats','p12714_gpu_stats','p12713_idle_stats')}else{@('panel_id','p1271462_rx_stats','p1271462_guard_stats','p1278_panel_mode','p127146_panel_stats','p127145_dpu_stats','p127144_panel_stats','p127143_cpu_only','p127143_panel_stats','p127143_shub_mag','p127143_shub_rates','p127143_bus_plan','p127143_charger_plan','p1278_panel_stats','p127545_disp_stats','p127142_charger','p127142_charger_stats','p127142_burst','p127142_cpu_idle','p127142_shub_owners','p127545_cmu','p127_bus','p127141_policy_stats','p127141_metal_pacing','p12714_thermal_stats','p12714_fps','p12714_pacing_stats','p12714_gpu_stats','p12714_mfc_stats','p12714_wifi_ack','p1279_irq_state','p1279_hash_mode','p1278_active_stats','p1277_auto_stats','p12710_auto_stats','p12711_hash_policy','p12711_ro_import','p12711_ro_stats','p12711_pilot_owner','p1277_gpu_dvs_stats','p1277_panel_stats','p12713_big_off','p12713_ufs_hold','p12713_ufs_stats','p12713_idle_stats','p12713_wifi_stats','p12713_shub_stats','p12713_gpu_anim','p12713_gpu_stats','p12712_gpu_stats','p12712_tail_stats','p12712_idle_stats','p12712_var_sync','p12712_wifi_stats','p12712_shub_stats','p12712_mfc_stats','p1277_layer2_stats','p127545_mfc_stats','p127_shub','p1231_ufs_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3')}
   foreach($name in $finalFields){[void](Add-Field $rows $name)}
   if($ProbeOnly -or $PanelProbe -ne 0){[void](Add-Field $rows 'p1271462_rx_last' 1 1500)}
   $irqA=Add-Field $rows 'p1278_irq_stats'
   $wakeStatus='skipped_fast'
   if(!$FastPanel -or $FullWake){
    $wakeStatus=Read-Wake $rows
    if($wakeStatus -eq 'replaced'){$rows.Add('wake_retry=1');$wakeStatus=Read-Wake $rows}
   }
   $irqB=Add-Field $rows 'p1278_irq_stats'
   $bootEnd=Read-Field 'p1273_boot_identity'
   $rows.Add("boot_end=$($bootEnd.Value)")
   $sameBoot=$bootEnd.Ok -and $bootEnd.Value -eq $boot.Value -and $null -ne $preBoot -and $preBoot.Ok -and $preBoot.Value -eq $boot.Value
   $rows.Add("boot_consistent=$sameBoot")
   if($sameBoot){
    $rows.Add("wake_status=$wakeStatus");$rows.Add("irq_status=$(Compare-IRQ $irqA $irqB)")
    if($PanelMode -ne 0 -and !$ProbeOnly){
     try{
      Assert-PanelCompleted $rows $before $PanelMode $PanelProfile
      $rows.Add('panel_host=clean_requires_visual')
      Write-Host 'HOST WITNESS CLEAN: physical visual check and manual review still required.'
     }catch{
      $rows.Add('panel_host=not_qualified')
      $rows.Add("panel_host_detail=$($_.Exception.Message)")
      $status='panel_host_unqualified'
      Write-Warning "HOST WITNESS NOT QUALIFIED: $($_.Exception.Message). Do not approve or repeat the cycle."
     }
    }
   }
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
 # Keep read-only reconciliation evidence even for explicit refusal.
 if($script:armAttempted -and $sp.IsOpen -and !$script:stopSeen -and $detail -notmatch '^SERIAL_DISCONNECTED:'){
  try{
   $errRows=[Collections.Generic.List[string]]::new()
   $errRows.Add("arm_ack=$script:lastWriteAck")
   $errRows.Add("detail=$detail")
   foreach($name in @('p1273_boot_identity','panel_id','p1271462_rx_stats','p1271462_guard_stats','p1277_panel_stats','p1278_panel_stats','p127144_panel_stats','p12711_pilot_owner')){[void](Add-Field $errRows $name 1 750)}
   $errRows | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-arm-error.txt') -Encoding UTF8
  }catch{Write-Warning 'Arm readback diagnostic incomplete; do not cycle.'}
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
if($status -eq 'serial_disconnected' -or $status -eq 'invalid_boot' -or $status -eq 'panel_host_unqualified'){exit 2}
