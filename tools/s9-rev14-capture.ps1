#requires -Version 5.1
# Rev14 passive capture, read-only snapshot; no policy writes.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][ValidatePattern('^COM[0-9]+$')][string]$Port,
 [ValidateRange(1,86400)][int]$Seconds=180,
 [string]$OutDir=(Join-Path $PWD ('rev14-'+(Get-Date -Format yyyyMMdd-HHmmss))),
 [switch]$Snapshot
)
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$raw=Join-Path $OutDir 'serial.log'
$report=Join-Path $OutDir 'snapshot.txt'
$sp=[IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
$sp.Encoding=[Text.Encoding]::UTF8
$sp.WriteTimeout=1000
$log=[IO.StreamWriter]::new($raw,$false,[Text.UTF8Encoding]::new($false))
$log.AutoFlush=$true
function Read-Chunk {
 $t=$sp.ReadExisting()
 if($t.Length){$log.Write($t)}
 return $t
}
function Get-FieldPattern([string]$Name){
 return 'usb:[ \t]+(?:sysctl[ \t]+)?kern\.hakios\.'+[regex]::Escape($Name)
}
function Read-Field([string]$Name){
 if($Name -notmatch '^(p12714_(revision|thermal_stats|fps|pacing_stats|gpu_stats|mfc_stats|wifi_ack)|p12713_(revision|big_off|ufs_hold|ufs_stats|idle_stats|wifi_stats|shub_stats|gpu_anim|gpu_stats)|p12712_(revision|gpu_stats|gpu_floor|dvs_floor|tail_stats|idle_stats|big_touch|big_frame|var_sync|wifi|wifi_stats|shub|shub_stats|mfc|mfc_stats|backing[0-3])|p12711_(revision|hash_policy|ro_import|ro_stats|pilot_owner)|p12710_(revision|auto_stats|wake([0-9]|[1-6][0-9]|7[0-4]))|p1279_(irq_state|hash_mode)|p1273_boot_identity|p1278_(irq_stats|active_stats)|p1277_(auto_stats|gpu_dvs_stats|panel_stats|layer2_stats)|p127545_mfc_stats|p127_shub|p1231_ufs_stats)$'){throw 'Not a read-only snapshot key'}
 $prefix=Get-FieldPattern $Name
 $re=$prefix+'\s*=\s*([^\r\n]+)[\r\n]'
 $err=$prefix+':\s*([^\r\n]+)[\r\n]'
 for($attempt=0;$attempt -lt 5;$attempt++){
  [void](Read-Chunk)
  $sp.Write("sysctl kern.hakios.$Name"+[char]10)
  $buf='';$until=[DateTime]::UtcNow.AddSeconds(2);$busy=$false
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
 return [pscustomobject]@{Ok=$false;Value='';Error=($lastError+' exhausted');Attempts=5}
}
function Add-Field($Rows,[string]$Name){
 $r=Read-Field $Name
 if($r.Ok){$Rows.Add("$Name = $($r.Value)")}
 else{$Rows.Add("$Name ERROR = $($r.Error) attempts=$($r.Attempts)")}
 return $r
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
 $sp.Open()
 $preBoot=$null
 if($Snapshot){
  $before=[Collections.Generic.List[string]]::new()
  $preBoot=Add-Field $before 'p1273_boot_identity'
  $preRev=Add-Field $before 'p12714_revision'
  if($preBoot.Ok -and $preBoot.Value -match '^version=1 nonce=[0-9a-f]{16}$' -and $preRev.Ok -and $preRev.Value -eq '14'){
   foreach($name in @('p12714_thermal_stats','p12714_pacing_stats','p12714_gpu_stats','p12713_idle_stats','p12712_idle_stats','p1277_auto_stats','p12713_ufs_hold','p12713_ufs_stats','p1231_ufs_stats','p1277_gpu_dvs_stats','p12712_gpu_stats','p12714_wifi_ack','p12714_mfc_stats')){[void](Add-Field $before $name)}
  }else{$before.Add('Revision/boot identity not verified.')}
  $before | Set-Content -LiteralPath (Join-Path $OutDir 'snapshot-before.txt') -Encoding UTF8
 }
 Write-Host "Recording $Port for $Seconds seconds. Use the phone normally. No screen prompts or policy changes."
 $end=[DateTime]::UtcNow.AddSeconds($Seconds)
 while([DateTime]::UtcNow -lt $end){[void](Read-Chunk);Start-Sleep -Milliseconds 100}
 if($Snapshot){
  $rows=[Collections.Generic.List[string]]::new()
  $boot=Add-Field $rows 'p1273_boot_identity'
  $rev=Add-Field $rows 'p12714_revision'
  if($rev.Ok -and $rev.Value -eq '14' -and $boot.Ok -and $boot.Value -match '^version=1 nonce=[0-9a-f]{16}$'){
   foreach($name in @('p12714_thermal_stats','p12714_fps','p12714_pacing_stats','p12714_gpu_stats','p12714_mfc_stats','p12714_wifi_ack','p1279_irq_state','p1279_hash_mode','p1278_active_stats','p1277_auto_stats','p12710_auto_stats','p12711_hash_policy','p12711_ro_import','p12711_ro_stats','p12711_pilot_owner','p1277_gpu_dvs_stats','p1277_panel_stats','p12713_big_off','p12713_ufs_hold','p12713_ufs_stats','p12713_idle_stats','p12713_wifi_stats','p12713_shub_stats','p12713_gpu_anim','p12713_gpu_stats','p12712_gpu_stats','p12712_tail_stats','p12712_idle_stats','p12712_var_sync','p12712_wifi_stats','p12712_shub_stats','p12712_mfc_stats','p1277_layer2_stats','p127545_mfc_stats','p127_shub','p1231_ufs_stats','p12712_backing0','p12712_backing1','p12712_backing2','p12712_backing3')){[void](Add-Field $rows $name)}
   $irqA=Add-Field $rows 'p1278_irq_stats'
   $status=Read-Wake $rows
   if($status -eq 'replaced'){$rows.Add('wake_retry=1');$status=Read-Wake $rows}
   $irqB=Add-Field $rows 'p1278_irq_stats'
   $bootEnd=Read-Field 'p1273_boot_identity'
   $rows.Add("boot_end=$($bootEnd.Value)")
   $sameBoot=$bootEnd.Ok -and $bootEnd.Value -eq $boot.Value -and $null -ne $preBoot -and $preBoot.Ok -and $preBoot.Value -eq $boot.Value
   $rows.Add("boot_consistent=$sameBoot")
   if($sameBoot){$rows.Add("wake_status=$status");$rows.Add("irq_status=$(Compare-IRQ $irqA $irqB)")}
   else{$rows.Add('wake_status=invalid_boot');$rows.Add('irq_status=invalid_boot')}
  }else{$rows.Add('Revision/boot identity not verified; no page queries.')}
  $rows | Set-Content -LiteralPath $report -Encoding UTF8
 }
}finally{
 if($sp.IsOpen){[void](Read-Chunk);$sp.Close()}
 $sp.Dispose();$log.Dispose()
}
Write-Host "Saved $raw"
