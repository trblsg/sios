#requires -Version 5.1
# Passive serial recording. Optional read-only snapshot; never writes a policy.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][ValidatePattern('^COM[0-9]+$')][string]$Port,
 [ValidateRange(1,86400)][int]$Seconds=180,
 [string]$OutDir=(Join-Path $PWD ('rev9-'+(Get-Date -Format yyyyMMdd-HHmmss))),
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
function Read-Field([string]$Name){
 if($Name -notmatch '^(p1279_(revision|irq_state|hash_mode|wake([0-9]|1[0-9]|2[0-4]))|p1273_boot_identity|p1278_(irq_stats|active_stats)|p1277_auto_stats)$'){throw 'Not a read-only snapshot key'}
 [void](Read-Chunk)
 $sp.Write("sysctl kern.hakios.$Name`n")
 $buf='';$until=[DateTime]::UtcNow.AddSeconds(2)
 $re='(?m)^\s*usb:\s+kern\.hakios\.'+[regex]::Escape($Name)+'\s*=\s*([^\r\n]+)[\r\n]'
 do{
  $buf+=Read-Chunk
  $m=[regex]::Match($buf,$re)
  if($m.Success){return $m.Groups[1].Value.Trim()}
  if($buf.Length -gt 65536){$buf=$buf.Substring($buf.Length-8192)}
  Start-Sleep -Milliseconds 50
 }while([DateTime]::UtcNow -lt $until)
 return $null
}
try{
 $sp.Open()
 Write-Host "Recording $Port for $Seconds seconds. Use the phone normally. No screen prompts or policy changes."
 $end=[DateTime]::UtcNow.AddSeconds($Seconds)
 while([DateTime]::UtcNow -lt $end){[void](Read-Chunk);Start-Sleep -Milliseconds 100}
 if($Snapshot){
  $rows=[Collections.Generic.List[string]]::new()
  $boot=Read-Field 'p1273_boot_identity'
  $rev=Read-Field 'p1279_revision'
  $rows.Add("boot=$boot revision=$rev")
  if($rev -eq '9' -and $boot -match '^version=1 nonce=[0-9a-f]{16}$'){
   foreach($name in @('p1279_irq_state','p1279_hash_mode','p1278_irq_stats','p1278_active_stats','p1277_auto_stats')){$rows.Add("$name = $(Read-Field $name)")}
   $p=Read-Field 'p1279_wake0'
   if($p -match '^version=1 event=(\d+) page=0 rows=(\d+) total=(\d+)'){
    $event=$Matches[1];$total=[int]$Matches[3];$count=[int]$Matches[2];$valid=$total -gt 0 -and $total -le 75 -and $count -eq [Math]::Min(3,$total) -and $event -ne '0'
    $rows.Add("p1279_wake0 = $p")
    if($valid){
     for($i=1;$i -lt [Math]::Ceiling($total/3.0);$i++){
      $p=Read-Field "p1279_wake$i";$rows.Add("p1279_wake$i = $p")
      if($p -notmatch '^version=1 event=(\d+) page=(\d+) rows=(\d+) total=(\d+)' -or $Matches[1] -ne $event -or [int]$Matches[2] -ne $i -or [int]$Matches[4] -ne $total -or [int]$Matches[3] -ne [Math]::Min(3,$total-3*$i)){$valid=$false;break}
      $count+=[int]$Matches[3]
     }
    }
    $bootEnd=Read-Field 'p1273_boot_identity'
    $rows.Add("boot_end=$bootEnd")
    $rows.Add("page_headers_complete=$($valid -and $count -eq $total -and $bootEnd -eq $boot)")
   }else{$rows.Add('No readable completed wake event; raw log retained.')}
  }else{$rows.Add('Revision/boot identity not verified; no page queries.')}
  $rows | Set-Content -LiteralPath $report -Encoding UTF8
 }
}finally{
 if($sp.IsOpen){[void](Read-Chunk);$sp.Close()}
 $sp.Dispose();$log.Dispose()
}
Write-Host "Saved $raw"
